class_name StagingAirfield
extends StagingSet

## The air station: CARE's flyers' own ground, inside its city and under the city's wall (Ryan, 15
## December: "The airfield is intended to be for the players flyers to get their chance to shine,
## with runways and VTOL pads"; "these are permanent, built-up military installations built for
## rapid defense to the wall and gate"). All of it is paved and plated. The Frames stand on the
## flight line side by side, each on its site facing north over the lane they taxi on, east along it
## into the great hall at its east end. North of the lane is the row of VTOL pads, a lit ring set in
## each, where the roster's flyers stand on their cradles and go straight up from, one of them in
## the air at a time; north of the pads the short runway runs west and east, strips of light set
## along its edges and its middle, the squadron's hangar closing its east end and the flightway, an
## avenue kept clear between the city's towers, running on from its west end; and north of the
## runway the city's wall stands across the whole of the background. CARE's other squadrons fly
## from the runway in a plain livery: one slides out of the hangar and runs west down the runway to
## climb out along the flightway, one comes in down the flightway and settles along the runway into
## the hangar, one on the runway at a time, and a pair of the heaviest passes low over the station
## between; more of them stand down on cradles on the stands along the pads' row and before their
## hangar, a crew at each. The control spire stands south-west of the line with its operations
## block, the power cells off the line's west end, the stores behind the great hall, the work stand
## that a person's lens looks from off the line's west end, and a lamp mast by the pads. Tugs bring
## sleds of cases from the stores along the road behind the line and up the first site's flank,
## between the work stand and its Frame; an arming run of tugs and sleds goes round the first
## site's nose from behind the line; a servicing run of tugs, sleds and a tank hauler works the
## road before the pads; tank haulers run between the cells and the pads and a cargo hauler along
## the service road; and outside the station's own low wall the city's towers stand hard against
## it, its line on a viaduct and its street along the south side. A flyer passing over comes and
## goes over the wall and the burnt ground north of it, never between the towers.

const PITCH := 32.0          # one site's middle from the next's, along the flight line
const LANE_Z := -36.0        # the line the Frames taxi on before their sites, east to the great hall's door
const HALL_AT := Vector3(124.0, 0.0, LANE_Z)   # the great hall's door: the middle of its threshold, facing west
const HALL := Vector3(72.0, 27.0, 64.0)        # its front's width, its eaves' height and its depth
const HALL_DOOR := Vector2(48.0, 23.0)
const ROAD_Z := 32.0         # the road behind the line, from the stores to the line's west end
const SERVICE_Z := 70.0      # the service road along the station's south side
const PAD_Z := -88.0         # the row of VTOL pads, north of the lane
const PADS := [56.0, 100.0, 12.0]   # each pad's place along it, in the order the roster's flyers take them: the first is the one the views hold
const PAD_ROAD_Z := -110.0   # the road behind the pads, between them and the runway
const FRONT_Z := -62.5       # the servicing road before the pads, between them and the lane
const STANDS := [Vector3(-40.0, 0.0, PAD_Z), Vector3(-86.0, 0.0, PAD_Z), Vector3(204.0, 0.0, -100.0), Vector3(236.0, 0.0, -100.0)]   # where the other squadrons' flyers stand on their cradles: on along the pads' row to the west, and before their hangar
const RWY_Z := -140.0        # the runway's middle
const RWY_W := 40.0
const RWY_X := Vector2(-230.0, 290.0)   # its ends: the flightway runs on from the west one, the squadron's hangar closes the east one
const SQUAD_AT := Vector3(300.0, 0.0, RWY_Z)   # the squadron's hangar's door, facing west down the runway
const SQUAD := Vector3(64.0, 24.0, 60.0)
const SQUAD_DOOR := Vector2(52.0, 19.0)
const INSIDE := Vector3(332.0, 0.0, RWY_Z)     # where a flyer stands in it
const FLIGHTWAY := 56.0      # how wide the avenue off the runway's west end is kept clear between the towers
const WALL_Z := -196.0       # the city's wall, across the north
const BOUNDS := Rect2(-250.0, -190.0, 620.0, 274.0)   # the station's own ground, x and z: the city stands against it on three sides and the wall on the fourth
const MIDDLE := Vector3(60.0, 0.0, -50.0)      # its middle, which the city rises away from
const STREET_Z := 92.0       # the city's street along the south side, its line on a viaduct over it
const VIADUCT_Y := 14.0
const STORES := Vector3(214.0, 0.0, -36.0)     # the stores' yard behind the great hall: the pallets the sleds are loaded from
const STORE_AT := Vector3(252.0, 0.0, 5.0)     # the store's door, facing west onto the yard
const DESK := Vector3(224.0, 0.0, -45.0)       # the dispatcher's desk, off the ways across the yard
const SPIRE := Vector3(-122.0, 0.0, 42.0)      # the control spire's foot, south-west of the line
const SPIRE_H := 30.0        # its deck
const CELLS := Vector3(-218.0, 0.0, -36.0)     # the power cells' middle, off the line's west end
const MAST := Vector3(116.0, 0.0, -116.5)      # the lamp mast by the pads, between their road and the runway
const MAST_H := 24.0         # its lamp's height
const FOOT := Vector3(-98.0, 0.0, 20.0)        # the work stand that a person's lens stands on: off the line's west end, clear of every way
const FAR := 1300.0          # how far the lens draws here: to the city along the sky past the wall
const HOVER := 2.8           # metres a flyer's lowest point rides over the runway
const RUN := 36.0            # metres a second a flyer makes through the air
const ROLL := 12.0           # and along the runway into the hangar, once it is down
const LIVERY := {"primary": Color("66727e"), "secondary": Color("c4c8cc")}   # the other squadrons' paint: plain, no maker's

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
var _rabbit: Array = []      # the flightway's flashers, each its lamp, in order toward the runway
var _squad: Array = []       # the other squadrons' flyers that use the runway: {"actor", "phase": "in" the hangar, "launch", "out" of sight, "approach" or "roll", "t": seconds left of a wait}
var _pair: Dictionary = {}   # and the two that pass over together: {"actors", "phase": "out" or "pass", "t"}
var _runway: Variant = null  # whichever of `_squad` holds the runway
var _parked: Array = []      # those of them stood down on cradles on the stands


func far() -> float:
	return FAR


## One over the hall and the wall where the person's lens, the spire's and the air's look, one low
## in the south-west over the city where the mast's does, and a small one high in the north.
func scars() -> Array:
	return [[deg_to_rad(60.0), deg_to_rad(19.0), 1.0], [deg_to_rad(-124.0), deg_to_rad(13.0), 0.8], [deg_to_rad(8.0), deg_to_rad(26.0), 0.6]]


func eye(view: String) -> Array:
	match view:
		"foot":   # from the work stand off the line's west end, at the first Frame's open flank and on past it: the line and the great hall to the right, the pads, the runway and the squadron's hangar beyond, the wall behind them
			return foot_view(FOOT, Vector2(0.0, 5.0), FOOT_FILL.x, KIT_ROOM, -1.0)
		"roof":   # from the control spire's deck, north-east over the first Frame and the line to the pads, the runway and the squadron's hangar under the wall
			return [SPIRE + Vector3(5.3, SPIRE_H + 3.4, -3.8), Vector3(-40.0, 0.0, -18.0), 37.0]
		"air":    # from over the operations block, east-north-east across the station: the first Frame and the arming run round it, the line, the pads and the runway, the wall across the top
			return [Vector3(-150.0, 60.0, 40.0), Vector3(-32.0, 0.0, -15.0), 35.0]
		_:        # from the lamp mast by the pads, back south-west over the first pad at the first Frame's nose: the line, the work stand and the spire behind it, the city's line and its towers past them
			return [MAST + Vector3(-0.7, MAST_H - 3.0, 0.5), Vector3(-40.0, 0.0, -16.0), 34.0]


## The great hall's door has square jambs.
func admits(wide: float, tall: float) -> bool:
	return through(HALL_DOOR, wide, tall)


## Each of the other squadrons' flyers that is low over the ground, by the corners of what it
## covers there.
func footprints() -> Array:
	var out: Array = []
	for a in _flyers() + _parked:
		var actor: FrameActor = a
		if not actor.visible or actor.position.y > 8.0:
			continue
		var corners := PackedVector2Array()
		for corner in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var on := by(actor.position, actor.yaw(), corner.x * actor.extent.x, corner.y * actor.extent.z)
			corners.append(Vector2(on.x, on.z))
		out.append(corners)
	return out


## A roster's flyer passes over as the other squadrons' pair does: in over the wall at one end of
## the station, across it by where the ground would have it pass, held over the station's own
## ground and above all that stands on it, and away over the wall at the other end, clear of the
## city's towers.
func pass_way(over: Vector3) -> Array:
	var mid := Vector3(clampf(over.x, -80.0, 110.0), 40.0, clampf(over.z, -70.0, 20.0))
	var way: Array = [Vector3(-330.0, 84.0, -400.0), Vector3(-226.0, 58.0, -240.0), Vector3(-180.0, 48.0, -110.0), mid, Vector3(260.0, 56.0, -230.0), Vector3(400.0, 90.0, -380.0)]
	if ground.rng.randf() < 0.5:
		way.reverse()
	return way


func build() -> void:
	_build_ground()
	_build_runway()
	_build_sites()
	_build_halls()
	_build_spire()
	_build_west()
	_build_city()
	_build_lamps()
	_build_squadron()
	ground.clouds(18)


## The paving the station is laid in, the plates of its aprons, its roads, and the open ground
## past the wall.
func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var paved := YardKit.skin("concrete", Color(0.4, 0.41, 0.45), 6.0)
	var plate := YardKit.skin("concrete", Color(0.6, 0.61, 0.65), 6.0)
	var tar := YardKit.skin("concrete", Color(0.27, 0.28, 0.31), 5.0)
	var seam := YardKit.skin("gate_dark")
	var line := YardKit.flat(Color("e8b820"))
	var white := YardKit.flat(Color("d8d8d0"))
	b.box(Vector3(1600.0, 1.0, 800.0 - WALL_Z), Vector3(MIDDLE.x, -0.51, (800.0 + WALL_Z) * 0.5), paved)
	b.box(Vector3(1600.0, 1.0, 800.0), Vector3(MIDDLE.x, -0.51, WALL_Z - 400.0), YardKit.skin("dirt", Color(0.4, 0.38, 0.37), 6.0))   # the killing ground past the wall, burnt dark,
	for row in range(3):   # and the rows of teeth across it
		var x0 := MIDDLE.x - 520.0 + row * 4.0
		while x0 < MIDDLE.x + 520.0:
			b.prism(Vector3(3.4, 2.6, 3.4), Vector3(x0, 1.3, WALL_Z - 34.0 - row * 16.0), seam, Vector3(0.0, PI * 0.25, 0.0))
			x0 += 8.0
	# The apron: the flight line, the lane, the pads and the great hall's front in one field of plates,
	# a dark seam between one plate and the next.
	var west := BOUNDS.position.x + 26.0
	var east := HALL_AT.x + 124.0
	b.box(Vector3(east - west, 0.04, ROAD_Z + 12.0 - PAD_ROAD_Z), Vector3((east + west) * 0.5, 0.015, (ROAD_Z + 12.0 + PAD_ROAD_Z) * 0.5), plate)
	var x := west + 24.0
	while x < east - 1.0:
		b.box(Vector3(0.3, 0.02, ROAD_Z + 12.0 - PAD_ROAD_Z), Vector3(x, 0.04, (ROAD_Z + 12.0 + PAD_ROAD_Z) * 0.5), seam)
		x += 24.0
	for z in [PAD_Z + 18.0, LANE_Z - 16.0, LANE_Z + 16.0, ROAD_Z - 8.0]:
		b.box(Vector3(east - west, 0.02, 0.3), Vector3((east + west) * 0.5, 0.04, z), seam)
	# The roads: behind the line, behind the pads and out to the cells, and the service road with its
	# way up to the stores.
	b.box(Vector3(STORES.x + 108.0, 0.04, 9.0), Vector3((STORES.x - 84.0) * 0.5, 0.02, ROAD_Z), tar)
	b.box(Vector3(104.0 - CELLS.x - 20.0, 0.04, 7.0), Vector3((104.0 + CELLS.x + 20.0) * 0.5, 0.021, PAD_ROAD_Z), tar)
	b.box(Vector3(9.0, 0.04, CELLS.z - PAD_ROAD_Z + 6.0), Vector3(CELLS.x + 26.0, 0.021, (CELLS.z + PAD_ROAD_Z + 6.0) * 0.5), tar)
	b.box(Vector3(float(PADS[1]) + 16.0 - float(PADS[2]) + 30.0, 0.04, 8.4), Vector3((float(PADS[1]) + 16.0 + float(PADS[2]) - 30.0) * 0.5, 0.045, FRONT_Z), tar)
	for z in [FRONT_Z - 4.2, FRONT_Z, FRONT_Z + 4.2]:
		b.box(Vector3(float(PADS[1]) + 16.0 - float(PADS[2]) + 30.0, 0.02, 0.16), Vector3((float(PADS[1]) + 16.0 + float(PADS[2]) - 30.0) * 0.5, 0.07, z), white)
	b.box(Vector3(BOUNDS.size.x - 20.0, 0.04, 10.0), Vector3(BOUNDS.get_center().x, 0.02, SERVICE_Z), tar)
	b.box(Vector3(10.0, 0.04, SERVICE_Z - 16.0), Vector3(STORE_AT.x - 10.0, 0.021, (SERVICE_Z + 16.0) * 0.5), tar)
	for z in [SERVICE_Z - 5.0, SERVICE_Z + 5.0]:
		b.box(Vector3(BOUNDS.size.x - 20.0, 0.02, 0.16), Vector3(BOUNDS.get_center().x, 0.045, z), white)
	# The lane the Frames taxi on, laid dark across the plates, its middle marked to the great
	# hall's door; and the pads' own ground, darker than the apron's.
	b.box(Vector3(HALL_AT.x + 2.0 * PITCH + 26.0, 0.03, 26.0), Vector3((HALL_AT.x - 2.0 * PITCH - 26.0) * 0.5, 0.03, LANE_Z), tar)
	b.box(Vector3(float(PADS[1]) - float(PADS[2]) + 44.0, 0.03, 34.0), Vector3((float(PADS[1]) + float(PADS[2])) * 0.5, 0.03, PAD_Z), YardKit.skin("concrete", Color(0.46, 0.47, 0.52), 6.0))
	b.box(Vector3(HALL_AT.x + 2.0 * PITCH + 12.0, 0.02, 0.35), Vector3((HALL_AT.x - 2.0 * PITCH - 12.0) * 0.5, 0.05, LANE_Z), line)
	b.build(ground, false)


## The runway and the flightway off its west end: the runway's strips of light, set in it along
## its edges and down its middle, the chevrons before the hangar that point the way out, the bars of
## light across the flightway out between the towers, and the flashers down its middle that run in
## toward the runway after dark.
func _build_runway() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("concrete", Color(0.25, 0.26, 0.29), 5.0)
	var plate := YardKit.skin("gate_plate", Color(0.5, 0.52, 0.58), 6.0)
	var white := YardKit.flat(Color("e4e4dc"))
	var edge := ground.lit(Color("bfe6ff"), 7.0)
	var amber := ground.lit(Color("ffb648"), 7.0)
	var red := ground.lit(Color("ff3020"), 7.0)
	var long := RWY_X.y - RWY_X.x
	var mid := (RWY_X.x + RWY_X.y) * 0.5
	b.box(Vector3(long + 10.0, 0.05, RWY_W), Vector3(mid + 5.0, 0.025, RWY_Z), tar)
	for side in [-1.0, 1.0]:   # a band of plate down each edge, a strip of light set in it
		b.box(Vector3(long + 10.0, 0.05, 3.0), Vector3(mid + 5.0, 0.03, RWY_Z + side * (RWY_W * 0.5 + 1.5)), plate)
		b.box(Vector3(long, 0.08, 1.8), Vector3(mid, 0.06, RWY_Z + side * (RWY_W * 0.5 + 1.5)), edge)
		b.box(Vector3(long, 0.02, 0.6), Vector3(mid, 0.06, RWY_Z + side * (RWY_W * 0.5 - 2.0)), white)
	var x := RWY_X.x + 10.0
	while x < RWY_X.y - 30.0:   # the middle's strip, in lengths
		b.box(Vector3(14.0, 0.08, 1.6), Vector3(x + 7.0, 0.06, RWY_Z), amber)
		x += 24.0
	for k in range(6):   # the chevrons before the hangar's door, pointing west down the runway,
		for side in [-1.0, 1.0]:
			b.box(Vector3(1.2, 0.02, 15.0), Vector3(RWY_X.y - 8.0 - k * 9.0, 0.06, RWY_Z + side * 5.6), white, Vector3(0.0, side * 0.7, 0.0))
	x = RWY_X.x + 46.0
	while x < RWY_X.y - 80.0:   # and one in each half of it at every other length of the middle's strip
		for half in [-1.0, 1.0]:
			for side in [-1.0, 1.0]:
				b.box(Vector3(0.7, 0.02, 7.0), Vector3(x, 0.06, RWY_Z + half * 10.0 + side * 2.6), white, Vector3(0.0, side * 0.7, 0.0))
		x += 48.0
	for k in range(9):   # the bar of red light across the runway's west end
		b.box(Vector3(1.4, 0.08, 2.8), Vector3(RWY_X.x + 1.0, 0.06, RWY_Z - 16.0 + k * 4.0), red)
	# The flightway: the avenue on from the runway's west end, bars of light across it, further
	# apart the further out.
	var out_to := BOUNDS.position.x - 230.0
	b.box(Vector3(RWY_X.x - out_to, 0.04, FLIGHTWAY), Vector3((RWY_X.x + out_to) * 0.5, 0.02, RWY_Z), tar)
	for k in range(1, 9):
		var at := Vector3(RWY_X.x - k * 28.0, 0.0, RWY_Z)
		b.box(Vector3(1.6, 0.08, 30.0 if k % 4 == 0 else 14.0), at + Vector3(0.0, 0.06, 0.0), edge)
		if ground.light("lamps") > 0.0:
			var m := BoxMesh.new()
			m.size = Vector3(1.6, 0.2, 3.0)
			var flash := YardKit.part(ground, m, YardKit.glow(Color(1.0, 1.0, 1.0), 6.0), at + Vector3(0.0, 0.16, 0.0), false)
			flash.visible = false
			_rabbit.push_front(flash)
	b.build(ground, false)


## The sites on the flight line, each with its marks and its way off the scene (north onto the
## lane, east along it and in at the great hall's door); the pads, each a plated deck of eight sides
## with a ring of light set in it, its flyer facing south over the line and going off north over
## the wall; the stands where the other squadrons' flyers are parked; and the marshals' posts north
## of the lane, clear of every way off it.
func _build_sites() -> void:
	var inside := HALL_AT + Vector3(30.0, 0.0, 0.0)   # where a Frame stands in the hall
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		var yaw := float(s[1])
		ground.site(at, yaw, [Vector3(at.x, 0.0, LANE_Z), Vector3(HALL_AT.x, 0.0, LANE_Z), inside], float(s[2]))
		mark_site(at, yaw, str(n), Color("e8b820"))
		n += 1
	var b := YardKit.Batch.new()
	var deck := YardKit.skin("gate_plate", Color(0.42, 0.44, 0.5), 6.0)
	var rim := YardKit.skin("gate_dark")
	var ring := ground.lit(Color("7fd8ff"), 7.0)
	var stud := ground.lit(Color("ffb648"), 7.0)
	for x in PADS:
		var at := Vector3(float(x), 0.0, PAD_Z)
		ground.pad(at, PI, 0.0, 1.0)
		mark_pad(at, PI, Color("e8b820"))
		b.cyl(15.4, 15.4, 0.04, 8, at + Vector3(0.0, 0.02, 0.0), rim, Vector3(0.0, PI / 8.0, 0.0))
		b.cyl(14.6, 14.6, 0.05, 8, at + Vector3(0.0, 0.025, 0.0), deck, Vector3(0.0, PI / 8.0, 0.0))
		for k in range(16):   # the ring of light, in lengths
			var a := TAU * (k + 0.5) / 16.0
			b.box(Vector3(3.6, 0.06, 0.9), at + Vector3(sin(a) * 12.6, 0.07, cos(a) * 12.6), ring, Vector3(0.0, a, 0.0))
		for k in range(8):   # a stud of light at each of the deck's corners
			var a := TAU * k / 8.0 + PI / 8.0
			b.box(Vector3(1.0, 0.3, 1.0), at + Vector3(sin(a) * 14.3, 0.15, cos(a) * 14.3), stud, Vector3(0.0, a, 0.0))
	for st in STANDS:   # the other squadrons' stands: a smaller deck each, a stud of light at its corners
		var at: Vector3 = st
		b.cyl(12.4, 12.4, 0.04, 8, at + Vector3(0.0, 0.02, 0.0), rim, Vector3(0.0, PI / 8.0, 0.0))
		b.cyl(11.8, 11.8, 0.05, 8, at + Vector3(0.0, 0.025, 0.0), deck, Vector3(0.0, PI / 8.0, 0.0))
		for k in range(8):
			var a := TAU * k / 8.0 + PI / 8.0
			b.box(Vector3(1.0, 0.3, 1.0), at + Vector3(sin(a) * 11.4, 0.15, cos(a) * 11.4), ring, Vector3(0.0, a, 0.0))
	b.build(ground, false)
	for x in [-PITCH * 0.5, PITCH * 0.5, PITCH * 1.5]:
		ground.post(Vector3(x, 0.0, LANE_Z - 21.0), Vector3(x, 0.0, LANE_Z))


## The great hall at the lane's east end, the squadron's hangar closing the runway's east end, and
## the store behind the great hall with its yard: the pallets the sleds are loaded from and the
## dispatcher's desk.
func _build_halls() -> void:
	var b := YardKit.Batch.new()
	great_hall(b, HALL_AT, PI * 0.5, HALL, HALL_DOOR, "1")
	hall(b, SQUAD_AT, PI * 0.5, SQUAD, SQUAD_DOOR, "2", YardKit.skin("kite_plate", Color(0.62, 0.66, 0.74)))
	hall(b, STORE_AT, PI * 0.5, Vector3(50.0, 12.0, 40.0), Vector2(20.0, 9.0), "", YardKit.skin("badger_plate", Color(0.66, 0.66, 0.7)))
	b.box(Vector3(1.4, 1.0, 0.8), DESK + Vector3(0.0, 0.5, 0.0), YardKit.skin("gate_plate"))   # the dispatcher's desk
	# The screens either side of the hangar's door: plate leaned back off the runway, to turn a
	# flyer's wash up and away.
	var screen := YardKit.skin("gate_plate", Color(0.56, 0.58, 0.64))
	for side in [-1.0, 1.0]:
		var at := SQUAD_AT + Vector3(-14.0, 0.0, side * (SQUAD.x * 0.5 + 9.0))
		b.box(Vector3(26.0, 7.0, 0.8), at + Vector3(0.0, 3.2, 0.0), screen, Vector3(side * 0.5, 0.0, 0.0))
		for k in range(3):
			b.box(Vector3(0.8, 6.0, 4.0), at + Vector3(-10.0 + k * 10.0, 2.6, side * 2.4), YardKit.skin("gate_dark"), Vector3(-side * 0.35, 0.0, 0.0))
	b.build(ground)
	for k in range(6):   # the pallets, two rows
		ground.add_child(YardKit.cases(STORES + Vector3(-6.0 + (k % 3) * 3.4, 0.0, -8.0 - int(k / 3.0) * 3.0), 0.0))
		ground.add_child(YardKit.cases(STORES + Vector3(-6.0 + (k % 3) * 3.4, 0.0, 6.0 + int(k / 3.0) * 3.0), 0.0))


## The control spire south-west of the line: a shaft of eight sides tapering up from its footing, a
## slot of light up its face, the deck round its head, the faceted cab of glass over the deck under
## an armoured cap, its mast; and the operations block at its foot.
func _build_spire() -> void:
	var b := YardKit.Batch.new()
	var shell := YardKit.skin("gate_plate", Color(0.7, 0.72, 0.78))
	var panel := YardKit.skin("gate_panel", Color(0.8, 0.82, 0.86))
	var dark := YardKit.skin("gate_dark")
	var glass := ground.inside(Color("cfe6ff"), 1.5)
	var band := ground.lit(Color("7fd8ff"), 2.2)
	var turn := Vector3(0.0, PI / 8.0, 0.0)
	var head := SPIRE + Vector3(0.0, SPIRE_H, 0.0)
	b.cyl(5.2, 6.6, 3.0, 8, SPIRE + Vector3(0.0, 1.5, 0.0), dark, turn)
	b.cyl(2.5, 4.4, SPIRE_H - 3.0, 8, SPIRE + Vector3(0.0, 3.0 + (SPIRE_H - 3.0) * 0.5, 0.0), shell, turn)
	for k in range(4):   # a fin up each quarter of the shaft
		var a := k * PI * 0.5 + PI * 0.25
		b.box(Vector3(0.5, SPIRE_H - 8.0, 2.4), SPIRE + Vector3(sin(a) * 3.6, SPIRE_H * 0.5, cos(a) * 3.6), dark, Vector3(0.09, a, 0.0))
	b.box(Vector3(0.5, SPIRE_H - 12.0, 0.14), SPIRE + Vector3(0.0, SPIRE_H * 0.5 + 1.0, -3.55), band, Vector3(-0.07, 0.0, 0.0))
	b.cyl(6.8, 4.6, 1.4, 8, head + Vector3(0.0, -0.7, 0.0), dark, turn)                      # the deck, flared out under itself
	b.cyl(6.7, 6.7, 0.12, 8, head + Vector3(0.0, 0.06, 0.0), panel, turn)
	for k in range(8):   # its rail
		var a := TAU * k / 8.0
		b.box(Vector3(5.2, 0.9, 0.1), head + Vector3(sin(a) * 6.3, 0.75, cos(a) * 6.3), dark, Vector3(0.0, a, 0.0))
	b.cyl(4.1, 4.1, 1.0, 8, head + Vector3(0.0, 0.5, 0.0), shell, turn)                       # the cab's sill,
	b.cyl(5.0, 4.0, 2.6, 8, head + Vector3(0.0, 2.3, 0.0), glass, turn)                       # its glass, leaning out, lit from inside after dark,
	b.cyl(2.2, 5.6, 1.5, 8, head + Vector3(0.0, 4.35, 0.0), dark, turn)                       # and its cap
	b.cyl(2.3, 2.3, 0.35, 8, head + Vector3(0.0, 5.3, 0.0), band, turn)
	b.cyl(0.9, 2.0, 1.4, 8, head + Vector3(0.0, 6.2, 0.0), shell, turn)
	b.cyl(0.1, 0.28, 10.0, 4, head + Vector3(0.0, 11.9, 0.0), dark)
	b.box(Vector3(3.4, 0.2, 0.2), head + Vector3(0.0, 13.0, 0.0), dark)
	b.box(Vector3(2.2, 0.2, 0.2), head + Vector3(0.0, 15.0, 0.0), dark)
	# The operations block: a low armoured block, its long face a band of glass under a sloped cap.
	var ops := SPIRE + Vector3(-26.0, 0.0, 1.0)
	b.box(Vector3(30.0, 6.0, 15.0), ops + Vector3(0.0, 3.0, 0.0), shell)
	b.box(Vector3(30.6, 1.2, 15.6), ops + Vector3(0.0, 0.6, 0.0), dark)
	b.box(Vector3(26.0, 1.3, 15.1), ops + Vector3(0.0, 4.1, 0.0), glass)
	b.prism(Vector3(15.8, 2.4, 30.8), ops + Vector3(0.0, 7.2, 0.0), dark, Vector3(0.0, PI * 0.5, 0.0))
	for k in range(4):
		b.box(Vector3(1.2, 7.0, 16.6), ops + Vector3(-12.0 + k * 8.0, 3.3, 0.0), dark)
	b.box(Vector3(2.2, 1.2, 2.2), ops + Vector3(-9.0, 8.2, 0.0), YardKit.skin("gate_vent"))
	b.build(ground)
	ground.blink(head + Vector3(0.0, 17.2, 0.0), Color("ff2a1a"), 2.0)


## West of the line: the power cells in their row, each a drum of six sides banded with light, the
## main between them and the canopy the tank hauler loads under; and the work stand a person's lens
## stands on.
func _build_west() -> void:
	var b := YardKit.Batch.new()
	var shell := YardKit.skin("badger_plate", Color(0.66, 0.68, 0.74), 4.0)
	var dark := YardKit.skin("gate_dark")
	var band := ground.lit(Color("7fd8ff"), 2.0)
	for k in range(3):
		var at := CELLS + Vector3(0.0, 0.0, -20.0 + k * 20.0)
		b.cyl(7.2, 7.6, 1.2, 6, at + Vector3(0.0, 0.6, 0.0), dark)
		b.cyl(6.0, 6.6, 16.0, 6, at + Vector3(0.0, 9.2, 0.0), shell)
		b.cyl(3.4, 6.2, 2.4, 6, at + Vector3(0.0, 18.4, 0.0), dark)
		for y in [6.0, 12.0]:
			b.cyl(6.5 - y * 0.03, 6.5 - y * 0.03, 0.5, 6, at + Vector3(0.0, y, 0.0), band)
	b.box(Vector3(1.6, 1.6, 44.0), CELLS + Vector3(7.4, 3.0, 0.0), dark)                         # the main along their feet
	b.box(Vector3(10.0, 0.6, 16.0), CELLS + Vector3(24.0, 6.6, 0.0), YardKit.skin("gate_plate"))   # the canopy over the hauler's bay
	b.box(Vector3(9.0, 0.16, 0.3), CELLS + Vector3(24.0, 6.24, 0.0), ground.lit(Color("ffe6b0"), 2.4))
	for z in [-7.0, 7.0]:
		b.box(Vector3(0.8, 6.4, 0.8), CELLS + Vector3(19.6, 3.2, z), dark, Vector3(0.0, 0.0, -0.08))
	work_stand(b, FOOT, SITES[0][0])
	b.build(ground)
	for k in range(2):   # power carts stood by the pads' road
		var cart := YardWheels.make("cart_power")
		cart.position = Vector3(float(PADS[k]) + 20.0, 0.0, PAD_Z - 12.0)
		cart.rotation.y = PI * 0.5
		ground.add_child(cart)


## What the station is inside of: its own low wall round its ground, the city's towers hard
## against it on the west, the south and the east with the flightway kept clear between them, the
## city's street along the south side with its line on a viaduct over it, the city's wall across
## the north, and the city along the sky.
func _build_city() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("concrete", Color(0.27, 0.28, 0.31), 5.0)
	var conc := YardKit.skin("concrete", Color(0.66, 0.66, 0.7), 4.0)
	var dark := YardKit.skin("gate_dark")
	var plate := YardKit.skin("gate_plate", Color(0.5, 0.52, 0.58))
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var cap := ground.lit(Color("bfe6ff"), 1.8)
	var w := BOUNDS.position.x
	var e := BOUNDS.end.x
	var s := BOUNDS.end.y
	var clear := RWY_Z + FLIGHTWAY * 0.5   # the flightway's south side
	# The station's wall: plate to a person's height twice over, a strip of light along its head.
	var runs := [[Vector3(w, 0.0, s), Vector3(e, 0.0, s)], [Vector3(e, 0.0, s), Vector3(e, 0.0, WALL_Z + 6.0)],
		[Vector3(w, 0.0, s), Vector3(w, 0.0, clear)], [Vector3(w, 0.0, RWY_Z - FLIGHTWAY * 0.5), Vector3(w, 0.0, WALL_Z + 6.0)]]
	for run in runs:
		var a: Vector3 = run[0]
		var c: Vector3 = run[1]
		var along := absf(c.x - a.x) > 1.0
		var long := a.distance_to(c)
		var size := Vector3(long, 3.6, 0.9) if along else Vector3(0.9, 3.6, long)
		b.box(size, (a + c) * 0.5 + Vector3(0.0, 1.8, 0.0), plate)
		b.box(Vector3(size.x + 0.1, 0.16, size.z + 0.1), (a + c) * 0.5 + Vector3(0.0, 3.5, 0.0), cap)
		for k in range(int(long / 31.0) + 1):   # a pier at every length
			var at := a.lerp(c, clampf(k * 31.0 / long, 0.0, 1.0))
			b.box(Vector3(1.8, 4.4, 1.8), at + Vector3(0.0, 2.2, 0.0), dark)
	# The street along the south side, and the city's line over it on its viaduct.
	var span := Vector2(w - 260.0, e + 260.0)
	var mid := (span.x + span.y) * 0.5
	b.box(Vector3(span.y - span.x, 0.03, 13.0), Vector3(mid, 0.016, STREET_Z), tar)
	b.box(Vector3(span.y - span.x, 1.6, 10.0), Vector3(mid, VIADUCT_Y - 0.8, STREET_Z), conc)
	for side in [-1.0, 1.0]:
		b.box(Vector3(span.y - span.x, 1.0, 0.4), Vector3(mid, VIADUCT_Y + 0.5, STREET_Z + side * 4.8), conc)
		b.box(Vector3(span.y - span.x, YardWheels.RAIL_TOP, YardWheels.GAUGE * 2.0), Vector3(mid, VIADUCT_Y + YardWheels.RAIL_TOP * 0.5, STREET_Z + side * 2.2), steel)
	var x := span.x + 12.0
	var k2 := 0
	while x < span.y:
		b.box(Vector3(2.6, VIADUCT_Y - 1.6, 2.0), Vector3(x, (VIADUCT_Y - 1.6) * 0.5, STREET_Z), conc)
		b.box(Vector3(3.6, 1.0, 3.6), Vector3(x, VIADUCT_Y - 2.1, STREET_Z), dark)
		if k2 % 2 == 0:
			b.box(Vector3(0.5, 0.3, 0.5), Vector3(x, VIADUCT_Y + 1.15, STREET_Z - 4.8), ground.lit(Color("fff1d0"), 3.0))
		x += 34.0
		k2 += 1
	# The towers, hard against the station: south of the street, down the west side either side of
	# the flightway, and down the east side behind the squadron's hangar.
	var south := STREET_Z + 9.0
	ground.city(b, [
		Rect2(w - 190.0, south, e - w + 350.0, 130.0),
		Rect2(w - 190.0, clear + 4.0, 184.0, s - clear),
		Rect2(w - 190.0, WALL_Z + 8.0, 184.0, RWY_Z - FLIGHTWAY * 0.5 - WALL_Z - 12.0),
		Rect2(e + 8.0, WALL_Z + 8.0, 150.0, s - WALL_Z - 4.0),
	], MIDDLE, 20.0, 42.0)
	ground.skyline(b, 640.0, 780.0, MIDDLE)
	b.build(ground, false)
	ground.rampart(Vector3(MIDDLE.x, 0.0, WALL_Z), PI, 28)


## The lamps: a floodlight tower off the line's west end lighting the first site's open flank, two
## behind the line lighting the rest, one over the stores' yard, two by the pads, the mast by
## the pads' road, and one at the squadron's hangar's door. Eight, every one the setting has.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	ground.tower(b, (SITES[0][0] as Vector3) + Vector3(-20.0, 0.0, -10.0), Vector3(1.0, 0.0, 0.3), 26.0, 16.0)
	for x in [-0.5 * PITCH, 1.5 * PITCH]:
		ground.tower(b, Vector3(x, 0.0, 22.0), Vector3(0.0, 0.0, -1.0), 28.0, 22.0)
	ground.tower(b, Vector3(STORES.x - 22.0, 0.0, 4.0), Vector3(1.0, 0.0, -0.8), 28.0, 30.0)
	ground.tower(b, Vector3((float(PADS[0]) + float(PADS[2])) * 0.5, 0.0, PAD_Z - 11.0), Vector3(0.0, 0.0, 1.0), 28.0, 14.0)   # between the west pads, lighting both
	ground.tower(b, Vector3(float(PADS[1]) + 21.0, 0.0, PAD_Z - 10.0), Vector3(-1.0, 0.0, 0.4), 28.0, 20.0)                    # and off the east pad's flank, behind the mast's lens
	ground.lamp(b, MAST, Vector3(1.0, 0.0, -0.5), MAST_H, 36.0)   # east along the runway, its beam clear of the lens on the mast
	ground.lamp(b, SQUAD_AT + Vector3(-10.0, 0.0, SQUAD.x * 0.5 + 4.0), Vector3(-0.5, 0.0, -1.0), 17.0, 16.0)
	b.build(ground, false)


# ---------------------------------------------------------------- the other squadrons

## The chassis that fly and have a model, from content, the ones the engine runs before the rest.
func _flying_chassis() -> Array:
	var runs: Array = []
	var rest: Array = []
	var ids: Array = ground.db.chassis.keys()
	ids.sort()
	for id in ids:
		var c: Dictionary = ground.db.chassis[id]
		if not (c.get("traits", []) as Array).has("flyer") or not MechView3D.has_model(MechView3D.model_for(str(id))):
			continue
		if ground.db.chassis_runnable(str(id)):
			runs.append(str(id))
		else:
			rest.append(str(id))
	return runs if not runs.is_empty() else rest


## One of the other squadrons' flyers: the Frame of `chassis` as it leaves its maker, in the plain
## livery, up on its fans and out of sight.
func _flyer(chassis: String, uid: int) -> FrameActor:
	var plan: Array = []
	if ground.db.chassis_runnable(chassis):
		plan = MechView3D.plan_for(ground.db.make_mech(chassis, uid), ground.db)
	var actor := FrameActor.make(ground.db, chassis, plan, LIVERY, uid, "map", YardKit.YARD_BULK_M)
	if actor == null:
		return null
	actor.rig.idles = false
	actor.visible = false
	ground.add_child(actor)
	return actor


## CARE's other squadrons: the game's own flyers, whichever the scene's seed picks of them, in a
## plain livery. Two use the runway in turn, each out of the hangar and west down it to climb out
## along the flightway, then back down the flightway, along the runway and into the hangar, one
## holding the runway from the moment it shows on it until it is off it; and two more, of the
## heaviest class content has that flies, pass over the station together between; and one more stands
## down on a cradle on each of the stands. The scene opens with one of the two in the hangar and
## the other away.
func _build_squadron() -> void:
	var kinds := _flying_chassis()
	if kinds.is_empty():
		return
	var first := ground.rng.randi_range(0, kinds.size() - 1)
	for k in range(2):
		var actor := _flyer(kinds[(first + k) % kinds.size()], 900 + k)
		if actor == null:
			continue
		var away := k == 1
		_squad.append({"actor": actor, "phase": "out" if away else "in",
			"t": (3.0 + k * 5.0) if ground.debug else (ground.rng.randf_range(10.0, 18.0) if away else ground.rng.randf_range(2.0, 6.0))})
	var heaviest: Array = []
	var most := 0.0
	for id in kinds:
		var bulk := float(YardKit.YARD_BULK_M.get(str(ground.db.chassis[id].get("size", "")), 0.0))
		if bulk > most + 0.01:
			heaviest = []
			most = bulk
		if bulk > most - 0.01:
			heaviest.append(id)
	var pick := str(heaviest[ground.rng.randi_range(0, heaviest.size() - 1)])
	var two: Array = []
	for k in range(2):
		var actor := _flyer(pick, 910 + k)
		if actor != null:
			two.append(actor)
	if two.size() == 2:
		_pair = {"actors": two, "phase": "out", "t": 6.0 if ground.debug else ground.rng.randf_range(2.0, 8.0)}
	# Those stood down: one on a cradle on each stand, nose to the runway.
	for k in range(STANDS.size()):
		var actor := _flyer(kinds[ground.rng.randi_range(0, kinds.size() - 1)], 920 + k)
		if actor == null:
			continue
		var built: Array = ground._cradle(actor)
		var cradle: Node3D = built[0]
		cradle.position = STANDS[k]
		ground.add_child(cradle)
		actor.visible = true
		actor.put((STANDS[k] as Vector3) + Vector3(0.0, float(built[1]), 0.0), 0.0)
		actor.stand_down(true)
		actor.tick(0.05)
		_parked.append(actor)


## Every one of the other squadrons' flyers.
func _flyers() -> Array:
	var out: Array = []
	for m in _squad:
		out.append(m["actor"])
	out.append_array(_pair.get("actors", []))
	return out


## A frame of one that uses the runway.
func _tick_runway(m: Dictionary, delta: float) -> void:
	var actor: FrameActor = m["actor"]
	var low := Vector3(0.0, HOVER, 0.0)
	var west := PI * 0.5
	if actor.visible:
		actor.tick(delta)
	match str(m["phase"]):
		"in", "out":
			m["t"] = float(m["t"]) - delta
			if float(m["t"]) > 0.0 or _runway != null:
				return
			_runway = m
			actor.visible = true
			if str(m["phase"]) == "in":   # out of the hangar and west down the runway, up along the flightway
				actor.put(INSIDE + low, west)
				actor.fly([Vector3(SQUAD_AT.x - 20.0, HOVER, RWY_Z), Vector3(120.0, HOVER + 0.4, RWY_Z), Vector3(-60.0, 5.0, RWY_Z), Vector3(RWY_X.x, 18.0, RWY_Z),
					Vector3(RWY_X.x - 150.0, 62.0, RWY_Z), Vector3(RWY_X.x - 290.0, 120.0, RWY_Z)], RUN)
				m["phase"] = "launch"
			else:                         # down the flightway from over the city, onto the runway
				actor.put(Vector3(RWY_X.x - 290.0, 110.0, RWY_Z), -west)
				actor.fly([Vector3(RWY_X.x - 150.0, 58.0, RWY_Z), Vector3(RWY_X.x - 20.0, 20.0, RWY_Z), Vector3(-120.0, 6.5, RWY_Z), Vector3(0.0, HOVER, RWY_Z), Vector3(70.0, HOVER, RWY_Z)], RUN, false, RUN)
				m["phase"] = "approach"
		"launch":
			if is_same(_runway, m) and actor.position.x < RWY_X.x - 30.0:
				_runway = null
			if not actor.moving:
				_away(m, Vector2(4.0, 10.0))
		"approach":
			if not actor.moving:   # along the runway, slowing, and into the hangar
				actor.fly([Vector3(200.0, HOVER, RWY_Z), INSIDE + low], ROLL, true, RUN, -west)
				m["phase"] = "roll"
		"roll":
			if not actor.moving:
				_runway = null
				_away(m, Vector2(3.0, 8.0))
				m["phase"] = "in"


## One of them out of sight for a while: `wait`'s least and most, in seconds.
func _away(m: Dictionary, wait: Vector2) -> void:
	for a in m.get("actors", [m.get("actor")]):
		(a as FrameActor).visible = false
	m["t"] = 3.0 if ground.debug else ground.rng.randf_range(wait.x, wait.y)
	m["phase"] = "out"


## A frame of the two that pass over together: in over the wall at the station's north-west, south
## over the cells and round before the spire, then low and straight across the first site and the
## pads, the way the spire's lens and the person's look and the mast's looks back, and away over
## the wall to the north-east; or the other way about; the second off the first's quarter. Their
## way is over the station and the ground past the wall alone, clear of the city's towers and over
## everything the station stands up.
func _tick_pair(delta: float) -> void:
	if _pair.is_empty():
		return
	var two: Array = _pair["actors"]
	if str(_pair["phase"]) == "pass":
		var moving := false
		for a in two:
			(a as FrameActor).tick(delta)
			moving = moving or (a as FrameActor).moving
		if not moving:
			_away(_pair, Vector2(3.0, 9.0))
		return
	_pair["t"] = float(_pair["t"]) - delta
	if float(_pair["t"]) > 0.0:
		return
	var way: Array = [Vector3(-330.0, 84.0, -400.0), Vector3(-236.0, 54.0, -250.0), Vector3(-196.0, 44.0, -110.0), Vector3(-200.0, 40.0, -6.0), Vector3(-184.0, 38.0, 14.0),
		Vector3(-150.0, 37.0, 8.0), Vector3(-64.0, 37.0, -8.0), Vector3(float(PADS[0]) + 20.0, 34.0, PAD_Z), Vector3(280.0, 54.0, -250.0), Vector3(400.0, 90.0, -380.0)]
	if ground.rng.randf() < 0.5:
		way.reverse()
	var heading: Vector3 = (way[1] as Vector3) - (way[0] as Vector3)
	var yaw := atan2(-heading.x, -heading.z)
	for k in range(2):
		var actor: FrameActor = two[k]
		var off := by(Vector3.ZERO, yaw, 15.0 * k, -17.0 * k, 3.5 * k)   # the second: off the first's right quarter, a little above
		actor.visible = true
		actor.put((way[0] as Vector3) + off, yaw)
		var route: Array = []
		for p in way.slice(1):
			route.append((p as Vector3) + off)
		actor.fly(route, RUN, false, RUN)
	_pair["phase"] = "pass"


# ---------------------------------------------------------------- the crew and the wheels

func crew() -> void:
	var hands := ground.pace("hands")
	var wheels := ground.pace("wheels")
	ground.pair(HALL_AT + Vector3(-6.0, 0.0, 30.0), ["mechanic", "loader"])                    # by the great hall's door, clear of the lane
	ground.pair(SPIRE + Vector3(10.0, 0.0, -9.0), ["officer", "mechanic"])                     # at the spire's foot
	ground.pair(CELLS + Vector3(18.0, 0.0, 26.0), ["mechanic", "loader"])                      # by the cells
	ground.pair(MAST + Vector3(4.0, 0.0, 12.0), ["officer", "mechanic"])                       # by the pads' road, at the mast
	ground.pair(SQUAD_AT + Vector3(-8.0, 0.0, SQUAD.x * 0.5 + 12.0), ["officer", "mechanic"])   # behind the screen by the squadron's hangar
	var dispatcher := ground.tech("officer", DESK + Vector3(0.0, 0.0, 1.3))                    # the dispatcher at the desk
	dispatcher.stand("slate")
	dispatcher.face(STORES)
	# Cases carried from before the store's door to the pallets, and back for more.
	for k in range(2):
		ground.porter([STORES + Vector3(31.0, 0.0, -1.6 + k * 3.2), STORES + Vector3(5.0, 0.0, -1.6 + k * 3.2)])
	# The line's officers, up and down behind the sites, and back.
	ground.walker("officer", Vector3(-30.0, 0.0, 18.0), [Vector3(-38.0, 0.0, 18.0), Vector3(PITCH, 0.0, 18.0)])
	ground.walker("officer", Vector3(60.0, 0.0, 18.0), [Vector3(2.0 * PITCH + 8.0, 0.0, 18.0), Vector3(0.0, 0.0, 18.0)])
	ground.walker("mechanic", SPIRE + Vector3(-34.0, 0.0, -12.0), [SPIRE + Vector3(-34.0, 0.0, -12.0), SPIRE + Vector3(8.0, 0.0, -12.0)])   # before the operations block
	# Behind the first sites, and between the line and the pads: along the lane's north edge past
	# the marshals' posts, and over the servicing road to the pads and back.
	ground.walker("mechanic", Vector3(-70.0, 0.0, 22.0), [Vector3(-74.0, 0.0, 22.0), Vector3(-56.0, 0.0, 22.0)])
	ground.walker("loader", Vector3(-10.0, 0.0, 24.5), [Vector3(-38.0, 0.0, 24.5), Vector3(12.0, 0.0, 24.5)])
	ground.walker("officer", Vector3(0.0, 0.0, LANE_Z - 17.0), [Vector3(-40.0, 0.0, LANE_Z - 17.0), Vector3(float(PADS[1]), 0.0, LANE_Z - 17.0)])
	ground.walker("mechanic", Vector3(60.0, 0.0, LANE_Z - 18.5), [Vector3(float(PADS[1]) + 6.0, 0.0, LANE_Z - 18.5), Vector3(-30.0, 0.0, LANE_Z - 18.5)])
	for k in range(2):
		var x := (float(PADS[0]) + float(PADS[k + 1])) * 0.5 + 3.0
		ground.walker("loader" if k == 0 else "mechanic", Vector3(x, 0.0, LANE_Z - 19.0), [Vector3(x, 0.0, PAD_Z + 2.0), Vector3(x, 0.0, LANE_Z - 19.0)])
	for k in range(STANDS.size()):   # a pair at each of the other squadrons' parked flyers
		ground.pair((STANDS[k] as Vector3) + Vector3(-9.5 if k % 2 == 0 else 9.5, 0.0, 5.0), ["mechanic", "loader"] if k % 2 == 0 else ["officer", "mechanic"])
	if hands > 2.0:   # at a rush: more of the crew about
		ground.pair(STORES + Vector3(-18.0, 0.0, -10.0), ["loader", "officer"])
		ground.pair(Vector3(0.0, 0.0, 24.0), ["mechanic", "loader"])
		ground.pair(Vector3(float(PADS[2]) - 22.0, 0.0, PAD_Z + 4.0), ["mechanic", "officer"])
	# The tugs: sleds of cases from the pallets south to the road behind the line and west along its
	# north side to the first site, up its west flank to set cases down by it, across and back down
	# to the road, east along its south side and north to the pallets again, stopping at the
	# pallets, behind the first site, by its flank and at the turn onto the road. The flank's lane
	# runs between the work stand and the Frame, under the person's lens.
	var up := -2.0 * PITCH - StagingGround.SITE.x * 0.5 - 5.0   # clear of the first site's room
	var down := up - 7.0
	var loop := [Vector3(STORES.x + 6.0, 0.0, -20.0), Vector3(STORES.x + 6.0, 0.0, ROAD_Z - 2.2), Vector3(-2.0 * PITCH - 6.0, 0.0, ROAD_Z - 2.2),
		Vector3(up, 0.0, ROAD_Z - 2.2), Vector3(up, 0.0, 6.0), Vector3(down, 0.0, 6.0), Vector3(down, 0.0, ROAD_Z + 2.2),
		Vector3(STORES.x - 18.0, 0.0, ROAD_Z + 2.2), Vector3(STORES.x - 18.0, 0.0, -20.0), Vector3(STORES.x - 6.0, 0.0, -20.0)]
	ground.drive(ground.motor("tug"), loop, 3.2, Vector2(3.0, 9.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_drums")])
	ground.drive(ground.motor("tug"), loop, 2.8, Vector2(4.0, 10.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_cases")], 2)
	ground.drive(ground.motor("tug"), loop, 3.0, Vector2(4.0, 12.0), [YardWheels.make("sled_drums"), YardWheels.make("sled_cases")], 6)
	ground.drive(ground.motor("tug"), loop, 3.1, Vector2(3.0, 9.0), [YardWheels.make("sled_drums"), YardWheels.make("sled_cases")], 8)
	if wheels > 2.0:
		ground.drive(ground.motor("tug"), loop, 2.9, Vector2(3.0, 9.0), [YardWheels.make("sled_cases")], 4)
	# The arming run round the first site: sleds up between it and the second from behind the line,
	# west across its Frame's nose and back the same way a lane further out, stopping behind the
	# line, at the nose and at the turn.
	var gap := -1.5 * PITCH
	var nose := -StagingGround.SITE.y * 0.5 - 3.5
	var arming := [Vector3(gap - 2.0, 0.0, 22.0), Vector3(gap - 2.0, 0.0, nose), Vector3(-2.0 * PITCH - 14.0, 0.0, nose), Vector3(-2.0 * PITCH - 14.0, 0.0, nose - 4.0),
		Vector3(gap + 2.0, 0.0, nose - 4.0), Vector3(gap + 2.0, 0.0, 22.0)]
	ground.drive(ground.motor("tug"), arming, 3.2, Vector2(2.0, 6.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_drums")])
	ground.drive(ground.motor("tug"), arming, 3.0, Vector2(2.0, 6.0), [YardWheels.make("sled_drums"), YardWheels.make("sled_cases")], 2)
	ground.drive(ground.motor("tug"), arming, 3.1, Vector2(2.0, 6.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_cases")], 4)
	# The servicing run before the pads: west along the road's lane side and back east along its
	# pads' side, tugs with their sleds and a tank hauler among them, stopping by each pad.
	var w_end := float(PADS[2]) - 24.0
	var e_end := float(PADS[1]) + 10.0
	var run := [Vector3(e_end, 0.0, FRONT_Z + 2.2), Vector3(float(PADS[0]), 0.0, FRONT_Z + 2.2), Vector3(w_end, 0.0, FRONT_Z + 2.2), Vector3(w_end, 0.0, FRONT_Z - 2.2),
		Vector3(float(PADS[0]) - 22.0, 0.0, FRONT_Z - 2.2), Vector3(e_end, 0.0, FRONT_Z - 2.2)]
	ground.drive(ground.motor("tug"), run, 3.2, Vector2(3.0, 8.0), [YardWheels.make("sled_drums"), YardWheels.make("sled_cases")])
	ground.drive(ground.motor("tug"), run, 3.0, Vector2(3.0, 8.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_cases")], 2)
	ground.drive(ground.motor("hauler_tank"), run, 3.0, Vector2(4.0, 10.0), [], 4)
	if wheels > 2.0:
		ground.drive(ground.motor("tug"), run, 3.1, Vector2(3.0, 8.0), [YardWheels.make("sled_drums")], 3)
	# A loader before the store's door, between it and the pallets.
	ground.drive(ground.motor("loader"), [STORES + Vector3(14.0, 0.0, 6.0), STORES + Vector3(30.0, 0.0, 6.0), STORES + Vector3(30.0, 0.0, 9.0), STORES + Vector3(14.0, 0.0, 9.0)], 2.2, Vector2(5.0, 12.0))
	# The tank hauler: from its bay under the cells' canopy north to the pads' road, east along it
	# behind the pads, and back.
	var bay := CELLS + Vector3(24.0, 0.0, 0.0)
	var behind := [bay, Vector3(bay.x, 0.0, PAD_ROAD_Z + 1.7), Vector3(float(PADS[0]) + 22.0, 0.0, PAD_ROAD_Z + 1.7), Vector3(float(PADS[1]), 0.0, PAD_ROAD_Z + 1.7),
		Vector3(float(PADS[1]), 0.0, PAD_ROAD_Z - 1.7), Vector3(bay.x + 4.4, 0.0, PAD_ROAD_Z - 1.7), Vector3(bay.x + 4.4, 0.0, bay.z + 4.0), Vector3(bay.x, 0.0, bay.z + 4.0)]
	ground.drive(ground.motor("hauler_tank"), behind, 4.0, Vector2(8.0, 20.0))
	ground.drive(ground.motor("hauler_tank"), behind, 3.6, Vector2(6.0, 16.0), [], 4)
	# The cargo hauler: in along the service road's south side to the store's yard, and back along
	# its north side.
	var west := BOUNDS.position.x + 16.0
	var yard := STORE_AT.x - 12.0
	ground.drive(ground.motor("hauler_cargo"), [Vector3(west, 0.0, SERVICE_Z + 2.4), Vector3(yard + 4.4, 0.0, SERVICE_Z + 2.4), Vector3(yard + 4.4, 0.0, 22.0),
		Vector3(yard, 0.0, 22.0), Vector3(yard, 0.0, SERVICE_Z - 2.4), Vector3(west, 0.0, SERVICE_Z - 2.4)], 5.0, Vector2(6.0, 16.0), [], 2)
	# The city's street outside the station's wall: its pods both ways under the viaduct, and the
	# trains of its line over them, one each way.
	var ends := [Vector3(BOUNDS.position.x - 250.0, 0.0, STREET_Z), Vector3(BOUNDS.end.x + 250.0, 0.0, STREET_Z)]
	for k in range(2):
		var line: Array = []
		for kind in (["pod_grey", "pod_van", "pod_white", "pod_blue", "pod_red", "pod_van"] if k == 0 else ["pod_red", "pod_grey", "pod_van", "pod_white", "pod_blue"]):
			line.append(YardWheels.make(kind))
		var lane := 4.3 if k == 0 else -4.3
		var route := [ends[k] + Vector3(0.0, 0.0, lane), ends[1 - k] + Vector3(0.0, 0.0, lane)]
		ground.traffic(line, route, 12.0, Vector2(3.0, 9.0) if wheels > 2.0 else Vector2(5.0, 12.0), 22.0)
		var cars: Array = []
		for c in range(3):
			cars.append(YardWheels.make("metro"))
		ground.flare(cars[0], Vector3(0.0, 1.3, -8.8), 3.0)
		var track := 2.2 if k == 0 else -2.2
		ground.traffic(cars, [ends[k] + Vector3(0.0, VIADUCT_Y, track), ends[1 - k] + Vector3(0.0, VIADUCT_Y, track)], 13.0, Vector2(5.0, 14.0), YardWheels.METRO_PITCH)


func tick(delta: float) -> void:
	_clock += delta
	for k in range(_rabbit.size()):   # the flashers run in toward the runway twice a second
		(_rabbit[k] as Node3D).visible = absf(fmod(_clock * 2.0, 1.0) * 1.4 - float(k) / _rabbit.size()) < 0.09
	for m in _squad:
		_tick_runway(m, delta)
	_tick_pair(delta)
