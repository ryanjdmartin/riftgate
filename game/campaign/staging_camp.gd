class_name StagingCamp
extends StagingSet

## The camp by a front. A track of packed earth runs through it from the rear to the wire, and the
## Frames stand either side of it in revetments set on the slant: each a floor of steel matting
## open to the rear, the way a Frame leaves it, with a wall of gabions at its back and down the
## flank toward the front. The field hangar at the rear, canvas over an arch of ribs, takes any of
## them through its mouth: where a Frame goes when it leaves the scene. The pad is a square of
## matting across the track from it with the windsock by it; the lorries are parked west of the
## revetments; the command post, the fire and the tent lines are at the north-west and the stores
## dump at the north-east, and the wire runs across the north end with its gate and its
## watchtower. Past the wire the road runs along the front, with the ground beyond it shelled bare
## and the rift standing large over it. A convoy passes on the road, the tower's searchlight sweeps
## the front after dark, and the crew sit at the fire, stand over the map table, carry from the
## lorries, cross the track and run a tug's train, a lorry and a bowser along it.

const TRACK := 7.0           # half the track's width
const STAND := 27.0          # a revetment's middle from the track's
const SOUTH := 122.0         # the track's south end, where the road to the rear takes over
const WALL_H := 3.4          # a revetment's wall
const HANGAR_AT := Vector3(34.0, 0.0, 88.0)   # the field hangar's mouth: the middle of its threshold, facing west
const HANGAR_R := 16.0       # its arch's radius
const HANGAR_LONG := 50.0    # how far back from its mouth it runs
const WIRE_Z := -152.0       # the perimeter's line
const ROAD_Z := -168.0       # the road past it, east and west along the front
const PAD := Vector3(-34.0, 0.0, 84.0)
const FIRE := Vector3(-40.0, 0.0, -112.0)
const POST := Vector3(-56.0, 0.0, -90.0)      # the command tent's middle
const DUMP := Vector3(46.0, 0.0, -104.0)      # the stores dump's middle
const TOWER := Vector3(17.5, 0.0, -147.0)     # the watchtower's foot
const TOWER_H := 13.0        # its deck
const CONVOY_SPEED := 7.0    # metres a second along the road
const CANVAS := [Color("5f5b45"), Color("555840"), Color("4c4f3b")]

## The revetments, in the order the eye should find a Frame in them: where, the way it faces (out
## on the slant toward the rear), and the flank its crew's kit stands on (the one away from the
## front: its wall is down the other).
const SITES := [
	[Vector3(-STAND, 0.0, -20.0), -PI * 0.75, 1.0],
	[Vector3(STAND, 0.0, -4.0), PI * 0.75, -1.0],
	[Vector3(STAND, 0.0, -44.0), PI * 0.75, -1.0],
	[Vector3(-STAND, 0.0, 20.0), -PI * 0.75, 1.0],
	[Vector3(-STAND, 0.0, -60.0), -PI * 0.75, 1.0],
]

var _clock := 0.0
var _fire: OmniLight3D = null
var _flame: MeshInstance3D = null
var _search: Node3D = null
var _sock: Node3D = null


func rift() -> Array:
	return [Vector3(-215.0, 110.0, -390.0), 2.4]


func eye(view: String) -> Array:
	match view:
		"foot":   # from before the first revetment's mouth, off its Frame's nose toward its kit and as far back as holds the widest chassis, the rift over it: on its lead, clear of the lead's edge
			return foot_view(by(SITES[0][0], float(SITES[0][1]), float(SITES[0][2]) * 7.5, 28.5), 9.0)
		"roof":   # from a roof's height at the south-west, up the west revetments on their open flanks: the fourth near, the first past it, and across the track to the wire and its tower
			return [Vector3(-62.0, 24.0, 58.0), Vector3(-10.0, 5.0, -24.0), 60.0]
		"air":    # from high over the rear, up the whole camp to the wire and the front
			return [Vector3(64.0, 128.0, 186.0), Vector3(-6.0, 0.0, -24.0), 50.0]
		_:        # from mast height between the east revetments, across the track at the first: its Frame over its wall, the lorry park and the open ground west of it
			return [Vector3(20.0, 13.0, -27.0), Vector3(-27.0, 5.5, -20.0), 54.0]


## The hangar's mouth is its arch: a Frame goes under it where the arch is still over its shoulder.
func admits(wide: float, tall: float) -> bool:
	var half := wide * 0.5 + 1.0
	return half < HANGAR_R and sqrt(HANGAR_R * HANGAR_R - half * half) >= tall + 1.0


func build() -> void:
	_build_ground()
	_build_sites()
	_build_hangar()
	_build_dump()
	_build_tents()
	_build_post()
	_build_park()
	_build_north()
	_build_front()
	_build_lamps()
	_build_fire()
	ground.clouds()
	# The rift's own light on a place this near it: faint, from the north, casting nothing.
	var glow := DirectionalLight3D.new()
	glow.light_color = Color(0.72, 0.42, 1.0)
	glow.light_energy = 0.5 * ground.light("rift")
	glow.rotation_degrees = Vector3(-24.0, 176.0, 0.0)
	glow.shadow_enabled = false
	ground.add_child(glow)


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var earth := YardKit.skin("dirt", Color(0.94, 0.86, 0.74), 6.0)
	var scrub := YardKit.skin("scrub", Color(0.94, 0.86, 0.74), 6.0)
	var packed := YardKit.skin("gravel", Color(0.62, 0.54, 0.45), 5.0)
	var rut := YardKit.skin("gravel", Color(0.44, 0.38, 0.32), 5.0)
	b.box(Vector3(1100.0, 1.0, 1100.0), Vector3(0.0, -0.51, -80.0), earth)
	for k in range(150):   # scrub, wherever the camp has not worn it off
		var at := Vector3(rng.randf_range(-480.0, 480.0), 0.03, rng.randf_range(-560.0, 420.0))
		var size := Vector3(rng.randf_range(16.0, 46.0), 0.04, rng.randf_range(12.0, 34.0))
		if (absf(at.x) < 120.0 and at.z > WIRE_Z - 6.0 and at.z < SOUTH + 10.0) or absf(at.x) < 26.0 or absf(at.z - ROAD_Z) < 22.0:   # none in the camp or on a road
			continue
		b.box(size, at, scrub, Vector3(0.0, rng.randf() * PI, 0.0))
	b.box(Vector3(2.0 * TRACK, 0.04, SOUTH - WIRE_Z), Vector3(0.0, 0.02, (SOUTH + WIRE_Z) * 0.5), packed)   # the track
	b.box(Vector3(HANGAR_AT.x - TRACK + 2.0, 0.04, 2.0 * HANGAR_R - 2.0), Vector3((HANGAR_AT.x + TRACK) * 0.5, 0.021, HANGAR_AT.z), packed)   # its branch to the hangar's mouth
	b.box(Vector3(DUMP.x - TRACK + 2.0, 0.04, 8.0), Vector3((DUMP.x + TRACK) * 0.5 - 6.0, 0.021, DUMP.z + 10.0), packed)                      # and to the dump
	b.box(Vector3(7.0, 0.04, 520.0), Vector3(0.0, 0.0, WIRE_Z - 260.0), packed)                  # the road out to the front,
	b.box(Vector3(1100.0, 0.04, 8.0), Vector3(0.0, 0.005, ROAD_Z), packed)                       # the road along it,
	b.box(Vector3(7.0, 0.04, 360.0), Vector3(0.0, 0.0, SOUTH + 180.0), packed)                   # and the road to the rear
	for x in [-4.6, -3.4, 3.4, 4.6]:   # the tug's ruts along it
		b.box(Vector3(0.24, 0.02, SOUTH - WIRE_Z - 40.0), Vector3(x, 0.045, (SOUTH + WIRE_Z) * 0.5), rut)
	# The track's edge lights: a low lamp every few metres, blue after dark.
	var base := YardKit.skin("gate_dark")
	var z := SOUTH - 8.0
	while z > WIRE_Z + 8.0:
		for x in [-TRACK - 0.4, TRACK + 0.4]:
			b.box(Vector3(0.3, 0.08, 0.3), Vector3(x, 0.08, z), base)
			b.box(Vector3(0.2, 0.12, 0.2), Vector3(x, 0.17, z), ground.lit(Color("6aa8ff"), 3.4))
		z -= 8.8
	b.build(ground, false)


## Steel matting: what a Frame stands on here. `local` for a floor laid on the slant.
func _matting(local: bool = false) -> StandardMaterial3D:
	return YardKit.skin("badger_tread", Color(1.9, 1.85, 1.7), 2.4, 0.92, 0.0, local)


## The revetments: each a floor of matting with its marks, a wall of gabions behind it and down
## the flank its kit is not on, and a lead of packed earth out onto the track; each one's way off
## the scene (out on the slant, down the track and in at the hangar's mouth); the pad; and the
## marshals' posts, each clear of every lead.
func _build_sites() -> void:
	var b := YardKit.Batch.new()
	var packed := YardKit.skin("gravel", Color(0.62, 0.54, 0.45), 5.0)
	var room := StagingGround.SITE
	var inside := HANGAR_AT + Vector3(26.0, 0.0, 0.0)   # where a Frame stands in the hangar
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		var yaw := float(s[1])
		var kit := float(s[2])
		var entry := Vector3(0.0, 0.0, at.z + absf(at.x))
		ground.site(at, yaw, [entry, Vector3(0.0, 0.0, HANGAR_AT.z), inside], kit)
		var node := mark_site(at, yaw, str(n), Color("d8d4c8"), _matting(true), false)
		var walls := YardKit.Batch.new()
		_gabions(walls, Vector3(0.0, 0.0, room.y * 0.5 + 1.3), Vector3(room.x + 4.8, WALL_H, 2.2), true)
		_gabions(walls, Vector3(-kit * (room.x * 0.5 + 1.3), 0.0, room.y * 0.12), Vector3(2.2, WALL_H, room.y * 0.76), true)
		walls.build(node)
		var lead := entry - by(at, yaw, 0.0, room.y * 0.5)
		b.box(Vector3(room.x - 4.0, 0.04, lead.length()), by(at, yaw, 0.0, room.y * 0.5 + lead.length() * 0.5, 0.019), packed, Vector3(0.0, yaw, 0.0))
		n += 1
	b.build(ground, false)
	ground.pad(PAD, 0.0, PI / 6.0, -1.0)
	mark_pad(PAD, 0.0, Color("d8d4c8"), _matting())
	ground.post(Vector3(-TRACK - 3.5, 0.0, -27.5), Vector3(0.0, 0.0, -27.5))
	ground.post(Vector3(TRACK + 3.5, 0.0, -11.5), Vector3(0.0, 0.0, -11.5))
	ground.post(Vector3(-TRACK - 3.5, 0.0, 12.5), Vector3(0.0, 0.0, 12.5))


## Gabions standing on `at`, `size` over all: the cages, and the earth they are filled with
## showing at their heads. `local` for ones built under a node of their own, on the slant.
func _gabions(b: YardKit.Batch, at: Vector3, size: Vector3, local: bool = false) -> void:
	b.box(size, Vector3(at.x, at.y + size.y * 0.5, at.z), YardKit.skin("clydesdale_panel", Color(0.92, 0.86, 0.74), 1.4, 0.92, 0.0, local))
	b.box(Vector3(size.x - 0.3, 0.14, size.z - 0.3), Vector3(at.x, at.y + size.y + 0.05, at.z), YardKit.skin("dirt", Color(0.9, 0.82, 0.72), 3.0, 0.92, 0.0, local))


## A point in the field hangar: `v` across its mouth and up from the middle of its threshold,
## `deep` back from it.
func _in(v: Vector3, deep: float) -> Vector3:
	return by(HANGAR_AT, PI * 0.5, v.x, -deep, v.y)


## The field hangar at the rear: canvas over an arch of ribs, open to the track on a lit floor of
## matting, with benches and racks down its sides, cases at its mouth and a forklift put away.
func _build_hangar() -> void:
	var b := YardKit.Batch.new()
	var canvas := YardKit.flat(CANVAS[2])
	var rib := YardKit.skin("gate_dark")
	var yaw := PI * 0.5
	var rot := Vector3(0.0, yaw, 0.0)
	var n := 14
	var half := PI / n * 0.5
	var chord := 2.0 * HANGAR_R * sin(half)
	var mid_r := HANGAR_R * cos(half)
	for k in range(n):
		var a := PI * (k + 0.5) / n
		var up := Vector3(cos(a), sin(a), 0.0)   # out from the arch's middle
		var turn := Vector3(0.0, yaw, a - PI * 0.5)
		b.box(Vector3(chord + 0.05, 0.12, HANGAR_LONG), _in(up * mid_r, HANGAR_LONG * 0.5), canvas, turn)
		b.box(Vector3(chord + 0.1, 0.5, 0.6), _in(up * (mid_r + 0.1), 0.0), YardKit.hazard(), turn)   # the mouth's rib
		for j in range(1, 7):
			b.box(Vector3(chord + 0.05, 0.3, 0.3), _in(up * (mid_r - 0.2), j * HANGAR_LONG / 7.0), rib, turn)
	b.cyl(HANGAR_R, HANGAR_R, 0.3, 28, _in(Vector3.ZERO, HANGAR_LONG), canvas, Vector3(PI * 0.5, yaw, 0.0))   # its back, closed
	b.box(Vector3(2.0 * HANGAR_R - 2.4, 0.06, HANGAR_LONG - 1.0), _in(Vector3(0.0, 0.03, 0.0), HANGAR_LONG * 0.5), _matting(), rot)
	for a in [1.2, PI - 1.2]:   # two strips of lamps under the crown
		b.box(Vector3(0.5, 0.2, HANGAR_LONG - 5.0), _in(Vector3(cos(a), sin(a), 0.0) * (HANGAR_R - 0.5), HANGAR_LONG * 0.5), ground.inside(Color("ffe6b0"), 2.4), rot)
	for side in [-1.0, 1.0]:   # benches and racks down each side, cases either side of the mouth
		var x: float = side * (HANGAR_R - 2.6)
		for k in range(5):
			b.box(Vector3(1.0, 1.0, 4.4), _in(Vector3(x, 0.5, 0.0), 6.0 + k * 8.4), YardKit.skin("gate_plate", Color(1.2, 1.2, 1.25)), rot)
			b.box(Vector3(0.8, 2.6 + (k % 2) * 1.2, 3.0), _in(Vector3(x + side * 0.7, 1.3 + (k % 2) * 0.6, 0.0), 9.2 + k * 8.4), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)), rot)
		for k in range(3):
			b.box(Vector3(1.2, 1.0, 1.2), _in(Vector3(side * (HANGAR_R - 3.4 - (k % 2) * 0.2), 0.5 + (k >> 1) * 1.0, 0.0), 1.6 + (k % 2) * 1.3),
				YardKit.skin("clydesdale_panel", [Color(0.42, 0.46, 0.34), Color(0.75, 0.3, 0.2), Color(0.5, 0.52, 0.56)][k], 1.6), rot)
	b.build(ground)
	var lift := YardWheels.make("forklift")
	lift.position = _in(Vector3(HANGAR_R - 5.5, 0.0, 0.0), 30.0)
	lift.rotation.y = 0.4
	ground.add_child(lift)
	ground.glow_light(_in(Vector3(0.0, 9.0, 0.0), 7.0), Color("ffdca0"), 9.0 * ground.light("indoors"), 34.0)
	ground.glow_light(_in(Vector3(0.0, 9.0, 0.0), 32.0), Color("ffdca0"), 6.0 * ground.light("indoors"), 30.0)
	ground.blink(_in(Vector3(0.0, HANGAR_R + 0.7, 0.0), 0.4), Color("ff2a1a"), 2.4)


## The stores dump at the north-east: three bays of gabions open to the rear, cases and drums
## stacked in them, a net on poles over the middle one.
func _build_dump() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var olive := YardKit.skin("clydesdale_panel", Color(0.42, 0.46, 0.34), 1.6)
	var band := YardKit.flat(Color("e8b820"))
	var drum := YardKit.flat(Color("59604c"), 0.6, 0.3)
	var pole := YardKit.skin("gate_dark")
	for k in range(3):
		var mid := DUMP + Vector3((k - 1) * 15.0, 0.0, 0.0)
		_gabions(b, mid + Vector3(0.0, 0.0, -5.6), Vector3(14.4, 2.6, 2.0))
		for side in [-1.0, 1.0]:
			_gabions(b, mid + Vector3(side * 6.2, 0.0, 0.0), Vector3(2.0, 2.6, 9.2))
		if k == 2:   # drums on end, three rows
			for d in range(18):
				b.cyl(0.3, 0.3, 0.9, 10, mid + Vector3(-3.6 + (d % 6) * 0.68, 0.45, -3.6 + int(d / 6.0) * 0.68), drum)
		else:        # cases, stacked to the wall's top at the back
			for c in range(16):
				var high := 1 + (c % 4 + k) % 3
				for y in range(high):
					var at := mid + Vector3(-4.2 + (c % 4) * 2.1 + rng.randf_range(-0.1, 0.1), 0.3 + y * 0.6, -3.8 + int(c / 4.0) * 1.5)
					b.box(Vector3(1.8, 0.6, 1.0), at, olive)
					b.box(Vector3(1.84, 0.64, 0.1), at, band)
		if k == 1:   # the net
			for x in [-5.0, 5.0]:
				for z in [-4.4, 4.0]:
					b.box(Vector3(0.12, 4.2, 0.12), mid + Vector3(x, 2.1, z), pole)
			b.box(Vector3(11.4, 0.08, 9.6), mid + Vector3(0.0, 4.2, -0.2), YardKit.flat(CANVAS[2].darkened(0.25)), Vector3(0.05, 0.0, 0.0))
	b.build(ground)


## A ridge tent standing on `at`, its door in its south end: `size` its width, its ridge's height
## and its length; a lantern shows at the door of one that is `lit`.
func _tent(b: YardKit.Batch, at: Vector3, size: Vector3, tint: Color, lit: bool) -> void:
	var canvas := YardKit.flat(tint)
	var wall := size.y * 0.45
	b.box(Vector3(size.x, wall, size.z), Vector3(at.x, wall * 0.5, at.z), canvas)
	b.prism(Vector3(size.x + 0.4, size.y - wall, size.z + 0.3), Vector3(at.x, wall + (size.y - wall) * 0.5, at.z), canvas)
	var door := ground.inside(Color("ffd9a0"), 1.8) if lit else YardKit.flat(tint.darkened(0.55))
	b.box(Vector3(size.x * 0.24, size.y * 0.62, 0.06), Vector3(at.x, size.y * 0.31, at.z + size.z * 0.5 + 0.17), door)


## The tent lines at the north-west: three rows, a lantern at as many doors as the hour has lit.
func _build_tents() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var share := minf(1.0, ground.light("windows") * 2.4)
	for row in range(3):
		for col in range(6):
			var at := Vector3(-92.0 + col * 6.6 + (row % 2) * 1.4, 0.0, -116.0 - row * 10.4)
			_tent(b, at, Vector3(4.6, 2.9, 7.4), CANVAS[(row + col) % 2], rng.randf() < share)
	b.build(ground)
	ground.glow_light(Vector3(-74.0, 3.0, -110.5), Color("ffd49a"), 4.5 * ground.light("indoors"), 18.0)


## The command post: a long tent, an awning out toward the track over the map table behind a
## wall of sandbags, and two aerials over it.
func _build_post() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var bags := YardKit.sandbags()
	_tent(b, POST, Vector3(8.0, 4.2, 12.0), CANVAS[1], true)
	var table := POST + Vector3(7.2, 0.0, 1.0)
	b.box(Vector3(6.0, 0.1, 7.0), table + Vector3(0.0, 2.75, 0.0), YardKit.flat(CANVAS[0]))
	for x in [-2.8, 2.8]:
		for z in [-3.3, 3.3]:
			b.box(Vector3(0.1, 2.7, 0.1), table + Vector3(x, 1.35, z), dark)
	b.box(Vector3(2.2, 0.9, 1.4), table + Vector3(0.0, 0.45, 0.0), YardKit.skin("gate_plate"))
	b.box(Vector3(2.0, 0.05, 1.2), table + Vector3(0.0, 0.93, 0.0), ground.inside(Color("7fe0ff"), 1.7))   # the map, lit
	b.box(Vector3(8.2, 1.1, 0.7), table + Vector3(0.3, 0.55, 4.5), bags)
	b.box(Vector3(0.7, 1.1, 5.0), table + Vector3(4.05, 0.55, 2.3), bags)
	for k in range(2):   # the aerials: a mast with its spreaders
		var tall := 22.0 - k * 6.0
		var at := POST + Vector3(-6.0 + k * 5.0, 0.0, 24.0 - k * 2.0)
		b.box(Vector3(0.2, tall, 0.2), at + Vector3(0.0, tall * 0.5, 0.0), dark)
		for y in [tall - 0.6, tall - 2.6]:
			b.box(Vector3(2.2, 0.08, 0.08), at + Vector3(0.0, y, 0.0), dark)
		ground.blink(at + Vector3(0.0, tall + 0.3, 0.0), Color("ff2a1a"), 1.6 + k * 0.5, null, 0.22)
	# The windsock by the pad: its pole here, the sock its own to swing (tick).
	var pole := PAD + Vector3(-17.0, 0.0, -12.0)
	b.box(Vector3(0.14, 7.0, 0.14), pole + Vector3(0.0, 3.5, 0.0), dark)
	b.build(ground)
	ground.glow_light(table + Vector3(0.0, 2.2, 0.0), Color("bfe8ff"), 4.0 * ground.light("indoors"), 12.0)
	_sock = Node3D.new()
	var s := YardKit.Batch.new()
	for k in range(4):
		s.cyl(lerpf(0.42, 0.16, (k + 1) / 4.0), lerpf(0.42, 0.16, k / 4.0), 0.66, 8, Vector3(0.0, 0.0, 0.33 + k * 0.66),
			YardKit.flat(Color("ff6a14") if k % 2 == 0 else Color("f4f4ee")), Vector3(PI * 0.5, 0.0, 0.0))
	s.build(_sock, false)
	_sock.position = pole + Vector3(0.0, 6.9, 0.0)
	ground.add_child(_sock)


## The vehicle park west of the revetments: lorries nose to the track, drums and cases dumped by them.
func _build_park() -> void:
	for k in range(4):
		var v := YardWheels.make("lorry_tank" if k == 2 else "lorry_tilt")
		v.position = Vector3(-64.0 - (k % 2) * 0.7, 0.0, -40.0 + k * 4.6)
		v.rotation.y = -PI * 0.5
		ground.add_child(v)
	var b := YardKit.Batch.new()
	var drum := YardKit.flat(Color("59604c"), 0.6, 0.3)
	for k in range(9):
		b.cyl(0.3, 0.3, 0.9, 10, Vector3(-56.6 + (k % 3) * 0.66, 0.45, -18.4 + int(k / 3.0) * 0.66), drum)
	var tints := [Color(0.42, 0.46, 0.34), Color(0.5, 0.52, 0.56), Color(0.75, 0.3, 0.2)]
	for k in range(5):
		b.box(Vector3(1.2, 1.0, 1.2), Vector3(-56.3 - (k % 2) * 1.3, 0.5 + int(k / 3.0) * 1.0, -44.6 + (k % 3) * 1.3), YardKit.skin("clydesdale_panel", tints[k % 3], 1.6))
	b.build(ground)


## The north end: the wire's wall of gabions with its gate, the sentry's box behind sandbags, and
## the watchtower with its searchlight.
func _build_north() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var panel := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	var bags := YardKit.sandbags()
	for span in [Vector2(-460.0, -7.5), Vector2(7.5, 460.0)]:
		_gabions(b, Vector3((span.x + span.y) * 0.5, 0.0, WIRE_Z), Vector3(span.y - span.x, 1.4, 1.3))
	for x in [-7.5, 7.5]:
		b.box(Vector3(0.9, 3.6, 0.9), Vector3(x, 1.8, WIRE_Z), panel)
		b.box(Vector3(0.6, 0.4, 0.6), Vector3(x, 3.8, WIRE_Z), ground.lit(Color("fff1d0"), 3.0))
	b.box(Vector3(9.0, 0.24, 0.24), Vector3(5.0, 4.6, WIRE_Z + 1.0), YardKit.hazard(0.8), Vector3(0.0, 0.0, 1.99))   # the boom, up
	b.box(Vector3(1.7, 2.5, 1.7), Vector3(10.4, 1.25, WIRE_Z + 2.3), panel)                                           # the sentry's box
	b.prism(Vector3(2.1, 0.7, 2.1), Vector3(10.4, 2.85, WIRE_Z + 2.3), dark)
	b.box(Vector3(4.6, 1.1, 0.7), Vector3(-10.4, 0.55, WIRE_Z + 4.4), bags)                                           # a post across from it
	b.box(Vector3(0.7, 1.1, 3.4), Vector3(-12.4, 0.55, WIRE_Z + 2.6), bags)
	# The watchtower: four legs braced, a deck with a waist-high wall, a roof on posts.
	var deck := Vector3(TOWER.x, TOWER_H, TOWER.z)
	for x in [-1.9, 1.9]:
		for z in [-1.9, 1.9]:
			b.box(Vector3(0.36, TOWER_H, 0.36), Vector3(TOWER.x + x, TOWER_H * 0.5, TOWER.z + z), dark)
			b.box(Vector3(0.14, 2.6, 0.14), deck + Vector3(x * 1.16, 1.5, z * 1.16), dark)
	for y in [3.4, 8.2]:
		for k in range(4):
			var turn := k * PI * 0.5
			var out := Vector3(sin(turn), 0.0, cos(turn)) * 1.9
			b.box(Vector3(5.6, 0.16, 0.16), Vector3(TOWER.x, y, TOWER.z) + out, dark, Vector3(0.0, turn, 0.72 * (1.0 if (k + int(y)) % 2 == 0 else -1.0)))
	b.box(Vector3(5.0, 0.3, 5.0), deck, panel)
	for k in range(4):
		var turn := k * PI * 0.5
		b.box(Vector3(5.0, 1.1, 0.16), deck + Vector3(sin(turn), 0.0, cos(turn)) * 2.42 + Vector3(0.0, 0.7, 0.0), panel, Vector3(0.0, turn, 0.0))
	b.box(Vector3(5.8, 0.24, 5.8), deck + Vector3(0.0, 2.9, 0.0), dark)
	b.box(Vector3(0.08, TOWER_H, 0.6), Vector3(TOWER.x, TOWER_H * 0.5, TOWER.z + 2.14), YardKit.skin("badger_ladder"))
	b.cyl(0.46, 0.46, 0.7, 10, deck + Vector3(-1.2, 1.75, -2.5), dark, Vector3(PI * 0.5, 0.0, 0.0))                  # the searchlight
	b.cyl(0.4, 0.4, 0.06, 10, deck + Vector3(-1.2, 1.75, -2.88), ground.lit(Color("f4faff"), 4.0), Vector3(PI * 0.5, 0.0, 0.0))
	b.build(ground)
	ground.blink(deck + Vector3(0.0, 3.4, 0.0), Color("ff2a1a"), 2.0, null, 0.25)
	_build_searchlight(deck + Vector3(-1.2, 1.75, -2.95))


## The searchlight's beam and the pool it lays on the front, lit after dark: both swing with it (tick).
func _build_searchlight(at: Vector3) -> void:
	var k := ground.light("lamps")
	if k <= 0.0:
		return
	_search = Node3D.new()
	_search.position = at
	ground.add_child(_search)
	var reach := 96.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 8.0
	cone.height = reach
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var tilt := Node3D.new()
	tilt.rotation.x = -atan2(at.y, reach)
	_search.add_child(tilt)
	var beam := YardKit.part(tilt, cone, YardKit.glow(Color(0.86, 0.92, 1.0, 0.045 * k), 1.0, true), Vector3(0.0, 0.0, -reach * 0.5), false)
	beam.rotation.x = PI * 0.5
	var pool := QuadMesh.new()
	pool.size = Vector2(18.0, 46.0)
	var mat := YardKit.own(YardKit.glow(Color(0.86, 0.92, 1.0, 0.16 * k), 1.0, true))
	mat.albedo_texture = YardKit.falloff()
	var lit := YardKit.part(_search, pool, mat, Vector3(0.0, 0.2 - at.y, -reach), false)
	lit.rotation.x = -PI * 0.5
	ground.flare(_search, Vector3.ZERO, 4.0)


## What lies past the wire: shell holes, what the shelling left of the trees, a line of steel
## hedgehogs along the road, and the hills along the sky.
func _build_front() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var burnt := YardKit.flat(Color("2a2522"))
	var rust := YardKit.flat(Color("5a4034"), 0.8, 0.3)
	var scorch := YardKit.skin("dirt", Color(0.58, 0.52, 0.47), 4.0)
	var pit := YardKit.skin("dirt", Color(0.26, 0.24, 0.24), 4.0)
	for k in range(60):
		var at := Vector3(rng.randf_range(-260.0, 260.0), 0.0, rng.randf_range(-400.0, ROAD_Z - 12.0))
		var r := rng.randf_range(4.0, 12.0)
		if absf(at.x) < r + 5.0:   # the road out stays whole
			continue
		b.cyl(r, r, 0.06, 14, Vector3(at.x, 0.03, at.z), scorch)
		b.cyl(r * 0.55, r * 0.55, 0.07, 12, Vector3(at.x, 0.045, at.z), pit)
	for k in range(34):
		var at := Vector3(rng.randf_range(-230.0, 230.0), 0.0, rng.randf_range(-360.0, ROAD_Z - 8.0))
		if absf(at.x) < 8.0:
			continue
		var tall := rng.randf_range(5.0, 11.0)
		b.cyl(0.1, 0.34, tall, 6, Vector3(at.x, tall * 0.5, at.z), burnt, Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)))
		for j in range(rng.randi_range(1, 3)):
			var long := rng.randf_range(1.6, 3.6)
			var up := rng.randf_range(0.45, 0.85) * tall
			var lean := rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
			b.box(Vector3(0.16, long, 0.16), Vector3(at.x + sin(lean) * long * 0.5, up + cos(lean) * long * 0.5, at.z), burnt, Vector3(0.0, 0.0, -lean))
	var x := -200.0
	while x <= 200.0:   # the hedgehogs: three beams crossed
		if absf(x) > 9.0:
			var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0.85, ROAD_Z - 9.0 + rng.randf_range(-0.8, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(0.9, 0.0, 0.0))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, -0.8))
		x += 5.2
	ground.hills(b, 400.0, 480.0)
	b.build(ground, false)


## The lamps: a mast on its generator's trailer outside each revetment's wall and by the pad, and
## one either side of the track before the gate.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	var paint := YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4)
	var tyre := YardKit.flat(Color("121316"))
	var room := StagingGround.SITE
	var masts: Array = []   # [where, what it lights]
	for s in SITES:
		masts.append([by(s[0], float(s[1]), -float(s[2]) * (room.x * 0.5 + 4.2), -(room.y * 0.5 - 4.0)), s[0]])
	masts.append([PAD + Vector3(room.x * 0.5 + 4.0, 0.0, room.y * 0.5 - 2.0), PAD])
	masts.append([Vector3(-11.5, 0.0, WIRE_Z + 12.0), Vector3(0.0, 0.0, WIRE_Z + 12.0)])
	masts.append([Vector3(11.5, 0.0, WIRE_Z + 16.0), Vector3(0.0, 0.0, WIRE_Z + 16.0)])
	for m in masts:
		var at: Vector3 = m[0]
		var toward: Vector3 = (m[1] as Vector3) - at
		ground.lamp(b, at, toward, 15.0, maxf(3.0, toward.length() - 5.0))
		b.box(Vector3(1.5, 0.9, 2.2), Vector3(at.x, 0.8, at.z), paint)
		for z in [-0.72, 0.72]:
			b.cyl(0.32, 0.32, 1.7, 8, Vector3(at.x, 0.32, at.z + z), tyre, Vector3(0.0, 0.0, PI * 0.5))
	b.build(ground, false)


## The fire in its drum by the tent lines, and the cases round it for seats: burning whenever the
## lamps are lit.
func _build_fire() -> void:
	var b := YardKit.Batch.new()
	b.cyl(0.32, 0.3, 0.85, 10, FIRE + Vector3(0.0, 0.425, 0.0), YardKit.flat(Color("3a2a22"), 0.7, 0.4))
	for a in _seats():
		b.box(Vector3(0.55, 0.41, 0.55), FIRE + Vector3(cos(a), 0.0, sin(a)) * 1.5 + Vector3(0.0, 0.205, 0.0), YardKit.skin("clydesdale_panel", Color(0.42, 0.46, 0.34), 1.6))
	b.build(ground)
	var k := ground.light("lamps")
	if k <= 0.0:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 1.3)
	var mat := YardKit.own(YardKit.glow(Color(1.0, 0.62, 0.2, 0.9), 3.0, true))
	mat.albedo_texture = YardKit.falloff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flame = YardKit.part(ground, quad, mat, FIRE + Vector3(0.0, 1.25, 0.0), false)
	_fire = ground.glow_light(FIRE + Vector3(0.0, 1.5, 0.0), Color("ff9a48"), 3.2, 11.0)


## Where round the fire its seats stand (radians).
func _seats() -> Array:
	return [0.5, 2.6, 4.5]


func crew() -> void:
	var hands := int(ground.pace("hands"))
	var wheels := int(ground.pace("wheels"))
	var seats := _seats()
	for k in range(3 if hands > 0 else 2):   # at the fire
		var t := ground.tech("mechanic" if k < 2 else "loader", FIRE + Vector3(cos(seats[k]), 0.0, sin(seats[k])) * 1.5)
		t.stand("sit")
		t.face(FIRE)
	var sentry := ground.tech("officer", Vector3(8.6, 0.0, WIRE_Z + 2.4))                     # at the gate
	sentry.face(Vector3(0.0, 0.0, WIRE_Z + 2.4))
	var watch := ground.tech("officer", Vector3(TOWER.x + 0.6, TOWER_H + 0.15, TOWER.z - 1.4))   # and up the tower
	watch.face(Vector3(TOWER.x, TOWER_H, TOWER.z - 40.0))
	var table := POST + Vector3(7.2, 0.0, 1.0)
	var plotter := ground.tech("officer", table + Vector3(0.2, 0.0, 1.3))                     # over the map
	plotter.stand("slate")
	plotter.face(table)
	var mouth := HANGAR_AT + Vector3(-3.0, 0.0, HANGAR_R - 3.0)
	if hands >= 1:
		var chief := ground.tech("officer", table + Vector3(-1.75, 0.0, -0.2))
		chief.stand("point")
		chief.face(table)
		ground.pair(mouth)                                                                     # in the hangar's mouth
		ground.walker("loader", Vector3(-66.0, 0.0, -104.0), [Vector3(-66.0, 0.0, -112.0), Vector3(-52.0, 0.0, -102.0), Vector3(-52.0, 0.0, -84.0)])   # between the tent lines and the post
		# One crossing the track from the command post to the dump and back.
		var across: Array = [Vector3(-9.5, 0.0, -98.0), Vector3(9.5, 0.0, -96.0), DUMP + Vector3(-12.0, 0.0, 8.0), Vector3(9.5, 0.0, -96.0), Vector3(-9.5, 0.0, -98.0), table + Vector3(5.5, 0.0, -6.0)]
		ground.walker("mechanic", table + Vector3(5.5, 0.0, -6.0), across)
	if hands >= 2:   # stores carried from the lorries to the dump beside them, and more of the crew about
		for k in range(2):
			var x := -57.4 + k * 0.5
			ground.porter([Vector3(x - 3.0, 0.0, -38.0 + k * 4.6), Vector3(x, 0.0, -32.0 + k), Vector3(x, 0.0, -20.4 + k * 1.2)])
		ground.pair(Vector3(-72.0, 0.0, -108.6), ["loader", "mechanic"])                       # at the tent lines
		ground.pair(Vector3(-TRACK - 6.0, 0.0, 57.0), ["officer", "mechanic"])                 # by the pad, clear of the bowser's turn
		ground.walker("officer", Vector3(-9.5, 0.0, -112.0), [Vector3(-9.5, 0.0, WIRE_Z + 8.0), Vector3(-9.5, 0.0, -100.0)])   # down the track's side to the gate
		ground.walker("loader", Vector3(9.5, 0.0, 74.0), [Vector3(-9.5, 0.0, 74.0), Vector3(-TRACK - 10.0, 0.0, 78.0), Vector3(-9.5, 0.0, 74.0), Vector3(9.5, 0.0, 74.0), Vector3(TRACK + 10.0, 0.0, 72.0), Vector3(9.5, 0.0, 74.0)])   # and one more across it and back, between the pad and the hangar, south of the bowser's turn, turning off the way to the hangar
		ground.pair(DUMP + Vector3(-7.5, 0.0, 7.0), ["loader", "officer"])                     # at the dump
		var before := HANGAR_AT + Vector3(-9.0, 0.0, 0.0)
		ground.walker("mechanic", before + Vector3(0.0, 0.0, 11.0), [before - Vector3(0.0, 0.0, HANGAR_R + 1.0), before + Vector3(0.0, 0.0, HANGAR_R + 1.0)])   # across before the hangar's mouth, turning off its way
	var edges := [Vector3(TRACK - 3.0, 0.0, PAD.z - 34.0), Vector3(TRACK - 3.0, 0.0, WIRE_Z + 20.0), Vector3(-TRACK + 3.0, 0.0, WIRE_Z + 20.0), Vector3(-TRACK + 3.0, 0.0, PAD.z - 34.0)]
	if wheels >= 1:   # a tug's train, up one side of the track and down the other, short of where the lorries come up it
		ground.drive(ground.motor("tug"), edges, 3.0, Vector2(3.0, 9.0), [YardWheels.make("trailer_drums"), YardWheels.make("trailer_crates")])
	if wheels >= 2:
		ground.drive(ground.motor("tug"), edges, 2.6, Vector2(4.0, 10.0), [YardWheels.make("trailer_crates")], 2)
		# A lorry up the road from the rear to the hangar's apron, short of the crew crossing its mouth, and back; and a bowser out to the pad,
		# far enough across the track that it turns at its end clear of the lorry.
		ground.drive(YardWheels.make("lorry_tilt"), [Vector3(TRACK - 4.0, 0.0, SOUTH + 150.0), Vector3(TRACK - 4.0, 0.0, HANGAR_AT.z + 12.0), Vector3(HANGAR_AT.x - 15.0, 0.0, HANGAR_AT.z + 9.0), Vector3(TRACK - 4.0, 0.0, HANGAR_AT.z + 6.0)], 3.2, Vector2(8.0, 22.0), [], 1)
		ground.drive(ground.motor("lorry_tank"), [Vector3(-TRACK + 3.0, 0.0, SOUTH - 4.0), Vector3(-TRACK + 3.0, 0.0, PAD.z - 22.0), Vector3(-TRACK - 3.0, 0.0, PAD.z - 19.0), Vector3(-TRACK + 3.0, 0.0, PAD.z - 16.0)], 2.6, Vector2(10.0, 26.0))
	# The convoy on the road past the wire: east along the near side, a wait out of sight, and back
	# along the far side; the busier the place, the shorter the wait.
	var lead := YardWheels.make("lorry_tilt")
	var column: Array = [YardWheels.make("lorry_tilt"), YardWheels.make("lorry_tank"), YardWheels.make("lorry_tilt")]
	for v in [lead] + column:
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
	var gap: Vector2 = [Vector2(40.0, 90.0), Vector2(14.0, 36.0), Vector2(4.0, 14.0)][wheels]
	ground.drive(lead, [Vector3(-520.0, 0.0, ROAD_Z + 1.9), Vector3(520.0, 0.0, ROAD_Z + 1.9), Vector3(520.0, 0.0, ROAD_Z - 1.9), Vector3(-520.0, 0.0, ROAD_Z - 1.9)],
		CONVOY_SPEED, gap, column, 0, 13.0)


func tick(delta: float) -> void:
	_clock += delta
	if _fire != null:
		var f := 0.7 + 0.2 * sin(_clock * 11.0) + 0.1 * sin(_clock * 23.7 + 1.3)
		_fire.light_energy = 3.2 * f
		_flame.scale = Vector3(0.8 + 0.3 * f, 0.7 + 0.6 * f, 1.0)
	if _search != null:
		_search.rotation.y = 0.2 + 0.75 * sin(_clock * 0.22)
	if _sock != null:
		_sock.rotation = Vector3(0.2 + 0.07 * sin(_clock * 1.7), -2.3 + 0.3 * sin(_clock * 0.5) + 0.08 * sin(_clock * 2.9), 0.0)
