class_name StagingCamp
extends StagingSet

## The camp by a front, seen from a mast at its south end: packed earth for lanes with steel
## matting under each stop, revetments of gabions along both fronts, a fabric maintenance shelter
## open to the west lane, the tent lines and a fire at the north-east, the command post and the
## vehicle park at the north-west, and the wire across the north end with its gate and its
## watchtower. Past the wire the road runs along the front, with the ground beyond it shelled bare
## and the rift standing large over it. The Frames work round between the revetments and a hold
## before the gate; a convoy passes on the road, the tower's searchlight sweeps the front after
## dark, and the crew sit at the fire, stand over the map table, carry from the lorries and run a
## tug's train up the middle.

const FRONT := 16.5          # the fronts, either side of the lanes
const LANE := 4.4
const BAY := 10.9
const SOUTH := 34.0
const NORTH := -60.0
const TURN := 8.0
const BERM := 17.6           # a revetment's wall, its face to the lanes
const WIRE_Z := -103.0       # the perimeter's line
const ROAD_Z := -118.0       # the road past it, east and west along the front
const SHELTER_Z := -15.5     # the maintenance shelter's middle along the lanes
const SHELTER_R := 11.5      # its arch's radius
const SHELTER_LONG := 26.0   # how far back from its mouth it runs
const FIRE := Vector3(13.5, 0.0, -69.5)
const POST := Vector3(-28.5, 0.0, -71.0)     # the command tent's middle
const TOWER := Vector3(17.5, 0.0, -99.5)     # the watchtower's foot
const TOWER_H := 13.0        # its deck
const CONVOY_SPEED := 9.0    # metres a second along the road
const CANVAS := [Color("857f60"), Color("767a58"), Color("6a6f52")]

var _clock := 0.0
var _fire: OmniLight3D = null
var _flame: MeshInstance3D = null
var _search: Node3D = null
var _sock: Node3D = null


func measures() -> Dictionary:
	return {"lane": LANE, "bay": BAY, "front": FRONT, "south": SOUTH, "north": NORTH, "turn": TURN}


func rift() -> Array:
	return [Vector3(-20.0, 74.0, -372.0), 1.8]


func build() -> void:
	_build_ground()
	_build_revetments()
	_build_shelter()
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
	b.box(Vector3(640.0, 1.0, 700.0), Vector3(0.0, -0.51, -250.0), earth)
	for k in range(52):   # scrub, wherever the camp has not worn it off
		var at := Vector3(rng.randf_range(-290.0, 290.0), 0.03, rng.randf_range(-300.0, 24.0))
		var size := Vector3(rng.randf_range(16.0, 46.0), 0.04, rng.randf_range(12.0, 34.0))
		if (absf(at.x) < 64.0 and at.z > WIRE_Z - 6.0) or absf(at.x) < 26.0 or absf(at.z - ROAD_Z) < 22.0:   # none in the camp or on a road
			continue
		b.box(size, at, scrub, Vector3(0.0, rng.randf() * PI, 0.0))
	var run := SOUTH - NORTH + 2.0 * TURN + 8.0
	var mid := (SOUTH + NORTH) * 0.5
	b.box(Vector3(17.2, 0.04, run), Vector3(0.0, 0.02, mid), packed)                         # the two lanes, one strip of packed earth
	b.box(Vector3(18.4, 0.04, 2.0 * TURN + 6.0), Vector3(0.0, 0.02, NORTH - TURN), packed)
	b.box(Vector3(22.0, 0.05, 22.0), Vector3(0.0, 0.025, NORTH - 24.0), _matting())          # the hold before the gate
	b.box(Vector3(7.0, 0.04, 330.0), Vector3(0.0, 0.0, WIRE_Z - 165.0), packed)              # the road out to the front
	b.box(Vector3(640.0, 0.04, 8.0), Vector3(0.0, 0.005, ROAD_Z), packed)                    # and the road along it
	for x in [-1.38, -0.42, 0.42, 1.38]:   # the tug's ruts up the middle
		b.box(Vector3(0.24, 0.02, SOUTH - NORTH - 22.0), Vector3(x, 0.045, mid), rut)
	# The middle's lights: a low lamp every few metres, blue after dark.
	var base := YardKit.skin("gate_dark")
	var z := SOUTH - 6.0
	while z > NORTH + 6.0:
		b.box(Vector3(0.3, 0.08, 0.3), Vector3(0.0, 0.08, z), base)
		b.box(Vector3(0.2, 0.12, 0.2), Vector3(0.0, 0.17, z), ground.lit(Color("6aa8ff"), 3.4))
		z -= 4.4
	b.build(ground, false)


## Steel matting: what a stop stands on.
func _matting() -> StandardMaterial3D:
	return YardKit.skin("badger_tread", Color(1.9, 1.85, 1.7), 2.4)


func stops() -> void:
	var b := YardKit.Batch.new()
	var n := 1
	for z in [6.0, -20.0, -46.0]:   # the east revetments, north up the lane
		ground.lay_by(1.0, z)
		b.box(Vector3(9.6, 0.05, 17.4), Vector3(BAY, 0.02, z), _matting())
		paint_bay(b, Vector3(BAY, 0.0, z), -1.0, str(n), Color("d8d4c8"))
		n += 1
	ground.hold()
	for z in [-47.0, -19.0, 5.0]:   # the west side's, south down it: the middle one before the shelter
		ground.lay_by(-1.0, z)
		b.box(Vector3(9.6, 0.05, 17.4), Vector3(-BAY, 0.02, z), _matting())
		paint_bay(b, Vector3(-BAY, 0.0, z), 1.0, str(n), Color("d8d4c8"))
		n += 1
	b.build(ground, false)


## The revetments: a wall of gabions behind each front, two courses high, with a stub out toward
## the lanes between one stop and the next; the west wall breaks for the shelter's mouth.
func _build_revetments() -> void:
	var b := YardKit.Batch.new()
	for wall in [[1.0, -63.0, 18.0], [-1.0, -54.5, -28.5], [-1.0, -2.5, 21.5]]:
		var side := float(wall[0])
		var z0 := float(wall[1])
		var z1 := float(wall[2])
		_gabions(b, Vector3(side * (BERM + 1.1), 0.0, (z0 + z1) * 0.5), Vector3(2.2, 2.8, z1 - z0))
	for stub in [[1.0, 18.0], [1.0, -11.5], [1.0, -37.5], [1.0, -63.0], [-1.0, -54.5], [-1.0, -28.5], [-1.0, -2.5], [-1.0, 21.5]]:
		_gabions(b, Vector3(float(stub[0]) * (BERM - 1.0), 0.0, float(stub[1])), Vector3(2.0, 2.8, 2.2))
	b.build(ground)


## Gabions standing on `at`, `size` over all: the cages, and the earth they are filled with
## showing at their heads.
func _gabions(b: YardKit.Batch, at: Vector3, size: Vector3) -> void:
	b.box(size, Vector3(at.x, at.y + size.y * 0.5, at.z), YardKit.skin("clydesdale_panel", Color(0.92, 0.86, 0.74), 1.4))
	b.box(Vector3(size.x - 0.3, 0.14, size.z - 0.3), Vector3(at.x, at.y + size.y + 0.05, at.z), YardKit.skin("dirt", Color(0.9, 0.82, 0.72), 3.0))


## The maintenance shelter on the west: canvas over an arch of ribs, open to the lanes on a lit
## floor of matting, with benches down its sides, cases at its mouth and a forklift put away.
func _build_shelter() -> void:
	var b := YardKit.Batch.new()
	var canvas := YardKit.flat(CANVAS[2])
	var rib := YardKit.skin("gate_dark")
	var x0 := -BERM
	var xc := x0 - SHELTER_LONG * 0.5
	var n := 12
	var half := PI / n * 0.5
	var chord := 2.0 * SHELTER_R * sin(half)
	var mid_r := SHELTER_R * cos(half)
	for k in range(n):
		var a := PI * (k + 0.5) / n
		var up := Vector3(0.0, sin(a), cos(a))   # out from the arch's middle
		var turn := Vector3(PI * 0.5 - a, 0.0, 0.0)
		b.box(Vector3(SHELTER_LONG, 0.12, chord + 0.05), Vector3(xc, 0.0, SHELTER_Z) + up * mid_r, canvas, turn)
		b.box(Vector3(0.5, 0.4, chord + 0.1), Vector3(x0 + 0.1, 0.0, SHELTER_Z) + up * (mid_r + 0.1), YardKit.hazard(), turn)   # the mouth's rib
		for j in range(1, 5):
			b.box(Vector3(0.3, 0.3, chord + 0.05), Vector3(x0 - j * 6.3, 0.0, SHELTER_Z) + up * (mid_r - 0.2), rib, turn)
	b.cyl(SHELTER_R, SHELTER_R, 0.3, 24, Vector3(x0 - SHELTER_LONG, 0.0, SHELTER_Z), canvas, Vector3(0.0, 0.0, PI * 0.5))   # its back, closed
	b.box(Vector3(SHELTER_LONG - 1.0, 0.06, 2.0 * SHELTER_R - 2.4), Vector3(xc, 0.03, SHELTER_Z), _matting())
	for a in [1.2, PI - 1.2]:   # two strips of lamps under the crown
		b.box(Vector3(SHELTER_LONG - 5.0, 0.2, 0.5), Vector3(xc, (SHELTER_R - 0.5) * sin(a), SHELTER_Z + (SHELTER_R - 0.5) * cos(a)), ground.inside(Color("ffe6b0"), 2.4))
	for side in [-1.0, 1.0]:   # benches and racks down each side, cases either side of the mouth
		var z: float = SHELTER_Z + side * (SHELTER_R - 2.6)
		for k in range(3):
			b.box(Vector3(4.4, 1.0, 1.0), Vector3(x0 - 6.0 - k * 6.4, 0.5, z), YardKit.skin("gate_plate", Color(1.2, 1.2, 1.25)))
			b.box(Vector3(3.0, 2.6 + (k % 2) * 1.2, 0.8), Vector3(x0 - 9.2 - k * 6.4, 1.3 + (k % 2) * 0.6, z + side * 0.7), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)))
		for k in range(3):
			b.box(Vector3(1.2, 1.0, 1.2), Vector3(x0 - 1.6 - (k % 2) * 1.3, 0.5 + (k >> 1) * 1.0, SHELTER_Z + side * (SHELTER_R - 3.4 - (k % 2) * 0.2)),
				YardKit.skin("clydesdale_panel", [Color(0.42, 0.46, 0.34), Color(0.75, 0.3, 0.2), Color(0.5, 0.52, 0.56)][k], 1.6))
	b.build(ground)
	var lift := YardWheels.make("forklift")
	lift.position = Vector3(x0 - 15.0, 0.0, SHELTER_Z + 4.5)
	lift.rotation.y = -PI * 0.5 - 0.3
	ground.add_child(lift)
	ground.glow_light(Vector3(x0 - 5.0, 7.0, SHELTER_Z), Color("ffdca0"), 9.0 * ground.light("indoors"), 26.0)
	ground.blink(Vector3(x0 - 0.4, SHELTER_R + 0.7, SHELTER_Z), Color("ff2a1a"), 2.4)


## A ridge tent standing on `at`, its door in its south end: `size` its width, its ridge's height
## and its length; a lantern shows at the door of one that is `lit`.
func _tent(b: YardKit.Batch, at: Vector3, size: Vector3, tint: Color, lit: bool) -> void:
	var canvas := YardKit.flat(tint)
	var wall := size.y * 0.45
	b.box(Vector3(size.x, wall, size.z), Vector3(at.x, wall * 0.5, at.z), canvas)
	b.prism(Vector3(size.x + 0.4, size.y - wall, size.z + 0.3), Vector3(at.x, wall + (size.y - wall) * 0.5, at.z), canvas)
	var door := ground.inside(Color("ffd9a0"), 1.8) if lit else YardKit.flat(tint.darkened(0.55))
	b.box(Vector3(size.x * 0.24, size.y * 0.62, 0.06), Vector3(at.x, size.y * 0.31, at.z + size.z * 0.5 + 0.17), door)


## The tent lines at the north-east: three rows, a lantern at as many doors as the hour has lit.
func _build_tents() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var share := minf(1.0, ground.light("windows") * 2.4)
	for row in range(3):
		for col in range(5):
			var at := Vector3(23.6 + col * 6.6 + (row % 2) * 1.4, 0.0, -70.0 - row * 10.4)
			_tent(b, at, Vector3(4.6, 2.9, 7.4), CANVAS[(row + col) % 2], rng.randf() < share)
	b.build(ground)
	ground.glow_light(Vector3(29.0, 3.0, -64.5), Color("ffd49a"), 4.5 * ground.light("indoors"), 18.0)


## The command post at the north-west: a long tent, an awning out toward the lanes over the map
## table behind a wall of sandbags, two aerials over it and the windsock by it.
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
		var tall := 18.0 - k * 5.0
		var at := POST + Vector3(-2.0 + k * 5.0, 0.0, -8.0 - k * 2.0)
		b.box(Vector3(0.2, tall, 0.2), at + Vector3(0.0, tall * 0.5, 0.0), dark)
		for y in [tall - 0.6, tall - 2.6]:
			b.box(Vector3(2.2, 0.08, 0.08), at + Vector3(0.0, y, 0.0), dark)
		ground.blink(at + Vector3(0.0, tall + 0.3, 0.0), Color("ff2a1a"), 1.6 + k * 0.5, null, 0.22)
	# The windsock: its pole here, the sock its own to swing (tick).
	var pole := Vector3(-12.6, 0.0, NORTH - 9.0)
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


## The vehicle park past the command post: lorries nose to the lanes, drums and cases dumped by them.
func _build_park() -> void:
	for k in range(4):
		var v := YardWheels.make("lorry_tank" if k == 2 else "lorry_tilt")
		v.position = Vector3(-27.0 - (k % 2) * 0.7, 0.0, -84.0 - k * 4.3)
		v.rotation.y = -PI * 0.5
		ground.add_child(v)
	var b := YardKit.Batch.new()
	var drum := YardKit.flat(Color("59604c"), 0.6, 0.3)
	for k in range(9):
		b.cyl(0.3, 0.3, 0.9, 10, Vector3(-19.6 + (k % 3) * 0.66, 0.45, -96.4 - int(k / 3.0) * 0.66), drum)
	var tints := [Color(0.42, 0.46, 0.34), Color(0.5, 0.52, 0.56), Color(0.75, 0.3, 0.2)]
	for k in range(5):
		b.box(Vector3(1.2, 1.0, 1.2), Vector3(-19.3 - (k % 2) * 1.3, 0.5 + int(k / 3.0) * 1.0, -80.6 - (k % 3) * 1.3), YardKit.skin("clydesdale_panel", tints[k % 3], 1.6))
	b.build(ground)


## The north end: the wire's wall of gabions with its gate, the sentry's box behind sandbags, and
## the watchtower with its searchlight.
func _build_north() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var panel := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	var bags := YardKit.sandbags()
	for span in [Vector2(-300.0, -7.5), Vector2(7.5, 300.0)]:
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
	for k in range(44):
		var at := Vector3(rng.randf_range(-200.0, 200.0), 0.0, rng.randf_range(-320.0, ROAD_Z - 12.0))
		var r := rng.randf_range(4.0, 12.0)
		if absf(at.x) < r + 5.0:   # the road out stays whole
			continue
		b.cyl(r, r, 0.06, 14, Vector3(at.x, 0.03, at.z), scorch)
		b.cyl(r * 0.55, r * 0.55, 0.07, 12, Vector3(at.x, 0.045, at.z), pit)
	for k in range(26):
		var at := Vector3(rng.randf_range(-180.0, 180.0), 0.0, rng.randf_range(-290.0, ROAD_Z - 8.0))
		if absf(at.x) < 8.0:
			continue
		var tall := rng.randf_range(5.0, 11.0)
		b.cyl(0.1, 0.34, tall, 6, Vector3(at.x, tall * 0.5, at.z), burnt, Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)))
		for j in range(rng.randi_range(1, 3)):
			var long := rng.randf_range(1.6, 3.6)
			var up := rng.randf_range(0.45, 0.85) * tall
			var lean := rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
			b.box(Vector3(0.16, long, 0.16), Vector3(at.x + sin(lean) * long * 0.5, up + cos(lean) * long * 0.5, at.z), burnt, Vector3(0.0, 0.0, -lean))
	var x := -150.0
	while x <= 150.0:   # the hedgehogs: three beams crossed
		if absf(x) > 9.0:
			var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0.85, ROAD_Z - 9.0 + rng.randf_range(-0.8, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(0.9, 0.0, 0.0))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, -0.8))
		x += 5.2
	ground.hills(b, -330.0, -440.0)
	b.build(ground, false)


## The lamps: a mast on its generator's trailer beside each stop and either side of the hold.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	var paint := YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4)
	var tyre := YardKit.flat(Color("121316"))
	for at in [Vector3(BERM - 0.9, 0.0, 14.0), Vector3(BERM - 0.9, 0.0, -9.3), Vector3(BERM - 0.9, 0.0, -35.3),
			Vector3(-BERM + 0.9, 0.0, 19.3), Vector3(-BERM + 0.9, 0.0, -4.7), Vector3(-BERM + 0.9, 0.0, -30.7),
			Vector3(-11.5, 0.0, NORTH - 22.0), Vector3(11.5, 0.0, NORTH - 26.0)]:
		ground.lamp(b, at, -signf(at.x), 13.0, 5.0)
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
	if hands > 0:
		var chief := ground.tech("officer", table + Vector3(-1.75, 0.0, -0.2))
		chief.stand("point")
		chief.face(table)
		ground.pair(Vector3(-BERM - 1.6, 0.0, SHELTER_Z + 6.5))                               # in the shelter's mouth
		var x := FRONT - 1.6
		ground.walker("loader", Vector3(x, 0.0, -30.0), [Vector3(x, 0.0, -58.0), Vector3(x, 0.0, 14.0)])   # along the east revetments
	if hands >= 2:   # stores carried down the west front, from the lorries to the shelter
		for k in range(2):
			var x := -FRONT + 1.4 + k * 0.4
			ground.porter([Vector3(x - 2.6, 0.0, -80.0 - k * 1.3), Vector3(x, 0.0, -72.0 - k), Vector3(x, 0.0, -25.4 + k * 1.2), Vector3(-BERM - 2.4 - k * 0.8, 0.0, -22.0 + k * 1.4)])
		ground.pair(Vector3(21.0, 0.0, -66.6), ["loader", "mechanic"])                         # and two at the tent lines
	var middle := [Vector3(0.9, 0.0, SOUTH - 9.0), Vector3(0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, SOUTH - 9.0)]
	if wheels >= 1:
		ground.drive(ground.motor("tug"), middle, 3.0, Vector2(3.0, 9.0), [YardWheels.make("trailer_drums"), YardWheels.make("trailer_crates")])
	if wheels >= 2:
		ground.drive(ground.motor("tug"), middle, 2.6, Vector2(4.0, 10.0), [YardWheels.make("trailer_crates")], 2)
	# The convoy on the road past the wire: east along the near side, a wait out of sight, and back
	# along the far side; the busier the place, the shorter the wait.
	var lead := YardWheels.make("lorry_tilt")
	var column: Array = [YardWheels.make("lorry_tilt"), YardWheels.make("lorry_tank"), YardWheels.make("lorry_tilt")]
	for v in [lead] + column:
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
	var gap: Vector2 = [Vector2(40.0, 90.0), Vector2(14.0, 36.0), Vector2(4.0, 14.0)][wheels]
	ground.drive(lead, [Vector3(-330.0, 0.0, ROAD_Z + 1.9), Vector3(330.0, 0.0, ROAD_Z + 1.9), Vector3(330.0, 0.0, ROAD_Z - 1.9), Vector3(-330.0, 0.0, ROAD_Z - 1.9)],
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
