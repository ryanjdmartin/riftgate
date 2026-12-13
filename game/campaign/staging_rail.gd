class_name StagingRail
extends StagingSet

## The rail head, seen from a mast at its south end with the lens turned a little east: a
## platform and two lines down the east side, a rake standing on the siding behind its locomotive
## under a gantry crane, a goods shed and stacked containers on the west, the perimeter's gate at
## the far end and open country past it. The Frames work round it between lay-bys beside the
## platform and the shed and a hold before the gate; the crane lifts cases off the rake when
## there is work, trains run through on the far line, and the crew carry along the platform,
## talk at the doors and run a tug's train and a forklift.

const FRONT := 16.5          # the fronts, either side of the lanes
const LANE := 4.4
const BAY := 10.9
const SOUTH := 34.0
const NORTH := -62.0
const TURN := 8.0
const DOCK := 16.9           # the platform's near edge
const DOCK_W := 3.4          # its width
const DOCK_H := 1.1          # its height
const DOCK_Z := Vector2(-70.0, 24.0)   # its ends
const SIDING := 22.2         # the siding's middle
const MAIN := 27.0           # the through line's
const FENCE_Z := -104.0      # the perimeter's line
const SHED_X := -21.4        # the goods shed's front
const CRANE_Z := -46.0       # the gantry's middle along the lines
const CRANE_H := 16.0        # its girders' foot
const SILO_X := 37.0         # the silos' line, past the through line
const TRAIN_SPEED := 13.0    # metres a second a train runs through at
const TRAIN_FROM := -500.0   # where one comes out of the haze, and how far past the lens it runs
const TRAIN_PAST := 70.0

var _trolley: Node3D
var _ropes: Node3D
var _block: Node3D
var _load: MeshInstance3D
var _set_down: MeshInstance3D
var _crane_t := 0.0          # where the crane is in its turn of work, 0 to 1
var _train: Node3D
var _train_long := 0.0
var _train_way := -1.0       # 1 running south toward the lens, -1 north
var _train_wait := 0.0


func measures() -> Dictionary:
	return {"lane": LANE, "bay": BAY, "front": FRONT, "south": SOUTH, "north": NORTH, "turn": TURN}


func eye() -> Array:
	return [Vector3(-1.0, 14.5, 40.0), Vector3(1.0, 2.5, -34.0), 64.0]


func rift() -> Array:
	return [Vector3(64.0, 56.0, -470.0), 1.25]


func build() -> void:
	_build_ground()
	_build_lines()
	_build_platform()
	_build_rake()
	_build_crane()
	_build_shed()
	_build_stacks()
	_build_silos()
	_build_north()
	_build_far()
	_build_lamps()
	_build_train()
	ground.clouds()


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var gravel := YardKit.skin("gravel", Color(0.52, 0.49, 0.46), 5.0)
	var slab := YardKit.skin("concrete", Color(0.66, 0.66, 0.68), 6.0)
	var tar := YardKit.skin("gravel", Color(0.3, 0.31, 0.34), 5.0)
	var white := YardKit.flat(Color("d8d8d0"))
	var yellow := YardKit.flat(Color("e8b820"))
	b.box(Vector3(520.0, 1.0, 620.0), Vector3(0.0, -0.51, -230.0), gravel)
	b.box(Vector3(DOCK - SHED_X, 0.04, 152.0), Vector3((DOCK + SHED_X) * 0.5, -0.02, -34.0), slab)   # the apron between the shed and the platform
	var run := SOUTH - NORTH + 2.0 * TURN + 8.0
	var mid := (SOUTH + NORTH) * 0.5
	for side in [-1.0, 1.0]:
		b.box(Vector3(8.4, 0.04, run), Vector3(side * LANE, 0.02, mid), tar)
		for edge in [-4.3, 4.3]:
			b.box(Vector3(0.22, 0.02, run), Vector3(side * LANE + edge, 0.05, mid), white)
	b.box(Vector3(18.4, 0.04, 2.0 * TURN + 6.0), Vector3(0.0, 0.02, NORTH - TURN), tar)
	b.box(Vector3(22.0, 0.04, 22.0), Vector3(0.0, 0.02, NORTH - 24.0), tar)          # the hold before the gate
	for k in range(12):
		var z := NORTH - 14.0 - k * 1.7
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(-2.2, 0.06, z), white, Vector3(0.0, 0.5, 0.0))
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(2.2, 0.06, z), white, Vector3(0.0, -0.5, 0.0))
	b.box(Vector3(9.0, 0.04, 400.0), Vector3(0.0, 0.0, FENCE_Z - 200.0), tar)       # the road out
	var z0 := NORTH + 14.0
	while z0 < SOUTH - 6.0:   # the middle's hatching, where the tug's train runs
		b.box(Vector3(1.6, 0.02, 0.35), Vector3(0.0, 0.05, z0), yellow, Vector3(0.0, 0.6, 0.0))
		z0 += 2.4
	b.build(ground, false)


func stops() -> void:
	var paint := YardKit.Batch.new()
	var n := 1
	for z in [4.0, -22.0, -48.0]:   # the platform's side, north up the lane
		ground.lay_by(1.0, z)
		paint_bay(paint, Vector3(BAY, 0.0, z), -1.0, str(n), Color("e8b820"))
		n += 1
	ground.hold()
	for z in [-47.0, -21.0, 5.0]:   # the shed's side, south down it
		ground.lay_by(-1.0, z)
		paint_bay(paint, Vector3(-BAY, 0.0, z), 1.0, str(n), Color("e8b820"))
		n += 1
	paint.build(ground, false)


## The two lines: the siding by the platform and the through line past it, on their ballast, with
## the crane's own rails either side and the wire's poles along the far edge.
func _build_lines() -> void:
	var b := YardKit.Batch.new()
	var ballast := YardKit.skin("gravel", Color(0.42, 0.4, 0.38), 3.0)
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var pole := YardKit.skin("gate_dark")
	var long := 620.0
	var mid := -230.0
	b.box(Vector3(11.2, 0.1, long), Vector3(DOCK + DOCK_W + 5.6, 0.03, mid), ballast)
	for line in [SIDING, MAIN]:
		b.box(Vector3(2.6, 0.06, long), Vector3(line, 0.09, mid), YardKit.sleepers())
		for x in [-YardWheels.GAUGE, YardWheels.GAUGE]:
			b.box(Vector3(0.08, 0.1, long), Vector3(line + x, YardWheels.RAIL_TOP - 0.05, mid), steel)
	b.box(Vector3(0.12, 0.08, DOCK_Z.y - DOCK_Z.x - 2.0), Vector3(DOCK + 0.5, DOCK_H + 0.04, (DOCK_Z.x + DOCK_Z.y) * 0.5), steel)
	b.box(Vector3(0.12, 0.1, DOCK_Z.y - DOCK_Z.x - 2.0), Vector3(MAIN + 2.6, 0.13, (DOCK_Z.x + DOCK_Z.y) * 0.5), steel)
	var z := 20.0
	while z > -440.0:
		b.box(Vector3(0.26, 9.0, 0.26), Vector3(MAIN + 4.6, 4.5, z), pole)
		b.box(Vector3(2.4, 0.16, 0.16), Vector3(MAIN + 4.6, 8.2, z), pole)
		z -= 28.0
	for x in [-1.0, 1.0]:
		b.box(Vector3(0.07, 0.07, 460.0), Vector3(MAIN + 4.6 + x, 8.32, -210.0), pole)
	b.build(ground, false)


## The platform: a long dock with a ramp at each end, a striped kerb to the lanes and a yellow
## line to the track, lamps along it, a shelter, and cases stacked where the crane sets them down.
func _build_platform() -> void:
	var b := YardKit.Batch.new()
	var conc := YardKit.skin("concrete", Color(0.76, 0.76, 0.78), 4.0)
	var dark := YardKit.skin("gate_dark")
	var long := DOCK_Z.y - DOCK_Z.x
	var mid := (DOCK_Z.x + DOCK_Z.y) * 0.5
	var xc := DOCK + DOCK_W * 0.5
	b.box(Vector3(DOCK_W, DOCK_H, long), Vector3(xc, DOCK_H * 0.5, mid), conc)
	b.box(Vector3(0.14, 0.32, long), Vector3(DOCK - 0.02, DOCK_H - 0.16, mid), YardKit.hazard(1.2))
	b.box(Vector3(0.3, 0.02, long), Vector3(DOCK + DOCK_W - 0.4, DOCK_H + 0.01, mid), YardKit.flat(Color("e8b820")))
	b.prism(Vector3(8.0, DOCK_H, DOCK_W), Vector3(xc, DOCK_H * 0.5, DOCK_Z.y + 4.0), conc, Vector3(0.0, PI * 0.5, 0.0), 1.0)
	b.prism(Vector3(8.0, DOCK_H, DOCK_W), Vector3(xc, DOCK_H * 0.5, DOCK_Z.x - 4.0), conc, Vector3(0.0, PI * 0.5, 0.0), -1.0)
	var z := 19.0
	while z > DOCK_Z.x:   # the lamps: a post and a head, lit by the hour
		if z > -5.0 or z < -15.0:   # none under the shelter
			b.box(Vector3(0.14, 4.2, 0.14), Vector3(DOCK + 0.15, DOCK_H + 2.1, z), dark)
			b.box(Vector3(0.9, 0.14, 0.3), Vector3(DOCK + 0.5, DOCK_H + 4.2, z), ground.lit(Color("fff1d0"), 3.0))
		z -= 13.0
	# The shelter: a roof on four posts, a strip under it and a bench.
	for x in [DOCK + 0.2, DOCK + DOCK_W - 0.2]:
		for pz in [-14.0, -6.0]:
			b.box(Vector3(0.16, 3.1, 0.16), Vector3(x, DOCK_H + 1.55, pz), dark)
	b.box(Vector3(DOCK_W + 0.4, 0.16, 9.0), Vector3(xc, DOCK_H + 3.18, -10.0), YardKit.skin("badger_plate", Color(0.6, 0.62, 0.66)))
	b.box(Vector3(0.2, 0.08, 6.0), Vector3(xc, DOCK_H + 3.06, -10.0), ground.lit(Color("ffe6b0"), 2.4))
	b.box(Vector3(0.5, 0.45, 2.4), Vector3(DOCK + DOCK_W - 0.75, DOCK_H + 0.22, -10.0), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)))
	# Cases: the south stack the porters carry from, and the crane's by its legs.
	var tints := [Color(0.75, 0.3, 0.2), Color(0.42, 0.46, 0.34), Color(0.78, 0.66, 0.24), Color(0.5, 0.52, 0.56)]
	var k := 0
	for at in [Vector3(19.5, 0.5, 1.6), Vector3(19.6, 0.5, 0.2), Vector3(19.55, 1.45, 0.9), Vector3(19.5, 0.4, -1.4), Vector3(19.4, 0.6, -33.0), Vector3(19.5, 0.6, -34.8), Vector3(19.45, 1.7, -33.9)]:
		var s := Vector3(1.2, 2.0 * at.y, 1.2) if at.y < 1.0 else Vector3(1.1, 0.9, 1.1)
		b.box(s, Vector3(at.x, DOCK_H + at.y, at.z), YardKit.skin("clydesdale_panel", tints[k % tints.size()], 1.6))
		k += 1
	b.build(ground)


## The rake standing on the siding: its locomotive nearest the lens, nose to it, and five wagons
## behind, the first of them under the crane.
func _build_rake() -> void:
	var loco := YardWheels.make("loco")
	loco.position = Vector3(SIDING, 0.0, -30.0)
	loco.rotation.y = PI
	ground.add_child(loco)
	ground.flare(loco, Vector3(0.0, 2.1, -8.7), 5.0)
	var z := -30.0 - (YardWheels.LOCO_PITCH + YardWheels.WAGON_PITCH) * 0.5
	for kind in ["wagon_crates", "wagon_boxes", "wagon_tarp", "wagon_flat", "wagon_tank"]:
		var w := YardWheels.make(kind)
		w.position = Vector3(SIDING, 0.0, z)
		ground.add_child(w)
		z -= YardWheels.WAGON_PITCH


## The gantry over the two lines: four legs, the platform's pair on its own rail, two girders
## with a trolley on them and its cab hung at the near end. The trolley, its ropes and its block
## are the crane's to move (tick).
func _build_crane() -> void:
	var b := YardKit.Batch.new()
	var paint := YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4)
	var dark := YardKit.skin("gate_dark")
	var near := DOCK + 0.5
	var far := MAIN + 2.6
	var xc := (near + far) * 0.5
	for z in [CRANE_Z - 6.0, CRANE_Z + 6.0]:
		b.box(Vector3(0.7, CRANE_H - DOCK_H, 0.7), Vector3(near, (CRANE_H + DOCK_H) * 0.5, z), paint)
		b.box(Vector3(0.7, CRANE_H, 0.7), Vector3(far, CRANE_H * 0.5, z), paint)
		b.box(Vector3(0.9, 1.6, 0.9), Vector3(near, DOCK_H + 0.8, z), YardKit.hazard(1.0))
		b.box(Vector3(0.9, 1.6, 0.9), Vector3(far, 0.8, z), YardKit.hazard(1.0))
	for x in [near, far]:
		b.box(Vector3(0.8, 0.9, 13.2), Vector3(x, CRANE_H + 0.45, CRANE_Z), paint)
	for z in [CRANE_Z - 2.6, CRANE_Z + 2.6]:
		b.box(Vector3(far - near + 1.6, 1.3, 0.7), Vector3(xc, CRANE_H + 1.55, z), paint)
		b.box(Vector3(far - near + 1.6, 0.12, 0.2), Vector3(xc, CRANE_H + 2.26, z), dark)
		for x in [near + 3.0, far - 3.0]:
			b.box(Vector3(0.8, 0.2, 0.5), Vector3(x, CRANE_H + 0.8, z), ground.lit(Color("fff1d0"), 3.0))
	b.box(Vector3(2.0, 2.0, 2.4), Vector3(near + 1.9, CRANE_H - 1.0, CRANE_Z + 4.4), paint)          # the cab
	b.box(Vector3(2.04, 0.9, 2.44), Vector3(near + 1.9, CRANE_H - 0.8, CRANE_Z + 4.4), ground.inside(Color("9fe8ff"), 1.3))
	b.box(Vector3(0.08, CRANE_H - DOCK_H, 0.6), Vector3(near - 0.4, (CRANE_H + DOCK_H) * 0.5, CRANE_Z + 6.0), YardKit.skin("badger_ladder"))
	b.build(ground)
	ground.blink(Vector3(xc, CRANE_H + 2.9, CRANE_Z - 2.6), Color("ff2a1a"), 1.8)
	_trolley = Node3D.new()
	var t := YardKit.Batch.new()
	t.box(Vector3(2.4, 0.7, 6.4), Vector3(0.0, 0.35, 0.0), dark)
	t.box(Vector3(1.6, 0.9, 1.8), Vector3(0.0, 1.1, 0.0), paint)
	t.build(_trolley)
	_trolley.position = Vector3(SIDING, CRANE_H + 2.3, CRANE_Z)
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
	_set_down.position = Vector3(DOCK + 2.3, DOCK_H + 0.8, CRANE_Z)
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


## The goods shed on the west: a long shed under a ridge roof with three doors, the middle one
## open on its lit floor, a canopy on posts along its front that the forklift runs under.
func _build_shed() -> void:
	var b := YardKit.Batch.new()
	var shell := YardKit.skin("badger_panel", Color(0.86, 0.76, 0.66))
	var roof := YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58))
	var dark := YardKit.skin("gate_dark")
	var z0 := -60.0
	var z1 := -14.0
	var zc := (z0 + z1) * 0.5
	var deep := 22.0
	var tall := 13.0
	var door_h := 5.6
	var xc := SHED_X - deep * 0.5
	b.box(Vector3(0.6, tall, z1 - z0), Vector3(SHED_X - deep, tall * 0.5, zc), shell)
	for z in [z0, z1]:
		b.box(Vector3(deep, tall, 0.6), Vector3(xc, tall * 0.5, z), shell)
	# The front: a wall either side of the open door and a lintel over it; the other two doors shut.
	b.box(Vector3(0.6, tall, -46.25 - z0), Vector3(SHED_X, tall * 0.5, (z0 - 46.25) * 0.5), shell)
	b.box(Vector3(0.6, tall, z1 + 39.75), Vector3(SHED_X, tall * 0.5, (z1 - 39.75) * 0.5), shell)
	b.box(Vector3(0.6, tall - door_h, 6.5), Vector3(SHED_X, (tall + door_h) * 0.5, -43.0), shell)
	b.box(Vector3(1.0, 1.0, 6.9), Vector3(SHED_X - 0.5, door_h + 0.5, -43.0), dark)                  # its shutter, rolled up
	for z in [-55.0, -29.0]:
		b.box(Vector3(0.14, door_h, 6.5), Vector3(SHED_X + 0.37, door_h * 0.5, z), dark)
		b.box(Vector3(0.16, 0.5, 6.5), Vector3(SHED_X + 0.38, 0.25, z), YardKit.hazard(1.0))
	for z in [-46.45, -39.55]:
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
	ground.glow_light(Vector3(SHED_X - 6.0, 6.0, -43.0), Color("ffdca0"), 8.0 * ground.light("indoors"), 24.0)
	ground.blink(Vector3(xc, tall + 4.6, zc), Color("ff2a1a"), 2.4)


## The containers stacked north of the shed, three rows deep.
func _build_stacks() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72), Color(0.5, 0.26, 0.2)]
	for row in range(3):
		var x := SHED_X - 1.6 - row * 3.2
		var z := -67.0
		while z > -100.0:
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


## The north end: the perimeter's wall with its gate and gatehouse, the signals over the lines,
## the signal box beside them and the water tower.
func _build_north() -> void:
	var b := YardKit.Batch.new()
	var panel := YardKit.skin("gate_plate", Color(0.8, 0.8, 0.84))
	var dark := YardKit.skin("gate_dark")
	var shell := YardKit.skin("badger_panel", Color(0.86, 0.76, 0.66))
	for span in [Vector2(-260.0, -7.0), Vector2(7.0, SIDING - 2.4), Vector2(MAIN + 2.4, 260.0)]:
		b.box(Vector3(span.y - span.x, 2.8, 0.4), Vector3((span.x + span.y) * 0.5, 1.4, FENCE_Z), panel)
		b.box(Vector3(span.y - span.x, 0.2, 0.6), Vector3((span.x + span.y) * 0.5, 2.9, FENCE_Z), dark)
	for x in [-7.0, 7.0]:
		b.box(Vector3(0.9, 4.2, 0.9), Vector3(x, 2.1, FENCE_Z), panel)
		b.box(Vector3(0.6, 0.4, 0.6), Vector3(x, 4.4, FENCE_Z), ground.lit(Color("fff1d0"), 3.0))
	b.box(Vector3(9.0, 0.24, 0.24), Vector3(4.55, 5.0, FENCE_Z + 1.0), YardKit.hazard(0.8), Vector3(0.0, 0.0, 1.99))   # the boom, up
	b.box(Vector3(4.0, 3.2, 5.0), Vector3(11.0, 1.6, FENCE_Z + 3.4), shell)                                              # the gatehouse
	b.box(Vector3(4.6, 0.3, 5.6), Vector3(11.0, 3.35, FENCE_Z + 3.4), dark)
	b.box(Vector3(2.4, 1.0, 0.1), Vector3(11.0, 2.1, FENCE_Z + 5.92), ground.inside(Color("ffe2a8"), 1.6))
	# The signals: a gantry over the two lines, a head to each.
	var gz := -92.0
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
	b.box(Vector3(5.0, 3.6, 8.0), Vector3(bx, 1.8, -72.0), shell)
	b.box(Vector3(5.6, 2.4, 8.6), Vector3(bx, 4.8, -72.0), ground.inside(Color("ffe2a8"), 1.3))
	b.box(Vector3(6.4, 0.3, 9.4), Vector3(bx, 6.15, -72.0), dark)
	b.prism(Vector3(6.4, 1.6, 9.4), Vector3(bx, 7.1, -72.0), YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58)))
	# The water tower.
	var tx := -44.0
	var tz := -74.0
	for x in [-3.0, 3.0]:
		for z in [-3.0, 3.0]:
			b.box(Vector3(0.5, 16.0, 0.5), Vector3(tx + x, 8.0, tz + z), dark)
	b.box(Vector3(7.0, 0.4, 7.0), Vector3(tx, 16.0, tz), dark)
	b.cyl(5.0, 5.0, 6.0, 14, Vector3(tx, 19.2, tz), YardKit.skin("kite_plate", Color(0.85, 0.86, 0.88)))
	b.cyl(0.4, 5.2, 1.6, 14, Vector3(tx, 23.0, tz), YardKit.skin("badger_plate", Color(0.52, 0.54, 0.58)))
	b.build(ground)
	ground.blink(Vector3(tx, 24.2, tz), Color("ff2a1a"), 2.0)


## What lies past the perimeter: more silos and a stack off to the west, and the hills along the sky.
func _build_far() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var steel := YardKit.skin("kite_plate", Color(0.7, 0.72, 0.76), 6.0)
	for k in range(3):
		b.cyl(6.0, 6.0, 30.0, 14, Vector3(-70.0 - k * 13.5, 15.0, -168.0), steel)
		b.cyl(1.0, 6.0, 3.0, 14, Vector3(-70.0 - k * 13.5, 31.5, -168.0), steel)
	b.box(Vector3(34.0, 3.0, 3.0), Vector3(-83.5, 34.5, -168.0), YardKit.skin("gate_dark"))
	b.cyl(1.5, 2.2, 62.0, 10, Vector3(-118.0, 31.0, -186.0), YardKit.skin("concrete", Color(0.6, 0.58, 0.58)))
	ground.hills(b, -330.0, -440.0)
	b.build(ground, false)
	ground.blink(Vector3(-118.0, 62.6, -186.0), Color("ff2a1a"), 2.8, null, 0.8)


## The lamps: a floodlight tower at each end of the platform's and the shed's fronts, a mast
## either side of the lanes' south end and of the hold.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	for z in [-12.0, -62.0]:
		ground.tower(b, Vector3(DOCK - 0.15, 0.0, z), -1.0)
		ground.tower(b, Vector3(-FRONT - 0.7, 0.0, z - 2.0), 1.0)
	ground.lamp(b, Vector3(DOCK - 0.15, 0.0, 14.0), -1.0)
	ground.lamp(b, Vector3(-FRONT - 0.5, 0.0, 12.0), 1.0)
	ground.lamp(b, Vector3(-11.5, 0.0, NORTH - 22.0), 1.0)
	ground.lamp(b, Vector3(11.5, 0.0, NORTH - 26.0), -1.0)
	b.build(ground, false)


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
	_train_wait = rng.randf_range(0.0, 10.0) * (1.0 if ground.pace("wheels") > 0.0 else 5.0)


func crew() -> void:
	var hands := int(ground.pace("hands"))
	ground.pair(Vector3(DOCK + 2.3, DOCK_H, -17.0), ["officer", "loader"])                 # on the platform, by the shelter
	if hands > 0:
		ground.pair(Vector3(SHED_X + 0.9, 0.0, -54.0))                                       # at the shed's far door
		ground.tech("officer", Vector3(DOCK + 2.7, DOCK_H, -27.0)).stand("slate", -PI * 0.5)   # at the locomotive's cab
		var x := -(FRONT - 1.6)
		ground.walker("officer", Vector3(x, 0.0, 10.0), [Vector3(x, 0.0, -58.0), Vector3(x, 0.0, 14.0)])
	if hands >= 2:   # cases carried up the platform to the crane, and two more at the shed
		for k in range(2):
			var x := DOCK + 0.8 + k * 0.65
			ground.porter([Vector3(x, DOCK_H, 0.6 - k), Vector3(x, DOCK_H, -31.0 - k * 1.3)])
		ground.pair(Vector3(SHED_X + 0.9, 0.0, -28.5), ["loader", "loader"])
	var wheels := int(ground.pace("wheels"))
	if wheels >= 1:   # the tug's train up the middle
		var middle := [Vector3(0.9, 0.0, SOUTH - 9.0), Vector3(0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, SOUTH - 9.0)]
		ground.drive(ground.motor("tug"), middle, 3.0, Vector2(3.0, 9.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_drums")])
	if wheels >= 2:   # the forklift, between the stacks and the shed's open door
		var x := SHED_X + 2.6
		ground.drive(ground.motor("forklift"), [Vector3(x, 0.0, -88.0), Vector3(x, 0.0, -46.0), Vector3(SHED_X - 5.0, 0.0, -42.0), Vector3(x, 0.0, -40.0)], 2.4, Vector2(4.0, 9.0))


func tick(delta: float) -> void:
	_tick_crane(delta)
	_tick_train(delta)


## The crane's turn of work: down to the rake for a case, up with it, across and down to the
## platform, and back without it. It stands idle over the rake when the place is quiet.
func _tick_crane(delta: float) -> void:
	var work := int(ground.pace("wheels"))
	if work > 0:
		_crane_t = fmod(_crane_t + delta / (18.0 if work > 1 or ground.debug else 30.0), 1.0)
	var t := _crane_t
	var across := smoothstep(0.42, 0.6, t) - smoothstep(0.9, 1.0, t)
	var down_rake := smoothstep(0.02, 0.16, t) - smoothstep(0.24, 0.4, t)
	var down_dock := smoothstep(0.6, 0.72, t) - smoothstep(0.78, 0.9, t)
	var up := CRANE_H - 1.6            # the block's height at rest, and at the foot of each drop
	var at_rake := 5.3
	var at_dock := DOCK_H + 2.45
	var y := up - down_rake * (up - at_rake) - down_dock * (up - at_dock)
	_trolley.position.x = lerpf(SIDING, DOCK + 2.3, across)
	var drop := _trolley.position.y - y
	_block.position.y = -drop
	_ropes.scale.y = drop
	_load.visible = t >= 0.2 and t < 0.75
	_set_down.visible = t >= 0.75 or t < 0.3


## The through line's traffic: a train out of the haze toward the lens, or away from it up the
## line, and a wait before the next by how busy the place is.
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
		var gap := [Vector2(60.0, 110.0), Vector2(22.0, 45.0), Vector2(8.0, 20.0)][int(ground.pace("wheels"))] as Vector2
		_train_wait = 3.0 if ground.debug else ground.rng.randf_range(gap.x, gap.y)
