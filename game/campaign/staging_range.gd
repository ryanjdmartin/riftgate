class_name StagingRange
extends StagingSet

## The range under the wall: where the Frames are taken between operations to check their weapons
## by firing them (Ryan, 13 December: "weapons checks"; 15 December, of every setting: "These
## aren't forward deployment bases, these are permanent, built-up military installations built for
## rapid defense to the wall and gate"). It is a plated yard inside its city, the city's towers
## hard against its perimeter on three sides: it lies at the city's edge, under the city's wall. The firing line runs
## east and west with the Frames on it side by side, each on its firing point facing north up its
## own lane, plated baffles between the lanes at its front and a blast wall down either side of
## them. Up the lanes stand what they fire at, nearest first, every one a hologram with a Sprite's picture on it, which flickers and winks out
## when hit and is thrown again: panels thrown up from projectors, larger ones thrown down from
## gantries, a running target on its sled along a guide beam across every lane, and solid forms
## of light the size of a block of armour; and behind them all the butts, a stepped backstop of
## plate that takes the rounds, the range's own wall behind it. Past that wall lies the cleared
## ground at the city's edge, and over it, far larger than anything here, the city's wall.
## Behind the line runs the road the Frames leave by, west into the range's hall. Off the line's
## east end stand range control's stand, its officers watching the lanes with a medics' pod and a
## tender by them, the work stand that a person's lens looks from, and the control tower behind
## them all; the magazine and its haulers lie south-east of the line, the pad south of it, and the
## operations block and the crew's quarters south-west, with the way in from the perimeter's gate
## past them. Tugs run cases along the road from the magazine, the Frames fire in strings with
## their loaders carrying between and their smoke drifting off the line, the running target
## runs, the city's line passes on its viaduct along the west side into its station under the
## wall, and the city's pods go by on the street outside the gate.

const LANE := 28.0           # a lane's width: one firing point's middle from the next's
const FRONT := 14.0          # the line's front, from the firing points' middles (StagingGround.SITE's half)
const REAR_Z := 36.0         # the road behind the line, from the hall to the magazine
const NEAR_Z := -40.0        # up the lanes: the pop-ups,
const MID_Z := -70.0         # the plates,
const RUN_Z := -98.0         # the running target's beam,
const FAR_Z := -124.0        # the blocks,
const BUTTS_Z := -148.0      # and the butts' face behind them all
const BUTTS := Vector3(5.0 * LANE + 44.0, 12.0, 22.0)   # the butts' length, their top and their depth, back to the wall
const WALL_Z := -178.0       # the range's own wall's line, behind the butts
const CITY_WALL_Z := -470.0  # the city's wall, past the cleared ground
const CITY_WALL_M := 1.5     # metres a unit of the Arsenal's wall's model there: a length of it 93 m long and 111 m high
const SIDE_X := 2.5 * LANE + 8.0   # the blast walls down the lanes' sides, from the range's middle,
const SIDE_H := 11.0         # and their top
const EDGE := Rect2(-206.0, -172.0, 402.0, 348.0)   # the installation inside its perimeter, the wall its north side
const GATE := Vector3(-190.0, 0.0, EDGE.end.y)       # the perimeter's gate, onto the street south of it
const STREET_Z := EDGE.end.y + 11.0                  # that street's middle
const VIADUCT_X := EDGE.position.x - 12.0            # the city's line, on its viaduct over the street west of the perimeter,
const VIADUCT_Y := 18.0      # its deck,
const VIADUCT_END := Vector2(-152.0, 520.0)          # and where it runs from and to: its station under the wall, and out of sight south
const METRO_SPEED := 15.0
const HALL_AT := Vector3(-112.0, 0.0, REAR_Z)   # the hall's door: the middle of its threshold, facing east down the road
const HALL := Vector3(40.0, 22.0, 54.0)         # its front's width, its roof and how far back from its door it runs
const HALL_DOOR := Vector2(30.0, 16.0)          # its door, across and up,
const HALL_CHAMFER := 3.0                       # and how far in and down its top corners are cut off
const TOWER_AT := Vector3(112.0, 0.0, 22.0)       # the control tower's foot, off the line's east end behind it
const TOWER_H := 22.0        # its cab's floor
const AMMO := Vector3(112.0, 0.0, 74.0)           # the magazine's middle
const PAD := Vector3(24.0, 0.0, 140.0)
const OPS := Vector3(-62.0, 0.0, 97.0)            # the operations block's middle
const CONTROL := Vector3(80.0, 0.0, 7.0)          # range control's stand, off the first firing point's east side, clear of the way there from the lens
const RUN_SPAN := 66.0       # how far either way of the middle the running target runs, between the blast walls
const RUN_SPEED := 5.0       # metres a second it runs at
const TRACER_SPEED := 240.0  # metres a second a tracer crosses the ground at: slower than a round, to be seen
const STREAK := 14.0         # a tracer's length

## The firing points, in the order the eye should find a Frame on them: the east end's first, which
## every view is taken of, so that the line runs on from it into each picture's depth, then the next
## west, and on. Each faces north up its lane, its crew's kit on its right, but the first's on its left,
## toward the rest of the line, so that the east end is open to the eye; and it stands east of its
## lane's middle, so that those who come out to its kit's side are clear of the next Frame's way off.
const SITES := [
	[Vector3(2.0 * LANE + 4.0, 0.0, 0.0), 0.0, -1.0],
	[Vector3(LANE, 0.0, 0.0), 0.0, 1.0],
	[Vector3(0.0, 0.0, 0.0), 0.0, 1.0],
	[Vector3(-LANE, 0.0, 0.0), 0.0, 1.0],
	[Vector3(-2.0 * LANE, 0.0, 0.0), 0.0, 1.0],
]
const MAST := Vector3(86.0, 0.0, -34.0)    # the lamp mast at the east blast wall's near end, out past the line, lighting the near lanes
const FOOT := Vector3(90.0, 0.0, 18.0)     # the work stand that a person's lens stands on: off the line's east end behind range control's stand, clear of the road and of every Frame's way off

var _clock := 0.0
var _draw := RandomNumberGenerator.new()   # which Sprite each hologram shows
var _targets: Array = []     # each {"kind": "popup", "plate" or "block", "lane", "node": what moves when it is hit, "at": where a round is aimed, "down": seconds it stays out once hit}
var _runner: Node3D = null   # the running target
var _run := {"x": -RUN_SPAN, "way": 1.0, "wait": 0.0}
var _shots: Array = []       # each {"mesh", "from", "to", "kind", "t", "flight", "aim", "colour"}
var _bursts: Array = []      # each {"mesh", "mat", "t", "life", "size", "rise", "glow"}
var _pools := {"streak": [], "beam": [], "shell": [], "flash": [], "dust": []}
var _muzzle_light: OmniLight3D = null
var _hit_light: OmniLight3D = null
var fired := 0               # rounds fired down the lanes since the scene began, and landed
var landed := 0


func jobs() -> Array:
	return ["fire"]


## The lens draws as far as the city's wall runs.
func far() -> float:
	return 1700.0


## A scar in the west, over the hall down the line from its east end, one in the north-west
## over the wall, and one high in the south-west over the city.
func scars() -> Array:
	return [[deg_to_rad(-83.0), deg_to_rad(30.0), 1.0], [deg_to_rad(-42.0), deg_to_rad(20.0), 1.1], [deg_to_rad(-135.0), deg_to_rad(48.0), 0.9]]


func eye(view: String) -> Array:
	match view:
		"foot":   # from the work stand off the line's east end, past range control's stand at the first Frame's flank and on down the line behind it to the hall and the city past it; the crew who come out to it keep behind the line
			return foot_view(FOOT, Vector2(0.0, 5.0), FOOT_FILL.x, KIT_ROOM, -1.0)
		"roof":   # from the control tower's balcony at the line's east end, down the line: the first Frame near and the rest on past it as they fire, their lanes off to the right up to the butts and the wall
			return [Vector3(TOWER_AT.x - 3.7, TOWER_H + 1.9, TOWER_AT.z - 1.0), Vector3(30.0, 0.0, -22.0), 58.0]
		"air":    # from high over the magazine, across the whole range to the butts, the wall and what lies outside it
			return [Vector3(150.0, 128.0, 118.0), Vector3(18.0, 0.0, -28.0), 52.0]
		_:        # from the lamp mast out past the line at the east blast wall's end, back at the line: the first Frame's front near and the rest on past it as they fire, the road behind and the city over it
			return [MAST + Vector3(0.6, 13.0, 1.2), Vector3(26.2, 0.0, 9.5), 58.0]


## The hall's door is cut off at its top corners: a Frame goes through where the cut is still
## over its shoulder.
func admits(wide: float, tall: float) -> bool:
	var half := wide * 0.5 + 1.0
	return half < HALL_DOOR.x * 0.5 and HALL_DOOR.y - maxf(0.0, half - (HALL_DOOR.x * 0.5 - HALL_CHAMFER)) >= tall + 1.0


func build() -> void:
	_build_ground()
	_build_sites()
	_build_lanes()
	_build_targets()
	_build_butts()
	_build_hall()
	_build_tower()
	_build_control()
	_build_magazine()
	_build_quarters()
	_build_stores()
	_build_perimeter()
	_build_city()
	_build_viaduct()
	_build_lamps()
	_build_shot_lights()
	ground.clouds()


## The lane a firing point stands at the head of.
func _lane_of(site: Dictionary) -> int:
	return int(round((site["at"] as Vector3).x / LANE))


## The plate everything military here is built of, the dark trim on it and the paving under it.
func _plate(tint: Color = Color(0.86, 0.88, 0.92)) -> StandardMaterial3D:
	return YardKit.skin("gate_plate", tint)


func _paving(k: float, local: bool = false) -> StandardMaterial3D:
	return YardKit.skin("concrete", Color(k, k, k * 1.04), 6.0, 0.92, 0.0, local)


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	b.box(Vector3(3000.0, 1.0, 1500.0), Vector3(0.0, -0.51, WALL_Z - 750.0), YardKit.skin("dirt", Color(0.5, 0.46, 0.44), 6.0))   # the cleared ground between the range and the city's wall, and the country past that
	b.box(Vector3(3000.0, 1.0, 1500.0), Vector3(0.0, -0.51, WALL_Z + 750.0), _paving(0.34))                                      # the city's own ground
	b.box(Vector3(EDGE.size.x, 0.04, EDGE.size.y), Vector3(EDGE.get_center().x, 0.0, EDGE.get_center().y), _paving(0.56))        # the installation's
	# The lanes' floor between the blast walls, a line down each lane's edge and a band across at
	# each line of targets.
	var long := -FRONT - BUTTS_Z
	b.box(Vector3(2.0 * SIDE_X, 0.04, long), Vector3(0.0, 0.015, (BUTTS_Z - FRONT) * 0.5), _paving(0.44))
	var line := YardKit.flat(ground.painted(Color("e8b820")))
	for k in range(6):
		b.box(Vector3(0.3, 0.02, long - 20.0), Vector3((k - 2.5) * LANE, 0.045, (BUTTS_Z - FRONT) * 0.5 - 10.0), line)
	for z in [NEAR_Z, MID_Z, FAR_Z]:
		b.box(Vector3(5.0 * LANE, 0.02, 0.6), Vector3(0.0, 0.04, z + 6.0), YardKit.flat(ground.painted(Color("d8d4c8"))))
	b.box(Vector3(BUTTS.x, 0.02, 3.0), Vector3(0.0, 0.04, BUTTS_Z + 3.5), YardKit.hazard(3.0))
	# The line's apron behind the firing points, the road behind it, the ways to the magazine and
	# to the gate, and the hall's threshold. Each lies at a height of its own, half a centimetre
	# from any it crosses: two tops at one height flicker.
	var road := _paving(0.4)
	b.box(Vector3(5.0 * LANE + 12.0, 0.05, 20.0), Vector3(0.0, 0.015, FRONT + 9.0), _paving(0.66))
	b.box(Vector3(AMMO.x + 30.0 - HALL_AT.x, 0.04, 9.0), Vector3((AMMO.x + 30.0 + HALL_AT.x) * 0.5, 0.025, REAR_Z), road)
	b.box(Vector3(9.0, 0.04, AMMO.z - REAR_Z), Vector3(AMMO.x - 6.0, 0.02, (AMMO.z + REAR_Z) * 0.5), road)
	b.box(Vector3(AMMO.x - GATE.x + 40.0, 0.04, 8.0), Vector3((AMMO.x + GATE.x + 28.0) * 0.5, 0.015, 112.0), road)
	b.box(Vector3(12.0, 0.04, GATE.z - 108.0), Vector3(GATE.x, 0.01, (GATE.z + 108.0) * 0.5), road)
	b.box(Vector3(9.0, 0.04, HALL_DOOR.x), Vector3(HALL_AT.x + 4.0, 0.03, HALL_AT.z), YardKit.hazard(2.4))
	var white := YardKit.flat(ground.painted(Color("d8d4c8")))
	var guide := ground.lit(Color("bfe9ff"), 1.8)   # the road's middle, and the way to the gate's: a strip of light set in the paving
	b.box(Vector3(AMMO.x + 12.0 - HALL_AT.x, 0.02, 0.14), Vector3((AMMO.x + 40.0 + HALL_AT.x) * 0.5, 0.05, REAR_Z), guide)
	b.box(Vector3(AMMO.x + 12.0 - HALL_AT.x, 0.02, 0.14), Vector3((AMMO.x + 40.0 + HALL_AT.x) * 0.5 - 70.0, 0.05, 112.0), guide)
	for z in [REAR_Z + 4.5, REAR_Z - 4.5]:
		b.box(Vector3(AMMO.x + 30.0 - HALL_AT.x, 0.02, 0.2), Vector3((AMMO.x + 30.0 + HALL_AT.x) * 0.5, 0.05, z), line)
	# Stands painted south of the road, each with its number, for Frames waiting their turn on the line.
	for k in range(4):
		var at := Vector3(-70.0 + k * 34.0, 0.0, 70.0)
		for side in [-1.0, 1.0]:
			b.box(Vector3(0.3, 0.02, 30.0), at + Vector3(side * 12.0, 0.045, 0.0), white)
		b.box(Vector3(24.3, 0.02, 0.3), at + Vector3(0.0, 0.045, 15.0), white)
		b.box(Vector3(24.0, 0.02, 2.0), at + Vector3(0.0, 0.04, -14.0), YardKit.hazard(2.0))
	# The firing line: a bar of red light across every lane at the line's front.
	b.box(Vector3(5.0 * LANE, 0.04, 0.5), Vector3(0.0, 0.06, -FRONT), YardKit.glow(Color("ff3a2a"), 1.4))
	b.build(ground, false)


## The deck a Frame stands on here. `local` for a floor laid under a node of its own.
func _deck(local: bool = false) -> StandardMaterial3D:
	return YardKit.skin("gate_plate", Color(0.7, 0.72, 0.76), 3.2, 0.8, 0.2, local)


## A blast block standing on `at`, `size` over all: plate, its head capped dark. `local` for one
## built under a node of its own.
func _blast(b: YardKit.Batch, at: Vector3, size: Vector3, local: bool = false) -> void:
	b.box(size, Vector3(at.x, at.y + size.y * 0.5, at.z), YardKit.skin("badger_plate", Color(0.62, 0.64, 0.7), 3.2, 0.85, 0.2, local))
	b.box(Vector3(size.x + 0.3, 0.3, size.z + 0.3), Vector3(at.x, at.y + size.y + 0.15, at.z), YardKit.skin("gate_dark", Color.WHITE, 3.2, 0.92, 0.0, local))


## The firing points: each a deck with its marks and its lane's number, and its way off the scene
## (back onto the road behind the line, west along it and in at the hall's door); the pad; and
## the marshals' posts along the road's far side, clear of every way off it.
func _build_sites() -> void:
	var inside := HALL_AT + Vector3(-26.0, 0.0, 0.0)   # where a Frame stands in the hall
	for s in SITES:
		var at: Vector3 = s[0]
		var yaw := float(s[1])
		ground.site(at, yaw, [Vector3(at.x, 0.0, REAR_Z), Vector3(HALL_AT.x, 0.0, REAR_Z), inside], float(s[2]))
		mark_site(at, yaw, str(_lane_of({"at": at}) + 3), Color("d8d4c8"), _deck(true), false)
	ground.pad(PAD, 0.0, -PI / 3.0, -1.0)
	mark_pad(PAD, 0.0, Color("d8d4c8"), _deck())
	for x in [-LANE * 1.5, LANE * 0.5, LANE * 1.5]:
		ground.post(Vector3(x, 0.0, REAR_Z + 13.0), Vector3(x, 0.0, REAR_Z))


## The lanes: a baffle of plate out from the line's front between each lane and the next, a
## pylon with the lane's number lit on it at each, low markers up the lanes at each line of
## targets, and the blast walls down the range's sides, buttressed, to the butts.
func _build_lanes() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var red := ground.lit(Color("ff3a2a"), 2.2)
	var board := ground.inside(Color("cfe6ff"), 1.2)
	for k in range(1, 5):   # between each lane and the next
		var x := (k - 0.5 - 2.0) * LANE
		_blast(b, Vector3(x, 0.0, -FRONT - 9.0), Vector3(2.2, 3.0, 18.0))
	for k in range(5):
		var x := (k - 2) * LANE
		b.cyl(0.2, 0.5, 3.4, 4, Vector3(x - 11.0, 1.7, -FRONT - 1.0), dark, Vector3(0.0, PI * 0.25, 0.0))
		b.box(Vector3(2.6, 2.0, 0.3), Vector3(x - 11.0, 3.0, -FRONT - 1.0), dark)
		b.box(Vector3(2.3, 1.7, 0.1), Vector3(x - 11.0, 3.0, -FRONT - 0.82), board)
		YardKit.words(ground, str(k + 1), Vector3(x - 11.0, 2.95, -FRONT - 0.75), 1.5, Color("1c1e22"))
		for z in [NEAR_Z, MID_Z, RUN_Z + 8.0, FAR_Z]:   # each line of targets marked at the lane's edges
			for side in [-1.0, 1.0]:
				b.box(Vector3(0.5, 1.2, 0.5), Vector3(x + side * (LANE * 0.5 - 1.0), 0.6, z), dark)
				b.box(Vector3(0.54, 0.25, 0.54), Vector3(x + side * (LANE * 0.5 - 1.0), 1.3, z), red)
	for side in [-1.0, 1.0]:   # the blast walls: the east one begins past the lamp mast, so that the mast sees the line
		var from := -22.0 if side < 0.0 else MAST.z - 12.0
		var mid := (from + BUTTS_Z) * 0.5
		var long := from - BUTTS_Z
		b.box(Vector3(3.0, SIDE_H, long), Vector3(side * SIDE_X, SIDE_H * 0.5, mid), YardKit.skin("badger_plate", Color(0.62, 0.64, 0.7), 3.2, 0.85, 0.2))
		b.box(Vector3(3.6, 0.5, long + 0.4), Vector3(side * SIDE_X, SIDE_H + 0.25, mid), dark)
		b.box(Vector3(0.2, 0.5, long - 2.0), Vector3(side * (SIDE_X - 1.6), SIDE_H - 1.4, mid), ground.lit(Color("eaf4ff"), 2.0))   # a strip of light along its inner face
		var z := from - 6.0
		while z > BUTTS_Z:
			b.prism(Vector3(4.0, SIDE_H * 0.8, 2.4), Vector3(side * (SIDE_X + 3.4), SIDE_H * 0.4, z), _plate(Color(0.6, 0.62, 0.66)), Vector3.ZERO, -side)
			z -= 16.0
	b.build(ground)


## What the lanes fire at, every one a hologram thrown by a projector (Ryan, 16 December: "Range
## targets should be holograms, not wooden or whatever"): two panels at the near line of each,
## each over the projector at its foot; a larger one thrown down from a gantry at the middle
## line; a solid form the size of a block of armour over a projector plinth at the far line; and
## the running target on its sled across them all. Each is kept with where a round is aimed at it.
func _build_targets() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var steel := YardKit.skin("badger_plate", Color(0.8, 0.8, 0.82), 2.0, 0.7, 0.3)
	var lens := YardKit.glow(Color("7fe0ff"), 3.0)
	var rng := ground.rng
	var pictures: Array = []   # what the panes show: the Sprites content has pictures of
	for id in ground.db.foes.keys():
		var tex := Sprites.combat_foe(str(id))
		if tex != null:
			pictures.append(tex)
	_draw.seed = hash("%d|holograms" % rng.seed)
	for k in range(5):
		var x := (k - 2) * LANE
		for side in [-1.0, 1.0]:   # the near panels, each over its projector
			var at := Vector3(x + side * 8.0, 0.0, NEAR_Z)
			b.box(Vector3(5.0, 0.8, 1.6), at + Vector3(0.0, 0.4, 0.0), dark)
			b.box(Vector3(3.6, 0.1, 0.3), at + Vector3(0.0, 0.85, 0.0), lens)
			var thrown := Node3D.new()
			thrown.position = at + Vector3(0.0, 0.9, 0.0)
			ground.add_child(thrown)
			_holo(thrown, Vector2(3.4, 4.6), Vector3(0.0, 2.5, 0.0), _picture(pictures))
			_targets.append({"kind": "popup", "lane": k - 2, "node": thrown, "at": at + Vector3(0.0, 3.4, 0.0), "down": 0.0})
		# The gantry: two pylons and a beam, the projector under the beam and its panel thrown down.
		var mid := Vector3(x, 0.0, MID_Z)
		for side in [-1.0, 1.0]:
			b.cyl(0.3, 0.7, 10.0, 4, mid + Vector3(side * 4.8, 5.0, 0.0), dark, Vector3(0.0, PI * 0.25, 0.0))
			b.box(Vector3(1.6, 0.5, 3.0), mid + Vector3(side * 4.8, 0.25, 0.0), dark)
		b.box(Vector3(10.6, 0.7, 0.7), mid + Vector3(0.0, 10.0, 0.0), dark)
		b.box(Vector3(6.4, 0.12, 0.3), mid + Vector3(0.0, 9.6, 0.0), lens)
		var hang := Node3D.new()
		hang.position = mid + Vector3(0.0, 9.5, 0.0)
		ground.add_child(hang)
		_holo(hang, Vector2(7.0, 7.4), Vector3(0.0, -4.4, 0.0), _picture(pictures))
		_targets.append({"kind": "plate", "lane": k - 2, "node": hang, "at": mid + Vector3(0.0, 5.1, 0.0), "down": 0.0})
		# The far form: a plinth with its projectors at the corners and a block of light over it.
		var far := Vector3(x + rng.randf_range(-4.0, 4.0), 0.0, FAR_Z + rng.randf_range(-4.0, 4.0))
		var yaw := rng.randf_range(-0.4, 0.4)
		var on := Basis(Vector3.UP, yaw)
		b.box(Vector3(9.0, 1.0, 6.0), far + Vector3(0.0, 0.5, 0.0), dark, Vector3(0.0, yaw, 0.0))
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				b.box(Vector3(0.6, 0.3, 0.6), far + on * Vector3(cx * 3.8, 1.15, cz * 2.2), lens, Vector3(0.0, yaw, 0.0))
		var form := Node3D.new()
		form.position = far + Vector3(0.0, 1.3, 0.0)
		form.rotation.y = yaw
		ground.add_child(form)
		_holo(form, Vector2(7.4, 6.2), Vector3(0.0, 3.3, 1.9), _picture(pictures), 3.8)
		_targets.append({"kind": "block", "lane": k - 2, "node": form, "at": far + Vector3(0.0, 4.6, 0.0), "down": 0.0})
	# The running target's guide beam across every lane on its feet, the housings at its ends
	# inside the blast walls, and the sled that carries its projector.
	b.box(Vector3(2.0 * RUN_SPAN + 14.0, 0.5, 0.9), Vector3(0.0, 0.55, RUN_Z), steel)
	var x0 := -RUN_SPAN - 6.0
	while x0 <= RUN_SPAN + 6.0:
		b.box(Vector3(0.6, 0.3, 2.2), Vector3(x0, 0.15, RUN_Z), dark)
		x0 += 6.0
	for side in [-1.0, 1.0]:
		_blast(b, Vector3(side * (RUN_SPAN + 8.0), 0.0, RUN_Z), Vector3(4.0, 3.0, 6.0))
	b.build(ground)
	_runner = Node3D.new()
	_runner.position = Vector3(_run["x"], 0.0, RUN_Z)
	ground.add_child(_runner)
	var r := YardKit.Batch.new()
	r.box(Vector3(3.6, 0.7, 2.6), Vector3(0.0, 1.0, 0.0), YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4, 0.92, 0.0, true))
	r.box(Vector3(3.0, 0.12, 0.5), Vector3(0.0, 0.6, 1.2), lens)   # the light under its sled
	r.box(Vector3(3.0, 0.12, 0.3), Vector3(0.0, 1.4, 0.0), lens)   # and its projector
	r.build(_runner)
	_holo(_runner, Vector2(5.0, 5.8), Vector3(0.0, 4.6, 0.0), _picture(pictures))
	ground.blink(Vector3(1.6, 1.7, 0.0), Color("ff2a1a"), 0.8, _runner, 0.3)


## One of `pictures` by the range's own draw, or none where content has no picture of a Sprite.
func _picture(pictures: Array) -> Texture2D:
	return pictures[_draw.randi_range(0, pictures.size() - 1)] if not pictures.is_empty() else null


## A target of light under `parent`: a pale pane `size` across and high with its middle at `at`,
## bright along its edges, lines across it as a projector draws them, and on it what there is to
## aim at: `picture`, a Sprite's, in the projector's light (Ryan, 16 December: "Holograms can have
## pictures of sprites in them, instead of just dots"), or rings where there is none. With `deep`
## it is a solid form that far back, a pane on every side of it.
func _holo(parent: Node3D, size: Vector2, at: Vector3, picture: Texture2D, deep: float = 0.0) -> void:
	var h := YardKit.Batch.new()
	var pane := YardKit.glow(Color(0.35, 0.8, 1.0, 0.2), 1.2)
	var edge := YardKit.glow(Color(0.6, 0.93, 1.0, 0.9), 2.6)
	var hot := YardKit.glow(Color(1.0, 0.36, 0.16, 0.85), 2.4)
	var faces: Array = [[at, 0.0, size.x]]
	if deep > 0.0:
		faces.append([at + Vector3(0.0, 0.0, -deep), 0.0, size.x])
		for side in [-1.0, 1.0]:
			faces.append([at + Vector3(side * size.x * 0.5, 0.0, -deep * 0.5), PI * 0.5, deep])
		h.box(Vector3(size.x, 0.03, deep), at + Vector3(0.0, size.y * 0.5, -deep * 0.5), pane)
		for side in [-1.0, 1.0]:
			h.box(Vector3(0.1, 0.1, deep), at + Vector3(side * size.x * 0.5, size.y * 0.5, -deep * 0.5), edge)
	for f in faces:
		var mid: Vector3 = f[0]
		var rot := Vector3(0.0, float(f[1]), 0.0)
		var on := Basis(Vector3.UP, float(f[1]))
		var wide := float(f[2])
		h.box(Vector3(wide, size.y, 0.02), mid, pane, rot)
		for side in [-1.0, 1.0]:
			h.box(Vector3(0.1, size.y, 0.06), mid + on * Vector3(side * wide * 0.5, 0.0, 0.0), edge, rot)
			h.box(Vector3(wide, 0.1, 0.06), mid + Vector3(0.0, side * size.y * 0.5, 0.0), edge, rot)
		for n in range(1, 6):
			h.box(Vector3(wide - 0.3, 0.03, 0.04), mid + Vector3(0.0, (n / 6.0 - 0.5) * size.y, 0.0), edge, rot)
	if picture == null:
		for n in range(3):   # the rings: bands of the hot colour with the pane's own between
			var r := minf(size.x, size.y) * 0.26 * (1.0 - n * 0.36)
			h.cyl(r, r, 0.02, 20, at + Vector3(0.0, size.y * 0.08, 0.05 + n * 0.02), hot if n != 1 else pane, Vector3(PI * 0.5, 0.0, 0.0))
	else:
		var shown := StandardMaterial3D.new()
		shown.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shown.albedo_texture = picture
		shown.albedo_color = Color(1.0, 0.8, 0.7, 0.95)
		shown.emission_enabled = true   # lit by the projector: its own colours, warmed and brought up
		shown.emission = Color(1.0, 0.55, 0.35)
		shown.emission_texture = picture
		shown.emission_energy_multiplier = 0.9
		shown.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		shown.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shown.cull_mode = BaseMaterial3D.CULL_DISABLED
		shown.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var quad := QuadMesh.new()
		var fit := minf(size.x * 0.86 / picture.get_width(), size.y * 0.86 / picture.get_height())
		quad.size = Vector2(picture.get_width(), picture.get_height()) * fit
		h.add(quad, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, 0.06)), shown)
	h.build(parent, false)


## The butts: a backstop of plate in three steps before the range's own wall, a slab
## leaned to the line over each lane with the lane's number above it, the housing of the
## targets' machinery along its foot and a pylon at either end with a red light while the range
## fires; the range's wall across the north behind it; and past the cleared ground the city's
## wall, the Arsenal's own lengths of it at the size the city built them, over everything.
func _build_butts() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var heavy := YardKit.skin("badger_plate", Color(0.5, 0.52, 0.58), 3.2, 0.85, 0.25)
	var scar := YardKit.flat(Color("26262a"), 0.95)
	var rng := ground.rng
	var back := BUTTS_Z - BUTTS.z
	for step in range(3):
		var front := BUTTS_Z - step * 7.0
		var top := BUTTS.y * (step + 1.4) / 3.4
		b.box(Vector3(BUTTS.x, top, front - back), Vector3(0.0, top * 0.5, (front + back) * 0.5), heavy if step != 1 else _plate(Color(0.6, 0.62, 0.68)))
		b.box(Vector3(BUTTS.x + 0.4, 0.4, 1.0), Vector3(0.0, top + 0.2, front - 0.5), dark)
	b.box(Vector3(BUTTS.x, 1.6, 2.4), Vector3(0.0, 0.8, BUTTS_Z + 1.2), YardKit.skin("gate_vent"))   # the machinery's housing
	for k in range(5):
		var x := (k - 2) * LANE
		b.box(Vector3(LANE - 5.0, 6.4, 0.8), Vector3(x, 3.6, BUTTS_Z + 0.7), heavy, Vector3(-0.3, 0.0, 0.0))
		for n in range(5):   # where the rounds go in
			var r := rng.randf_range(1.0, 2.4)
			var up := rng.randf_range(1.6, 5.6)
			b.cyl(r, r, 0.08, 8, Vector3(x + rng.randf_range(-9.0, 9.0), up, BUTTS_Z + 2.3 - up * 0.31), scar, Vector3(PI * 0.5 - 0.3, 0.0, 0.0))
		b.box(Vector3(6.0, 3.0, 0.2), Vector3(x, BUTTS.y * 0.85, BUTTS_Z - 13.9), dark)   # on the top step's face
		YardKit.words(ground, str(k + 1), Vector3(x, BUTTS.y * 0.85 - 0.05, BUTTS_Z - 13.75), 2.6, Color("e8e4d8"))
		if k > 0:
			b.box(Vector3(1.4, BUTTS.y + 2.0, BUTTS.z + 2.0), Vector3(x - LANE * 0.5, BUTTS.y * 0.5 + 1.0, BUTTS_Z - BUTTS.z * 0.5 + 1.0), dark)   # a rib between lanes
	for side in [-1.0, 1.0]:
		var at := Vector3(side * (BUTTS.x * 0.5 + 3.0), 0.0, BUTTS_Z - 4.0)
		b.cyl(0.8, 2.0, 26.0, 4, at + Vector3(0.0, 13.0, 0.0), dark, Vector3(0.0, PI * 0.25, 0.0))
		b.box(Vector3(0.5, 5.0, 0.5), at + Vector3(0.0, 23.0, 1.2), ground.lit(Color("ff3a2a"), 3.0))
		ground.blink(at + Vector3(0.0, 26.6, 0.0), Color("ff2a1a"), 1.1, null, 0.5)
	b.build(ground)
	ground.rampart(Vector3(0.0, 0.0, WALL_Z), PI, 18)
	if MechView3D.has_model("wall"):
		var step := 62.0 * CITY_WALL_M
		for k in range(-16, 17):
			var w := ground.structure("wall", CITY_WALL_M)
			w.position = Vector3(k * step, 0.0, CITY_WALL_Z)
			w.rotation.y = PI
			ground.add_child(w)


## A point in the hall: `v` across its door and up from the middle of its threshold, `deep` back
## from it.
func _in(v: Vector3, deep: float) -> Vector3:
	return by(HALL_AT, -PI * 0.5, v.x, -deep, v.y)


## The hall at the road's west end, the great bay the Frames go into: plate walls under a
## ribbed roof, its door cut off at the corners and banded, strips of light along its flanks
## and under its roof, benches and racks down its sides, cases at its door and a loader put away.
func _build_hall() -> void:
	var b := YardKit.Batch.new()
	var plate := _plate()
	var dark := YardKit.skin("gate_dark")
	var rot := Vector3(0.0, PI * 0.5, 0.0)
	var wide := HALL.x
	var tall := HALL.y
	var long := HALL.z
	var jamb := (wide - HALL_DOOR.x) * 0.5
	for side in [-1.0, 1.0]:
		b.box(Vector3(1.6, tall, long), _in(Vector3(side * (wide * 0.5 - 0.8), tall * 0.5, 0.0), long * 0.5), plate, rot)
		b.box(Vector3(jamb, HALL_DOOR.y, 2.0), _in(Vector3(side * (HALL_DOOR.x * 0.5 + jamb * 0.5), HALL_DOOR.y * 0.5, 0.0), 1.0), plate, rot)
		b.box(Vector3(0.7, HALL_DOOR.y - HALL_CHAMFER, 2.3), _in(Vector3(side * (HALL_DOOR.x * 0.5 + 0.2), (HALL_DOOR.y - HALL_CHAMFER) * 0.5, 0.0), 1.0), YardKit.hazard(), rot)
		b.box(Vector3(HALL_CHAMFER * 1.5, HALL_CHAMFER * 1.5, 2.2), _in(Vector3(side * HALL_DOOR.x * 0.5, HALL_DOOR.y, 0.0), 1.0), dark, Vector3(0.0, PI * 0.5, PI * 0.25))   # the door's corner, cut off
		b.box(Vector3(0.3, 1.0, long - 6.0), _in(Vector3(side * (wide * 0.5 + 0.1), tall * 0.62, 0.0), long * 0.5), ground.inside(Color("cfe6ff"), 1.6), rot)   # the strip along its flank
		b.box(Vector3(0.3, 2.4, long), _in(Vector3(side * (wide * 0.5 + 0.05), 2.0, 0.0), long * 0.5), YardKit.skin("gate_livery"), rot)
		b.box(Vector3(0.5, 0.2, long - 5.0), _in(Vector3(side * 9.0, tall - 1.9, 0.0), long * 0.5), ground.inside(Color("ffe6b0"), 2.4), rot)   # and under its roof
	b.box(Vector3(wide, tall - HALL_DOOR.y, 2.0), _in(Vector3(0.0, (tall + HALL_DOOR.y) * 0.5, 0.0), 1.0), plate, rot)        # over the door
	b.box(Vector3(HALL_DOOR.x - 6.0, 0.8, 0.3), _in(Vector3(0.0, HALL_DOOR.y + 2.6, 0.0), -0.1), YardKit.glow(Color("cfe6ff"), 1.6), rot)
	b.box(Vector3(HALL_DOOR.x - 2.0 * HALL_CHAMFER, 0.3, 1.0), _in(Vector3(0.0, HALL_DOOR.y - 0.15, 0.0), 1.6), YardKit.glow(Color("ffe6b0"), 2.0), rot)   # the light in its door's head
	b.box(Vector3(wide, tall, 1.6), _in(Vector3(0.0, tall * 0.5, 0.0), long - 0.8), plate, rot)                             # its back
	b.box(Vector3(wide + 1.0, 1.6, long + 1.0), _in(Vector3(0.0, tall + 0.2, 0.0), long * 0.5), dark, rot)                  # its roof,
	for k in range(6):                                                                                                     # ribbed, with its vents
		b.box(Vector3(wide + 2.4, 2.6, 1.6), _in(Vector3(0.0, tall + 0.4, 0.0), 3.0 + k * (long - 6.0) / 5.0), plate, rot)
		if k < 5:
			b.box(Vector3(6.0, 1.6, 5.0), _in(Vector3((k % 2) * 14.0 - 7.0, tall + 1.6, 0.0), 8.0 + k * (long - 6.0) / 5.0), YardKit.skin("gate_vent"), rot)
	b.box(Vector3(wide - 3.4, 0.06, long - 2.0), _in(Vector3(0.0, 0.03, 0.0), long * 0.5), _deck(), rot)
	for side in [-1.0, 1.0]:   # benches and racks down each side, cases either side of the door
		var x: float = side * (wide * 0.5 - 3.4)
		for k in range(5):
			b.box(Vector3(1.0, 1.0, 4.4), _in(Vector3(x, 0.5, 0.0), 7.0 + k * 9.0), YardKit.skin("gate_plate", Color(1.2, 1.2, 1.25)), rot)
			b.box(Vector3(0.8, 2.6 + (k % 2) * 1.2, 3.0), _in(Vector3(x + side * 0.7, 1.3 + (k % 2) * 0.6, 0.0), 10.4 + k * 9.0), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)), rot)
		for k in range(3):
			b.box(Vector3(1.2, 1.0, 1.2), _in(Vector3(side * (HALL_DOOR.x * 0.5 - 1.6 - (k % 2) * 0.2), 0.5 + (k >> 1) * 1.0, 0.0), 3.4 + (k % 2) * 1.3),
				YardKit.skin("kite_plate", [Color(0.6, 0.64, 0.7), Color(0.85, 0.5, 0.3), Color(0.5, 0.52, 0.56)][k], 1.6), rot)
	b.build(ground)
	var lift := YardWheels.make("loader")
	lift.position = _in(Vector3(wide * 0.5 - 7.0, 0.0, 0.0), 32.0)
	lift.rotation.y = 0.4
	ground.add_child(lift)
	ground.glow_light(_in(Vector3(0.0, 11.0, 0.0), 14.0), Color("ffdca0"), 10.0 * ground.light("indoors"), 40.0)
	ground.blink(_in(Vector3(0.0, tall + 2.4, 0.0), 0.6), Color("ff2a1a"), 2.4)


## The control tower behind the line: a pylon of plate, a faceted cab with a band of glass lit
## after dark, a balcony round it, a bar of red light on its mast while the range is firing and
## a red light on its roof.
func _build_tower() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var plate := _plate()
	var at := TOWER_AT
	var cab := Vector3(at.x, TOWER_H, at.z)
	var quarter := Vector3(0.0, PI * 0.25, 0.0)
	b.cyl(2.6, 4.4, TOWER_H, 4, Vector3(at.x, TOWER_H * 0.5, at.z), plate, quarter)
	b.cyl(4.9, 4.9, 1.0, 4, Vector3(at.x, 0.5, at.z), dark, quarter)
	for y in [6.0, 13.0]:
		b.cyl(4.4 - 1.8 * (y + 0.4) / TOWER_H + 0.15, 4.4 - 1.8 * (y - 0.4) / TOWER_H + 0.15, 0.8, 4, Vector3(at.x, y, at.z), dark, quarter)
	b.box(Vector3(0.3, TOWER_H - 6.0, 0.5), Vector3(at.x - 2.5, TOWER_H * 0.5, at.z), ground.inside(Color("cfe6ff"), 1.4))   # the strip up its west face
	b.cyl(5.9, 3.4, 1.4, 4, cab + Vector3(0.0, -0.9, 0.0), dark, quarter)               # the cab's corbel
	b.box(Vector3(8.4, 0.4, 8.4), cab, plate)                                          # its floor and the balcony
	b.box(Vector3(6.4, 1.2, 6.4), cab + Vector3(0.0, 0.8, 0.0), plate)                  # its sill
	b.cyl(4.6, 4.4, 1.9, 8, cab + Vector3(0.0, 2.35, 0.0), ground.inside(Color("cfe6ff"), 1.4), Vector3(0.0, PI * 0.125, 0.0))   # its glass, lit from inside after dark
	b.cyl(2.4, 5.0, 1.4, 8, cab + Vector3(0.0, 4.0, 0.0), dark, Vector3(0.0, PI * 0.125, 0.0))   # its roof
	for k in range(4):   # the balcony's parapet
		var turn := k * PI * 0.5
		b.box(Vector3(8.4, 1.0, 0.2), cab + Vector3(sin(turn), 0.0, cos(turn)) * 4.1 + Vector3(0.0, 0.7, 0.0), dark, Vector3(0.0, turn, 0.0))
	b.cyl(0.1, 0.3, 7.0, 4, cab + Vector3(0.0, 8.2, 0.0), dark)                          # its mast
	b.box(Vector3(0.5, 3.0, 0.5), cab + Vector3(0.0, 8.0, 0.0), YardKit.glow(Color("ff3a2a"), 2.4))
	b.build(ground)
	ground.blink(cab + Vector3(0.0, 12.0, 0.0), Color("ff2a1a"), 1.1, null, 0.4)


## Range control's ground off the line's east end, on a hardstand of its own: a stand of three
## tiers of plate where officers watch the firing, a pylon with the range's red bar on it, and a
## medics' pod and a tender standing by, their lights going.
func _build_control() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var plate := _plate(Color(0.74, 0.76, 0.8))
	b.box(Vector3(40.0, 0.05, 46.0), Vector3(CONTROL.x + 9.0, 0.02, CONTROL.z - 11.0), _paving(0.66))
	for k in range(3):   # the stand's tiers, a step up and back each, facing west along the line
		b.box(Vector3(1.6, 0.6 * (k + 1), 10.0), CONTROL + Vector3(-1.6 + k * 1.6, 0.3 * (k + 1), 0.0), plate)
	b.box(Vector3(0.3, 1.1, 10.4), CONTROL + Vector3(2.5, 2.35, 0.0), dark)    # its back parapet
	b.box(Vector3(0.1, 0.2, 10.0), CONTROL + Vector3(2.3, 2.7, 0.0), ground.lit(Color("eaf4ff"), 2.0))
	var mast := CONTROL + Vector3(2.0, 0.0, -22.0)   # the range's bar, lit while it fires
	b.cyl(0.2, 0.6, 12.0, 4, mast + Vector3(0.0, 6.0, 0.0), dark, Vector3(0.0, PI * 0.25, 0.0))
	b.box(Vector3(0.5, 2.6, 0.5), mast + Vector3(0.0, 10.4, 0.0), YardKit.glow(Color("ff3a2a"), 2.4))
	work_stand(b, FOOT, SITES[0][0])
	b.build(ground)
	# The medics' pod and the tender, noses west toward the line, lights going.
	var pod := YardWheels.make("pod_van")
	pod.position = CONTROL + Vector3(18.0, 0.0, -14.0)
	pod.rotation.y = PI * 0.5
	ground.add_child(pod)
	var top := pod.get_aabb().end.y
	ground.blink(Vector3(-0.45, top + 0.1, -0.6), Color("3a7cff"), 0.5, pod, 0.13)
	ground.blink(Vector3(0.45, top + 0.1, -0.6), Color("ff2a1a"), 0.5, pod, 0.13)
	var tender := ground.motor("hauler_tank", ground)
	tender.position = CONTROL + Vector3(18.0, 0.0, -22.0)
	tender.rotation.y = PI * 0.5


## The magazine east of the line: three bays of blast blocks open to the road, cases and
## canisters stacked in them, an armoured canopy on pylons over the middle one, and the haulers
## parked beside it.
func _build_magazine() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var shell := YardKit.skin("kite_plate", Color(0.56, 0.6, 0.66), 1.6)
	var band := YardKit.flat(Color("e8b820"))
	var drum := YardKit.flat(Color("5a6470"), 0.5, 0.5)
	var dark := YardKit.skin("gate_dark")
	for k in range(3):
		var mid := AMMO + Vector3(6.0 + k * 15.0, 0.0, 0.0)
		_blast(b, mid + Vector3(0.0, 0.0, 5.6), Vector3(14.4, 3.4, 2.0))
		for side in [-1.0, 1.0]:
			_blast(b, mid + Vector3(side * 6.2, 0.0, 0.0), Vector3(2.0, 3.4, 9.2))
		if k == 2:   # canisters on end, three rows
			for d in range(18):
				b.cyl(0.3, 0.3, 0.9, 10, mid + Vector3(-3.6 + (d % 6) * 0.68, 0.45, 3.6 - int(d / 6.0) * 0.68), drum)
		else:        # cases, stacked to the blocks' top at the back
			for c in range(16):
				var high := 1 + (c % 4 + k) % 3
				for y in range(high):
					var at := mid + Vector3(-4.2 + (c % 4) * 2.1 + rng.randf_range(-0.1, 0.1), 0.3 + y * 0.6, 3.8 - int(c / 4.0) * 1.5)
					b.box(Vector3(1.8, 0.6, 1.0), at, shell)
					b.box(Vector3(1.84, 0.64, 0.1), at, band)
		if k == 1:   # the canopy
			for x in [-5.0, 5.0]:
				for z in [-4.0, 4.4]:
					b.cyl(0.14, 0.3, 4.6, 4, mid + Vector3(x, 2.3, z), dark, Vector3(0.0, PI * 0.25, 0.0))
			b.box(Vector3(11.8, 0.4, 10.0), mid + Vector3(0.0, 4.8, 0.2), _plate(Color(0.6, 0.62, 0.66)))
			b.box(Vector3(9.0, 0.1, 0.4), mid + Vector3(0.0, 4.55, -3.0), ground.lit(Color("eaf4ff"), 2.0))
	b.build(ground)
	for k in range(3):   # the haulers that bring it, parked nose out to the road
		var v := YardWheels.make("hauler_tank" if k == 1 else "hauler_cargo")
		v.position = Vector3(AMMO.x + 52.0 + k * 4.6, 0.0, AMMO.z + 4.0)
		ground.add_child(v)


## South-west of the line: the operations block, its sensor masts over it, and the crew's
## quarters in three long blocks, a strip of light along each as the hour has it.
func _build_quarters() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var plate := _plate(Color(0.72, 0.74, 0.8))
	b.box(Vector3(24.0, 9.0, 14.0), OPS + Vector3(0.0, 4.5, 0.0), plate)
	b.box(Vector3(25.0, 0.8, 15.0), OPS + Vector3(0.0, 9.4, 0.0), dark)
	b.box(Vector3(14.0, 4.0, 9.0), OPS + Vector3(-3.0, 11.8, 0.0), plate)
	b.box(Vector3(12.0, 1.0, 0.2), OPS + Vector3(-3.0, 12.4, -4.6), ground.inside(Color("7fe0ff"), 1.7))
	b.box(Vector3(20.0, 1.0, 0.2), OPS + Vector3(0.0, 5.6, -7.1), ground.inside(Color("cfe6ff"), 1.6))
	b.box(Vector3(3.0, 3.2, 0.3), OPS + Vector3(6.0, 1.6, -7.1), dark)                                    # its door
	b.box(Vector3(3.4, 0.2, 0.34), OPS + Vector3(6.0, 3.4, -7.1), ground.inside(Color("ffe6b0"), 2.0))
	for k in range(2):   # the sensor masts
		var tall := 13.0 - k * 5.0
		var at := OPS + Vector3(-9.0 + k * 14.0, 9.8, 3.0 - k * 2.0)
		b.cyl(0.08, 0.3, tall, 4, at + Vector3(0.0, tall * 0.5, 0.0), dark)
		b.box(Vector3(2.2, 0.5, 0.2), at + Vector3(0.0, tall - 1.4, 0.0), dark)
		ground.blink(at + Vector3(0.0, tall + 0.3, 0.0), Color("ff2a1a"), 1.6 + k * 0.5, null, 0.22)
	var share := minf(1.0, ground.light("windows") * 2.4)
	for row in range(3):
		var at := Vector3(-134.0, 0.0, 71.5 + row * 10.4)
		b.box(Vector3(36.0, 5.4, 6.0), at + Vector3(0.0, 2.7, 0.0), plate)
		b.box(Vector3(36.6, 0.5, 6.6), at + Vector3(0.0, 5.65, 0.0), dark)
		b.box(Vector3(0.2, 0.8, 4.0), at + Vector3(18.1, 3.4, 0.0), ground.inside(Color("ffd9a0"), 1.8) if ground.rng.randf() < share + 0.3 else dark)
		b.box(Vector3(30.0, 0.6, 0.2), at + Vector3(0.0, 3.6, -3.05), ground.inside(Color("ffd9a0"), 1.2 * share + 0.2))
	b.build(ground)


## Outside the blast walls, either side of the lanes: the target stores, long blocks of plate
## with a strip of light along each and vents on their roofs, spare plates racked by them; the
## range's power plant on the west, its cells lit; and bays painted on the floor between.
func _build_stores() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var steel := YardKit.skin("badger_plate", Color(0.8, 0.8, 0.82), 2.0, 0.7, 0.3)
	var line := YardKit.flat(ground.painted(Color("d8d4c8")))
	for side in [-1.0, 1.0]:
		var x: float = side * (SIDE_X + 34.0)
		for k in range(3 if side < 0.0 else 2):
			var at := Vector3(x, 0.0, -52.0 - k * 38.0)
			var tint := Color(0.66, 0.68, 0.74) if k != 1 else Color(0.74, 0.7, 0.66)
			b.box(Vector3(22.0, 8.0, 28.0), at + Vector3(0.0, 4.0, 0.0), YardKit.skin("kite_plate" if k == 1 else "gate_plate", tint, 3.2))
			b.box(Vector3(23.0, 0.7, 29.0), at + Vector3(0.0, 8.35, 0.0), dark)
			b.prism(Vector3(23.0, 2.2, 6.0), at + Vector3(0.0, 9.8, 0.0), dark, Vector3(0.0, PI * 0.5, 0.0))
			b.box(Vector3(0.2, 0.9, 22.0), at + Vector3(-side * 11.1, 5.6, 0.0), ground.inside(Color("cfe6ff"), 1.6))
			b.box(Vector3(0.24, 1.6, 28.0), at + Vector3(-side * 11.05, 1.2, 0.0), YardKit.skin("gate_livery"))
			b.box(Vector3(0.3, 5.0, 7.0), at + Vector3(-side * 11.1, 2.5, 8.0), YardKit.hazard(1.6))            # its door
			b.box(Vector3(5.0, 1.4, 4.0), at + Vector3(side * 4.0, 9.2, -8.0), YardKit.skin("gate_vent"))
			for n in range(4):   # spare plates racked along its near side
				b.box(Vector3(0.2, 4.4, 3.2), at + Vector3(-side * (14.0 + n * 0.7), 2.3, -6.0), steel, Vector3(0.0, 0.0, side * 0.12))
			for n in range(5):   # bays on the floor before it
				b.box(Vector3(9.0, 0.02, 0.25), at + Vector3(-side * 20.0, 0.045, -12.0 + n * 6.0), line)
	# The power plant: a block on a plinth and its cells in a row, each with its light.
	var plant := Vector3(-(SIDE_X + 92.0), 0.0, -66.0)
	b.box(Vector3(20.0, 12.0, 30.0), plant + Vector3(0.0, 6.0, 0.0), YardKit.skin("nemesis_plate", Color(0.6, 0.62, 0.7), 3.2))
	b.box(Vector3(21.0, 0.8, 31.0), plant + Vector3(0.0, 12.4, 0.0), dark)
	b.box(Vector3(0.2, 8.0, 1.0), plant + Vector3(10.1, 6.0, 0.0), YardKit.glow(Color("7fe0ff"), 2.0))
	for n in range(4):
		var cell := plant + Vector3(18.0, 0.0, -12.0 + n * 8.0)
		b.cyl(2.4, 2.8, 9.0, 8, cell + Vector3(0.0, 4.5, 0.0), YardKit.skin("gate_panel", Color(0.7, 0.72, 0.78)))
		b.cyl(2.5, 2.5, 0.5, 8, cell + Vector3(0.0, 7.0, 0.0), YardKit.glow(Color("7fe0ff"), 2.0))
		b.cyl(1.2, 2.4, 1.2, 8, cell + Vector3(0.0, 9.6, 0.0), dark)
	b.build(ground)


## The perimeter: a wall of plate round the installation's west, south and east, with its gate
## in the south side and a lit pylon either side of that.
func _build_perimeter() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var plate := _plate(Color(0.6, 0.62, 0.66))
	var tall := 4.6
	var runs: Array = []   # each [from, to]
	for x in [EDGE.position.x, EDGE.end.x]:
		runs.append([Vector3(x, 0.0, EDGE.position.y), Vector3(x, 0.0, EDGE.end.y)])
	runs.append([Vector3(EDGE.position.x, 0.0, EDGE.end.y), Vector3(GATE.x - 8.0, 0.0, EDGE.end.y)])
	runs.append([Vector3(GATE.x + 8.0, 0.0, EDGE.end.y), Vector3(EDGE.end.x, 0.0, EDGE.end.y)])
	for run in runs:
		var a: Vector3 = run[0]
		var c: Vector3 = run[1]
		var along := absf(c.x - a.x) > absf(c.z - a.z)
		var long := a.distance_to(c)
		var mid := (a + c) * 0.5
		b.box(Vector3(long if along else 1.4, tall, 1.4 if along else long), mid + Vector3(0.0, tall * 0.5, 0.0), plate)
		b.box(Vector3(long + 0.3 if along else 1.8, 0.4, 1.8 if along else long + 0.3), mid + Vector3(0.0, tall + 0.2, 0.0), dark)
	for side in [-1.0, 1.0]:
		var at := GATE + Vector3(side * 8.8, 0.0, 0.0)
		b.cyl(0.5, 1.2, 9.0, 4, at + Vector3(0.0, 4.5, 0.0), dark, Vector3(0.0, PI * 0.25, 0.0))
		b.box(Vector3(0.4, 3.0, 0.4), at + Vector3(0.0, 7.0, 0.9), ground.lit(Color("eaf4ff"), 3.0))
	b.build(ground)


## The city, built up to the perimeter on the west, the south and the east, a street between:
## what the range is inside of.
func _build_city() -> void:
	var b := YardKit.Batch.new()
	var deep := 2.0 * (STREET_Z - EDGE.end.y)   # a street's width
	ground.city(b, [Rect2(-440.0, EDGE.position.y + 4.0, 440.0 + EDGE.position.x - deep, 520.0),
		Rect2(EDGE.end.x + 8.0, EDGE.position.y + 4.0, 300.0, 520.0),
		Rect2(EDGE.position.x - deep, EDGE.end.y + deep, EDGE.size.x + deep + 8.0, 300.0)], Vector3(0.0, 0.0, 0.0), 30.0, 70.0)
	b.build(ground)


## The city's line on its viaduct over the street west of the perimeter: two tracks' guide beams
## on a deck with its parapets and lamps, its station built against the wall at its north end,
## and its trains, three cars each, one each way.
func _build_viaduct() -> void:
	var b := YardKit.Batch.new()
	var conc := YardKit.skin("concrete", Color(0.66, 0.66, 0.7), 4.0)
	var dark := YardKit.skin("gate_dark")
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var long := VIADUCT_END.y - VIADUCT_END.x
	var mid := Vector3(VIADUCT_X, 0.0, (VIADUCT_END.x + VIADUCT_END.y) * 0.5)
	b.box(Vector3(10.0, 1.6, long), mid + Vector3(0.0, VIADUCT_Y - 0.8, 0.0), conc)
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.4, 1.0, long), mid + Vector3(side * 4.8, VIADUCT_Y + 0.5, 0.0), conc)
		b.box(Vector3(YardWheels.GAUGE * 2.0, YardWheels.RAIL_TOP, long), mid + Vector3(side * 2.2, VIADUCT_Y + YardWheels.RAIL_TOP * 0.5, 0.0), steel)
	var z := VIADUCT_END.y - 10.0
	var n := 0
	while z > VIADUCT_END.x + 10.0:
		b.box(Vector3(2.6, VIADUCT_Y - 1.6, 2.0), Vector3(VIADUCT_X, (VIADUCT_Y - 1.6) * 0.5, z), conc)
		b.box(Vector3(3.6, 1.0, 3.6), Vector3(VIADUCT_X, VIADUCT_Y - 2.1, z), dark)
		if n % 2 == 0:
			b.box(Vector3(0.5, 0.3, 0.5), Vector3(VIADUCT_X + 4.8, VIADUCT_Y + 1.15, z), ground.lit(Color("fff1d0"), 3.0))
		z -= 34.0
		n += 1
	# The station: a block against the wall that the line runs into, its mouth lit.
	var station := Vector3(VIADUCT_X, 0.0, (VIADUCT_END.x + EDGE.position.y) * 0.5 - 2.0)
	b.box(Vector3(22.0, VIADUCT_Y + 10.0, 30.0), station + Vector3(0.0, (VIADUCT_Y + 10.0) * 0.5, 0.0), _plate(Color(0.6, 0.62, 0.68)))
	b.box(Vector3(23.0, 1.0, 31.0), station + Vector3(0.0, VIADUCT_Y + 10.5, 0.0), dark)
	b.box(Vector3(11.0, 6.0, 0.3), station + Vector3(0.0, VIADUCT_Y + 3.2, 15.1), ground.inside(Color("ffe6b0"), 1.6))
	b.box(Vector3(16.0, 1.0, 0.3), station + Vector3(0.0, VIADUCT_Y + 8.0, 15.1), ground.inside(Color("cfe6ff"), 1.6))
	b.build(ground)
	for way in [-1.0, 1.0]:   # north on the east track, south on the west
		var cars: Array = []
		for c in range(3):
			cars.append(YardWheels.make("metro"))
		var ends := [Vector3(VIADUCT_X + way * 2.2, VIADUCT_Y, VIADUCT_END.y - 4.0), Vector3(VIADUCT_X + way * 2.2, VIADUCT_Y, station.z)]
		if way < 0.0:
			ends.reverse()
		ground.traffic(cars, ends, METRO_SPEED, Vector2(8.0, 24.0), YardWheels.METRO_PITCH)


## The lamps: a mast behind each firing point's baffle, one by the pad, one at the magazine and
## one at the east blast wall's near end out past the line, over the near lanes. Eight, every one
## the setting has.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	var masts: Array = []   # [where, what it lights]
	for s in SITES:
		var at: Vector3 = s[0]
		masts.append([Vector3((_lane_of({"at": at}) - 0.5) * LANE, 0.0, 2.0 - FRONT), at])
	masts.append([PAD + Vector3(StagingGround.SITE.x * 0.5 + 4.0, 0.0, StagingGround.SITE.y * 0.5 - 2.0), PAD])
	masts.append([AMMO + Vector3(-4.0, 0.0, 12.0), AMMO + Vector3(18.0, 0.0, 0.0)])
	masts.append([MAST, Vector3(2.0 * LANE, 0.0, NEAR_Z + 14.0)])
	for m in masts:
		var at: Vector3 = m[0]
		var toward: Vector3 = (m[1] as Vector3) - at
		ground.lamp(b, at, toward, 15.0, maxf(3.0, toward.length() - 5.0))
		b.cyl(0.5, 0.9, 1.2, 4, Vector3(at.x, 0.6, at.z), _plate(Color(0.6, 0.62, 0.66)), Vector3(0.0, PI * 0.25, 0.0))
	b.build(ground, false)


## The two lights the firing throws after dark, among the setting's lights with no beam: one at the
## muzzles of the Frame that fired last, one where its rounds land. Dark until they flash (tick).
func _build_shot_lights() -> void:
	if ground.light("lamps") <= 0.0:
		return
	_muzzle_light = ground.glow_light(Vector3(0.0, 6.0, -6.0), Color("ffc27a"), 0.01, 30.0)
	_hit_light = ground.glow_light(Vector3(0.0, 4.0, MID_Z), Color("ffb070"), 0.01, 34.0)
	_muzzle_light.light_energy = 0.0
	_hit_light.light_energy = 0.0


func crew() -> void:
	var hands := ground.pace("hands")
	var wheels := ground.pace("wheels")
	for side in [-1.0, 1.0]:   # at the gate
		var sentry := ground.tech("officer", GATE + Vector3(side * 6.4, 0.0, -2.4))
		sentry.face(GATE + Vector3(0.0, 0.0, -2.4))
	var deck := Vector3(TOWER_AT.x, TOWER_H + 0.2, TOWER_AT.z)
	var spotter := ground.tech("officer", deck + Vector3(-1.6, 0.0, -3.4))                   # on the control tower's balcony, over the lanes
	spotter.stand("point")
	spotter.face(Vector3(0.0, 0.0, MID_Z))
	for k in range(5):   # on range control's stand, watching the lanes
		var tier := k % 3
		var t := ground.tech("officer" if k != 3 else "mechanic", CONTROL + Vector3(-1.6 + tier * 1.6, 0.6 * (tier + 1), -3.6 + k * 1.8))
		t.stand(["stand", "talk", "point", "stand", "talk"][k])
		t.face(Vector3(20.0, 0.0, MID_Z))
	ground.pair(OPS + Vector3(-6.0, 0.0, -9.6), ["officer", "officer"])                         # before the operations block
	ground.pair(Vector3(-112.0, 0.0, 66.0), ["mechanic", "loader"])                             # by the quarters
	var mouth := HALL_AT + Vector3(3.0, 0.0, HALL_DOOR.x * 0.5 + 2.0)
	ground.pair(mouth)                                                                          # by the hall's door
	ground.pair(AMMO + Vector3(6.0, 0.0, -12.0), ["loader", "officer"])                         # at the magazine
	ground.pair(Vector3(TOWER_AT.x + 7.0, 0.0, TOWER_AT.z), ["officer", "mechanic"])           # at the tower's foot
	ground.walker("loader", Vector3(-108.0, 0.0, 62.0), [Vector3(-108.0, 0.0, 62.0), Vector3(-84.0, 0.0, 62.0), Vector3(-84.0, 0.0, 86.0)])   # between the quarters and the operations block
	# The line's officers, up and down behind the firing points, and back.
	ground.walker("officer", Vector3(-40.0, 0.0, FRONT + 7.0), [Vector3(-LANE * 2.0 - 8.0, 0.0, FRONT + 7.0), Vector3(LANE - 10.0, 0.0, FRONT + 7.0)])
	ground.walker("officer", Vector3(50.0, 0.0, FRONT + 10.0), [Vector3(LANE * 2.0 + 8.0, 0.0, FRONT + 10.0), Vector3(-10.0, 0.0, FRONT + 10.0)])
	# Cases carried from before the stacks at the magazine, round its bay's end, out to a hauler by it, and back.
	for k in range(2):
		var x := AMMO.x + 3.0 + k * 1.6
		ground.porter([Vector3(x, 0.0, AMMO.z - 1.9), Vector3(x - 1.1 - k * 0.4, 0.0, AMMO.z - 5.6), Vector3(AMMO.x - 0.4 + k * 1.4, 0.0, AMMO.z - 8.4)])
	ground.pair(Vector3(-LANE * 2.0 - 16.0, 0.0, FRONT + 10.0), ["loader", "mechanic"])         # at the line's west end
	ground.pair(Vector3(PAD.x - 18.0, 0.0, PAD.z + 6.0), ["officer", "mechanic"])               # by the pad
	ground.walker("mechanic", Vector3(-92.0, 0.0, REAR_Z + 8.0), [Vector3(-92.0, 0.0, REAR_Z + 8.0), Vector3(-56.0, 0.0, 86.0), Vector3(-92.0, 0.0, REAR_Z + 8.0), Vector3(HALL_AT.x + 12.0, 0.0, REAR_Z + 8.0)])   # from the hall to the operations block and back
	if hands > 2.0:   # at a rush: more of the crew about
		ground.pair(AMMO + Vector3(-20.0, 0.0, -14.0), ["officer", "loader"])                  # by the magazine
		ground.walker("loader", Vector3(AMMO.x - 14.0, 0.0, AMMO.z - 14.0), [Vector3(AMMO.x - 14.0, 0.0, REAR_Z + 8.0), Vector3(AMMO.x - 14.0, 0.0, AMMO.z + 6.0)])
		ground.pair(Vector3(-96.0, 0.0, 104.0), ["mechanic", "loader"])
	# The tugs: cases out along the road behind the line from the magazine and back, on the
	# road's north side going west and its south side coming back.
	var loop := [Vector3(AMMO.x - 4.0, 0.0, AMMO.z - 6.0), Vector3(AMMO.x - 4.0, 0.0, REAR_Z - 2.2), Vector3(-LANE * 2.0 - 14.0, 0.0, REAR_Z - 2.2), Vector3(-LANE * 2.0 - 14.0, 0.0, REAR_Z + 2.2), Vector3(AMMO.x - 8.0, 0.0, REAR_Z + 2.2), Vector3(AMMO.x - 8.0, 0.0, AMMO.z - 6.0)]
	ground.drive(ground.motor("tug"), loop, 3.2, Vector2(3.0, 9.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_drums")])
	ground.drive(ground.motor("tug"), loop, 2.8, Vector2(4.0, 10.0), [YardWheels.make("sled_cases")], 2)
	ground.drive(ground.motor("tug"), loop, 3.0, Vector2(4.0, 12.0), [YardWheels.make("sled_drums")], 4)
	if wheels > 2.0:
		ground.drive(ground.motor("tug"), loop, 3.1, Vector2(3.0, 9.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_cases")], 1)
	# A loader at the magazine, between its bays and the haulers.
	ground.drive(ground.motor("loader"), [Vector3(AMMO.x + 21.0, 0.0, AMMO.z - 8.0), Vector3(AMMO.x + 44.0, 0.0, AMMO.z - 8.0), Vector3(AMMO.x + 44.0, 0.0, AMMO.z - 11.0), Vector3(AMMO.x + 21.0, 0.0, AMMO.z - 11.0)], 2.2, Vector2(5.0, 12.0))
	# A hauler from inside the gate along the way past the quarters to the magazine, and back.
	ground.drive(YardWheels.make("hauler_cargo"), [Vector3(GATE.x + 4.0, 0.0, GATE.z - 12.0), Vector3(GATE.x + 4.0, 0.0, 110.2), Vector3(AMMO.x + 30.0, 0.0, 110.2), Vector3(AMMO.x + 30.0, 0.0, 113.8), Vector3(GATE.x - 4.0, 0.0, 113.8), Vector3(GATE.x - 4.0, 0.0, GATE.z - 12.0)], 4.0, Vector2(10.0, 26.0))
	# Loaders at the target stores, up and down outside each blast wall, a tug with spare plates
	# round the west stores and the hands there.
	for side in [-1.0, 1.0]:
		var x: float = side * (SIDE_X + 7.5)
		ground.drive(ground.motor("loader"), [Vector3(x, 0.0, -44.0), Vector3(x, 0.0, -124.0 if side < 0.0 else -92.0), Vector3(x + side * 3.0, 0.0, -124.0 if side < 0.0 else -92.0), Vector3(x + side * 3.0, 0.0, -44.0)], 2.4, Vector2(4.0, 10.0))
		ground.pair(Vector3(side * (SIDE_X + 15.0), 0.0, -72.0), ["mechanic", "loader"])
		ground.walker("loader", Vector3(side * (SIDE_X + 15.0), 0.0, -40.0), [Vector3(side * (SIDE_X + 15.0), 0.0, -40.0), Vector3(side * (SIDE_X + 15.0), 0.0, -66.0)])
	var round_stores := [Vector3(-SIDE_X - 52.0, 0.0, -20.0), Vector3(-SIDE_X - 52.0, 0.0, -150.0), Vector3(-SIDE_X - 60.0, 0.0, -150.0), Vector3(-SIDE_X - 60.0, 0.0, -20.0)]
	ground.drive(ground.motor("tug"), round_stores, 3.0, Vector2(4.0, 10.0), [YardWheels.make("sled_cases")])
	ground.drive(ground.motor("tug"), round_stores, 3.2, Vector2(4.0, 10.0), [YardWheels.make("sled_drums")], 2)
	# Hands across the stands south of the road, clear of every Frame's way off the line.
	ground.walker("loader", Vector3(20.0, 0.0, 54.0), [Vector3(-LANE - 6.0, 0.0, 54.0), Vector3(LANE * 2.0, 0.0, 54.0)])
	ground.walker("mechanic", Vector3(-20.0, 0.0, 57.0), [Vector3(LANE * 2.0 + 6.0, 0.0, 57.0), Vector3(-LANE * 2.0, 0.0, 57.0)])
	ground.walker("officer", Vector3(-30.0, 0.0, 64.0), [Vector3(-30.0, 0.0, 64.0), Vector3(40.0, 0.0, 64.0), Vector3(40.0, 0.0, 90.0)])
	ground.walker("loader", Vector3(60.0, 0.0, 96.0), [Vector3(60.0, 0.0, 96.0), Vector3(-20.0, 0.0, 96.0)])
	# The city's pods on the street outside the gate, each way along its own side.
	var kinds := ["pod_grey", "pod_white", "pod_blue", "pod_van", "pod_red", "pod_grey"]
	for k in range(kinds.size() if wheels > 2.0 else 4):
		var v := YardWheels.make(kinds[k])
		var east := k % 2 == 0
		var z := STREET_Z + (4.0 if east else -4.0)
		var ends := [Vector3(-560.0, 0.0, z), Vector3(560.0, 0.0, z)]
		if not east:
			ends.reverse()
		ground.traffic([v], ends, 9.0 + k * 0.6, Vector2(3.0, 14.0))


func target(site: Dictionary) -> Dictionary:
	var lane := _lane_of(site)
	var picks: Array = []
	for t in _targets:
		if int(t["lane"]) == lane and float(t.get("down", 0.0)) <= 0.0:
			picks.append(t)
	if _runner != null and absf(_runner.position.x - lane * LANE) < LANE * 0.4:
		picks.append({"kind": "runner", "lane": lane})
	if picks.is_empty():
		return {"at": Vector3(lane * LANE, 3.6, BUTTS_Z + 0.9), "target": {"kind": "butts"}}
	var t: Dictionary = picks[ground.rng.randi_range(0, picks.size() - 1)]
	if t["kind"] == "runner":
		return {"at": _runner.position + Vector3(0.0, 4.6, 0.0), "target": t}
	return {"at": t["at"], "target": t}


## A roster's flyer passes over by the open ground behind the butts, down the lanes, across them
## and back up: over the range it fires into (`strafe`), and clear of the tower, the wall's pylons
## and the city.
func pass_way(over: Vector3) -> Array:
	var on := Vector3(clampf(over.x, -60.0, 50.0), clampf(over.y, 38.0, 46.0), clampf(over.z, -90.0, 60.0))
	return banked([Vector3(-420.0, 84.0, -212.0), Vector3(on.x - 64.0, 54.0, -206.0), on - Vector3(60.0, 0.0, 0.0), on + Vector3(60.0, 0.0, 0.0), Vector3(on.x + 64.0, 54.0, -206.0), Vector3(400.0, 84.0, -212.0)], 60.0)


## Where a flyer over the range at `at`, going at `velocity`, fires: the ground its guns bear on
## ahead of it, down the line of a shallow dive, where that is inside the lanes between the pop-ups
## and the blocks.
func strafe(at: Vector3, velocity: Vector3) -> Dictionary:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < 1.0:
		return {}
	var to := Vector3(at.x, 0.0, at.z) + flat.normalized() * at.y * 1.4
	if absf(to.x) > LANE * 2.5 - 4.0 or to.z > NEAR_Z - 4.0 or to.z < FAR_Z - 4.0:
		return {}
	return {"at": to + Vector3(0.0, 0.6, 0.0), "target": {"kind": "ground"}}


## A round fired from `from` at `aim`: a tracer streaking across the ground to it, a beam held on
## it a moment, or a shell lobbed high onto it, landing with a flash and a burst of dust where it
## falls, and what it hits answering (`_land`).
func shot(from: Vector3, aim: Dictionary, kind: int, colour: Color, lead: float) -> void:
	if not aim.has("at"):
		return
	var rng := ground.rng
	var t: Dictionary = aim.get("target", {})
	var to: Vector3 = aim["at"]
	if str(t.get("kind", "")) == "runner":
		to = _runner.position + Vector3(float(_run["way"]) * RUN_SPEED * from.distance_to(to) / TRACER_SPEED, 4.6, 0.0)
	to += Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.2, 1.2), 0.0)
	var dist := from.distance_to(to)
	var s := {"from": from, "to": to, "kind": kind, "t": -lead, "aim": t, "colour": colour}
	match kind:
		ShotTrail.BEAM:
			s["flight"] = 0.05
			s["mesh"] = _take("beam")
		ShotTrail.ARC:
			s["flight"] = 2.0 + dist / 160.0
			s["mesh"] = _take("shell")
		_:
			s["flight"] = dist / TRACER_SPEED
			s["mesh"] = _take("streak")
	if s["mesh"] == null:
		return
	_paint(s["mesh"], colour, 1.0)
	_shots.append(s)
	fired += 1
	if _muzzle_light != null and lead <= 0.0 and from.distance_to(Vector3.ZERO) < 60.0:
		_muzzle_light.position = from + Vector3(0.0, 1.0, -2.0)
		_muzzle_light.light_color = colour.lerp(Color.WHITE, 0.4)
		_muzzle_light.light_energy = 7.0


## One of the meshes kept for `what` (a streak, a beam, a shell, a flash, a dust cloud), free for a
## shot or a burst; built the first times one is asked for, up to as many as are ever needed at once.
func _take(what: String) -> MeshInstance3D:
	var pool: Array = _pools[what]
	for mi in pool:
		if not (mi as MeshInstance3D).visible:
			mi.visible = true
			return mi
	if pool.size() >= {"streak": 40, "beam": 8, "shell": 8, "flash": 30, "dust": 110}[what]:
		return null
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	match what:
		"streak", "beam":
			var c := CylinderMesh.new()
			c.top_radius = 0.3 if what == "streak" else 0.4
			c.bottom_radius = c.top_radius
			c.height = 1.0
			c.radial_segments = 6
			c.rings = 1
			mi.mesh = c
		"shell":
			var q := QuadMesh.new()
			q.size = Vector2(2.4, 2.4)
			mi.mesh = q
			mat.albedo_texture = YardKit.falloff()
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		"flash":
			var q := QuadMesh.new()
			q.size = Vector2(1.0, 1.0)
			mi.mesh = q
			mat.albedo_texture = YardKit.falloff()
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		"dust":
			var q := QuadMesh.new()
			q.size = Vector2(1.0, 1.0)
			mi.mesh = q
			mat.albedo_texture = YardKit.falloff()
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mi.material_override = mat
	ground.add_child(mi)
	pool.append(mi)
	return mi


## A shot's or a burst's colour, at `k` of its full strength.
func _paint(mi: MeshInstance3D, colour: Color, k: float) -> void:
	var mat := mi.material_override as StandardMaterial3D
	mat.albedo_color = Color(colour.r, colour.g, colour.b, clampf(k, 0.0, 1.0))


## A round landing at `at`: a flash in its colour, a burst of dust, and what it hits answering: a
## hologram flickers and winks out, the running target's sled shakes.
func _land(s: Dictionary) -> void:
	var at: Vector3 = s["to"]
	var big := int(s["kind"]) == ShotTrail.ARC
	landed += 1
	var colour: Color = s["colour"]
	_burst("flash", at, colour.lerp(Color.WHITE, 0.45), 0.32 if big else 0.2, 11.0 if big else 5.5, 0.0)
	_burst("dust", Vector3(at.x, maxf(1.2, at.y * 0.5), at.z + 0.8), Color(0.62, 0.62, 0.64), 2.6 if big else 1.4, 16.0 if big else 6.5, 3.0 if big else 1.4)
	if _hit_light != null:
		_hit_light.position = at + Vector3(0.0, 2.0, 3.0)
		_hit_light.light_color = colour.lerp(Color.WHITE, 0.4)
		_hit_light.light_energy = 12.0 if big else 6.0
	var t: Dictionary = s["aim"]
	match str(t.get("kind", "")):
		"popup", "plate", "block":
			if float(t["down"]) <= 0.0:
				t["down"] = ground.rng.randf_range(4.0, 8.0)
		"runner":
			_runner.rotation.z = ground.rng.randf_range(-0.06, 0.06)


## A flash or a cloud of dust at `at`: growing to `size` over its first moments and gone over
## `life` seconds, a dust cloud rising `rise` metres as it goes.
func _burst(what: String, at: Vector3, colour: Color, life: float, size: float, rise: float) -> void:
	var mi := _take(what)
	if mi == null:
		return
	mi.position = at
	mi.scale = Vector3.ONE * 0.01
	_paint(mi, colour, 1.0)
	_bursts.append({"mesh": mi, "what": what, "colour": colour, "t": 0.0, "life": life, "size": size, "rise": rise, "at": at})


func tick(delta: float) -> void:
	_clock += delta
	_tick_runner(delta)
	_tick_targets(delta)
	_tick_shots(delta)
	_tick_bursts(delta)
	if _muzzle_light != null:
		_muzzle_light.light_energy = move_toward(_muzzle_light.light_energy, 0.0, delta * 60.0)
		_hit_light.light_energy = move_toward(_hit_light.light_energy, 0.0, delta * 40.0)


## The running target: along its beam one way, a stop at the end, and back.
func _tick_runner(delta: float) -> void:
	if _runner == null:
		return
	_runner.rotation.z = move_toward(_runner.rotation.z, 0.0, delta * 0.4)
	if float(_run["wait"]) > 0.0:
		_run["wait"] = float(_run["wait"]) - delta
		return
	var x := float(_run["x"]) + float(_run["way"]) * RUN_SPEED * delta
	if absf(x) >= RUN_SPAN:
		x = signf(x) * RUN_SPAN
		_run["way"] = -float(_run["way"])
		_run["wait"] = ground.rng.randf_range(1.5, 4.0)
	_run["x"] = x
	_runner.position.x = x


## A target that was hit flickering and winking out into its projector, and thrown again after a
## while.
func _tick_targets(delta: float) -> void:
	for t in _targets:
		var thrown: Node3D = t["node"]
		var down := float(t["down"])
		if down > 0.0:
			t["down"] = down - delta
			thrown.scale.y = move_toward(thrown.scale.y, 0.01, delta * 9.0)
		else:
			thrown.scale.y = move_toward(thrown.scale.y, 1.0, delta * 2.4)
		thrown.visible = thrown.scale.y > 0.02 and (thrown.scale.y > 0.98 or fmod(_clock * 17.0 + thrown.position.x, 1.0) > 0.3)


## The rounds in flight: each streaks, holds or arcs on to where it lands.
func _tick_shots(delta: float) -> void:
	var left: Array = []
	for s in _shots:
		s["t"] = float(s["t"]) + delta
		var t := float(s["t"])
		var mi: MeshInstance3D = s["mesh"]
		var from: Vector3 = s["from"]
		var to: Vector3 = s["to"]
		var flight := float(s["flight"])
		if t < 0.0:
			mi.visible = false
			left.append(s)
			continue
		mi.visible = true
		if not s.has("out"):   # the smoke of its going, left at the muzzle: a round's a puff, a shell's a cloud
			s["out"] = true
			match int(s["kind"]):
				ShotTrail.TRACER:
					_burst("dust", from, Color(0.86, 0.85, 0.82), 2.0, 2.8, 1.6)
				ShotTrail.ARC:
					_burst("dust", from, Color(0.86, 0.85, 0.82), 3.2, 5.0, 2.6)
		match int(s["kind"]):
			ShotTrail.BEAM:
				var hold := 0.32
				if t >= flight and not s.has("landed"):
					s["landed"] = true
					_land(s)
				if t > flight + hold + 0.12:
					mi.visible = false
					continue
				_line(mi, from, to)
				var k := 1.0 if t <= flight + hold else 1.0 - (t - flight - hold) / 0.12
				_paint(mi, (s["colour"] as Color).lerp(Color.WHITE, 0.25), k * (0.75 + 0.25 * sin(t * 70.0)))
			ShotTrail.ARC:
				var u := clampf(t / flight, 0.0, 1.0)
				var peak := 0.32 * from.distance_to(to) + 10.0
				var at := from.lerp(to, u) + Vector3(0.0, 4.0 * peak * u * (1.0 - u), 0.0)
				mi.position = at
				mi.scale = Vector3.ONE * (1.0 + 0.3 * sin(t * 30.0))
				s["puff"] = float(s.get("puff", 0.0)) - delta
				if float(s["puff"]) <= 0.0:   # the smoke it trails, hanging where it passed
					s["puff"] = 0.14
					_burst("dust", at, Color(0.82, 0.8, 0.76), 1.8, 3.0, 0.5)
				if t >= flight:
					mi.visible = false
					_land(s)
					continue
			_:
				var run := from.distance_to(to)
				var head := minf(run, t * TRACER_SPEED)
				var way := (to - from) / maxf(0.01, run)
				_line(mi, from + way * maxf(0.0, head - STREAK), from + way * head)
				if t >= flight:
					mi.visible = false
					_land(s)
					continue
		left.append(s)
	_shots = left


## A cylinder mesh of height 1 laid from `a` to `b`.
func _line(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var long := d.length()
	if long < 0.01:
		mi.visible = false
		return
	var up := d / long
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up * long, side.cross(up)), (a + b) * 0.5)


## The flashes and the clouds of dust where rounds land, growing and going.
func _tick_bursts(delta: float) -> void:
	var left: Array = []
	for bu in _bursts:
		bu["t"] = float(bu["t"]) + delta
		var mi: MeshInstance3D = bu["mesh"]
		var u := float(bu["t"]) / float(bu["life"])
		if u >= 1.0:
			mi.visible = false
			continue
		var grow := 1.0 - pow(1.0 - minf(1.0, u * (4.0 if bu["what"] == "flash" else 2.2)), 2.0)
		mi.scale = Vector3.ONE * maxf(0.01, float(bu["size"]) * (0.35 + 0.65 * grow))
		mi.position = (bu["at"] as Vector3) + Vector3(0.0, float(bu["rise"]) * u, 0.0)
		_paint(mi, bu["colour"], (1.0 - u) * (1.0 if bu["what"] == "flash" else 0.75))
		left.append(bu)
	_bursts = left
