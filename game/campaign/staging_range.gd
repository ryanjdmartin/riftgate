class_name StagingRange
extends StagingSet

## The range by a front: where the Frames are taken between operations to check their weapons by
## firing them (Ryan, 13 December: "weapons checks"; 14 December, of the camp that stood here:
## "The camp setting is pretty weak ... A firing range or airfield could be good options").
## The firing line runs east and west with the Frames on it side by side, each on its firing point
## facing north up its own lane: a floor of matting with low walls of gabions between the lanes
## at its front. Up the lanes stand what they fire at, nearest first: pop-up plates that fall when
## hit and come up again, steel plates hung on frames that swing, a running target drawn along its
## rail across every lane, and the hulks of Sprites brought in from the front; and behind them all
## the berm that stops what flies past. Past the berm runs the wire with its gate and its
## watchtower at the west end, the road along the front past it with a convoy on it, the front's
## shelled ground, and the rift standing large over it. Behind the line runs the road the Frames
## leave by, west into the field hangar, canvas over an arch of ribs. Off the line's east end stand
## range control's stand, its officers watching the lanes with an ambulance and a tender by them,
## the work stand that a person's lens looks from, and the control tower behind them all; the
## ammunition point and its lorries lie south-east of the line, the pad south of it, and the
## command post, the fire and the tent lines south-west, with the track up from the rear past them
## to the gate. Tugs run cases along the road from the ammunition point, the Frames fire in strings
## with their loaders carrying between and their smoke drifting off the line, the running target
## runs, the convoy passes, and after dark the watchtower's searchlight sweeps the front, flares
## hang over it and the front's guns flash along the hills.

const LANE := 28.0           # a lane's width: one firing point's middle from the next's
const FRONT := 14.0          # the line's front, from the firing points' middles (StagingGround.SITE's half)
const REAR_Z := 36.0         # the road behind the line, from the field hangar to the ammunition point
const NEAR_Z := -40.0        # up the lanes: the pop-ups,
const MID_Z := -70.0         # the plates,
const RUN_Z := -98.0         # the running target's rail,
const FAR_Z := -124.0        # the hulks,
const BERM_Z := -156.0       # and the berm's crest behind them all
const BERM := Vector3(240.0, 14.0, 40.0)   # the berm's length, height and depth at its foot
const WIRE_Z := -190.0       # the wire, past the berm
const ROAD_Z := -206.0       # the road along the front past it
const TRACK_X := -190.0      # the track from the rear up past the berm's west end to the gate
const HANGAR_AT := Vector3(-112.0, 0.0, REAR_Z)   # the field hangar's mouth: the middle of its threshold, facing east down the road
const HANGAR_R := 16.0       # its arch's radius
const HANGAR_LONG := 50.0    # how far back from its mouth it runs
const TOWER_AT := Vector3(112.0, 0.0, 22.0)       # the control tower's foot, off the line's east end behind it
const TOWER_H := 22.0        # its cab's floor
const AMMO := Vector3(112.0, 0.0, 74.0)           # the ammunition point's middle
const PAD := Vector3(24.0, 0.0, 140.0)
const FIRE := Vector3(-104.0, 0.0, 86.0)
const POST := Vector3(-66.0, 0.0, 96.0)           # the command tent's middle
const GUARD := Vector3(TRACK_X + 17.5, 0.0, WIRE_Z + 5.0)   # the watchtower's foot, by the gate
const CONTROL := Vector3(80.0, 0.0, 8.0)          # range control's stand, off the first firing point's east side
const GUARD_H := 13.0        # its deck
const RUN_SPAN := 84.0       # how far either way of the middle the running target runs
const RUN_SPEED := 5.0       # metres a second it runs at
const TRACER_SPEED := 240.0  # metres a second a tracer crosses the ground at: slower than a round, to be seen
const STREAK := 14.0         # a tracer's length
const CONVOY_SPEED := 7.0
const CANVAS := [Color("5f5b45"), Color("555840"), Color("4c4f3b")]
const SITE_FLOOR := Vector2(24.0, 30.0)   # a firing point's floor of matting

## The firing points, in the order the eye should find a Frame on them: the east end's first, which
## every view is taken of, so that the line runs on from it into each picture's depth, then the next
## west, and on. Each faces north up its lane, its crew's kit on its right, but the first's on its left,
## toward the rest of the line, so that the east end is open to the eye.
const SITES := [
	[Vector3(2.0 * LANE, 0.0, 0.0), 0.0, -1.0],
	[Vector3(LANE, 0.0, 0.0), 0.0, 1.0],
	[Vector3(0.0, 0.0, 0.0), 0.0, 1.0],
	[Vector3(-LANE, 0.0, 0.0), 0.0, 1.0],
	[Vector3(-2.0 * LANE, 0.0, 0.0), 0.0, 1.0],
]
const MAST := Vector3(86.0, 0.0, -34.0)    # the lamp mast at the range's east edge, out past the line, lighting the near lanes
const FOOT := Vector3(90.0, 0.0, 18.0)     # the work stand that a person's lens stands on: off the line's east end behind range control's stand, clear of the road and of every Frame's way off

var _clock := 0.0
var _fire: OmniLight3D = null
var _flame: MeshInstance3D = null
var _search: Node3D = null
var _sock: Node3D = null
var _targets: Array = []     # each {"kind": "popup", "plate" or "hulk", "lane", "node": what moves when it is hit, "at": where a round is aimed, "down": seconds a pop-up lies, "swing": a plate's [angle, rate]}
var _runner: Node3D = null   # the running target
var _run := {"x": -RUN_SPAN, "way": 1.0, "wait": 0.0}
var _shots: Array = []       # each {"mesh", "from", "to", "kind", "t", "flight", "aim", "colour"}
var _bursts: Array = []      # each {"mesh", "mat", "t", "life", "size", "rise", "glow"}
var _pools := {"streak": [], "beam": [], "shell": [], "flash": [], "dust": []}
var _muzzle_light: OmniLight3D = null
var _hit_light: OmniLight3D = null
var _flares: Array = []      # flares hung over the front after dark: each {"mesh", "mat", "t", "life", "from"}
var _guns: Array = []        # the front's guns flashing along the hills after dark: each {"mesh", "mat", "wait", "t"}
var fired := 0               # rounds fired down the lanes since the scene began, and landed
var landed := 0


func rift() -> Array:
	return [Vector3(-420.0, 150.0, -360.0), 2.4]


func jobs() -> Array:
	return ["fire"]


func eye(view: String) -> Array:
	match view:
		"foot":   # from the work stand off the line's east end, past range control's stand at the first Frame's flank and on down the line behind it; the crew who come out to it keep behind the line
			return foot_view(FOOT, Vector2(0.0, 5.0), FOOT_FILL.x, KIT_ROOM, -1.0)
		"roof":   # from the control tower's balcony at the line's east end, down the line: the first Frame near and the rest on past it as they fire, their lanes off to the right
			return [Vector3(TOWER_AT.x - 3.7, TOWER_H + 1.9, TOWER_AT.z - 1.0), Vector3(22.6, 0.0, -3.6), 58.0]
		"air":    # from high over the ammunition point, across the whole range to the berm, the wire and the front
			return [Vector3(150.0, 128.0, 118.0), Vector3(18.0, 0.0, -28.0), 52.0]
		_:        # from the lamp mast out past the line at the range's east edge, back at the line: the first Frame's front near and the rest on past it as they fire, the road behind
			return [MAST + Vector3(0.6, 13.0, 1.2), Vector3(26.2, 0.0, 9.5), 58.0]


## The hangar's mouth is its arch: a Frame goes under it where the arch is still over its shoulder.
func admits(wide: float, tall: float) -> bool:
	var half := wide * 0.5 + 1.0
	return half < HANGAR_R and sqrt(HANGAR_R * HANGAR_R - half * half) >= tall + 1.0


func build() -> void:
	_build_ground()
	_build_sites()
	_build_lanes()
	_build_targets()
	_build_berm()
	_build_hangar()
	_build_tower()
	_build_control()
	_build_ammo()
	_build_tents()
	_build_post()
	_build_north()
	_build_front()
	_build_lamps()
	_build_fire()
	_build_shot_lights()
	_build_night()
	ground.clouds()
	# The rift's own light on a place this near it: faint, from where it stands, casting nothing.
	var glow := DirectionalLight3D.new()
	glow.light_color = Color(0.72, 0.42, 1.0)
	glow.light_energy = 0.38 * ground.light("rift")
	glow.rotation_degrees = Vector3(-20.0, -135.0, 0.0)   # from the rift, north-west
	glow.shadow_enabled = false
	ground.add_child(glow)


## The lane a firing point stands at the head of.
func _lane_of(site: Dictionary) -> int:
	return int(round((site["at"] as Vector3).x / LANE))


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var earth := YardKit.skin("dirt", Color(0.94, 0.86, 0.74), 6.0)
	var scrub := YardKit.skin("scrub", Color(0.94, 0.86, 0.74), 6.0)
	var packed := YardKit.skin("gravel", Color(0.62, 0.54, 0.45), 5.0)
	var bare := YardKit.skin("dirt", Color(0.8, 0.72, 0.62), 5.0)
	var scorch := YardKit.skin("dirt", Color(0.5, 0.45, 0.41), 4.0)
	b.box(Vector3(3000.0, 1.0, 3000.0), Vector3(0.0, -0.51, -100.0), earth)   # out past where the eye from the air reaches
	for k in range(170):   # scrub, wherever the range and the roads have not worn it off
		var at := Vector3(rng.randf_range(-520.0, 520.0), 0.03, rng.randf_range(-600.0, 440.0))
		var size := Vector3(rng.randf_range(16.0, 46.0), 0.04, rng.randf_range(12.0, 34.0))
		var worked := at.x > TRACK_X - 30.0 and at.x < 190.0 and at.z > BERM_Z - BERM.z * 0.5 - 10.0 and at.z < 160.0
		if worked or absf(at.x - TRACK_X) < 26.0 or absf(at.z - ROAD_Z) < 22.0:
			continue
		b.box(size, at, scrub, Vector3(0.0, rng.randf() * PI, 0.0))
	# The range's floor, worn bare up the lanes and scorched where the rounds land.
	b.box(Vector3(2.0 * BERM.x * 0.5 - 20.0, 0.04, -BERM_Z - FRONT), Vector3(0.0, 0.015, (BERM_Z - FRONT) * 0.5), bare)
	for k in range(46):
		var at := Vector3(rng.randf_range(-130.0, 130.0), 0.0, rng.randf_range(BERM_Z + 4.0, NEAR_Z + 10.0))
		var r := rng.randf_range(3.0, 9.0)
		b.cyl(r, r, 0.05, 12, Vector3(at.x, 0.03, at.z), scorch)
	# The line's apron behind the firing points, the road behind it, the track and the roads past the wire.
	b.box(Vector3(5.0 * LANE + 12.0, 0.05, 20.0), Vector3(0.0, 0.02, FRONT + 9.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 6.0))
	b.box(Vector3(AMMO.x + 30.0 - HANGAR_AT.x, 0.04, 9.0), Vector3((AMMO.x + 30.0 + HANGAR_AT.x) * 0.5, 0.025, REAR_Z), packed)
	b.box(Vector3(9.0, 0.04, AMMO.z - REAR_Z), Vector3(AMMO.x - 6.0, 0.024, (AMMO.z + REAR_Z) * 0.5), packed)   # down to the ammunition point
	b.box(Vector3(AMMO.x - TRACK_X, 0.04, 8.0), Vector3((AMMO.x + TRACK_X) * 0.5, 0.023, 112.0), packed)        # the road from the track to it, past the camp
	b.box(Vector3(8.0, 0.04, 760.0), Vector3(TRACK_X, 0.022, 0.0), packed)                                     # the track, out through the gate
	b.box(Vector3(1200.0, 0.04, 8.0), Vector3(0.0, 0.021, ROAD_Z), packed)                                     # the road along the front
	b.box(Vector3(9.0, 0.04, 2.0 * HANGAR_R - 2.0), Vector3(HANGAR_AT.x + 4.0, 0.026, HANGAR_AT.z), packed)  # the hangar's apron
	# The firing line: a red line across every lane at the line's front.
	b.box(Vector3(5.0 * LANE, 0.02, 0.5), Vector3(0.0, 0.05, -FRONT), YardKit.flat(Color("c23a2a")))
	b.build(ground, false)


## Steel matting: what a Frame stands on here. `local` for a floor laid under a node of its own.
func _matting(local: bool = false) -> StandardMaterial3D:
	return YardKit.skin("badger_tread", Color(1.9, 1.85, 1.7), 2.4, 0.92, 0.0, local)


## Gabions standing on `at`, `size` over all: the cages, and the earth they are filled with
## showing at their heads. `local` for ones built under a node of their own.
func _gabions(b: YardKit.Batch, at: Vector3, size: Vector3, local: bool = false) -> void:
	b.box(size, Vector3(at.x, at.y + size.y * 0.5, at.z), YardKit.skin("clydesdale_panel", Color(0.92, 0.86, 0.74), 1.4, 0.92, 0.0, local))
	b.box(Vector3(size.x - 0.3, 0.14, size.z - 0.3), Vector3(at.x, at.y + size.y + 0.05, at.z), YardKit.skin("dirt", Color(0.9, 0.82, 0.72), 3.0, 0.92, 0.0, local))


## The firing points: each a floor of matting with its marks and its lane's number, and its way
## off the scene (back onto the road behind the line, west along it and in at the hangar's
## mouth); the pad; and the marshals' posts along the road's far side, clear of every way off it.
func _build_sites() -> void:
	var inside := HANGAR_AT + Vector3(-26.0, 0.0, 0.0)   # where a Frame stands in the hangar
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		var yaw := float(s[1])
		ground.site(at, yaw, [Vector3(at.x, 0.0, REAR_Z), Vector3(HANGAR_AT.x, 0.0, REAR_Z), inside], float(s[2]))
		mark_site(at, yaw, str(_lane_of({"at": at}) + 3), Color("d8d4c8"), _matting(true), false)
		n += 1
	ground.pad(PAD, 0.0, -PI / 3.0, -1.0)
	mark_pad(PAD, 0.0, Color("d8d4c8"), _matting())
	for x in [-LANE * 1.5, LANE * 0.5, LANE * 1.5]:
		ground.post(Vector3(x, 0.0, REAR_Z + 13.0), Vector3(x, 0.0, REAR_Z))


## The lanes: a wall of gabions out from the line's front between each lane and the next, a board
## with the lane's number on each, and markers up the lanes at each line of targets.
func _build_lanes() -> void:
	var b := YardKit.Batch.new()
	var board := YardKit.flat(Color("f2f0e8"))
	var red := YardKit.flat(Color("c23a2a"))
	var dark := YardKit.skin("gate_dark")
	for k in range(1, 5):   # between each lane and the next
		var x := (k - 0.5 - 2.0) * LANE
		_gabions(b, Vector3(x, 0.0, -FRONT - 9.0), Vector3(2.2, 2.6, 18.0))
	for k in range(5):
		var x := (k - 2) * LANE
		b.box(Vector3(0.2, 3.2, 0.2), Vector3(x + 10.0, 1.6, -FRONT - 1.0), dark)
		b.box(Vector3(2.6, 2.0, 0.14), Vector3(x + 10.0, 3.6, -FRONT - 1.0), board)
		b.box(Vector3(2.7, 0.3, 0.16), Vector3(x + 10.0, 4.75, -FRONT - 1.0), red)
		YardKit.words(ground, str(k + 1), Vector3(x + 10.0, 3.5, -FRONT - 0.9), 1.5, Color("1c1e22"))
		for z in [NEAR_Z, MID_Z, RUN_Z + 8.0, FAR_Z]:   # each line of targets marked at the lane's edges
			for side in [-1.0, 1.0]:
				b.box(Vector3(0.3, 1.6, 0.3), Vector3(x + side * (LANE * 0.5 - 1.0), 0.8, z), red)
				b.box(Vector3(0.34, 0.3, 0.34), Vector3(x + side * (LANE * 0.5 - 1.0), 1.75, z), board)
	b.build(ground)


## What the lanes fire at: two pop-ups at the near line of each, hinged at their feet; a steel
## plate hung from the beam of a frame at the middle line; the hulk of a Sprite at the far line;
## and the running target on its rail across them all. Each is kept with where a round is aimed
## at it.
func _build_targets() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var steel := YardKit.skin("badger_plate", Color(0.8, 0.8, 0.82), 2.0, 0.7, 0.3)
	var face := YardKit.flat(Color("e8e4d8"))
	var mark := YardKit.flat(Color("c23a2a"))
	var bags := YardKit.sandbags()
	var rng := ground.rng
	for k in range(5):
		var x := (k - 2) * LANE
		for side in [-1.0, 1.0]:   # the pop-ups, behind a bank of sandbags that keeps their hinges
			var at := Vector3(x + side * 8.0, 0.0, NEAR_Z)
			b.box(Vector3(5.0, 1.0, 1.4), at + Vector3(0.0, 0.5, 1.4), bags)
			var hinge := Node3D.new()
			hinge.position = at
			ground.add_child(hinge)
			var p := YardKit.Batch.new()
			p.box(Vector3(3.4, 4.8, 0.16), Vector3(0.0, 2.6, 0.0), steel)
			p.box(Vector3(3.0, 4.4, 0.04), Vector3(0.0, 2.6, 0.1), face)
			p.cyl(0.8, 0.8, 0.03, 12, Vector3(0.0, 3.4, 0.13), mark, Vector3(PI * 0.5, 0.0, 0.0))
			p.build(hinge)
			_targets.append({"kind": "popup", "lane": k - 2, "node": hinge, "at": at + Vector3(0.0, 2.8, 0.0), "down": 0.0})
		# The plate: a frame of two posts and a beam, the plate hung from the beam.
		var mid := Vector3(x, 0.0, MID_Z)
		for side in [-1.0, 1.0]:
			b.box(Vector3(0.5, 10.0, 0.5), mid + Vector3(side * 4.8, 5.0, 0.0), dark)
			b.box(Vector3(0.4, 0.4, 3.0), mid + Vector3(side * 4.8, 0.2, 0.0), dark)
		b.box(Vector3(10.2, 0.5, 0.5), mid + Vector3(0.0, 10.0, 0.0), dark)
		var hang := Node3D.new()
		hang.position = mid + Vector3(0.0, 9.7, 0.0)
		ground.add_child(hang)
		var q := YardKit.Batch.new()
		for side in [-1.0, 1.0]:
			q.box(Vector3(0.08, 1.2, 0.08), Vector3(side * 2.6, -0.6, 0.0), dark)
		q.box(Vector3(7.2, 7.6, 0.24), Vector3(0.0, -5.0, 0.0), steel)
		q.box(Vector3(6.6, 7.0, 0.04), Vector3(0.0, -5.0, 0.14), face)
		q.cyl(1.4, 1.4, 0.03, 14, Vector3(0.0, -4.6, 0.17), mark, Vector3(PI * 0.5, 0.0, 0.0))
		q.build(hang)
		_targets.append({"kind": "plate", "lane": k - 2, "node": hang, "at": mid + Vector3(0.0, 4.8, 0.0), "swing": [0.0, 0.0]})
		# The hulk: a Sprite brought in from the front, burnt out, its body down on its side.
		var far := Vector3(x + rng.randf_range(-4.0, 4.0), 0.0, FAR_Z + rng.randf_range(-4.0, 4.0))
		_hulk(b, far, rng.randf() * TAU, rng)
		_targets.append({"kind": "hulk", "lane": k - 2, "node": null, "at": far + Vector3(0.0, 3.6, 0.0)})
		if k % 2 == 1:
			ground.smoke(far + Vector3(0.0, 4.0, 0.0), 5.0, Color(0.32, 0.3, 0.3), 2.0)
	# The running target's rail across every lane, on sleepers, and the target on its sled.
	for z in [RUN_Z - 0.9, RUN_Z + 0.9]:
		b.box(Vector3(2.0 * RUN_SPAN + 20.0, 0.18, 0.18), Vector3(0.0, 0.3, z), steel)
	var x0 := -RUN_SPAN - 10.0
	while x0 <= RUN_SPAN + 10.0:
		b.box(Vector3(0.5, 0.2, 2.8), Vector3(x0, 0.1, RUN_Z), YardKit.flat(Color("4a3c30")))
		x0 += 2.4
	for side in [-1.0, 1.0]:   # its stops at either end, banked
		_gabions(b, Vector3(side * (RUN_SPAN + 14.0), 0.0, RUN_Z), Vector3(4.0, 3.0, 6.0))
	b.build(ground)
	_runner = Node3D.new()
	_runner.position = Vector3(_run["x"], 0.0, RUN_Z)
	ground.add_child(_runner)
	var r := YardKit.Batch.new()
	r.box(Vector3(3.6, 0.8, 2.6), Vector3(0.0, 0.7, 0.0), YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4))
	r.box(Vector3(0.3, 7.0, 0.3), Vector3(0.0, 4.4, 0.3), dark)
	r.box(Vector3(5.2, 6.0, 0.16), Vector3(0.0, 4.6, 0.0), steel)
	r.box(Vector3(4.8, 5.6, 0.04), Vector3(0.0, 4.6, 0.1), face)
	r.cyl(1.1, 1.1, 0.03, 14, Vector3(0.0, 4.9, 0.13), mark, Vector3(PI * 0.5, 0.0, 0.0))
	r.build(_runner)
	ground.blink(Vector3(0.0, 8.2, 0.3), Color("ff2a1a"), 0.8, _runner, 0.3)


## A Sprite's hulk at `at`, turned `yaw`: a carapace down on its side, two legs broken off and
## lying by it, and its plates scorched black.
func _hulk(b: YardKit.Batch, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var burnt := YardKit.flat(Color("2a2624"), 0.95)
	var plate := YardKit.skin("badger_plate", Color(0.42, 0.36, 0.34), 2.4, 0.8, 0.3)
	var rot := Vector3(0.0, yaw, 0.0)
	var on := Basis(Vector3.UP, yaw)
	b.box(Vector3(7.0, 4.4, 9.0), at + on * Vector3(0.0, 2.4, 0.0), plate, Vector3(0.0, yaw, 0.35))
	b.prism(Vector3(6.4, 2.6, 8.4), at + on * Vector3(-0.8, 5.0, 0.0), burnt, Vector3(0.0, yaw, 0.35))
	b.box(Vector3(2.6, 2.0, 3.0), at + on * Vector3(0.0, 2.0, -5.6), burnt, Vector3(0.3, yaw, 0.2))
	for k in range(3):
		var leg := on * Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-6.0, 6.0))
		var lean := rng.randf_range(0.6, 1.3)
		b.box(Vector3(0.9, rng.randf_range(4.0, 7.0), 0.9), at + leg + Vector3(0.0, 1.0, 0.0), burnt if k % 2 == 0 else plate, Vector3(lean, yaw + rng.randf() * PI, 0.0))


## The berm behind the targets: a long bank of earth across the range, its face scarred where
## the rounds go in, and banks of gabions at its ends.
func _build_berm() -> void:
	var b := YardKit.Batch.new()
	var bank := YardKit.skin("dirt", Color(0.86, 0.78, 0.66), 6.0)
	var scar := YardKit.skin("dirt", Color(0.46, 0.42, 0.4), 4.0)
	b.prism(Vector3(BERM.z, BERM.y, BERM.x), Vector3(0.0, BERM.y * 0.5, BERM_Z), bank, Vector3(0.0, PI * 0.5, 0.0))
	var rng := ground.rng
	var slope := atan2(BERM.y, BERM.z * 0.5)
	for k in range(26):   # the scars on its face
		var x := rng.randf_range(-BERM.x * 0.4, BERM.x * 0.4)
		var up := rng.randf_range(1.5, BERM.y - 2.0)
		var z := BERM_Z + BERM.z * 0.5 * (1.0 - up / BERM.y) - 0.05
		var r := rng.randf_range(2.0, 5.0)
		b.cyl(r, r, 0.12, 10, Vector3(x, up, z), scar, Vector3(PI * 0.5 - slope, 0.0, 0.0))
	b.build(ground)


## A point in the field hangar: `v` across its mouth and up from the middle of its threshold,
## `deep` back from it.
func _in(v: Vector3, deep: float) -> Vector3:
	return by(HANGAR_AT, PI * 0.5, v.x, -deep, v.y)


## The field hangar at the road's west end: canvas over an arch of ribs, open to the road on a
## lit floor of matting, with benches and racks down its sides, cases at its mouth and a
## forklift put away.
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
	ground.glow_light(_in(Vector3(0.0, 9.0, 0.0), 14.0), Color("ffdca0"), 10.0 * ground.light("indoors"), 40.0)
	ground.blink(_in(Vector3(0.0, HANGAR_R + 0.7, 0.0), 0.4), Color("ff2a1a"), 2.4)


## The control tower behind the line: four legs braced, a cab of glass with its lamps lit after
## dark, a balcony round it, a red flag at its masthead while the range is firing and a red light
## turning on its roof, and its stair.
func _build_tower() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var panel := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	var at := TOWER_AT
	var cab := Vector3(at.x, TOWER_H, at.z)
	for x in [-2.6, 2.6]:
		for z in [-2.6, 2.6]:
			b.box(Vector3(0.45, TOWER_H, 0.45), Vector3(at.x + x, TOWER_H * 0.5, at.z + z), dark)
	for y in [4.0, 9.0, 14.0, 19.0]:
		for k in range(4):
			var turn := k * PI * 0.5
			var out := Vector3(sin(turn), 0.0, cos(turn)) * 2.6
			b.box(Vector3(7.4, 0.18, 0.18), Vector3(at.x, y, at.z) + out, dark, Vector3(0.0, turn, 0.62 * (1.0 if (k + int(y)) % 2 == 0 else -1.0)))
	b.box(Vector3(8.4, 0.4, 8.4), cab, panel)                                          # the cab's floor and the balcony
	b.box(Vector3(6.4, 1.2, 6.4), cab + Vector3(0.0, 0.8, 0.0), panel)                  # its sill
	b.box(Vector3(6.2, 1.9, 6.2), cab + Vector3(0.0, 2.35, 0.0), ground.inside(Color("cfe6ff"), 1.4))   # its glass, lit from inside after dark
	b.box(Vector3(7.2, 0.35, 7.2), cab + Vector3(0.0, 3.5, 0.0), dark)                  # its roof
	for k in range(4):   # the balcony's rail
		var turn := k * PI * 0.5
		b.box(Vector3(8.4, 1.0, 0.1), cab + Vector3(sin(turn), 0.0, cos(turn)) * 4.15 + Vector3(0.0, 0.7, 0.0), dark, Vector3(0.0, turn, 0.0))
	for k in range(int(TOWER_H / 2.6)):   # the stair up its south face, flight by flight
		var y := 1.4 + k * 2.6
		b.box(Vector3(2.0, 0.16, 4.2), Vector3(at.x + (1.2 if k % 2 == 0 else -1.2), y, at.z + 3.6), panel, Vector3(0.55 * (1.0 if k % 2 == 0 else -1.0), PI * 0.5, 0.0))
	b.box(Vector3(0.14, 7.0, 0.14), cab + Vector3(2.8, 7.0, 2.8), dark)                  # the flag's mast
	b.box(Vector3(2.8, 1.8, 0.06), cab + Vector3(4.2, 9.6, 2.8), YardKit.flat(Color("d42a1e")))
	b.build(ground)
	ground.blink(cab + Vector3(0.0, 3.9, 0.0), Color("ff2a1a"), 1.1, null, 0.4)


## Range control's ground off the line's east end, on a hardstand of its own: a stand of three tiers
## where officers watch the firing, the range's flag on its mast, and an ambulance and a fire tender
## standing by, their lights going.
func _build_control() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var plank := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	b.box(Vector3(30.0, 0.05, 30.0), Vector3(CONTROL.x + 6.0, 0.02, CONTROL.z - 6.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 6.0))
	for k in range(3):   # the stand's tiers, a step up and back each, facing west along the line
		b.box(Vector3(1.6, 0.6 * (k + 1), 10.0), CONTROL + Vector3(-1.6 + k * 1.6, 0.3 * (k + 1), 0.0), plank)
	for z in [-5.0, 5.0]:
		b.box(Vector3(4.8, 0.1, 0.1), CONTROL + Vector3(0.0, 2.75, z), dark)
	b.box(Vector3(0.12, 1.0, 10.0), CONTROL + Vector3(2.35, 2.3, 0.0), dark)   # its back rail
	var mast := CONTROL + Vector3(-9.0, 0.0, -18.0)   # the range's flag, flying while it fires
	b.box(Vector3(0.16, 12.0, 0.16), mast + Vector3(0.0, 6.0, 0.0), dark)
	b.box(Vector3(3.2, 2.0, 0.06), mast + Vector3(1.7, 10.8, 0.0), YardKit.flat(Color("d42a1e")))
	work_stand(b, FOOT, SITES[0][0])
	b.build(ground)
	# The ambulance and the tender, noses west toward the line, lights going.
	var red := YardKit.flat(Color("d42a1e"))
	var amb := YardWheels.make("van")
	amb.position = CONTROL + Vector3(8.0, 0.0, -14.0)
	amb.rotation.y = PI * 0.5
	ground.add_child(amb)
	var c := YardKit.Batch.new()
	c.box(Vector3(1.2, 0.04, 0.34), Vector3(0.0, 2.08, 0.45), red)
	c.box(Vector3(0.34, 0.04, 1.2), Vector3(0.0, 2.08, 0.45), red)
	for side in [-1.0, 1.0]:
		c.box(Vector3(0.04, 0.3, 0.9), Vector3(side * 0.9, 1.5, 0.9), red)
		c.box(Vector3(0.04, 0.9, 0.3), Vector3(side * 0.9, 1.5, 0.9), red)
	c.build(amb, false)
	ground.blink(Vector3(-0.45, 2.16, -1.2), Color("3a7cff"), 0.5, amb, 0.13)
	ground.blink(Vector3(0.45, 2.16, -1.2), Color("ff2a1a"), 0.5, amb, 0.13)
	var tender := ground.motor("lorry_tank", ground)
	tender.position = CONTROL + Vector3(9.0, 0.0, -4.0)
	tender.rotation.y = PI * 0.5


## The ammunition point east of the line: three bays of gabions open to the road, cases and drums
## stacked in them, a net on poles over the middle one, and the vehicles parked beside it.
func _build_ammo() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var olive := YardKit.skin("clydesdale_panel", Color(0.42, 0.46, 0.34), 1.6)
	var band := YardKit.flat(Color("e8b820"))
	var drum := YardKit.flat(Color("59604c"), 0.6, 0.3)
	var pole := YardKit.skin("gate_dark")
	for k in range(3):
		var mid := AMMO + Vector3(6.0 + k * 15.0, 0.0, 0.0)
		_gabions(b, mid + Vector3(0.0, 0.0, 5.6), Vector3(14.4, 2.6, 2.0))
		for side in [-1.0, 1.0]:
			_gabions(b, mid + Vector3(side * 6.2, 0.0, 0.0), Vector3(2.0, 2.6, 9.2))
		if k == 2:   # drums on end, three rows
			for d in range(18):
				b.cyl(0.3, 0.3, 0.9, 10, mid + Vector3(-3.6 + (d % 6) * 0.68, 0.45, 3.6 - int(d / 6.0) * 0.68), drum)
		else:        # cases, stacked to the wall's top at the back
			for c in range(16):
				var high := 1 + (c % 4 + k) % 3
				for y in range(high):
					var at := mid + Vector3(-4.2 + (c % 4) * 2.1 + rng.randf_range(-0.1, 0.1), 0.3 + y * 0.6, 3.8 - int(c / 4.0) * 1.5)
					b.box(Vector3(1.8, 0.6, 1.0), at, olive)
					b.box(Vector3(1.84, 0.64, 0.1), at, band)
		if k == 1:   # the net
			for x in [-5.0, 5.0]:
				for z in [-4.0, 4.4]:
					b.box(Vector3(0.12, 4.2, 0.12), mid + Vector3(x, 2.1, z), pole)
			b.box(Vector3(11.4, 0.08, 9.6), mid + Vector3(0.0, 4.2, 0.2), YardKit.flat(CANVAS[2].darkened(0.25)), Vector3(-0.05, 0.0, 0.0))
	b.build(ground)
	for k in range(3):   # the lorries that bring it, parked nose out to the road
		var v := YardWheels.make("lorry_tank" if k == 1 else "lorry_tilt")
		v.position = Vector3(AMMO.x + 52.0 + k * 4.6, 0.0, AMMO.z + 4.0)
		v.rotation.y = 0.0
		ground.add_child(v)


## A ridge tent standing on `at`, its door in its east end: `size` its width, its ridge's height
## and its length; a lantern shows at the door of one that is `lit`.
func _tent(b: YardKit.Batch, at: Vector3, size: Vector3, tint: Color, lit: bool) -> void:
	var canvas := YardKit.flat(tint)
	var wall := size.y * 0.45
	b.box(Vector3(size.x, wall, size.z), Vector3(at.x, wall * 0.5, at.z), canvas)
	b.prism(Vector3(size.x + 0.4, size.y - wall, size.z + 0.3), Vector3(at.x, wall + (size.y - wall) * 0.5, at.z), canvas)
	var door := ground.inside(Color("ffd9a0"), 1.8) if lit else YardKit.flat(tint.darkened(0.55))
	b.box(Vector3(size.x * 0.24, size.y * 0.62, 0.06), Vector3(at.x, size.y * 0.31, at.z + size.z * 0.5 + 0.17), door)


## The tent lines at the west end, south of the road behind the line: three rows, a lantern at as
## many doors as the hour has lit.
func _build_tents() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var share := minf(1.0, ground.light("windows") * 2.4)
	for row in range(3):
		for col in range(6):
			var at := Vector3(-150.0 + col * 6.6 + (row % 2) * 1.4, 0.0, 70.0 + row * 10.4)
			_tent(b, at, Vector3(4.6, 2.9, 7.4), CANVAS[(row + col) % 2], rng.randf() < share)
	b.build(ground)


## The command post: a long tent, an awning out toward the line over the map table behind a
## wall of sandbags, and two aerials over it; and the windsock by the pad.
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
	b.box(Vector3(8.2, 1.1, 0.7), table + Vector3(0.3, 0.55, -4.5), bags)
	b.box(Vector3(0.7, 1.1, 5.0), table + Vector3(4.05, 0.55, -2.3), bags)
	for k in range(2):   # the aerials: a mast with its spreaders
		var tall := 22.0 - k * 6.0
		var at := POST + Vector3(-6.0 + k * 5.0, 0.0, 12.0 - k * 2.0)
		b.box(Vector3(0.2, tall, 0.2), at + Vector3(0.0, tall * 0.5, 0.0), dark)
		for y in [tall - 0.6, tall - 2.6]:
			b.box(Vector3(2.2, 0.08, 0.08), at + Vector3(0.0, y, 0.0), dark)
		ground.blink(at + Vector3(0.0, tall + 0.3, 0.0), Color("ff2a1a"), 1.6 + k * 0.5, null, 0.22)
	# The windsock by the pad: its pole here, the sock its own to swing (tick), streaming east-south-east
	# on the wind from the west that the smoke drifts on.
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


## The north end: the wire's wall of gabions with its gate at the track's head, the sentry's box
## behind sandbags, and the watchtower with its searchlight.
func _build_north() -> void:
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	var panel := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	var bags := YardKit.sandbags()
	var gx := TRACK_X
	for span in [Vector2(-560.0, gx - 7.5), Vector2(gx + 7.5, 560.0)]:
		_gabions(b, Vector3((span.x + span.y) * 0.5, 0.0, WIRE_Z), Vector3(span.y - span.x, 1.4, 1.3))
	for x in [-7.5, 7.5]:
		b.box(Vector3(0.9, 3.6, 0.9), Vector3(gx + x, 1.8, WIRE_Z), panel)
		b.box(Vector3(0.6, 0.4, 0.6), Vector3(gx + x, 3.8, WIRE_Z), ground.lit(Color("fff1d0"), 3.0))
	b.box(Vector3(9.0, 0.24, 0.24), Vector3(gx + 5.0, 4.6, WIRE_Z + 1.0), YardKit.hazard(0.8), Vector3(0.0, 0.0, 1.99))   # the boom, up
	b.box(Vector3(1.7, 2.5, 1.7), Vector3(gx + 10.4, 1.25, WIRE_Z + 2.3), panel)                                           # the sentry's box
	b.prism(Vector3(2.1, 0.7, 2.1), Vector3(gx + 10.4, 2.85, WIRE_Z + 2.3), dark)
	b.box(Vector3(4.6, 1.1, 0.7), Vector3(gx - 10.4, 0.55, WIRE_Z + 4.4), bags)                                           # a post across from it
	b.box(Vector3(0.7, 1.1, 3.4), Vector3(gx - 12.4, 0.55, WIRE_Z + 2.6), bags)
	# The watchtower: four legs braced, a deck with a waist-high wall, a roof on posts.
	var deck := Vector3(GUARD.x, GUARD_H, GUARD.z)
	for x in [-1.9, 1.9]:
		for z in [-1.9, 1.9]:
			b.box(Vector3(0.36, GUARD_H, 0.36), Vector3(GUARD.x + x, GUARD_H * 0.5, GUARD.z + z), dark)
			b.box(Vector3(0.14, 2.6, 0.14), deck + Vector3(x * 1.16, 1.5, z * 1.16), dark)
	for y in [3.4, 8.2]:
		for k in range(4):
			var turn := k * PI * 0.5
			var out := Vector3(sin(turn), 0.0, cos(turn)) * 1.9
			b.box(Vector3(5.6, 0.16, 0.16), Vector3(GUARD.x, y, GUARD.z) + out, dark, Vector3(0.0, turn, 0.72 * (1.0 if (k + int(y)) % 2 == 0 else -1.0)))
	b.box(Vector3(5.0, 0.3, 5.0), deck, panel)
	for k in range(4):
		var turn := k * PI * 0.5
		b.box(Vector3(5.0, 1.1, 0.16), deck + Vector3(sin(turn), 0.0, cos(turn)) * 2.42 + Vector3(0.0, 0.7, 0.0), panel, Vector3(0.0, turn, 0.0))
	b.box(Vector3(5.8, 0.24, 5.8), deck + Vector3(0.0, 2.9, 0.0), dark)
	b.box(Vector3(0.08, GUARD_H, 0.6), Vector3(GUARD.x, GUARD_H * 0.5, GUARD.z + 2.14), YardKit.skin("badger_ladder"))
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
	var reach := 110.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 9.0
	cone.height = reach
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var tilt := Node3D.new()
	tilt.rotation.x = -atan2(at.y, reach)
	_search.add_child(tilt)
	var beam := YardKit.part(tilt, cone, YardKit.glow(Color(0.86, 0.92, 1.0, 0.05 * k), 1.0, true), Vector3(0.0, 0.0, -reach * 0.5), false)
	beam.rotation.x = PI * 0.5
	var pool := QuadMesh.new()
	pool.size = Vector2(20.0, 50.0)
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
	for k in range(70):
		var at := Vector3(rng.randf_range(-300.0, 300.0), 0.0, rng.randf_range(-520.0, ROAD_Z - 12.0))
		var r := rng.randf_range(4.0, 12.0)
		if absf(at.x - TRACK_X) < r + 5.0:   # the road out stays whole
			continue
		b.cyl(r, r, 0.06, 14, Vector3(at.x, 0.03, at.z), scorch)
		b.cyl(r * 0.55, r * 0.55, 0.07, 12, Vector3(at.x, 0.045, at.z), pit)
	for k in range(44):
		var at := Vector3(rng.randf_range(-280.0, 280.0), 0.0, rng.randf_range(-460.0, ROAD_Z - 8.0))
		if absf(at.x - TRACK_X) < 8.0:
			continue
		var tall := rng.randf_range(6.0, 16.0)
		b.cyl(0.12, 0.4, tall, 6, Vector3(at.x, tall * 0.5, at.z), burnt, Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)))
		for j in range(rng.randi_range(1, 3)):
			var long := rng.randf_range(1.6, 3.6)
			var up := rng.randf_range(0.45, 0.85) * tall
			var lean := rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
			b.box(Vector3(0.16, long, 0.16), Vector3(at.x + sin(lean) * long * 0.5, up + cos(lean) * long * 0.5, at.z), burnt, Vector3(0.0, 0.0, -lean))
	var x := -260.0
	while x <= 260.0:   # the hedgehogs: three beams crossed
		if absf(x - TRACK_X) > 9.0:
			var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0.85, ROAD_Z - 9.0 + rng.randf_range(-0.8, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(0.9, 0.0, 0.0))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, 0.8))
			b.box(Vector3(0.24, 2.6, 0.24), at, rust, Vector3(-0.45, 0.0, -0.8))
		x += 5.2
	ground.hills(b, 420.0, 520.0)
	b.build(ground, false)
	for k in range(3):   # the front still burning here and there
		ground.smoke(Vector3(rng.randf_range(-260.0, 200.0), 2.0, rng.randf_range(-480.0, -330.0)), 16.0, Color(0.36, 0.34, 0.34), 3.2)


## The lamps: a mast on its generator's trailer behind each firing point, one by the pad, one at
## the ammunition point and one at the range's east edge out past the line, over the near lanes.
## Eight, every one the setting has.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	var paint := YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 2.4)
	var tyre := YardKit.flat(Color("121316"))
	var masts: Array = []   # [where, what it lights]
	for s in SITES:
		var at: Vector3 = s[0]
		masts.append([at + Vector3(-LANE * 0.5, 0.0, 2.0 - FRONT), at])
	masts.append([PAD + Vector3(StagingGround.SITE.x * 0.5 + 4.0, 0.0, StagingGround.SITE.y * 0.5 - 2.0), PAD])
	masts.append([AMMO + Vector3(-4.0, 0.0, 12.0), AMMO + Vector3(18.0, 0.0, 0.0)])
	masts.append([MAST, Vector3(2.0 * LANE, 0.0, NEAR_Z + 14.0)])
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


## The two lights the firing throws after dark, among the setting's six with no beam: one at the
## muzzles of the Frame that fired last, one where its rounds land. Dark until they flash (tick).
func _build_shot_lights() -> void:
	if ground.light("lamps") <= 0.0:
		return
	_muzzle_light = ground.glow_light(Vector3(0.0, 6.0, -6.0), Color("ffc27a"), 0.01, 30.0)
	_hit_light = ground.glow_light(Vector3(0.0, 4.0, MID_Z), Color("ffb070"), 0.01, 34.0)
	_muzzle_light.light_energy = 0.0
	_hit_light.light_energy = 0.0


## After dark the front is never quiet: flares hang over it on their parachutes, drifting down, and
## its guns flash along the hills.
func _build_night() -> void:
	var k := ground.light("lamps")
	if k <= 0.0:
		return
	for n in range(3):
		var mat := YardKit.own(YardKit.glow(Color(1.0, 0.96, 0.82, 1.0), 4.0, true))
		mat.albedo_texture = YardKit.falloff()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(9.0, 9.0)
		var mi := YardKit.part(ground, quad, mat, Vector3.ZERO, false)
		var f := {"mesh": mi, "mat": mat, "t": 0.0, "life": 1.0, "from": Vector3.ZERO}
		_set_flare(f, ground.rng.randf())
		_flares.append(f)
	for n in range(6):
		var mat := YardKit.own(YardKit.glow(Color(1.0, 0.7, 0.4, 0.0), 3.0, true))
		mat.albedo_texture = YardKit.falloff()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(60.0, 26.0)
		var mi := YardKit.part(ground, quad, mat, Vector3.ZERO, false)
		var g := {"mesh": mi, "mat": mat, "wait": ground.rng.randf_range(0.5, 9.0), "t": 9.0}
		_place_gun(g)
		_guns.append(g)


## Where one of the front's guns flashes next: somewhere along the hills from the north round to the
## west, where the front lies.
func _place_gun(g: Dictionary) -> void:
	var a := ground.rng.randf_range(-1.3, -0.1)
	var r := ground.rng.randf_range(480.0, 540.0)
	(g["mesh"] as MeshInstance3D).position = Vector3(sin(a) * r, 8.0, -cos(a) * r)


## A flare lit over the front, `into` of the way through its life already.
func _set_flare(f: Dictionary, into: float = 0.0) -> void:
	var rng := ground.rng
	f["life"] = rng.randf_range(26.0, 40.0)
	f["t"] = into * float(f["life"])
	f["from"] = Vector3(rng.randf_range(-480.0, -60.0), rng.randf_range(150.0, 190.0), rng.randf_range(-480.0, -260.0))


func crew() -> void:
	var hands := ground.pace("hands")
	var wheels := ground.pace("wheels")
	var seats := _seats()
	for k in range(3):   # at the fire
		var t := ground.tech("mechanic" if k < 2 else "loader", FIRE + Vector3(cos(seats[k]), 0.0, sin(seats[k])) * 1.5)
		t.stand("sit")
		t.face(FIRE)
	var sentry := ground.tech("officer", Vector3(TRACK_X + 8.6, 0.0, WIRE_Z + 2.4))           # at the gate
	sentry.face(Vector3(TRACK_X, 0.0, WIRE_Z + 2.4))
	var watch := ground.tech("officer", Vector3(GUARD.x + 0.6, GUARD_H + 0.15, GUARD.z - 1.4))   # and up the watchtower
	watch.face(Vector3(GUARD.x, GUARD_H, GUARD.z - 40.0))
	var deck := Vector3(TOWER_AT.x, TOWER_H + 0.2, TOWER_AT.z)
	var spotter := ground.tech("officer", deck + Vector3(-1.6, 0.0, -3.4))                   # on the control tower's balcony, over the lanes
	spotter.stand("point")
	spotter.face(Vector3(0.0, 0.0, MID_Z))
	for k in range(5):   # on range control's stand, watching the lanes
		var tier := k % 3
		var t := ground.tech("officer" if k != 3 else "mechanic", CONTROL + Vector3(-1.6 + tier * 1.6, 0.6 * (tier + 1), -3.6 + k * 1.8))
		t.stand(["stand", "talk", "point", "stand", "talk"][k])
		t.face(Vector3(20.0, 0.0, MID_Z))
	var table := POST + Vector3(7.2, 0.0, 1.0)
	var plotter := ground.tech("officer", table + Vector3(0.2, 0.0, -1.3))                    # over the map
	plotter.stand("slate")
	plotter.face(table)
	var chief := ground.tech("officer", table + Vector3(-1.75, 0.0, 0.2))
	chief.stand("point")
	chief.face(table)
	var mouth := HANGAR_AT + Vector3(3.0, 0.0, HANGAR_R - 3.0)
	ground.pair(mouth)                                                                          # in the hangar's mouth
	ground.pair(AMMO + Vector3(6.0, 0.0, -12.0), ["loader", "officer"])                         # at the ammunition point
	ground.pair(Vector3(TOWER_AT.x + 7.0, 0.0, TOWER_AT.z), ["officer", "mechanic"])           # at the tower's foot
	ground.walker("loader", Vector3(-120.0, 0.0, 66.0), [Vector3(-124.0, 0.0, 66.0), Vector3(-80.0, 0.0, 66.0), Vector3(-80.0, 0.0, 88.0)])   # between the tent lines and the post
	# The line's officers, up and down behind the firing points, and back.
	ground.walker("officer", Vector3(-40.0, 0.0, FRONT + 7.0), [Vector3(-LANE * 2.0 - 8.0, 0.0, FRONT + 7.0), Vector3(LANE - 10.0, 0.0, FRONT + 7.0)])
	ground.walker("officer", Vector3(50.0, 0.0, FRONT + 10.0), [Vector3(LANE * 2.0 + 8.0, 0.0, FRONT + 10.0), Vector3(-10.0, 0.0, FRONT + 10.0)])
	# Cases carried from the stacks at the ammunition point out to a lorry by it, and back.
	for k in range(2):
		var x := AMMO.x + 3.0 + k * 1.2
		ground.porter([Vector3(x, 0.0, AMMO.z + 1.6 - k * 0.8), Vector3(x - 2.0, 0.0, AMMO.z - 5.0), Vector3(AMMO.x - 0.4 + k * 1.4, 0.0, AMMO.z - 8.4)])
	ground.pair(Vector3(-LANE * 2.0 - 16.0, 0.0, FRONT + 10.0), ["loader", "mechanic"])         # at the line's west end
	ground.pair(Vector3(PAD.x - 18.0, 0.0, PAD.z + 6.0), ["officer", "mechanic"])               # by the pad
	ground.walker("mechanic", Vector3(-92.0, 0.0, REAR_Z + 8.0), [Vector3(-92.0, 0.0, REAR_Z + 8.0), Vector3(-60.0, 0.0, 88.0), Vector3(-92.0, 0.0, REAR_Z + 8.0), Vector3(HANGAR_AT.x + 12.0, 0.0, REAR_Z + 8.0)])   # from the hangar to the post and back
	if hands > 2.0:   # at a rush: more of the crew about
		ground.pair(AMMO + Vector3(-20.0, 0.0, -14.0), ["officer", "loader"])                  # by the ammunition point
		ground.walker("loader", Vector3(AMMO.x - 14.0, 0.0, AMMO.z - 14.0), [Vector3(AMMO.x - 14.0, 0.0, REAR_Z + 8.0), Vector3(AMMO.x - 14.0, 0.0, AMMO.z + 6.0)])
		ground.pair(FIRE + Vector3(4.0, 0.0, -3.0), ["mechanic", "loader"])
	# The tugs: cases out along the road behind the line from the ammunition point and back, on
	# the road's north side going west and its south side coming back.
	var loop := [Vector3(AMMO.x - 4.0, 0.0, AMMO.z - 6.0), Vector3(AMMO.x - 4.0, 0.0, REAR_Z - 2.2), Vector3(-LANE * 2.0 - 14.0, 0.0, REAR_Z - 2.2), Vector3(-LANE * 2.0 - 14.0, 0.0, REAR_Z + 2.2), Vector3(AMMO.x - 8.0, 0.0, REAR_Z + 2.2), Vector3(AMMO.x - 8.0, 0.0, AMMO.z - 6.0)]
	ground.drive(ground.motor("tug"), loop, 3.2, Vector2(3.0, 9.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_drums")])
	ground.drive(ground.motor("tug"), loop, 2.8, Vector2(4.0, 10.0), [YardWheels.make("trailer_crates")], 2)
	ground.drive(ground.motor("tug"), loop, 3.0, Vector2(4.0, 12.0), [YardWheels.make("trailer_drums")], 4)
	if wheels > 2.0:
		ground.drive(ground.motor("tug"), loop, 3.1, Vector2(3.0, 9.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_crates")], 1)
	# A forklift at the ammunition point, between its bays and the lorries.
	ground.drive(ground.motor("forklift"), [Vector3(AMMO.x + 21.0, 0.0, AMMO.z - 8.0), Vector3(AMMO.x + 44.0, 0.0, AMMO.z - 8.0), Vector3(AMMO.x + 44.0, 0.0, AMMO.z - 11.0), Vector3(AMMO.x + 21.0, 0.0, AMMO.z - 11.0)], 2.2, Vector2(5.0, 12.0))
	# A lorry from the track along the road past the camp to the ammunition point, and back.
	ground.drive(YardWheels.make("lorry_tilt"), [Vector3(TRACK_X + 4.0, 0.0, 300.0), Vector3(TRACK_X + 4.0, 0.0, 110.2), Vector3(AMMO.x + 30.0, 0.0, 110.2), Vector3(AMMO.x + 30.0, 0.0, 113.8), Vector3(TRACK_X - 4.0, 0.0, 113.8), Vector3(TRACK_X - 4.0, 0.0, 300.0)], 4.0, Vector2(10.0, 26.0))
	# The convoy on the road past the wire: east along the near side, a wait out of sight, and back
	# along the far side; and lorries up the track and out through the gate.
	var column: Array = []
	for kind in ["lorry_tilt", "lorry_tilt", "lorry_tank", "lorry_tilt"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		column.append(v)
	ground.traffic(column, [Vector3(-620.0, 0.0, ROAD_Z + 1.9), Vector3(620.0, 0.0, ROAD_Z + 1.9)], CONVOY_SPEED, Vector2(6.0, 20.0) if wheels > 2.0 else Vector2(14.0, 34.0), 11.5)
	var back: Array = []
	for kind in ["lorry_tank", "lorry_tilt", "lorry_tilt"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		back.append(v)
	ground.traffic(back, [Vector3(620.0, 0.0, ROAD_Z - 1.9), Vector3(-620.0, 0.0, ROAD_Z - 1.9)], CONVOY_SPEED, Vector2(10.0, 30.0), 11.5)
	var up: Array = []
	for kind in ["lorry_tilt", "lorry_tank"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		up.append(v)
	ground.traffic(up, [Vector3(TRACK_X + 1.9, 0.0, 420.0), Vector3(TRACK_X + 1.9, 0.0, -620.0)], 8.0, Vector2(12.0, 36.0), 11.5)


# ---------------------------------------------------------------- the firing

## What a Frame on `site` fires at: one of what stands up its lane, or the running target as it
## crosses the lane, chosen anew each string; a pop-up lying down is not, till it is up again.
func target(site: Dictionary) -> Dictionary:
	var lane := _lane_of(site)
	var picks: Array = []
	for t in _targets:
		if int(t["lane"]) == lane and float(t.get("down", 0.0)) <= 0.0:
			picks.append(t)
	if _runner != null and absf(_runner.position.x - lane * LANE) < LANE * 0.4:
		picks.append({"kind": "runner", "lane": lane})
	if picks.is_empty():
		return {"at": Vector3(lane * LANE, 4.0, BERM_Z + BERM.z * 0.3), "target": {"kind": "berm"}}
	var t: Dictionary = picks[ground.rng.randi_range(0, picks.size() - 1)]
	if t["kind"] == "runner":
		return {"at": _runner.position + Vector3(0.0, 4.6, 0.0), "target": t}
	return {"at": t["at"], "target": t}


## Where a flyer over the range at `at`, going at `velocity`, fires: the ground its guns bear on
## ahead of it, down the line of a shallow dive, where that is inside the lanes between the pop-ups
## and the hulks.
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
## pop-up falls, a plate swings on its hangers, the running target shakes on its sled.
func _land(s: Dictionary) -> void:
	var at: Vector3 = s["to"]
	var big := int(s["kind"]) == ShotTrail.ARC
	landed += 1
	var colour: Color = s["colour"]
	_burst("flash", at, colour.lerp(Color.WHITE, 0.45), 0.32 if big else 0.2, 11.0 if big else 5.5, 0.0)
	_burst("dust", Vector3(at.x, maxf(1.2, at.y * 0.5), at.z + 0.8), Color(0.72, 0.64, 0.54), 2.6 if big else 1.4, 16.0 if big else 6.5, 3.0 if big else 1.4)
	if _hit_light != null:
		_hit_light.position = at + Vector3(0.0, 2.0, 3.0)
		_hit_light.light_color = colour.lerp(Color.WHITE, 0.4)
		_hit_light.light_energy = 12.0 if big else 6.0
	var t: Dictionary = s["aim"]
	match str(t.get("kind", "")):
		"popup":
			if float(t["down"]) <= 0.0:
				t["down"] = ground.rng.randf_range(4.0, 8.0)
		"plate":
			var swing: Array = t["swing"]
			swing[1] = float(swing[1]) + (1.6 if big else 0.7)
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
	if _fire != null:
		var f := 0.7 + 0.2 * sin(_clock * 11.0) + 0.1 * sin(_clock * 23.7 + 1.3)
		_fire.light_energy = 3.2 * f
		_flame.scale = Vector3(0.8 + 0.3 * f, 0.7 + 0.6 * f, 1.0)
	if _search != null:
		_search.rotation.y = 0.35 + 0.75 * sin(_clock * 0.22)
	if _sock != null:
		_sock.rotation = Vector3(0.2 + 0.07 * sin(_clock * 1.7), 1.16 + 0.3 * sin(_clock * 0.5) + 0.08 * sin(_clock * 2.9), 0.0)
	_tick_runner(delta)
	_tick_targets(delta)
	_tick_shots(delta)
	_tick_bursts(delta)
	_tick_night(delta)
	if _muzzle_light != null:
		_muzzle_light.light_energy = move_toward(_muzzle_light.light_energy, 0.0, delta * 60.0)
		_hit_light.light_energy = move_toward(_hit_light.light_energy, 0.0, delta * 40.0)


## The running target: along its rail one way, a stop at the end, and back.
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


## The pop-ups falling and coming up again, and the plates swinging back to rest on their hangers.
func _tick_targets(delta: float) -> void:
	for t in _targets:
		match str(t["kind"]):
			"popup":
				var hinge: Node3D = t["node"]
				var down := float(t["down"])
				if down > 0.0:
					t["down"] = down - delta
					hinge.rotation.x = move_toward(hinge.rotation.x, -PI * 0.5, delta * 5.0)
				else:
					hinge.rotation.x = move_toward(hinge.rotation.x, 0.0, delta * 1.8)
			"plate":
				var swing: Array = t["swing"]
				var rate := float(swing[1]) - (float(swing[0]) * 9.0 + float(swing[1]) * 1.1) * delta
				swing[1] = rate
				swing[0] = float(swing[0]) + rate * delta
				(t["node"] as Node3D).rotation.x = float(swing[0])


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


## The flares over the front drifting down and burning out, lit again elsewhere; the front's guns
## flashing along the hills now and then.
func _tick_night(delta: float) -> void:
	for f in _flares:
		f["t"] = float(f["t"]) + delta
		var life := float(f["life"])
		if float(f["t"]) >= life:
			_set_flare(f)
		var u := float(f["t"]) / life
		var mi: MeshInstance3D = f["mesh"]
		mi.position = (f["from"] as Vector3) + Vector3(2.0 * u * life * 0.08, -u * life * 2.6, 0.0)
		var k := minf(1.0, float(f["t"]) * 2.0) * (1.0 - pow(u, 6.0)) * (0.85 + 0.15 * sin(float(f["t"]) * 17.0))
		(f["mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.96, 0.82, k)
	for g in _guns:
		g["wait"] = float(g["wait"]) - delta
		g["t"] = float(g["t"]) + delta
		if float(g["wait"]) <= 0.0:
			g["wait"] = ground.rng.randf_range(1.5, 9.0)
			g["t"] = 0.0
			_place_gun(g)
		var k := clampf(1.0 - float(g["t"]) / 0.5, 0.0, 1.0)
		(g["mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.7, 0.4, 0.55 * k * k)
