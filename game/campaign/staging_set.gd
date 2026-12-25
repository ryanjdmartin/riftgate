class_name StagingSet
extends RefCounted

## A setting of the staging ground (StagingGround): where the scene is. It builds the ground and
## what stands on it; gives the ground its sites (where the Frames stand between operations, each
## with its way off the scene into the setting's great bay), its pad (where a flyer lifts off and
## comes down) and its marshals' posts; puts out the crew and the wheels its bustle calls for
## beyond a Frame's own; and says where the lens stands for each view of it and where its sky's
## scars stand. What the hour lights and how busy the place is are the ground's to say
## (`light`, `pace`, `lit`, `inside`), and so is everything a setting builds with (`site`, `pad`,
## `post`, `lamp`, `tower`, `flood`, `glow_light`, `clouds`, `hills`, `tech`, `pair`, `walker`,
## `porter`, `motor`, `drive`, `blink`). North is -z, and a facing is a turn from it: 0 north, a
## quarter turn (PI / 2) west.
##
## A setting has four views of itself (StagingGround.VIEWS: from a person's height among the
## Frames, up on the deck of a work stand, from a mast, from a roof and from the air), no two alike
## in where they stand and what they look across, and none straight down the line its Frames taxi on.

const EYE_M := 1.7           # a person's eye over what they stand on
const STEP_M := 4.0          # the deck of the work stand that the lens at a person's height stands on (`work_stand`): up off the ground, so that the work before it spreads out down the picture instead of piling on the skyline, and still among the Frames
const FOOT_FOV := Vector2(26.0, 68.0)   # degrees, top to bottom: how far the lens at a person's height is drawn in, and let out
const FOOT_FILL := Vector2(0.88, 0.62)   # the share of the picture a Frame's box seen from there takes at the most: across it, and up it between the screen's own bands
const KIT_ROOM := 5.5        # metres out from a Frame's flank that the crew's kit stands within (StagingWorks),
const KIT_TOP := 2.6         # and how high: a cart, a trailer, whoever works at them
const HOLD := 0.88           # the share of the way to the picture's side edge a Frame may reach before a view that stands still turns to bring it in
const LOOK_ROOM := 0.85      # the share of what the first site's Frame leaves free at the picture's side edge that a lens's own slow look may take up
const LOOK_OVER := Vector2(4.5, 3.5)   # one of the crew who comes out from the lens to the first site's Frame looks it over from this far out from its kit's flank and past its nose, clear of its kit and the inspector's round (StagingWorks)
const SET_DOWN := Vector2(6.0, 2.4)    # and a loader sets down the cases carried out to it this far out and past
const WAY_LEG := 30.0        # metres between the points of a flyer's way (`banked`)

var ground: StagingGround
var stand_ground := PackedVector2Array()   # the corners on the ground of what the work stand covers (`work_stand`), once it is built


## The ground and all that stands on it, its sites, its pad and its marshals' posts among them.
func build() -> void:
	pass


## Who is out besides the Frames' own crews, and what drives about, by the bustle.
func crew() -> void:
	pass


## Where the lens stands for `view`, what it looks at, and its field of view in degrees top to
## bottom, as the setting composes it; and, for a view that has two of the crew standing by the
## lens, where (`foot_view`). The ground takes it through `lens`.
func eye(_view: String) -> Array:
	return [Vector3(30.0, 14.0, 40.0), Vector3(0.0, 2.0, -30.0), 62.0]


## The lens the ground takes for `view`: `eye`'s, and one that stands still (a mast's, a roof's,
## the air's) turned to hold the first site's Frame (`held`).
func lens(view: String) -> Array:
	var from := eye(view)
	return from if from.size() > 3 else held(from)


## A view that stands still, turned about where it stands, and no further than it needs, so the
## Frame on the first site (StagingGround.hero) is whole across the picture whatever chassis it
## is: one whose box runs past HOLD of the way to a side edge is brought in to it, and one too
## wide for both edges is put in the middle. A Frame already inside leaves the view as it is.
func held(from: Array) -> Array:
	var eye_at: Vector3 = from[0]
	var aim: Vector3 = from[1]
	var half := _half_width(float(from[2]))
	for _turn in range(4):
		var across := reach(eye_at, aim, float(from[2]))
		var off := 0.0
		if across.y - across.x >= 2.0 * HOLD:
			off = (across.x + across.y) * 0.5
		elif across.y > HOLD:
			off = across.y - HOLD
		elif across.x < -HOLD:
			off = across.x + HOLD
		if absf(off) < 0.004:
			break
		aim = eye_at + (aim - eye_at).rotated(Vector3.UP, -atan(off * half))
	return [eye_at, aim, from[2]]


## How far across the picture the box of the Frame on the first site runs through a lens at
## `eye_at` aimed at `aim` (`fov` degrees, top to bottom): to its left and to its right, each a
## share of the way from the picture's middle to its side edge.
func reach(eye_at: Vector3, aim: Vector3, fov: float) -> Vector2:
	var h := ground.hero()
	var at: Vector3 = h["at"]
	var size: Vector2 = h["size"]
	var half := _half_width(fov)
	var ahead := (aim - eye_at).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var out := Vector2(INF, -INF)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			for up in [0.0, float(h["top"])]:
				var p := by(at, float(h["yaw"]), x * size.x, z * size.y, up) - eye_at
				var across := p.dot(right) / (maxf(1.0, p.dot(ahead)) * half)
				out = Vector2(minf(out.x, across), maxf(out.y, across))
	return out


## The metres a lens at `eye_at` aimed at `aim` may carry its aim to either side, in a slow look
## of its own, with the first site's Frame still whole across the picture: LOOK_ROOM's share of
## what its box leaves free at the nearer side edge.
func look_room(eye_at: Vector3, aim: Vector3, fov: float) -> float:
	var across := reach(eye_at, aim, fov)
	return maxf(0.0, 1.0 - maxf(-across.x, across.y)) * LOOK_ROOM * _half_width(fov) * eye_at.distance_to(aim)


## The picture's half width a metre out from a lens of `fov` degrees, top to bottom.
func _half_width(fov: float) -> float:
	return tan(deg_to_rad(fov * 0.5)) * float(ground.size.x) / float(maxi(1, ground.size.y))


## The scars on the setting's sky (StagingGround._build_scars): each [its bearing from north,
## its height over the skyline, both in radians, and its size, 1 a crack a tenth of the sky high].
func scars() -> Array:
	return [[deg_to_rad(-22.0), deg_to_rad(24.0), 1.0], [deg_to_rad(118.0), deg_to_rad(36.0), 0.6]]


## How far the lens draws: the stars and the far cloud stand out near the end of it.
func far() -> float:
	return StagingGround.FAR_M


## What the setting moves over the ground itself that the crew and the wheels keep off, each by the
## corners of what it covers there: none, but for a setting with something of its own that drives.
func footprints() -> Array:
	return []


## The work its Frames are at on their sites (StagingWorks' jobs), taken in turn from a place in
## the list the scene's seed picks, as many of them as its bustle works.
func jobs() -> Array:
	return ["check", "adjust", "arm", "fuel"]


## What a Frame on `site` fires at, where the setting has a range for it to fire down: {"at": the
## point it aims at, and what else the setting keeps of what it set up there}; none elsewhere.
func target(_site: Dictionary) -> Dictionary:
	return {}


## Where a flyer passing over at `at`, going at `velocity`, fires: a point of the setting's range
## that its guns bear on from there, as `target` gives one; none where it is not over a range.
func strafe(_at: Vector3, _velocity: Vector3) -> Dictionary:
	return {}


## The way of a pass by one of the roster's flyers that the ground would have go over `over`, laid
## by the setting to keep it clear of what stands round it: the points it flies through, from
## where it shows to where it is gone (the ground has it flown either way round).
func pass_way(_over: Vector3) -> Array:
	return []


## A flyer's way by its `corners`, each rounded off from `lead` metres short of it to as far past
## it, in points evenly apart: the line FrameActor.fly draws through points is as smooth as they
## are even.
static func banked(corners: Array, lead: float) -> Array:
	var line := Curve3D.new()
	line.add_point(corners[0])
	for k in range(1, corners.size() - 1):
		var at: Vector3 = corners[k]
		var back := ((corners[k - 1] as Vector3) - at) * 0.5
		var on := ((corners[k + 1] as Vector3) - at) * 0.5
		back = back.limit_length(lead)
		on = on.limit_length(lead)
		line.add_point(at + back, Vector3.ZERO, back * -0.55)
		line.add_point(at + on, on * -0.55)
	line.add_point(corners[-1])
	var legs := int(line.get_baked_length() / WAY_LEG)
	return range(legs + 1).map(func(k: int) -> Vector3: return line.sample_baked(line.get_baked_length() * k / legs))


## A round fired from `from` at what `aim` is (`target`'s), its shot of `kind` (ShotTrail's) in its
## flare's `colour`, leaving `lead` seconds from now: drawn across the ground and landed where the
## setting has a range, nothing elsewhere.
func shot(_from: Vector3, _aim: Dictionary, _kind: int, _colour: Color, _lead: float) -> void:
	pass


## A frame of what is the setting's own to move.
func tick(_delta: float) -> void:
	pass


## Whether a Frame so wide and so tall goes through the door of the setting's great bay, with a
## metre to spare each side and overhead: every chassis that taxis must.
func admits(_wide: float, _tall: float) -> bool:
	return false


## `admits` for a door with square jambs, `door` its width and its height.
static func through(door: Vector2, wide: float, tall: float) -> bool:
	return wide + 2.0 <= door.x and tall + 1.0 <= door.y


## A point by something that stands at `at` facing `yaw` (a site, a hall's door): `across` to its
## right, `ahead` of it and `up`.
static func by(at: Vector3, yaw: float, across: float, ahead: float, up: float = 0.0) -> Vector3:
	return at + Basis(Vector3.UP, yaw) * Vector3(across, up, -ahead)


## A site's marks, under a node of their own turned as the site faces (x to its right, -z ahead):
## the outline of its room, a striped bar across its front where `bar` asks one, and its number
## beside its front, read from the line it opens onto; on `floor` where the site is laid with one
## (a camp's matting). Returns the node, for what else a setting stands on the site.
func mark_site(at: Vector3, yaw: float, number: String, colour: Color = Color("d8d8d0"), floor: Material = null, bar: bool = true) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = yaw
	ground.add_child(node)
	var b := YardKit.Batch.new()
	var room := StagingGround.SITE
	var line := YardKit.flat(colour)
	if floor != null:
		b.box(Vector3(room.x, 0.06, room.y), Vector3(0.0, DECK_TOP - 0.03, 0.0), floor)
	for x in [-0.5, 0.5]:
		b.box(Vector3(0.25, 0.02, room.y), Vector3(x * room.x, 0.06, 0.0), line)
	b.box(Vector3(room.x, 0.02, 0.25), Vector3(0.0, 0.06, room.y * 0.5), line)
	if bar:
		b.box(Vector3(room.x, 0.03, 0.9), Vector3(0.0, 0.06, -room.y * 0.5), YardKit.hazard(1.2))
	else:
		b.box(Vector3(room.x, 0.02, 0.25), Vector3(0.0, 0.06, -room.y * 0.5), line)
	b.build(node, false)
	YardKit.words(node, number, Vector3(-room.x * 0.5 + 3.2, 0.09, -room.y * 0.5 + 4.0), 3.4, ground.painted(colour), Vector3(-PI * 0.5, PI, 0.0))
	return node


## A deck's top stands DECK_TOP over the ground, clear of any paving a setting lays under it (the
## settings' own slabs top out a centimetre lower at most): two tops at one height flicker on a
## phone as each wins the pixel in turn.
const DECK_TOP := 0.055


## The pad's marks, as a site's: a ring, and a point in it showing the way a flyer stands; on
## `floor` where the pad is laid with one.
func mark_pad(at: Vector3, yaw: float, colour: Color = Color("e8b820"), floor: Material = null) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = yaw
	ground.add_child(node)
	var b := YardKit.Batch.new()
	var room := StagingGround.SITE
	var line := YardKit.flat(colour)
	if floor != null:
		b.box(Vector3(room.x + 4.0, 0.06, room.y + 2.0), Vector3(0.0, DECK_TOP - 0.03, 0.0), floor)
	var r := room.x * 0.5 - 0.5
	var n := 28
	for k in range(n):
		var a := TAU * k / float(n)
		b.box(Vector3(TAU * r / float(n) * 0.72, 0.02, 0.4), Vector3(sin(a) * r, 0.06, cos(a) * r), line, Vector3(0.0, a, 0.0))
	for side in [-1.0, 1.0]:   # the point: two bars to a head, and a stem
		b.box(Vector3(0.5, 0.02, 6.0), Vector3(side * 1.7, 0.06, -1.0), line, Vector3(0.0, side * 0.6, 0.0))
	b.box(Vector3(0.5, 0.02, 5.4), Vector3(0.0, 0.06, 1.2), line)
	b.build(node, false)
	return node


## A floodlight tower for the site at `at`: at its back corner on `flank` (-1 its left, 1 its
## right), astern of where its crew's kit stands, and lighting the whole of it. One of the
## setting's eight lamps.
func site_tower(b: YardKit.Batch, at: Vector3, yaw: float, flank: float, tall: float = 26.0) -> void:
	var foot := by(at, yaw, flank * (StagingGround.SITE.x * 0.5 + 2.5), -(StagingGround.SITE.y * 0.5 - 2.0))
	var toward := at - foot
	ground.tower(b, foot, toward, tall, toward.length() * 0.85)


## The view from a person's height of the Frame on the first site (StagingGround.hero), from
## where a person stands at `spot`: the lens is turned onto the middle of what the Frame and the
## crew's kit on its flank show from there (the nearer end shows the larger) and drawn in or let
## out until the whole of that takes `fill` of the picture's width (or FOOT_FILL's share of its
## height, whichever comes first), so the largest Frame and the least are both held from the one
## place. The kit's flank is taken in `kit_room` metres out, or as much of that as the lens let
## out to its limit still holds with the whole Frame; from nearer than its widest holds, the Frame
## runs out of the picture. Returns `eye`'s three and three more: where the two of the crew by the
## lens stand, at the picture's edge on the side the Frame's kit is not, between `near`'s two
## distances ahead of the lens (the ground before it that is theirs to stand on); where one of the crew
## who comes out from them stands to look the Frame over (LOOK_OVER); and where a loader sets down
## what is carried out to it (SET_DOWN), both inside the site's room, past its nose or, where `past`
## is -1, as far behind its middle. The person stands on the
## deck of a work stand at `spot` (STEP_M up: the setting builds it, `work_stand`), and the two by
## the lens stand on the ground before it, where the picture's foot edge cuts them at the waist if
## that ground is theirs.
func foot_view(spot: Vector3, near: Vector2 = Vector2(0.0, 10.0), fill: float = FOOT_FILL.x, kit_room: float = KIT_ROOM, past: float = 1.0) -> Array:
	var h := ground.hero()
	var at: Vector3 = h["at"]
	var top := float(h["top"])
	var size: Vector2 = h["size"]
	var yaw := float(h["yaw"])
	var kit := float(h["kit"])
	var stood := Vector3(spot.x, 0.0, spot.z)
	var eye_at := stood + Vector3(0.0, STEP_M + EYE_M, 0.0)
	var to := Vector3(at.x, 0.0, at.z) - stood
	var dist := maxf(1.0, to.length())
	var aspect := float(ground.size.x) / float(maxi(1, ground.size.y))
	var look := to / dist
	var right := Vector3(-look.z, 0.0, look.x)
	var aim := at
	var half := 0.0   # the tangent of half the angle, top to bottom, of the lens that holds it all
	for room in [kit_room, kit_room * 0.5, 0.0]:
		var corners: Array = []
		for x in [-0.5, 0.5]:
			for z in [-0.5, 0.5]:
				var corner := by(at, yaw, x * size.x, z * size.y)
				corners.append(corner)
				corners.append(corner + Vector3(0.0, top, 0.0))
				if room > 0.0 and x * kit > 0.0:
					var out := by(at, yaw, kit * (size.x * 0.5 + room), z * size.y)
					corners.append(out)
					corners.append(out + Vector3(0.0, KIT_TOP, 0.0))
		look = to / dist
		right = Vector3(-look.z, 0.0, look.x)
		var bears := Vector2(INF, -INF)   # how far its corners bear off the line to the Frame's middle: the furthest left, and right
		for corner in corners:
			var bearing := atan2((corner - stood).dot(right), maxf(0.1, (corner - stood).dot(look)))
			bears = Vector2(minf(bears.x, bearing), maxf(bears.y, bearing))
		look = look.rotated(Vector3.UP, -(bears.x + bears.y) * 0.5)
		right = Vector3(-look.z, 0.0, look.x)
		aim = stood + look * dist + Vector3(0.0, top * 0.5, 0.0)
		var ahead := (aim - eye_at).normalized()
		var over := right.cross(ahead)
		half = 0.0
		for corner in corners:
			var p: Vector3 = corner - eye_at
			var depth := maxf(1.0, p.dot(ahead))
			half = maxf(half, maxf(absf(p.dot(right)) / (depth * fill * aspect), absf(p.dot(over)) / (depth * FOOT_FILL.y)))
		if rad_to_deg(2.0 * atan(half)) <= FOOT_FOV.y:
			break
	var fov := clampf(rad_to_deg(2.0 * atan(half)), FOOT_FOV.x, FOOT_FOV.y)
	half = tan(deg_to_rad(fov * 0.5))
	var low := atan(half) - atan2(aim.y - eye_at.y, dist)   # how far under the level the picture's foot edge looks
	var before := clampf((eye_at.y - 0.9) / tan(maxf(0.1, low)), near.x, near.y)
	var kit_way := Vector3(cos(yaw), 0.0, -sin(yaw)) * kit
	var side := -1.0 if kit_way.dot(right) > 0.0 else 1.0
	var pair := stood + look * before + right * side * before * half * aspect * 0.84
	var room := StagingGround.SITE
	var far := by(at, yaw, kit * (size.x * 0.5 + LOOK_OVER.x), past * minf(size.y * 0.5 + LOOK_OVER.y, room.y * 0.5 - 0.6))
	var drop := by(at, yaw, kit * (size.x * 0.5 + SET_DOWN.x), past * minf(size.y * 0.5 + SET_DOWN.y, room.y * 0.5 - 1.6))
	return [eye_at, aim, fov, pair, far, drop]


## The work stand that the lens at a person's height stands on (`foot_view`): a steel deck STEP_M
## up on four legs braced across, a base on casters under them, a rail round the deck's front and
## sides, and its stair down from the deck's back. `at` is where the person stands at the deck's
## front rail, on the ground under it, and `toward` what the stand faces.
func work_stand(b: YardKit.Batch, at: Vector3, toward: Vector3) -> void:
	var way := Vector3(toward.x - at.x, 0.0, toward.z - at.z).normalized()
	var yaw := atan2(-way.x, -way.z)
	var turn := Basis(Vector3.UP, yaw)
	var yellow := YardKit.flat(Color("e8b820"), 0.6, 0.2)
	var deck := YardKit.skin("gate_dark")
	var tyre := YardKit.flat(Color("121316"))
	var put := func(local: Vector3) -> Vector3: return at + turn * local
	var up := STEP_M
	stand_ground = PackedVector2Array()
	for corner in [Vector3(-1.15, 0.0, -0.55), Vector3(1.15, 0.0, -0.55), Vector3(1.15, 0.0, 1.8 + up * 0.7), Vector3(-1.15, 0.0, 1.8 + up * 0.7)]:
		var on: Vector3 = put.call(corner)
		stand_ground.append(Vector2(on.x, on.z))
	b.box(Vector3(2.2, 0.12, 2.2), put.call(Vector3(0.0, up - 0.06, 0.6)), deck, Vector3(0.0, yaw, 0.0))
	b.box(Vector3(2.2, 0.15, 0.04), put.call(Vector3(0.0, up + 0.07, -0.48)), yellow, Vector3(0.0, yaw, 0.0))   # the toe board
	for x in [-1.0, 1.0]:
		b.box(Vector3(0.12, 0.12, 2.3), put.call(Vector3(x, 0.3, 0.6)), yellow, Vector3(0.0, yaw, 0.0))   # the base
		for z in [-0.4, 1.6]:
			b.box(Vector3(0.12, up - 0.3, 0.12), put.call(Vector3(x, 0.3 + (up - 0.3) * 0.5 - 0.06, z)), yellow, Vector3(0.0, yaw, 0.0))
			b.cyl(0.14, 0.14, 0.1, 8, put.call(Vector3(x, 0.14, z)), tyre, Vector3(0.0, yaw, PI * 0.5))
		var lean := atan2(2.0, up - 0.9)
		for s in [-1.0, 1.0]:   # the braces across each side
			b.box(Vector3(0.07, sqrt(4.0 + pow(up - 0.9, 2.0)), 0.07), put.call(Vector3(x * 1.02, up * 0.5, 0.6)), yellow, Vector3(s * lean, yaw, 0.0))
		b.box(Vector3(0.06, 0.06, 2.2), put.call(Vector3(x * 1.07, up + 1.05, 0.6)), yellow, Vector3(0.0, yaw, 0.0))   # the rails
		b.box(Vector3(0.05, 0.05, 2.2), put.call(Vector3(x * 1.07, up + 0.55, 0.6)), yellow, Vector3(0.0, yaw, 0.0))
		for z in [-0.45, 0.6, 1.65]:
			b.box(Vector3(0.06, 1.05, 0.06), put.call(Vector3(x * 1.07, up + 0.52, z)), yellow, Vector3(0.0, yaw, 0.0))
	for z in [-0.4, 1.6]:
		b.box(Vector3(2.1, 0.12, 0.12), put.call(Vector3(0.0, 0.3, z)), yellow, Vector3(0.0, yaw, 0.0))
	b.box(Vector3(2.2, 0.06, 0.06), put.call(Vector3(0.0, up + 1.05, -0.45)), yellow, Vector3(0.0, yaw, 0.0))
	b.box(Vector3(2.2, 0.05, 0.05), put.call(Vector3(0.0, up + 0.55, -0.45)), yellow, Vector3(0.0, yaw, 0.0))
	var run := up * 0.7   # the stair, down from the deck's back at its pitch
	var pitch := atan2(up, run)
	var length := sqrt(up * up + run * run)
	for x in [-0.5, 0.5]:
		b.box(Vector3(0.08, 0.24, length), put.call(Vector3(x, up * 0.5, 1.7 + run * 0.5)), yellow, Vector3(pitch, yaw, 0.0))
		b.box(Vector3(0.05, 0.05, length), put.call(Vector3(x * 1.1, up * 0.5 + 0.9, 1.7 + run * 0.5)), yellow, Vector3(pitch, yaw, 0.0))
		b.box(Vector3(0.05, 0.9, 0.05), put.call(Vector3(x * 1.1, 0.45, 1.7 + run - 0.1)), yellow, Vector3(0.0, yaw, 0.0))
	var treads := int(up / 0.25)
	for i in range(1, treads):
		var y := up - i * 0.25
		b.box(Vector3(1.0, 0.04, 0.24), put.call(Vector3(0.0, y, 1.7 + (up - y) * 0.7)), deck, Vector3(0.0, yaw, 0.0))


## A hall: plate on a dark footing, buttressed down its flanks with a band of light along each,
## under a low ridge of armour, its door open on a lit floor
## with a crane's beam under the roof and racks along the back. `at` is the middle of its door's
## threshold and `yaw` the way its door faces; `size` its front's width, its eaves' height and
## its depth, `door` its door's width and height, and its fittings are as large as it is tall;
## `number` is painted on the board over the door where one is given. Its own light comes out
## through its door: one of the setting's six lights with no beam (StagingGround.glow_light).
func hall(b: YardKit.Batch, at: Vector3, yaw: float, size: Vector3, door: Vector2, number: String = "", shell: Material = null) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var rot := Vector3(0.0, yaw, 0.0)
	if shell == null:
		shell = YardKit.skin("gate_plate", Color(0.66, 0.7, 0.78))
	var foot := YardKit.skin("gate_plate", Color(0.9, 0.9, 0.95))
	var roof := YardKit.skin("badger_plate", Color(0.6, 0.62, 0.66))
	var dark := YardKit.skin("gate_dark")
	var strip := ground.inside(Color("ffe6b0"), 2.4)
	var wide := size.x
	var tall := size.y
	var deep := size.z
	var big := tall / 13.0
	var jamb := (wide - door.x) * 0.5
	var rise := wide * 0.07
	var band := ground.lit(Color("bfe8ff"), 2.2)
	b.box(Vector3(wide, tall, 0.6), xf * Vector3(0.0, tall * 0.5, deep), shell, rot)                              # the back
	for k in [-1.0, 1.0]:
		b.box(Vector3(0.6, tall, deep), xf * Vector3(k * wide * 0.5, tall * 0.5, deep * 0.5), shell, rot)           # the ends
		b.box(Vector3(jamb, tall, 0.7), xf * Vector3(k * (door.x + jamb) * 0.5, tall * 0.5, 0.0), shell, rot)       # the front's two sides
		b.box(Vector3(0.7 * big, door.y, 0.9), xf * Vector3(k * (door.x * 0.5 + 0.2), door.y * 0.5, -0.1), YardKit.hazard(), rot)
		b.box(Vector3(jamb - 0.7, 1.1, 0.85), xf * Vector3(k * (door.x + jamb + 0.7) * 0.5, 0.55, -0.08), foot, rot)
		b.box(Vector3(0.3 * big, tall * 0.5, 0.12), xf * Vector3(k * (door.x * 0.5 + jamb * 0.62), tall * 0.5, -0.4), band, rot)        # a slot of light in each side of the front
		b.box(Vector3(0.12, 0.35 * big, deep * 0.8), xf * Vector3(k * (wide * 0.5 + 0.34), tall * 0.64, deep * 0.5), band, rot)   # the band along each flank
		var ribs := maxi(2, int(deep / 9.0))
		for r in range(ribs + 1):   # the buttresses, leaning in
			b.box(Vector3(1.5 * big, tall * 0.92, 1.1 * big), xf * Vector3(k * (wide * 0.5 + 0.75 * big), tall * 0.44, r * deep / float(ribs)), dark, Vector3(0.0, yaw, k * 0.17))
	b.box(Vector3(door.x, tall - door.y, 0.7), xf * Vector3(0.0, (tall + door.y) * 0.5, 0.0), shell, rot)            # the lintel
	b.box(Vector3(door.x + 0.6, 1.5 * big, 1.4 * big), xf * Vector3(0.0, door.y + 0.75 * big, 0.7 * big), dark, rot)   # the shutter, rolled up
	b.box(Vector3(wide + 1.2, 0.5, deep + 1.2), xf * Vector3(0.0, tall + 0.25, deep * 0.5), roof, rot)               # the eaves
	b.prism(Vector3(wide + 1.2, rise, deep + 1.2), xf * Vector3(0.0, tall + 0.5 + rise * 0.5, deep * 0.5), roof, rot)
	b.box(Vector3(wide - 1.0, 0.06, deep - 1.0), xf * Vector3(0.0, 0.03, deep * 0.5), YardKit.skin("concrete", Color(0.42, 0.43, 0.46), 4.0), rot)
	var strips := maxi(3, int(deep / 7.0))
	for k in range(strips):   # the lamps under the roof, and the roof's vents over them
		var d := 4.0 + k * (deep - 8.0) / float(strips - 1)
		b.box(Vector3(wide - 6.0, 0.2 * big, 0.5 * big), xf * Vector3(0.0, tall - 0.4, d), strip, rot)
		b.box(Vector3(2.4, 1.2, 2.4) * big, xf * Vector3((k % 3 - 1) * wide * 0.22, tall + 0.5 + rise * (1.0 - absf(k % 3 - 1.0) * 0.44) + 0.2, d), YardKit.skin("gate_vent"), rot)
	b.box(Vector3(wide - 1.4, 1.1 * big, 1.0 * big), xf * Vector3(0.0, tall - 1.6 * big, deep * 0.5), YardKit.hazard(), rot)   # the crane's beam
	b.box(Vector3(1.6, 1.4, 1.6) * big, xf * Vector3(wide * 0.16, tall - 3.0 * big, deep * 0.5), dark, rot)                    # and its block
	var racks := maxi(3, int(wide / 6.5))
	for k in range(racks):   # racks along the back
		var high := (5.0 + (k % 2) * 1.5) * minf(big, 1.5)
		b.box(Vector3(3.2, high, 1.6), xf * Vector3(-wide * 0.5 + 3.0 + k * (wide - 6.0) / float(racks - 1), high * 0.5, deep - 1.6), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)), rot)
	b.box(Vector3(wide * 0.8, 0.3, 0.2), xf * Vector3(0.0, tall - 0.2, -0.3), ground.lit(Color("ffe6b0"), 2.4), rot)           # a strip under the eaves
	if not number.is_empty():
		b.box(Vector3(6.0 * big, 2.2 * big, 0.3), xf * Vector3(0.0, tall - 1.4 * big, -0.2), YardKit.skin("gate_livery"), rot)
		YardKit.words(ground, number, xf * Vector3(0.0, tall - 1.45 * big, -0.38), 1.9 * big, ground.painted(Color("f4f4ee")), Vector3(0.0, yaw + PI, 0.0))
	ground.glow_light(xf * Vector3(0.0, tall * 0.62, 6.0 * big), Color("ffdca0"), 9.0 * ground.light("indoors"), 26.0 * big)
	ground.blink(xf * Vector3(0.0, tall + 0.9 + rise, deep * 0.5), Color("ff2a1a"), 2.4)


## A great hall: a hall (`hall`) with room for the largest Frame, where one goes when it leaves
## the scene. Two portals stand over its bay, their legs clear of anything that comes in; a
## gallery runs down each side with stores under it; and its deep end is lit as its door is, so it
## takes two of the setting's six lights with no beam.
func great_hall(b: YardKit.Batch, at: Vector3, yaw: float, size: Vector3, door: Vector2, number: String = "", shell: Material = null) -> void:
	hall(b, at, yaw, size, door, number, shell)
	var steel := YardKit.skin("badger_plate", Color(0.7, 0.72, 0.78), 2.0, 0.6, 0.3)
	var deck := YardKit.skin("gate_vent", Color(0.8, 0.82, 0.86), 1.6)
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.5, 0.52, 0.56)]
	var rot := Vector3(0.0, yaw, 0.0)
	var legs := door.x * 0.5 + 3.0
	var beam := size.y - 3.4
	for deep in [size.z * 0.25, size.z * 0.62]:
		for side in [-1.0, 1.0]:
			b.box(Vector3(1.0, beam - 0.6, 1.0), by(at, yaw, side * legs, -deep, (beam - 0.6) * 0.5), YardKit.hazard(), rot)
		b.box(Vector3(2.0 * legs + 1.0, 1.2, 1.2), by(at, yaw, 0.0, -deep, beam), steel, rot)
	var run := size.z - 8.0
	var bays := maxi(2, int(run / 10.0))
	for side in [-1.0, 1.0]:
		b.box(Vector3(4.0, 0.3, run), by(at, yaw, side * (size.x * 0.5 - 2.4), -size.z * 0.5, 9.0), deck, rot)
		b.box(Vector3(0.1, 0.1, run), by(at, yaw, side * (size.x * 0.5 - 4.3), -size.z * 0.5, 10.2), steel, rot)
		for k in range(bays + 1):
			b.box(Vector3(0.3, 9.0, 0.3), by(at, yaw, side * (size.x * 0.5 - 4.2), -4.0 - k * run / float(bays), 4.5), steel, rot)
		for k in range(bays):
			b.box(Vector3(2.4, 2.6, 6.0), by(at, yaw, side * (size.x * 0.5 - 2.2), -4.0 - (k + 0.5) * run / float(bays), 1.3), YardKit.skin("clydesdale_panel", tints[k % 3], 2.4), rot)
	ground.glow_light(by(at, yaw, 0.0, -size.z * 0.62, size.y * 0.6), Color("ffdca0"), 7.0 * ground.light("indoors"), size.z * 0.7)
