class_name StagingRail
extends StagingSet

## The rail head. Two lines run down its east side past a platform; a rake stands on the siding
## behind its locomotive, and over the rake, the platform and the first site stands the great
## crane, whose trolley lifts cases off the wagons when there is work: the heaviest Frame is
## worked on under it. One more stands north of the crane and the rest down the west of the taxi
## line, before the goods shed and its stacks. The line ends at the loading hall across the north
## end, which takes any of them through its door: where a Frame goes when it leaves the scene.
## The pad and the water tower are at the south-west, the silos past the lines, the goods yard at
## the south-east, the motor pool inside the perimeter's north-west behind its own gate, and trains
## run through on the far line at a yard's pace. Past the perimeter to the north the marshalling
## yard's tracks leave the through line, a shunter working a rake up and down them, and the depot
## town stands west of them, its chimney smoking; quarters of the town stand to the south too, and
## lorries and cars run on the roads round it all. The crew carry along the platform, talk at the
## doors, cross the line, and run a tug's train, forklifts and lorries.

const LINE := 8.0            # half the taxi line's width
const STAND := 22.0          # a west site's middle from the line's,
const BERTH := 24.0          # and an east one's, clear of the crane's legs
const SOUTH := 70.0          # the line's south end
const PLAT := 40.0           # the platform's near edge
const PLAT_W := 4.0
const PLAT_H := 1.1
const PLAT_Z := Vector2(-98.0, 34.0)   # its ends
const SIDING := 47.5         # the siding's middle
const MAIN := 52.5           # the through line's
const CRANE_Z := -20.0       # the crane's middle along the lines: the first site's
const CRANE_X := Vector2(9.6, 50.0)   # its legs' lines: by the taxi line, and between the two tracks
const CRANE_LEGS := 13.0     # a leg from its middle along the lines
const CRANE_H := 21.0        # its girders' foot
const HALL_AT := Vector3(0.0, 0.0, -112.0)   # the loading hall's door: the middle of its threshold, facing south
const HALL := Vector3(48.0, 22.0, 58.0)      # its front's width, its eaves' height and its depth
const HALL_DOOR := Vector2(28.0, 18.0)
const SHED_X := -45.0        # the goods shed's front
const SHED_Z := Vector2(-64.0, -18.0)
const ROAD := -38.4          # the road between the west sites and the shed's canopy
const SILO_X := 66.0         # the silos' line, past the through line
const FENCE_Z := -186.0      # the perimeter's line
const PAD := Vector3(-24.0, 0.0, 46.0)
const TANK := Vector3(-56.0, 0.0, 30.0)   # the water tower's foot
const TRAIN_SPEED := 7.0     # metres a second a train runs through at
const TRAIN_FROM := -600.0   # where one comes out of the haze, and where it is gone past the place
const TRAIN_PAST := 190.0
const ROAD_EAST := 84.0      # the road along the lines, past the silos
const OUTSIDE := -204.0      # the road along the perimeter's outside, from the west to the town's road north
const TOWN_ROAD := -8.0      # and that road, north between the town and the marshalling yard
const YARD_TRACKS := [40.0, 34.0, 28.0, 22.0, 16.0, 10.0]   # the marshalling yard's tracks, east to west
const YARD_END := -470.0     # where they end at their buffers
const LADDER := [Vector2(MAIN, -194.0), Vector2(2.0, -258.0)]   # the track they leave the through line by: where it leaves it, and its far end
const GOODS := Vector3(25.0, 0.0, 53.0)   # the goods yard's middle, south of the line's east side
const TOWN := Rect2(-330.0, -540.0, 306.0, 326.0)   # the depot town, west of its road
const TOWN_PACE := 8.5       # metres a second what runs on the roads outside goes at
const POOL := Rect2(-152.0, -178.0, 86.0, 58.0)     # the motor pool's hardstand, inside the perimeter's north-west
const GATE_X := -95.0        # its gate in the perimeter,
const SERVICE := -193.0      # and the service road outside that the gate opens on, along the perimeter
const POOL_LOOP := [Vector2(-92.0, -128.0), Vector2(-144.0, -172.0)]   # the way round it from the gate and back: its south-east corner and its north-west
const SOUTH_ST := 92.0       # the street along the south of the place,
const STATION_RD := 36.0     # and the road south from it beside the lines
const SOUTH_TOWN := Rect2(-200.0, 100.0, 222.0, 230.0)   # the south quarter, west of that road,
const EAST_TOWN := Rect2(98.0, 100.0, 200.0, 230.0)      # and east of the road by the lines

const FOOT := Vector3(-20.0, 0.0, -21.0)   # where a person stands for the view from that height: in the gap in the west row, across the line from the crane

## The sites, in the order the eye should find a Frame on them: where, the way it faces, the flank
## its crew's kit stands on, and the flank its floodlight tower stands on. The first is under the
## crane, lit from its girders; the gap in the west row before it is kept clear.
const SITES := [
	[Vector3(BERTH, 0.0, CRANE_Z), PI * 0.5, -1.0, 0.0],
	[Vector3(BERTH, 0.0, -58.0), PI * 0.5, 1.0, -1.0],
	[Vector3(-STAND, 0.0, -38.0), -PI * 0.5, -1.0, -1.0],
	[Vector3(-STAND, 0.0, -4.0), -PI * 0.5, 1.0, -1.0],
	[Vector3(-STAND, 0.0, -74.0), -PI * 0.5, -1.0, 1.0],
]

var _trolley: Node3D
var _ropes: Node3D
var _block: Node3D
var _load: MeshInstance3D
var _set_down: MeshInstance3D
var _crane_t := 0.0          # where the crane is in its turn of work, 0 to 1
var _train: Node3D
var _train_long := 0.0
var _train_way := -1.0       # 1 running south, -1 north
var _train_wait := 0.0


func rift() -> Array:
	return [Vector3(472.0, 56.0, -389.0), 1.25]


func eye(view: String) -> Array:
	match view:
		"foot":   # from the gap in the west row, across the line at the Frame under the crane, between its legs, the rake behind it: let out for the crane, which takes the kit in with it
			return foot_view(FOOT, Vector2(0.0, 11.0), 0.64, 0.0)
		"roof":   # from the water tower's gallery, over the pad and the west sites to the crane and the hall
			return [TANK + Vector3(2.0, 25.0, 0.0), Vector3(19.0, 4.0, -40.0), 60.0]
		"air":    # from high over the south, up the whole of it: the lines, the crane, the sites, the shed and the hall
			return [Vector3(74.0, 130.0, 124.0), Vector3(2.0, 0.0, -40.0), 54.0]
		_:        # from mast height north of the second site, back down the east row: its Frame near, the one under the crane past it, the rake and the lines running south
			return [Vector3(12.0, 12.0, -88.0), Vector3(25.0, 6.0, -22.0), 60.0]


func admits(wide: float, tall: float) -> bool:
	return through(HALL_DOOR, wide, tall)


func build() -> void:
	_build_ground()
	_build_sites()
	_build_lines()
	_build_platform()
	_build_rake()
	_build_crane()
	_build_hall()
	_build_shed()
	_build_stacks()
	_build_silos()
	_build_north()
	_build_far()
	_build_marshalling()
	_build_town()
	_build_south()
	_build_pool()
	_build_goods()
	_build_lamps()
	_build_train()
	var stand := YardKit.Batch.new()
	work_stand(stand, FOOT, SITES[0][0])
	stand.build(ground)
	ground.clouds()


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var gravel := YardKit.skin("gravel", Color(0.52, 0.49, 0.46), 5.0)
	var slab := YardKit.skin("concrete", Color(0.66, 0.66, 0.68), 6.0)
	var tar := YardKit.skin("gravel", Color(0.3, 0.31, 0.34), 5.0)
	var white := YardKit.flat(Color("d8d8d0"))
	var yellow := YardKit.flat(Color("e8b820"))
	b.box(Vector3(1100.0, 1.0, 1100.0), Vector3(0.0, -0.51, -80.0), gravel)
	b.box(Vector3(PLAT - SHED_X, 0.04, SOUTH - HALL_AT.z), Vector3((PLAT + SHED_X) * 0.5, -0.02, (SOUTH + HALL_AT.z) * 0.5), slab)   # the apron between the shed and the platform
	var run := SOUTH - HALL_AT.z
	var mid := (SOUTH + HALL_AT.z) * 0.5
	b.box(Vector3(2.0 * LINE, 0.04, run), Vector3(0.0, 0.02, mid), tar)                         # the line
	for edge in [-LINE, LINE]:
		b.box(Vector3(0.22, 0.02, run), Vector3(edge, 0.05, mid), white)
	b.box(Vector3(0.3, 0.02, run - 8.0), Vector3(0.0, 0.05, mid), yellow)
	b.box(Vector3(6.4, 0.03, PAD.z + 20.0 - SHED_Z.x + 44.0), Vector3(ROAD, 0.015, (PAD.z + 20.0 + SHED_Z.x - 44.0) * 0.5), tar)   # the road before the shed and the stacks
	b.build(ground, false)


## The sites and their marks, each site's way off the scene (onto the line and up it into the
## loading hall), the pad, and the marshals' posts.
func _build_sites() -> void:
	var b := YardKit.Batch.new()
	var yellow := YardKit.flat(Color("e8b820"))
	var inside := HALL_AT + Vector3(0.0, 0.0, -28.0)   # where a Frame stands in the hall
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		ground.site(at, float(s[1]), [Vector3(0.0, 0.0, at.z), inside], float(s[2]))
		mark_site(at, float(s[1]), str(n), Color("e8b820"))
		b.box(Vector3(LINE, 0.02, 0.3), Vector3(signf(at.x) * LINE * 0.5, 0.05, at.z), yellow)   # its lead onto the line
		n += 1
	b.build(ground, false)
	ground.pad(PAD, 0.0, PI * 0.25, -1.0)
	mark_pad(PAD, 0.0, Color("e8b820"), YardKit.skin("concrete", Color(0.5, 0.5, 0.53), 6.0))
	ground.post(Vector3(-LINE - 1.6, 0.0, -19.2), Vector3(0.0, 0.0, -19.2))
	ground.post(Vector3(LINE + 1.4, 0.0, -40.0), Vector3(0.0, 0.0, -40.0))
	ground.post(Vector3(-LINE - 2.0, 0.0, 18.0), Vector3(0.0, 0.0, 18.0))


## The two lines: the siding by the platform and the through line past it, on their ballast, with
## the crane's own rails either side of what it spans and the wire's poles along the far edge.
func _build_lines() -> void:
	var b := YardKit.Batch.new()
	var ballast := YardKit.skin("gravel", Color(0.42, 0.4, 0.38), 3.0)
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var pole := YardKit.skin("gate_dark")
	var long := 1100.0
	var mid := -80.0
	b.box(Vector3(11.4, 0.1, long), Vector3((SIDING + MAIN) * 0.5, 0.03, mid), ballast)
	for line in [SIDING, MAIN]:
		b.box(Vector3(2.6, 0.06, long), Vector3(line, 0.09, mid), YardKit.sleepers())
		for x in [-YardWheels.GAUGE, YardWheels.GAUGE]:
			b.box(Vector3(0.08, 0.1, long), Vector3(line + x, YardWheels.RAIL_TOP - 0.05, mid), steel)
	for x in [CRANE_X.x, CRANE_X.y]:   # the crane's rails, let into the ground
		b.box(Vector3(0.16, 0.04, 96.0), Vector3(x, 0.04, CRANE_Z - 14.0), steel)
	var z := 180.0
	while z > -520.0:
		b.box(Vector3(0.26, 9.0, 0.26), Vector3(MAIN + 4.6, 4.5, z), pole)
		b.box(Vector3(2.4, 0.16, 0.16), Vector3(MAIN + 4.6, 8.2, z), pole)
		z -= 28.0
	for x in [-1.0, 1.0]:
		b.box(Vector3(0.07, 0.07, 700.0), Vector3(MAIN + 4.6 + x, 8.32, -170.0), pole)
	b.build(ground, false)


## The platform: a long dock with a ramp at each end, a striped kerb to the sites and a yellow
## line to the track, lamps along it, a shelter, and cases stacked where the crane sets them down.
func _build_platform() -> void:
	var b := YardKit.Batch.new()
	var conc := YardKit.skin("concrete", Color(0.76, 0.76, 0.78), 4.0)
	var dark := YardKit.skin("gate_dark")
	var long := PLAT_Z.y - PLAT_Z.x
	var mid := (PLAT_Z.x + PLAT_Z.y) * 0.5
	var xc := PLAT + PLAT_W * 0.5
	b.box(Vector3(PLAT_W, PLAT_H, long), Vector3(xc, PLAT_H * 0.5, mid), conc)
	b.box(Vector3(0.14, 0.32, long), Vector3(PLAT - 0.02, PLAT_H - 0.16, mid), YardKit.hazard(1.2))
	b.box(Vector3(0.3, 0.02, long), Vector3(PLAT + PLAT_W - 0.4, PLAT_H + 0.01, mid), YardKit.flat(Color("e8b820")))
	b.prism(Vector3(8.0, PLAT_H, PLAT_W), Vector3(xc, PLAT_H * 0.5, PLAT_Z.y + 4.0), conc, Vector3(0.0, PI * 0.5, 0.0), 1.0)
	b.prism(Vector3(8.0, PLAT_H, PLAT_W), Vector3(xc, PLAT_H * 0.5, PLAT_Z.x - 4.0), conc, Vector3(0.0, PI * 0.5, 0.0), -1.0)
	var z := PLAT_Z.y - 5.0
	while z > PLAT_Z.x:   # the lamps: a post and a head, lit by the hour
		if absf(z + 78.0) > 6.0:   # none under the shelter
			b.box(Vector3(0.14, 4.2, 0.14), Vector3(PLAT + 0.15, PLAT_H + 2.1, z), dark)
			b.box(Vector3(0.9, 0.14, 0.3), Vector3(PLAT + 0.5, PLAT_H + 4.2, z), ground.lit(Color("fff1d0"), 3.0))
		z -= 13.0
	# The shelter: a roof on four posts, a strip under it and a bench.
	for x in [PLAT + 0.2, PLAT + PLAT_W - 0.2]:
		for pz in [-82.0, -74.0]:
			b.box(Vector3(0.16, 3.1, 0.16), Vector3(x, PLAT_H + 1.55, pz), dark)
	b.box(Vector3(PLAT_W + 0.4, 0.16, 9.0), Vector3(xc, PLAT_H + 3.18, -78.0), YardKit.skin("badger_plate", Color(0.6, 0.62, 0.66)))
	b.box(Vector3(0.2, 0.08, 6.0), Vector3(xc, PLAT_H + 3.06, -78.0), ground.lit(Color("ffe6b0"), 2.4))
	b.box(Vector3(0.5, 0.45, 2.4), Vector3(PLAT + PLAT_W - 0.75, PLAT_H + 0.22, -78.0), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)))
	# Cases: the south stack the porters carry from, and the crane's by its legs.
	var tints := [Color(0.75, 0.3, 0.2), Color(0.42, 0.46, 0.34), Color(0.78, 0.66, 0.24), Color(0.5, 0.52, 0.56)]
	var k := 0
	for at in [Vector3(2.9, 0.5, 21.6), Vector3(3.0, 0.5, 20.2), Vector3(2.95, 1.45, 20.9), Vector3(2.9, 0.4, 18.6),
			Vector3(2.8, 0.6, CRANE_Z - 5.0), Vector3(2.9, 0.6, CRANE_Z - 6.8), Vector3(2.85, 1.7, CRANE_Z - 5.9)]:
		var s := Vector3(1.2, 2.0 * at.y, 1.2) if at.y < 1.0 else Vector3(1.1, 0.9, 1.1)
		b.box(s, Vector3(PLAT + at.x, PLAT_H + at.y, at.z), YardKit.skin("clydesdale_panel", tints[k % tints.size()], 1.6))
		k += 1
	b.build(ground)


## The rake standing on the siding: its locomotive at the south end, nose to the south, and five
## wagons behind it, the one of cases under the crane.
func _build_rake() -> void:
	var loco := YardWheels.make("loco")
	var z := CRANE_Z + YardWheels.WAGON_PITCH + (YardWheels.LOCO_PITCH + YardWheels.WAGON_PITCH) * 0.5
	loco.position = Vector3(SIDING, 0.0, z)
	loco.rotation.y = PI
	ground.add_child(loco)
	ground.flare(loco, Vector3(0.0, 2.1, -8.7), 5.0)
	z -= (YardWheels.LOCO_PITCH + YardWheels.WAGON_PITCH) * 0.5
	for kind in ["wagon_boxes", "wagon_crates", "wagon_tarp", "wagon_flat", "wagon_tank"]:
		var w := YardWheels.make(kind)
		w.position = Vector3(SIDING, 0.0, z)
		ground.add_child(w)
		z -= YardWheels.WAGON_PITCH


## The great crane: four legs, each on its own truck, a pair by the taxi line and a pair between
## the two tracks, so that it spans the first site, the platform and the siding; two girders with
## a trolley on them and its cab hung under their east end. Nothing joins a pair of legs below
## their heads: a Frame walks out between them. The trolley, its ropes and its block are the
## crane's to move (tick).
func _build_crane() -> void:
	var b := YardKit.Batch.new()
	var paint := YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4)
	var dark := YardKit.skin("gate_dark")
	var xc := (CRANE_X.x + CRANE_X.y) * 0.5
	var span := CRANE_X.y - CRANE_X.x
	for x in [CRANE_X.x, CRANE_X.y]:
		for z in [CRANE_Z - CRANE_LEGS, CRANE_Z + CRANE_LEGS]:
			b.box(Vector3(0.9, CRANE_H, 0.9), Vector3(x, CRANE_H * 0.5, z), paint)
			b.box(Vector3(1.2, 2.0, 1.2), Vector3(x, 1.0, z), YardKit.hazard(1.0))
			b.box(Vector3(0.7, 0.5, 2.6), Vector3(x, 0.3, z), dark)                                    # its truck
		b.box(Vector3(1.0, 1.1, 2.0 * CRANE_LEGS + 1.0), Vector3(x, CRANE_H + 0.55, CRANE_Z), paint)       # the tie over a pair of legs
	for z in [CRANE_Z - 2.6, CRANE_Z + 2.6]:
		b.box(Vector3(span + 2.0, 1.5, 0.8), Vector3(xc, CRANE_H + 1.85, z), paint)                     # a girder
		b.box(Vector3(span + 2.0, 0.12, 0.2), Vector3(xc, CRANE_H + 2.66, z), dark)
		for x in [CRANE_X.x + 8.0, xc, CRANE_X.y - 8.0]:
			b.box(Vector3(0.9, 0.2, 0.5), Vector3(x, CRANE_H + 1.0, z), ground.lit(Color("fff1d0"), 3.0))
	for x in [CRANE_X.x + 0.6, CRANE_X.y - 0.6]:   # the girders' end frames
		b.box(Vector3(0.6, 1.2, 6.0), Vector3(x, CRANE_H + 1.7, CRANE_Z), paint)
	b.box(Vector3(2.2, 2.2, 2.6), Vector3(PLAT - 3.0, CRANE_H - 1.1, CRANE_Z + 4.6), paint)             # the cab
	b.box(Vector3(2.24, 1.0, 2.64), Vector3(PLAT - 3.0, CRANE_H - 0.9, CRANE_Z + 4.6), ground.inside(Color("9fe8ff"), 1.3))
	b.box(Vector3(0.08, CRANE_H, 0.6), Vector3(CRANE_X.y + 0.5, CRANE_H * 0.5, CRANE_Z + CRANE_LEGS), YardKit.skin("badger_ladder"))
	b.build(ground)
	ground.blink(Vector3(xc, CRANE_H + 3.3, CRANE_Z - 2.6), Color("ff2a1a"), 1.8)
	_trolley = Node3D.new()
	var t := YardKit.Batch.new()
	t.box(Vector3(2.4, 0.7, 6.4), Vector3(0.0, 0.35, 0.0), dark)
	t.box(Vector3(1.6, 0.9, 1.8), Vector3(0.0, 1.1, 0.0), paint)
	t.build(_trolley)
	_trolley.position = Vector3(SIDING, CRANE_H + 2.7, CRANE_Z)
	ground.add_child(_trolley)
	_ropes = Node3D.new()
	var r := YardKit.Batch.new()
	for z in [-1.2, 1.2]:
		r.box(Vector3(0.08, 1.0, 0.08), Vector3(0.0, -0.5, z), YardKit.flat(Color("1c1e22")))
	r.build(_ropes, false)
	_trolley.add_child(_ropes)
	_block = Node3D.new()
	var k := YardKit.Batch.new()
	k.box(Vector3(2.4, 0.36, 3.0), Vector3(0.0, 0.0, 0.0), paint)
	for x in [-1.0, 1.0]:
		for z in [-1.2, 1.2]:
			k.box(Vector3(0.06, 0.7, 0.06), Vector3(x, -0.5, z), YardKit.flat(Color("1c1e22")))
	k.build(_block)
	_trolley.add_child(_block)
	_load = _case()
	_load.position = Vector3(0.0, -1.65, 0.0)
	_block.add_child(_load)
	_set_down = _case()
	_set_down.position = Vector3(PLAT + 2.0, PLAT_H + 0.8, CRANE_Z)
	ground.add_child(_set_down)


## The case the crane lifts: strapped, a little smaller than a wagon is wide.
func _case() -> MeshInstance3D:
	var b := YardKit.Batch.new()
	b.box(Vector3(2.2, 1.6, 2.6), Vector3.ZERO, YardKit.skin("clydesdale_panel", Color(0.46, 0.5, 0.36), 1.6, 0.92, 0.0, true))
	for z in [-0.75, 0.75]:
		b.box(Vector3(2.26, 1.66, 0.1), Vector3(0.0, 0.0, z), YardKit.flat(Color("e8b820")))
	var holder := Node3D.new()
	var mi := b.build(holder)
	holder.remove_child(mi)
	holder.free()
	return mi


## The loading hall across the line's north end.
func _build_hall() -> void:
	var b := YardKit.Batch.new()
	great_hall(b, HALL_AT, PI, HALL, HALL_DOOR, "", YardKit.skin("badger_panel", Color(0.86, 0.76, 0.66)))
	b.build(ground)


## The goods shed on the west: a long shed under a ridge roof with three doors, the middle one
## open on its lit floor, a canopy on posts along its front that the forklift runs before.
func _build_shed() -> void:
	var b := YardKit.Batch.new()
	var shell := YardKit.skin("badger_panel", Color(0.86, 0.76, 0.66))
	var roof := YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58))
	var dark := YardKit.skin("gate_dark")
	var z0 := SHED_Z.x
	var z1 := SHED_Z.y
	var zc := (z0 + z1) * 0.5
	var open := z0 + 17.0        # the open door's middle; a door is 6.5 wide
	var deep := 22.0
	var tall := 13.0
	var door_h := 5.6
	var xc := SHED_X - deep * 0.5
	b.box(Vector3(0.6, tall, z1 - z0), Vector3(SHED_X - deep, tall * 0.5, zc), shell)
	for z in [z0, z1]:
		b.box(Vector3(deep, tall, 0.6), Vector3(xc, tall * 0.5, z), shell)
	# The front: a wall either side of the open door and a lintel over it; the other two doors shut.
	b.box(Vector3(0.6, tall, open - 3.25 - z0), Vector3(SHED_X, tall * 0.5, (z0 + open - 3.25) * 0.5), shell)
	b.box(Vector3(0.6, tall, z1 - open - 3.25), Vector3(SHED_X, tall * 0.5, (z1 + open + 3.25) * 0.5), shell)
	b.box(Vector3(0.6, tall - door_h, 6.5), Vector3(SHED_X, (tall + door_h) * 0.5, open), shell)
	b.box(Vector3(1.0, 1.0, 6.9), Vector3(SHED_X - 0.5, door_h + 0.5, open), dark)                    # its shutter, rolled up
	for z in [open - 12.0, open + 14.0]:
		b.box(Vector3(0.14, door_h, 6.5), Vector3(SHED_X + 0.37, door_h * 0.5, z), dark)
		b.box(Vector3(0.16, 0.5, 6.5), Vector3(SHED_X + 0.38, 0.25, z), YardKit.hazard(1.0))
	for z in [open - 3.45, open + 3.45]:
		b.box(Vector3(0.8, door_h, 0.5), Vector3(SHED_X + 0.1, door_h * 0.5, z), YardKit.hazard())
	b.box(Vector3(0.2, 1.0, z1 - z0 - 4.0), Vector3(SHED_X + 0.35, tall - 1.0, zc), ground.inside(Color("ffe2a8"), 1.4))   # the windows under the eaves
	b.box(Vector3(deep + 1.2, 0.4, z1 - z0 + 1.2), Vector3(xc, tall + 0.2, zc), roof)
	b.prism(Vector3(deep + 1.2, 4.0, z1 - z0 + 1.2), Vector3(xc, tall + 2.4, zc), roof)
	b.box(Vector3(deep - 1.0, 0.06, z1 - z0 - 1.0), Vector3(xc, 0.03, zc), YardKit.skin("concrete", Color(0.42, 0.43, 0.46), 4.0))
	for k in range(2):   # the lamps under its roof, and racks down the middle seen through the door
		b.box(Vector3(0.5, 0.2, z1 - z0 - 6.0), Vector3(SHED_X - 5.0 - k * 9.0, tall - 0.4, zc), ground.inside(Color("ffe6b0"), 2.4))
	for k in range(5):
		b.box(Vector3(1.6, 4.0 + (k % 2) * 1.6, 3.4), Vector3(SHED_X - 13.0, 2.0 + (k % 2) * 0.8, z0 + 5.0 + k * 8.0), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)))
	# The canopy along the front.
	b.box(Vector3(4.6, 0.25, z1 - z0 - 2.0), Vector3(SHED_X + 2.3, 6.6, zc), roof)
	var z := z0 + 2.0
	while z < z1:
		b.box(Vector3(0.3, 6.5, 0.3), Vector3(SHED_X + 4.2, 3.25, z), dark)
		z += 7.6
	for k in range(3):
		b.box(Vector3(0.3, 0.12, 8.0), Vector3(SHED_X + 2.3, 6.42, z0 + 8.0 + k * 13.0), ground.lit(Color("ffe6b0"), 2.4))
	b.build(ground)
	ground.glow_light(Vector3(SHED_X - 6.0, 6.0, open), Color("ffdca0"), 8.0 * ground.light("indoors"), 24.0)
	ground.blink(Vector3(xc, tall + 4.6, zc), Color("ff2a1a"), 2.4)


## The containers stacked north of the shed, three rows deep.
func _build_stacks() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72), Color(0.5, 0.26, 0.2)]
	for row in range(3):
		var x := SHED_X - 1.6 - row * 3.2
		var z := SHED_Z.x - 7.0
		while z > SHED_Z.x - 42.0:
			for k in range(rng.randi_range(1, 3) + mini(row, 1)):
				b.box(Vector3(2.44, 2.6, 6.06), Vector3(x, 1.3 + k * 2.6, z + rng.randf_range(-0.2, 0.2)), YardKit.skin("clydesdale_panel", tints[rng.randi_range(0, tints.size() - 1)], 2.4))
			z -= 6.7
	b.build(ground)


## The silos past the through line, a gallery along their heads, and the loader they feed: a
## hopper on four legs over the line, that a train runs under.
func _build_silos() -> void:
	var b := YardKit.Batch.new()
	var steel := YardKit.skin("concrete", Color(0.58, 0.58, 0.62), 5.0)
	var dark := YardKit.skin("gate_dark")
	var paint := YardKit.skin("badger_plate", Color(0.62, 0.64, 0.68), 2.4)
	for k in range(4):
		var z := -62.0 - k * 12.0
		b.cyl(5.2, 5.2, 28.0, 16, Vector3(SILO_X, 14.0, z), steel)
		b.cyl(1.0, 5.2, 2.6, 16, Vector3(SILO_X, 29.3, z), steel)
		for y in [7.0, 14.0, 21.0]:
			b.cyl(5.3, 5.3, 0.4, 16, Vector3(SILO_X, y, z), dark)
	b.box(Vector3(3.0, 2.6, 42.0), Vector3(SILO_X, 32.0, -80.0), paint)                             # the gallery
	b.box(Vector3(0.2, 0.9, 38.0), Vector3(SILO_X - 1.52, 32.0, -80.0), ground.inside(Color("ffe2a8"), 1.4))
	b.box(Vector3(4.2, 6.0, 4.2), Vector3(SILO_X, 33.6, -58.0), paint)                              # its head house
	# The loader: a hopper over the through line, and the chute down to it from the first silo.
	var lz := -64.0
	for x in [MAIN - 2.4, MAIN + 2.4]:
		for z in [lz - 2.6, lz + 2.6]:
			b.box(Vector3(0.5, 8.0, 0.5), Vector3(x, 4.0, z), dark)
	b.box(Vector3(6.0, 4.0, 6.4), Vector3(MAIN, 10.0, lz), paint)
	b.box(Vector3(6.2, 0.6, 6.6), Vector3(MAIN, 8.3, lz), YardKit.hazard(1.0))
	b.cyl(0.9, 1.6, 1.6, 8, Vector3(MAIN, 7.2, lz), dark)
	var from := Vector3(SILO_X - 4.6, 19.0, lz)
	var to := Vector3(MAIN + 1.5, 12.0, lz)
	var d := to - from
	b.box(Vector3(d.length(), 1.6, 1.8), (from + to) * 0.5, paint, Vector3(0.0, 0.0, atan2(d.y, d.x)))
	b.build(ground)
	ground.blink(Vector3(SILO_X, 37.0, -58.0), Color("ff2a1a"), 2.2)


## The north end and the south-west corner: the perimeter's wall behind the hall, the signals
## over the lines and the signal box beside them, and the water tower by the pad.
func _build_north() -> void:
	var b := YardKit.Batch.new()
	var panel := YardKit.skin("gate_plate", Color(0.8, 0.8, 0.84))
	var dark := YardKit.skin("gate_dark")
	var shell := YardKit.skin("badger_panel", Color(0.86, 0.76, 0.66))
	for span in [Vector2(-420.0, GATE_X - 6.0), Vector2(GATE_X + 6.0, SIDING - 2.4), Vector2(MAIN + 2.4, 420.0)]:
		b.box(Vector3(span.y - span.x, 2.8, 0.4), Vector3((span.x + span.y) * 0.5, 1.4, FENCE_Z), panel)
		b.box(Vector3(span.y - span.x, 0.2, 0.6), Vector3((span.x + span.y) * 0.5, 2.9, FENCE_Z), dark)
	# The motor pool's gate: its posts, its barrier raised, and the guard's hut inside it.
	for x in [GATE_X - 6.2, GATE_X + 6.2]:
		b.box(Vector3(0.9, 4.2, 0.9), Vector3(x, 2.1, FENCE_Z), YardKit.hazard(1.0))
	b.box(Vector3(0.24, 7.0, 0.24), Vector3(GATE_X + 5.4, 4.6, FENCE_Z + 0.8), YardKit.hazard(0.8), Vector3(0.0, 0.0, 0.28))
	b.box(Vector3(3.2, 2.8, 3.2), Vector3(GATE_X + 9.4, 1.4, FENCE_Z + 4.0), shell)
	b.box(Vector3(3.3, 1.0, 3.3), Vector3(GATE_X + 9.4, 2.0, FENCE_Z + 4.0), ground.inside(Color("ffe2a8"), 1.3))
	b.box(Vector3(3.8, 0.3, 3.8), Vector3(GATE_X + 9.4, 2.95, FENCE_Z + 4.0), dark)
	# The signals: a gantry over the two lines, a head to each.
	var gz := -106.0
	for x in [SIDING - 2.2, MAIN + 2.2]:
		b.box(Vector3(0.4, 8.0, 0.4), Vector3(x, 4.0, gz), dark)
	b.box(Vector3(MAIN - SIDING + 5.0, 0.5, 0.5), Vector3((SIDING + MAIN) * 0.5, 8.0, gz), dark)
	var aspects := [Color("ff2a1a"), Color("40ff70")]
	for k in range(2):
		var x: float = [SIDING, MAIN][k]
		b.box(Vector3(0.7, 1.7, 0.4), Vector3(x, 6.9, gz), dark)
		b.box(Vector3(0.34, 0.34, 0.1), Vector3(x, 7.3 - k * 0.8, gz + 0.22), YardKit.glow(aspects[k], 3.2))
	# The signal box: brick below, glass all round above.
	var bx := MAIN + 9.0
	b.box(Vector3(5.0, 3.6, 8.0), Vector3(bx, 1.8, -118.0), shell)
	b.box(Vector3(5.6, 2.4, 8.6), Vector3(bx, 4.8, -118.0), ground.inside(Color("ffe2a8"), 1.3))
	b.box(Vector3(6.4, 0.3, 9.4), Vector3(bx, 6.15, -118.0), dark)
	b.prism(Vector3(6.4, 1.6, 9.4), Vector3(bx, 7.1, -118.0), YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58)))
	# The water tower: its tank on four legs, a gallery round it.
	for x in [-3.0, 3.0]:
		for z in [-3.0, 3.0]:
			b.box(Vector3(0.5, 16.0, 0.5), TANK + Vector3(x, 8.0, z), dark)
	b.box(Vector3(11.4, 0.3, 11.4), TANK + Vector3(0.0, 16.0, 0.0), dark)
	b.cyl(5.0, 5.0, 6.0, 14, TANK + Vector3(0.0, 19.2, 0.0), YardKit.skin("kite_plate", Color(0.85, 0.86, 0.88)))
	b.cyl(0.4, 5.2, 1.6, 14, TANK + Vector3(0.0, 23.0, 0.0), YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58)))
	b.build(ground)
	ground.blink(TANK + Vector3(0.0, 24.2, 0.0), Color("ff2a1a"), 2.0)


## What lies past the perimeter: more silos and a stack off to the north-west, the roads in, the
## scrub, and the hills along the sky.
func _build_far() -> void:
	var b := YardKit.Batch.new()
	var steel := YardKit.skin("kite_plate", Color(0.7, 0.72, 0.76), 6.0)
	for k in range(3):
		b.cyl(6.0, 6.0, 30.0, 14, Vector3(-110.0 - k * 13.5, 15.0, -250.0), steel)
		b.cyl(1.0, 6.0, 3.0, 14, Vector3(-110.0 - k * 13.5, 31.5, -250.0), steel)
	b.box(Vector3(34.0, 3.0, 3.0), Vector3(-123.5, 34.5, -250.0), YardKit.skin("gate_dark"))
	b.cyl(1.5, 2.2, 62.0, 10, Vector3(-158.0, 31.0, -268.0), YardKit.skin("concrete", Color(0.6, 0.58, 0.58)))
	ground.hills(b, 400.0, 480.0)
	# The country about it: the road in from the west and the one along the lines, and scrub
	# wherever nothing is worked.
	var road := YardKit.skin("gravel", Color(0.4, 0.39, 0.38), 5.0)
	b.box(Vector3(470.0, 0.04, 8.0), Vector3(SHED_X - 235.0, 0.0, SOUTH - 12.0), road)
	b.box(Vector3(7.0, 0.04, 1000.0), Vector3(ROAD_EAST, 0.0, -80.0), road)
	var scrub := YardKit.skin("scrub", Color(0.84, 0.86, 0.78), 6.0)
	var worn := YardKit.skin("dirt", Color(0.62, 0.58, 0.54), 6.0)
	var rng := ground.rng
	var worked := [Rect2(SHED_X - 34.0, FENCE_Z - 8.0, SILO_X - SHED_X + 60.0, SOUTH - FENCE_Z + 30.0), TOWN.grow(30.0), SOUTH_TOWN.grow(20.0), EAST_TOWN.grow(20.0),
		POOL.grow_individual(40.0, 20.0, 20.0, 10.0), Rect2(TOWN_ROAD - 26.0, -700.0, MAIN - TOWN_ROAD + 26.0, FENCE_Z + 710.0)]   # the rail head, the towns, the motor pool and the marshalling yard
	for k in range(170):
		var at := Vector3(rng.randf_range(-500.0, 500.0), 0.02, rng.randf_range(-580.0, 400.0))
		var bare := absf(at.x - MAIN) >= 26.0 and absf(at.z - SOUTH + 12.0) >= 22.0 and absf(at.x - ROAD_EAST) >= 24.0 and absf(at.z - OUTSIDE) >= 24.0 \
				and absf(at.z - SOUTH_ST) >= 20.0 and absf(at.z - SERVICE) >= 12.0 and not (absf(at.x - STATION_RD) < 20.0 and at.z > SOUTH_ST)   # off the lines and the roads
		for r in worked:
			bare = bare and not (r as Rect2).has_point(Vector2(at.x, at.z))
		if not bare:
			continue
		b.box(Vector3(rng.randf_range(18.0, 52.0), 0.04, rng.randf_range(14.0, 38.0)), at, scrub if k % 3 > 0 else worn, Vector3(0.0, rng.randf() * PI, 0.0))
	b.build(ground, false)
	ground.blink(Vector3(-158.0, 62.6, -268.0), Color("ff2a1a"), 2.8, null, 0.8)


## The marshalling yard past the perimeter: its tracks off the through line by a ladder on the
## slant, each to its buffers at the north end, masts down the middle with their heads lit as the
## hour has them, rakes standing on all but the one the shunter works, and the shunter pushing its
## rake up that one and drawing it back.
func _build_marshalling() -> void:
	var b := YardKit.Batch.new()
	var ballast := YardKit.skin("gravel", Color(0.42, 0.4, 0.38), 3.0)
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var dark := YardKit.skin("gate_dark")
	var from: Vector2 = LADDER[0]
	var to: Vector2 = LADDER[1]
	_track(b, Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y), ballast, steel)
	for x in YARD_TRACKS:
		var start := _off_ladder(float(x))
		_track(b, Vector3(x, 0.0, start), Vector3(x, 0.0, YARD_END), ballast, steel)
		b.box(Vector3(2.6, 1.2, 0.8), Vector3(x, 0.6, YARD_END - 0.4), YardKit.hazard(1.0))   # its buffers
	var z := -270.0
	while z > YARD_END + 20.0:   # the masts
		b.box(Vector3(0.3, 16.0, 0.3), Vector3(25.0, 8.0, z), dark)
		b.box(Vector3(3.2, 0.4, 0.6), Vector3(25.0, 16.0, z), ground.lit(Color("fff1d0"), 3.0))
		z -= 64.0
	b.build(ground, false)
	var rng := ground.rng
	var kinds := ["wagon_boxes", "wagon_tank", "wagon_crates", "wagon_tarp", "wagon_flat"]
	for x in YARD_TRACKS:
		if is_equal_approx(float(x), 22.0):
			continue
		var at := _off_ladder(float(x)) - rng.randf_range(16.0, 60.0)
		for rake in range(2):
			for k in range(rng.randi_range(3, 7)):
				if at - YardWheels.WAGON_PITCH < YARD_END + 4.0:
					break
				var w := YardWheels.make(kinds[rng.randi_range(0, kinds.size() - 1)])
				w.position = Vector3(x, 0.0, at - YardWheels.WAGON_PITCH * 0.5)
				ground.add_child(w)
				at -= YardWheels.WAGON_PITCH
			at -= rng.randf_range(20.0, 70.0)
	_shunt(22.0)


## Where the marshalling yard's track at `x` leaves the ladder.
static func _off_ladder(x: float) -> float:
	var from: Vector2 = LADDER[0]
	var to: Vector2 = LADDER[1]
	return from.y + (x - from.x) * (to.y - from.y) / (to.x - from.x)


## A shunter and its rake on the marshalling yard's track at `x`, pushed up it and drawn back.
func _shunt(x: float) -> void:
	var loco := YardWheels.make("loco")
	var rake: Array = [loco]
	var behind: Array = [0.0]
	var back := (YardWheels.LOCO_PITCH + YardWheels.WAGON_PITCH) * 0.5
	for kind in ["wagon_crates", "wagon_boxes", "wagon_tarp"]:
		rake.append(YardWheels.make(kind))
		behind.append(back)
		back += YardWheels.WAGON_PITCH
	ground.flare(loco, Vector3(0.0, 2.1, -8.7), 4.0)
	ground.traffic(rake, [Vector3(x, 0.0, _off_ladder(x) - 8.0), Vector3(x, 0.0, YARD_END + 8.0)], 3.2, Vector2(6.0, 16.0), behind, true, false)


## A length of track from `a` to `b` on the ground: its ballast and its two rails.
func _track(batch: YardKit.Batch, a: Vector3, b: Vector3, ballast: Material, steel: Material) -> void:
	var d := b - a
	var long := d.length()
	var mid := (a + b) * 0.5
	var rot := Vector3(0.0, atan2(d.x, d.z), 0.0)
	var across := Vector3(d.z, 0.0, -d.x).normalized()
	batch.box(Vector3(3.6, 0.1, long), mid + Vector3(0.0, 0.03, 0.0), ballast, rot)
	if absf(d.x) < 0.01:
		batch.box(Vector3(2.6, 0.06, long), mid + Vector3(0.0, 0.09, 0.0), YardKit.sleepers())
	for side in [-1.0, 1.0]:
		batch.box(Vector3(0.08, 0.1, long), mid + across * side * YardWheels.GAUGE + Vector3(0.0, YardWheels.RAIL_TOP - 0.05, 0.0), steel, rot)


## The depot town past the perimeter to the north-west, west of its road: sheds along the roads,
## blocks of flats behind them with their windows lit as the hour has them, lorries at the sheds'
## doors, a street across it, and the works' chimney among the far silos smoking. Lorries and cars
## run along the perimeter's outside and up the town's road, and along the road by the lines.
func _build_town() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("gravel", Color(0.34, 0.35, 0.38), 5.0)
	var street := -380.0
	b.box(Vector3(520.0 + TOWN_ROAD + 3.5, 0.04, 7.0), Vector3((TOWN_ROAD + 3.5 - 520.0) * 0.5, 0.012, OUTSIDE), tar)
	b.box(Vector3(7.0, 0.04, 660.0 + OUTSIDE), Vector3(TOWN_ROAD, 0.012, (OUTSIDE - 660.0) * 0.5), tar)
	b.box(Vector3(TOWN.size.x + 8.0, 0.04, 6.0), Vector3(TOWN.get_center().x - 4.0, 0.012, street), tar)
	_district(b, TOWN, Vector2(-1.0, -1.0), [Rect2(-172.0, -282.0, 80.0, 50.0)], [street])   # clear of the far silos and the chimney
	b.build(ground)
	ground.smoke(Vector3(-158.0, 63.0, -268.0), 11.0, Color(0.66, 0.64, 0.62))
	# What runs on the roads: lorries and cars along the perimeter's outside and up the town's road, each
	# way on its own side, and along the road by the lines.
	var west := -520.0
	var north := -660.0
	var inward := [Vector3(west, 0.0, OUTSIDE + 1.8), Vector3(TOWN_ROAD + 1.8, 0.0, OUTSIDE + 1.8), Vector3(TOWN_ROAD + 1.8, 0.0, north)]
	var outward := [Vector3(TOWN_ROAD - 1.8, 0.0, north), Vector3(TOWN_ROAD - 1.8, 0.0, OUTSIDE - 1.8), Vector3(west, 0.0, OUTSIDE - 1.8)]
	var up_lines := [Vector3(ROAD_EAST + 1.8, 0.0, 440.0), Vector3(ROAD_EAST + 1.8, 0.0, north)]
	var down_lines := [Vector3(ROAD_EAST - 1.8, 0.0, north), Vector3(ROAD_EAST - 1.8, 0.0, 440.0)]
	_convoy(inward, Vector2(14.0, 34.0))
	_convoy(up_lines, Vector2(22.0, 50.0))
	for k in range(3):
		for route in [inward, outward, up_lines, down_lines]:
			_car(route, k)


## A convoy of lorries along `route`, out of sight between its passes for a time out of `gap`.
func _convoy(route: Array, gap: Vector2) -> void:
	var column: Array = []
	for kind in ["lorry_tilt", "lorry_tank", "lorry_tilt"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		column.append(v)
	ground.traffic(column, route, TOWN_PACE, gap, 11.5)


## One of the cars along `route`: a city car or a van, as `k` and the seed have it.
func _car(route: Array, k: int) -> void:
	var kinds := ["car_grey", "car_blue", "van", "car_red", "car_white"]
	var v := YardWheels.make(kinds[(k + ground.rng.randi_range(0, kinds.size() - 1)) % kinds.size()])
	ground.flare(v, Vector3(0.0, 0.72, -2.3), 1.6)
	ground.traffic([v], route, TOWN_PACE, Vector2(6.0, 26.0))


## Sheds and flats on the plots of `area`, row on row from the corner its roads meet at (`from`: -1
## or 1 across and along, toward that corner's side of the area): the plots along those two edges
## are sheds under ridge roofs, a lorry at the door of most, nose out to the road, and the rest are
## flats, their windows lit as the hour has them. No plot stands on one of `keep_off` or across one
## of `streets` (each a line along the area at that z).
func _district(b: YardKit.Batch, area: Rect2, from: Vector2, keep_off: Array, streets: Array) -> void:
	var rng := ground.rng
	var lit := ground.light("windows")
	var energy := ground.light("window_energy")
	var walls := [Color("6a625a"), Color("5a5e66"), Color("72665a"), Color("4e5560")]
	var top := YardKit.flat(Color("2a2c30"))
	var panel := YardKit.skin("badger_panel", Color(0.74, 0.72, 0.68))
	var plate := YardKit.skin("badger_plate", Color(0.5, 0.52, 0.56))
	var west := from.x > 0.0     # the columns run east from its west edge, or west from its east one
	var north := from.y > 0.0    # and the rows south from its north edge, or north from its south one
	var z := area.position.y + 4.0 if north else area.end.y - 4.0
	var row := 0
	while (z < area.end.y - 20.0) if north else (z > area.position.y + 20.0):
		var deep := rng.randf_range(18.0, 26.0) if row > 0 else 22.0
		var x := area.position.x + 6.0 if west else area.end.x - 6.0
		var col := 0
		while (x < area.end.x - 16.0) if west else (x > area.position.x + 16.0):
			var shed := row == 0 or col == 0
			var wide := rng.randf_range(34.0, 52.0) if shed else rng.randf_range(14.0, 24.0)
			var plot := Rect2(x if west else x - wide, z if north else z - deep, wide, deep)
			var clear := true
			for r in keep_off:
				clear = clear and not plot.intersects(r)
			for s in streets:
				clear = clear and absf(plot.get_center().y - float(s)) > deep * 0.5 + 4.0
			if clear:
				var at := Vector3(plot.get_center().x, 0.0, plot.get_center().y)
				if shed:
					var tall := rng.randf_range(8.0, 12.0)
					b.box(Vector3(wide, tall, deep), at + Vector3(0.0, tall * 0.5, 0.0), panel)
					b.prism(Vector3(wide + 0.8, 2.6, deep + 0.8), at + Vector3(0.0, tall + 1.3, 0.0), plate, Vector3(0.0, PI * 0.5, 0.0))
					if rng.randf() < 0.6:   # a lorry at its door, nose out to the road
						var v := YardWheels.make("lorry_tilt" if rng.randf() < 0.7 else "lorry_tank")
						if col == 0:
							v.position = Vector3(plot.position.x - 5.0 if west else plot.end.x + 5.0, 0.0, at.z + rng.randf_range(-deep * 0.3, deep * 0.3))
							v.rotation.y = PI * 0.5 if west else -PI * 0.5
						else:
							v.position = Vector3(at.x + rng.randf_range(-wide * 0.3, wide * 0.3), 0.0, plot.position.y - 5.0 if north else plot.end.y + 5.0)
							v.rotation.y = 0.0 if north else PI
						ground.add_child(v)
				else:
					var tall := rng.randf_range(14.0, 34.0)
					var skin := YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, walls.size() - 1)], lit * [0.8, 1.0, 1.3][rng.randi_range(0, 2)], Color(1.0, 0.82, 0.5), 18.0, energy)
					b.box(Vector3(wide, tall, deep), at + Vector3(0.0, tall * 0.5, 0.0), skin)
					b.box(Vector3(wide + 0.5, 0.5, deep + 0.5), at + Vector3(0.0, tall + 0.25, 0.0), top)
			x += (wide + rng.randf_range(7.0, 11.0)) * (1.0 if west else -1.0)
			col += 1
		z += (deep + rng.randf_range(9.0, 14.0)) * (1.0 if north else -1.0)
		row += 1


## The quarters south of the place, the far skyline from the mast: one west of the road beside the
## lines and one east of the road along them, a street along the south of the place to them and a
## street across each; cars, vans and a convoy along the street and down the road beside the lines.
func _build_south() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("gravel", Color(0.34, 0.35, 0.38), 5.0)
	var across := 215.0
	b.box(Vector3(STATION_RD + 3.5 + 520.0, 0.04, 7.0), Vector3((STATION_RD + 3.5 - 520.0) * 0.5, 0.012, SOUTH_ST), tar)
	b.box(Vector3(7.0, 0.04, 440.0 - SOUTH_ST), Vector3(STATION_RD, 0.012, (440.0 + SOUTH_ST) * 0.5), tar)
	b.box(Vector3(520.0 - ROAD_EAST, 0.04, 7.0), Vector3((520.0 + ROAD_EAST) * 0.5, 0.012, SOUTH_ST), tar)
	for area in [SOUTH_TOWN, EAST_TOWN]:
		b.box(Vector3(area.size.x + 8.0, 0.04, 6.0), Vector3(area.get_center().x, 0.012, across), tar)
	_district(b, SOUTH_TOWN, Vector2(-1.0, 1.0), [], [across])
	_district(b, EAST_TOWN, Vector2(1.0, 1.0), [], [across])
	b.build(ground)
	var west := -520.0
	var south := 440.0
	var east_in := [Vector3(west, 0.0, SOUTH_ST + 1.8), Vector3(STATION_RD - 1.8, 0.0, SOUTH_ST + 1.8), Vector3(STATION_RD - 1.8, 0.0, south)]
	var west_out := [Vector3(STATION_RD + 1.8, 0.0, south), Vector3(STATION_RD + 1.8, 0.0, SOUTH_ST - 1.8), Vector3(west, 0.0, SOUTH_ST - 1.8)]
	_convoy(west_out, Vector2(26.0, 60.0))
	for k in range(3):
		_car(east_in, k)
		_car(west_out, k + 1)


## The motor pool inside the perimeter's north-west: a hardstand behind its own gate, lorries parked
## in two rows, the fuel point's canopy over the way round them, and the workshop on its west side
## with its door open on its lit floor. A convoy comes in at the gate off the service road, round
## past the pumps and out again; a forklift works before the workshop.
func _build_pool() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var slab := YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 6.0)
	var tar := YardKit.skin("gravel", Color(0.34, 0.35, 0.38), 5.0)
	var dark := YardKit.skin("gate_dark")
	var roof := YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58))
	var shell := YardKit.skin("badger_panel", Color(0.8, 0.74, 0.66))
	var yellow := YardKit.flat(Color("e8b820"))
	var se: Vector2 = POOL_LOOP[0]
	var nw: Vector2 = POOL_LOOP[1]
	b.box(Vector3(POOL.size.x, 0.04, POOL.size.y), Vector3(POOL.get_center().x, 0.018, POOL.get_center().y), slab)
	b.box(Vector3(12.0, 0.04, POOL.position.y - SERVICE + 4.0), Vector3(GATE_X, 0.014, (POOL.position.y + SERVICE - 4.0) * 0.5), tar)   # through the gate
	b.box(Vector3(GATE_X + 6.0 + 260.0, 0.04, 7.0), Vector3((GATE_X + 6.0 - 260.0) * 0.5, 0.012, SERVICE), tar)   # the service road, from the west
	for line in [[Vector3(se.x - nw.x + 4.0, 0.02, 0.2), Vector3((se.x + nw.x) * 0.5, 0.05, se.y + 2.0)], [Vector3(se.x - nw.x + 4.0, 0.02, 0.2), Vector3((se.x + nw.x) * 0.5, 0.05, nw.y - 2.0)]]:
		b.box(line[0], line[1], yellow)   # the way round's outer lines
	# The rows parked inside the way round, nose to the south.
	var kinds := ["lorry_tilt", "lorry_tilt", "lorry_tank"]
	for z in [nw.y + 12.0, se.y - 13.0]:
		var x := nw.x + 7.0
		while x < se.x - 6.0:
			if rng.randf() < 0.85:
				var v := YardWheels.make(kinds[rng.randi_range(0, kinds.size() - 1)])
				v.position = Vector3(x, 0.0, z)
				v.rotation.y = PI
				ground.add_child(v)
			b.box(Vector3(0.14, 0.02, 8.0), Vector3(x + 2.25, 0.05, z), YardKit.flat(Color("d8d8d0")))
			x += 4.5
	# The fuel point: a canopy on four posts over the way's south side, its pumps on an island.
	var fx := (se.x + nw.x) * 0.5 + 8.0
	for x in [fx - 6.5, fx + 6.5]:
		for z in [se.y - 3.6, se.y + 4.2]:
			b.box(Vector3(0.4, 6.0, 0.4), Vector3(x, 3.0, z), dark)
	b.box(Vector3(15.0, 0.6, 9.4), Vector3(fx, 6.3, se.y + 0.3), roof)
	b.box(Vector3(15.2, 0.4, 9.6), Vector3(fx, 5.9, se.y + 0.3), YardKit.hazard(1.4))
	b.box(Vector3(13.0, 0.12, 7.0), Vector3(fx, 5.68, se.y + 0.3), ground.lit(Color("fff1d0"), 2.6))
	b.box(Vector3(11.0, 0.24, 1.6), Vector3(fx, 0.12, se.y + 4.2), YardKit.skin("concrete", Color(0.74, 0.74, 0.76), 4.0))
	for x in [fx - 3.5, fx, fx + 3.5]:
		b.box(Vector3(0.9, 1.7, 0.7), Vector3(x, 1.05, se.y + 4.2), YardKit.skin("badger_plate", Color(0.82, 0.34, 0.24)))
	# The workshop on the west side, its door to the pool.
	var wx := POOL.position.x - 13.0
	var wz := POOL.get_center().y
	var deep := 22.0
	var long := 44.0
	var tall := 10.0
	b.box(Vector3(deep, tall, 0.6), Vector3(wx, tall * 0.5, wz - long * 0.5), shell)
	b.box(Vector3(deep, tall, 0.6), Vector3(wx, tall * 0.5, wz + long * 0.5), shell)
	b.box(Vector3(0.6, tall, long), Vector3(wx - deep * 0.5, tall * 0.5, wz), shell)
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.6, tall, long * 0.5 - 6.0), Vector3(wx + deep * 0.5, tall * 0.5, wz + side * (long * 0.25 + 3.0)), shell)
		b.box(Vector3(0.8, 6.4, 0.5), Vector3(wx + deep * 0.5 + 0.1, 3.2, wz + side * 6.2), YardKit.hazard())
	b.box(Vector3(0.6, tall - 6.4, 12.0), Vector3(wx + deep * 0.5, (tall + 6.4) * 0.5, wz), shell)
	b.box(Vector3(deep + 1.0, 0.4, long + 1.0), Vector3(wx, tall + 0.2, wz), roof)
	b.prism(Vector3(deep + 1.0, 3.0, long + 1.0), Vector3(wx, tall + 1.9, wz), roof)
	b.box(Vector3(deep - 1.0, 0.06, long - 1.0), Vector3(wx, 0.03, wz), YardKit.skin("concrete", Color(0.42, 0.43, 0.46), 4.0))
	b.box(Vector3(0.5, 0.2, long - 6.0), Vector3(wx, tall - 0.4, wz), ground.inside(Color("ffe6b0"), 2.6))
	b.box(Vector3(0.2, 0.9, 11.0), Vector3(wx - deep * 0.5 + 0.4, 3.0, wz), ground.inside(Color("ffe6b0"), 1.6))   # the back wall's bench lamps, seen through the door
	var cab := YardWheels.make("lorry_tilt")   # one in for work, its cab inside the door
	cab.position = Vector3(wx + 1.0, 0.0, wz)
	cab.rotation.y = -PI * 0.5
	ground.add_child(cab)
	b.build(ground)
	ground.blink(Vector3(fx, 6.8, se.y + 0.3), Color("ff2a1a"), 2.2)
	# The convoy in off the service road and round past the pumps, and the forklift before the workshop.
	var route := [Vector3(-260.0, 0.0, SERVICE + 1.6), Vector3(GATE_X + 3.0, 0.0, SERVICE + 1.6), Vector3(se.x, 0.0, se.y), Vector3(nw.x, 0.0, se.y),
		Vector3(nw.x, 0.0, nw.y), Vector3(GATE_X - 3.0, 0.0, nw.y), Vector3(GATE_X - 3.0, 0.0, SERVICE - 1.6), Vector3(-260.0, 0.0, SERVICE - 1.6)]
	var column: Array = []
	for kind in ["lorry_tilt", "lorry_tank", "lorry_tilt", "lorry_tilt"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		column.append(v)
	ground.traffic(column, route, 6.0, Vector2(8.0, 22.0), 11.0)
	var lx := POOL.position.x + 2.6
	ground.drive(ground.motor("forklift"), [Vector3(lx, 0.0, wz - 16.0), Vector3(lx, 0.0, wz + 16.0)], 2.2, Vector2(4.0, 10.0))


## The goods yard at the south-east, between the line's south end and the platform's: containers
## stacked two high on its east side, lorries parked nose to the line on its west, and cases on
## pallets between them.
func _build_goods() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72)]
	b.box(Vector3(30.0, 0.03, 34.0), GOODS + Vector3(0.0, 0.016, 0.0), YardKit.skin("concrete", Color(0.58, 0.58, 0.6), 6.0))
	for row in range(2):
		for k in range(4):
			for up in range(1 + (k + row) % 2):
				b.box(Vector3(2.44, 2.6, 6.06), GOODS + Vector3(6.8 + row * 2.6, 1.3 + up * 2.6, -11.0 + k * 7.0), YardKit.skin("clydesdale_panel", tints[rng.randi_range(0, tints.size() - 1)], 2.4))
	var olive := YardKit.skin("clydesdale_panel", Color(0.42, 0.46, 0.34), 1.6)
	for k in range(6):
		var at := GOODS + Vector3(1.6 + (k % 2) * 1.4, 0.5 + int(k / 4.0) * 1.0, -6.0 + (k % 3) * 5.5)
		b.box(Vector3(1.2, 1.0, 1.2), at, olive)
	b.build(ground)
	for k in range(3):
		var v := YardWheels.make(["lorry_tilt", "lorry_tank", "lorry_tilt"][k])
		v.position = GOODS + Vector3(-9.0, 0.0, -9.0 + k * 6.5)
		v.rotation.y = PI * 0.5   # nose to the line
		ground.add_child(v)


## The lamps: the crane's own floods on the site under it, a floodlight tower to each other site
## and to the pad, a mast at the platform's south end and one by the hall's door.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	for i in range(1, SITES.size()):
		site_tower(b, SITES[i][0], float(SITES[i][1]), float(SITES[i][3]))
	site_tower(b, PAD, 0.0, -1.0)
	ground.lamp(b, Vector3(PLAT - 0.3, 0.0, PLAT_Z.y + 9.0), -1.0)
	ground.lamp(b, Vector3(-HALL.x * 0.5 - 2.0, 0.0, HALL_AT.z + 3.0), Vector3(1.0, 0.0, 0.6))
	b.build(ground, false)
	ground.flood(Vector3(BERTH, CRANE_H + 0.8, CRANE_Z), Vector3(BERTH, 0.0, CRANE_Z), 11.0, 26.0, 60.0, 38.0, 0.014)


## The train that runs through: a locomotive and seven wagons, its flare on its nose.
func _build_train() -> void:
	_train = Node3D.new()
	var rng := ground.rng
	var loco := YardWheels.make("loco")
	_train.add_child(loco)
	ground.flare(loco, Vector3(0.0, 2.1, -8.7), 8.0)
	var kinds := ["wagon_boxes", "wagon_tank", "wagon_crates", "wagon_tarp", "wagon_flat"]
	var z := (YardWheels.LOCO_PITCH + YardWheels.WAGON_PITCH) * 0.5
	for k in range(7):
		var w := YardWheels.make(kinds[rng.randi_range(0, kinds.size() - 1)])
		w.position.z = z
		_train.add_child(w)
		z += YardWheels.WAGON_PITCH
	_train_long = z
	_train.visible = false
	ground.add_child(_train)
	_train_wait = rng.randf_range(0.0, 10.0)


func crew() -> void:
	var deck := PLAT + 2.2
	ground.pair(Vector3(deck, PLAT_H, -70.0), ["officer", "loader"])                        # on the platform, by the shelter
	ground.tech("officer", Vector3(deck + 0.6, PLAT_H, CRANE_Z + 34.0)).stand("slate", -PI * 0.5)   # at the locomotive's cab
	var front := SHED_X + 3.0
	ground.walker("officer", Vector3(front, 0.0, SHED_Z.y - 4.0), [Vector3(front, 0.0, SHED_Z.x + 26.0), Vector3(front, 0.0, SHED_Z.y - 2.0)])   # under the shed's canopy, south of the forklift's door
	ground.pair(Vector3(SHED_X - 2.0, 0.0, SHED_Z.x - 2.5))                              # between the shed's north end and the stacks
	ground.pair(Vector3(-HALL_DOOR.x * 0.5 - 3.0, 0.0, HALL_AT.z + 3.0), ["mechanic", "officer"])   # at the hall's door post
	ground.walker("mechanic", Vector3(deck, PLAT_H, 24.0), [Vector3(deck, PLAT_H, -90.0), Vector3(deck, PLAT_H, 28.0)])   # along the platform
	# One crossing the line from the shed's road's edge to the foot of the platform and back.
	var across: Array = [Vector3(-9.5, 0.0, 14.0), Vector3(9.5, 0.0, 18.0), Vector3(PLAT - 3.0, 0.0, 20.0), Vector3(9.5, 0.0, 18.0), Vector3(-9.5, 0.0, 14.0), Vector3(ROAD + 6.0, 0.0, 12.0)]
	ground.walker("loader", Vector3(ROAD + 6.0, 0.0, 12.0), across)
	for k in range(2):   # cases carried up the platform to where the crane sets down
		var x := PLAT + 0.8 + k * 0.65
		ground.porter([Vector3(x, PLAT_H, 19.6 - k), Vector3(x, PLAT_H, CRANE_Z - 3.0 - k * 1.3)])
	ground.pair(Vector3(SHED_X + 1.4, 0.0, SHED_Z.x + 33.0), ["loader", "loader"])
	ground.pair(Vector3(-LINE - 4.0, 0.0, 26.0), ["officer", "mechanic"])                # by the pad
	ground.walker("mechanic", Vector3(ROAD + 4.4, 0.0, -80.0), [Vector3(ROAD + 4.4, 0.0, 16.0), Vector3(ROAD + 4.4, 0.0, -96.0)])   # down the shed's road, clear of the lorry
	ground.walker("loader", Vector3(HALL_DOOR.x * 0.5 + 3.0, 0.0, HALL_AT.z + 5.0), [Vector3(-HALL_DOOR.x * 0.5 - 6.0, 0.0, HALL_AT.z + 5.0), Vector3(HALL_DOOR.x * 0.5 + 6.0, 0.0, HALL_AT.z + 5.0)])   # across the hall's mouth
	ground.walker("officer", Vector3(9.5, 0.0, -44.0), [Vector3(-9.5, 0.0, -56.0), Vector3(ROAD + 6.0, 0.0, -56.0), Vector3(-9.5, 0.0, -56.0), Vector3(9.5, 0.0, -44.0), Vector3(PLAT - 1.6, 0.0, -40.0), Vector3(9.5, 0.0, -44.0)])   # and one more across the line, between the east sites and back
	# The motor pool: a pair at the pumps, one down between the parked rows, and the guard at the gate.
	var se: Vector2 = POOL_LOOP[0]
	var nw: Vector2 = POOL_LOOP[1]
	var fx := (se.x + nw.x) * 0.5 + 8.0
	ground.pair(Vector3(fx + 6.0, 0.0, se.y + 6.6), ["loader", "mechanic"])
	var rows := (nw.y + se.y) * 0.5 - 0.5
	ground.walker("mechanic", Vector3(nw.x + 8.0, 0.0, rows), [Vector3(se.x - 10.0, 0.0, rows), Vector3(nw.x + 8.0, 0.0, rows)])
	ground.tech("officer", Vector3(GATE_X + 7.0, 0.0, FENCE_Z + 5.2)).stand("slate", PI * 0.5)
	# The tug's train, up one edge of the line and down the other.
	var edges := [Vector3(LINE - 3.0, 0.0, SOUTH - 14.0), Vector3(LINE - 3.0, 0.0, HALL_AT.z + 12.0), Vector3(-LINE + 3.0, 0.0, HALL_AT.z + 12.0), Vector3(-LINE + 3.0, 0.0, SOUTH - 14.0)]
	ground.drive(ground.motor("tug"), edges, 3.0, Vector2(3.0, 9.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_drums")])
	# The forklift, between the stacks and the shed's open door, along their faces and off the road.
	var fl := SHED_X + 1.8
	ground.drive(ground.motor("forklift"), [Vector3(fl, 0.0, SHED_Z.x - 30.0), Vector3(fl, 0.0, SHED_Z.x + 14.0), Vector3(SHED_X - 5.0, 0.0, SHED_Z.x + 17.0), Vector3(fl, 0.0, SHED_Z.x + 20.0)], 2.4, Vector2(4.0, 9.0))
	# A lorry down the shed's road, short of the pad's crew, and back; a second forklift at the hall, and one in the goods yard.
	ground.drive(YardWheels.make("lorry_tilt"), [Vector3(ROAD - 0.2, 0.0, SHED_Z.x - 36.0), Vector3(ROAD - 0.2, 0.0, PAD.z - 18.0), Vector3(ROAD + 1.4, 0.0, PAD.z - 18.0), Vector3(ROAD + 1.4, 0.0, SHED_Z.x - 36.0)], 3.2, Vector2(8.0, 24.0), [], 2)
	var hx := HALL_DOOR.x * 0.5 + 5.0
	ground.drive(ground.motor("forklift"), [Vector3(hx, 0.0, HALL_AT.z + 8.0), Vector3(PLAT - 3.0, 0.0, PLAT_Z.x - 6.0), Vector3(PLAT - 3.0, 0.0, -90.0), Vector3(hx, 0.0, HALL_AT.z + 11.0)], 2.2, Vector2(5.0, 12.0))
	var gx := GOODS.x + 4.4   # between the containers and the cases, up and down
	ground.drive(ground.motor("forklift"), [Vector3(gx, 0.0, GOODS.z - 14.0), Vector3(gx, 0.0, GOODS.z + 13.0), Vector3(gx - 2.6, 0.0, GOODS.z + 13.0), Vector3(gx - 2.6, 0.0, GOODS.z - 14.0)], 2.2, Vector2(4.0, 10.0))
	if ground.pace("hands") > 2.0:   # at a rush: cases carried from the goods yard's lorries to its stacks, and more of the crew about
		for k in range(2):
			var z := GOODS.z - 6.0 + k * 6.5
			ground.porter([Vector3(GOODS.x - 4.6, 0.0, z + 0.6), Vector3(GOODS.x - 1.6, 0.0, z - 1.0), Vector3(GOODS.x + 0.4, 0.0, z - 3.5 + k)])
		ground.pair(Vector3(GOODS.x - 12.0, 0.0, GOODS.z + 15.0), ["officer", "loader"])
		ground.pair(Vector3(SHED_X + 2.4, 0.0, SHED_Z.y + 4.0), ["mechanic", "mechanic"])
		ground.walker("officer", Vector3(deck + 0.9, PLAT_H, -10.0), [Vector3(deck + 0.9, PLAT_H, 30.0), Vector3(deck + 0.9, PLAT_H, -94.0)])   # along the platform's far side
	if ground.pace("wheels") > 2.0:   # and a second tug's train on the line's edges, and a second shunter in the marshalling yard
		ground.drive(ground.motor("tug"), edges, 2.6, Vector2(4.0, 10.0), [YardWheels.make("trailer_drums")], 2)
		_shunt(34.0)


func tick(delta: float) -> void:
	_tick_crane(delta)
	_tick_train(delta)


## The crane's turn of work: down to the rake for a case, up with it, across and down to the
## platform, and back without it; quicker at a rush.
func _tick_crane(delta: float) -> void:
	_crane_t = fmod(_crane_t + delta / (18.0 if ground.pace("wheels") > 2.0 or ground.debug else 22.0), 1.0)
	var t := _crane_t
	var across := smoothstep(0.42, 0.6, t) - smoothstep(0.9, 1.0, t)
	var down_rake := smoothstep(0.02, 0.16, t) - smoothstep(0.24, 0.4, t)
	var down_dock := smoothstep(0.6, 0.72, t) - smoothstep(0.78, 0.9, t)
	var up := CRANE_H - 1.6            # the block's height at rest, and at the foot of each drop
	var at_rake := 5.3
	var at_dock := PLAT_H + 2.45
	var y := up - down_rake * (up - at_rake) - down_dock * (up - at_dock)
	_trolley.position.x = lerpf(SIDING, PLAT + 2.0, across)
	var drop := _trolley.position.y - y
	_block.position.y = -drop
	_ropes.scale.y = drop
	_load.visible = t >= 0.2 and t < 0.75
	_set_down.visible = t >= 0.75 or t < 0.3


## The through line's traffic: a train out of the haze from the north and on past the place, or
## back up the line, and a wait before the next, shorter at a rush.
func _tick_train(delta: float) -> void:
	if not _train.visible:
		_train_wait -= delta
		if _train_wait > 0.0:
			return
		_train_way = -_train_way
		_train.rotation.y = PI if _train_way > 0.0 else 0.0
		_train.position = Vector3(MAIN, 0.0, TRAIN_FROM if _train_way > 0.0 else TRAIN_PAST)
		_train.visible = true
		return
	_train.position.z += _train_way * TRAIN_SPEED * delta
	var z := _train.position.z
	if (_train_way > 0.0 and z > TRAIN_PAST + _train_long) or (_train_way < 0.0 and z < TRAIN_FROM - _train_long):
		_train.visible = false
		var gap := Vector2(5.0, 14.0) if ground.pace("wheels") > 2.0 else Vector2(8.0, 20.0)
		_train_wait = 3.0 if ground.debug else ground.rng.randf_range(gap.x, gap.y)
