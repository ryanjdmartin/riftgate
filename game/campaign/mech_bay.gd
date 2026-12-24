class_name MechBay
extends SubViewport

## The maintenance bay the hangar works in (Ryan, 12 December: "The hangar should be more of a
## mechlab, editing one chassis at a time, with the model shown as components get swapped out";
## "The hangar can be a real hangar, with the frame in a kind of maintenance bay"). One Frame stands
## on the bay's turning pad under the lamps, between two service gantries and under the crane, the
## crew about it; it is the run's own Frame, in its maker's paint and wearing what is fitted, and
## `show_frame` stands another there or the same one refitted, with a flash of the welders' light.
## The pad turns by a drag (`turn`), and slowly by itself where `idles` is left on (the draft's and
## a win's choices; the hangar's Frame is turned by the player alone, Ryan, 14 December: "not
## rotating. Rotate is controlled by the player with dragging"). Its Frames stand at sizes nearer
## each other than the ground's (BULK_M; "the chassis scales will need to be closer to each other
## and not the more realistic scales of the outdoor scenes"). The eye stands in front of it and frames
## whichever Frame is on it in what the screen leaves of the glass (`cover`).

const BULK_M := {"light": 5.0, "medium": 5.5, "heavy": 6.0, "assault": 6.5}   # a Frame's bulk on the pad by its class, in metres
const PAD_R := 5.4            # the pad, across its middle to its rim
const PAD_H := 0.3
const HOVER := 0.3            # a flyer has no gear to stand on: up over the pad, its lowest point hovers this far off the plate
const WALL_Z := -10.5         # the bay's back wall
const WALL_X := 12.5          # and its sides
const HALL := 92.0            # from the back wall to the open end: past the furthest the eye backs (FURTHEST), so no page sees the floor give out
const TALL := 17.0
const FOV := 38.0             # degrees across the glass's width
const NEAR := 0.3
const PITCH := 9.0            # degrees the eye looks down
const NEAREST := 15.0         # the eye never stands nearer the pad than this, so the bay stays about a small Frame,
const FURTHEST := 70.0        # nor further, however little of the glass is left it
const SIDE := 26.0            # design pixels kept either side of the Frame, and over and under it
const ROOM := 18.0
const EYE_EASE := 4.0         # per second, the eye to a new framing
const IDLE_TURN := 0.12       # radians a second the pad turns left alone
const REST := 2.5             # seconds after a drag before it turns by itself again
const FACING := PI + 0.55     # how a Frame stands on the pad at rest: toward the eye, a quarter on

var _db: ContentDB
var _clock := 0.0
var _view := Vector2(720.0, 1280.0)
var _window := Vector2.ZERO   # what covers the glass: from its top and from its foot, in design pixels
var _camera: Camera3D
var _eye := Vector3.ZERO      # the eye, eased to where a framing puts it,
var _eye_goal := Vector3.ZERO
var _aim := Vector3.ZERO      # what it looks at: the Frame's middle,
var _shift := 0.0             # and its lens's shift down the glass, in design pixels
var _shift_goal := 0.0
var _pad: Node3D              # the pad and whatever stands on it
var _actor: FrameActor = null
var _yaw := 0.0               # the pad's turn
var _held := 0.0              # seconds left before it turns by itself
var idles := true             # the pad turns by itself, left alone
var _flash := 0.0
var _flare: OmniLight3D
var _techs: Array = []
var _blinks: Array = []


func setup(db: ContentDB, view_size: Vector2, density: float = 1.0) -> void:
	_db = db
	_view = view_size
	YardKit.stage(self, view_size, density)
	_build_air()
	_build_shell()
	_build_pad()
	_build_gantries()
	_build_clutter()
	_build_crew()
	_build_camera()


func _process(delta: float) -> void:
	tick(delta)


# ---------------------------------------------------------------- the Frame on the pad

## Stand the Frame of `chassis` on the pad, wearing `plan` (MechView3D.plan_for) in `paint`; the
## pad keeps its turn, so a Frame refitted stands as it stood. False for a chassis with no model.
func show_frame(chassis: String, plan: Array = [], paint: Dictionary = {}, uid: int = 0) -> bool:
	var next := FrameActor.make(_db, chassis, plan, paint, uid, "skirmish", BULK_M)
	if _actor != null:
		_pad.remove_child(_actor)
		_actor.queue_free()
		_actor = null
		_flash = 1.0
	if next == null:
		return false
	_actor = next
	_pad.add_child(_actor)
	_actor.put(Vector3(0.0, PAD_H + (HOVER if _actor.flyer else 0.0), 0.0), FACING)
	_actor.tick(0.05)
	_frame()
	return true


## The pad turned `by` radians, by a finger.
func turn(by: float) -> void:
	_yaw = wrapf(_yaw + by, -PI, PI)
	_held = REST


## What covers the glass, in design pixels from its top and from its foot.
func cover(top: float, bottom: float) -> void:
	if _window.is_equal_approx(Vector2(top, bottom)):
		return
	_window = Vector2(top, bottom)
	_frame()


func _height() -> float:
	return _actor.extent.y if _actor != null else 7.0


func _reach() -> float:
	return _actor.radius() if _actor != null else 4.0


# ---------------------------------------------------------------- the place

func _build_air() -> void:
	YardKit.air(self, Color("8494b4"), 0.75, null, Color("0a0c12"), 0.004)
	var key := YardKit.sun(self, Vector2(-58.0, 28.0), Color("ffe8c4"), 2.2, 60.0)
	key.shadow_normal_bias = 0.8
	var rim := DirectionalLight3D.new()   # from behind and to one side: the Frame's edge off the wall
	rim.light_color = Color("7fb4ff")
	rim.light_energy = 1.3
	rim.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	add_child(rim)
	_flare = OmniLight3D.new()
	_flare.light_color = Color("ffd9a0")
	_flare.light_energy = 0.0
	_flare.omni_range = 20.0
	_flare.position = Vector3(1.5, 5.0, 3.0)
	add_child(_flare)


## The bay's shell: its floor, the back wall with its service door and racks, the side walls and
## the roof's trusses with their lamps.
func _build_shell() -> void:
	var b := YardKit.Batch.new()
	var floor_m := YardKit.skin("concrete", Color(0.5, 0.51, 0.55), 5.0)
	var panel := YardKit.skin("kite_panel", Color(0.6, 0.63, 0.68))
	var foot := YardKit.skin("gate_plate", Color(0.82, 0.84, 0.9))
	var dark := YardKit.skin("gate_dark")
	var lamp := YardKit.glow(Color("ffe6b0"), 2.6)
	var yellow := YardKit.flat(Color("e8b820"))
	var mid := WALL_Z + HALL * 0.5
	b.box(Vector3(60.0, 0.4, HALL), Vector3(0.0, -0.2, mid), floor_m)
	b.box(Vector3(2.0 * WALL_X + 1.0, TALL, 0.8), Vector3(0.0, TALL * 0.5, WALL_Z), panel)
	b.box(Vector3(2.0 * WALL_X, 1.6, 0.9), Vector3(0.0, 0.8, WALL_Z + 0.1), foot)
	for side in [-1.0, 1.0]:
		var x: float = side * WALL_X
		b.box(Vector3(0.8, TALL, HALL), Vector3(x, TALL * 0.5, mid), panel)
		b.box(Vector3(0.9, 1.6, HALL), Vector3(x - side * 0.1, 0.8, mid), foot)
		for k in range(4):   # each side's ribs
			b.box(Vector3(0.6, TALL, 0.7), Vector3(x - side * 0.5, TALL * 0.5, WALL_Z + 4.0 + k * 7.0), dark)
	# The service door behind the pad, shut, its jambs in hazard paint and its number over it.
	b.box(Vector3(11.0, 11.5, 0.3), Vector3(0.0, 5.75, WALL_Z + 0.5), YardKit.skin("gate_strip", Color(0.75, 0.78, 0.84), 2.6))
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.8, 11.5, 0.5), Vector3(side * 5.9, 5.75, WALL_Z + 0.55), YardKit.hazard())
	b.box(Vector3(12.6, 0.9, 0.5), Vector3(0.0, 11.95, WALL_Z + 0.55), YardKit.hazard())
	b.box(Vector3(7.0, 2.0, 0.2), Vector3(0.0, 13.9, WALL_Z + 0.5), YardKit.skin("gate_livery"))
	for side in [-1.0, 1.0]:   # racks of plate and spares either side of the door
		for k in range(3):
			var rx: float = side * (8.0 + k * 1.6)
			b.box(Vector3(1.4, 4.0 + (k % 2) * 2.2, 1.2), Vector3(rx, 2.0 + (k % 2) * 1.1, WALL_Z + 1.1), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.76)))
		b.box(Vector3(0.3, 0.5, 0.3), Vector3(side * 6.9, 9.0, WALL_Z + 0.75), lamp)
	# The roof: trusses across, a strip lamp under each.
	for k in range(4):
		var z := WALL_Z + 2.5 + k * 6.0
		b.box(Vector3(2.0 * WALL_X, 0.9, 0.6), Vector3(0.0, TALL - 0.6, z), dark)
		b.box(Vector3(2.0 * WALL_X - 6.0, 0.18, 0.5), Vector3(0.0, TALL - 1.15, z), lamp)
	b.box(Vector3(2.0 * WALL_X + 1.0, 0.5, HALL + 2.0), Vector3(0.0, TALL + 0.2, mid), dark)
	# The crane: its beam across the bay, the trolley and the block hanging over the pad.
	b.box(Vector3(2.0 * WALL_X - 1.0, 1.1, 1.0), Vector3(0.0, TALL - 2.4, -1.5), YardKit.hazard())
	b.box(Vector3(2.2, 1.0, 1.8), Vector3(2.6, TALL - 3.3, -1.5), dark)
	b.box(Vector3(0.12, 2.6, 0.12), Vector3(2.6, TALL - 5.1, -1.5), dark)
	b.box(Vector3(0.9, 0.7, 0.5), Vector3(2.6, TALL - 6.6, -1.5), yellow)
	# The floor's paint: the walkways either side of the pad, and the line the crew keep behind.
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.25, 0.02, 30.0), Vector3(side * (PAD_R + 2.6), 0.02, 4.0), yellow)
		b.box(Vector3(2.2, 0.02, 30.0), Vector3(side * (PAD_R + 4.0), 0.015, 4.0), YardKit.skin("gravel", Color(0.34, 0.35, 0.38), 4.0))
	b.build(self)
	YardKit.words(self, "BAY 02", Vector3(0.0, 13.9, WALL_Z + 0.62), 1.5, Color("f4f4ee"))
	YardKit.words(self, "CARE", Vector3(-9.2, 8.6, WALL_Z + 0.42), 1.1, Color("60ffb0"))
	for side in [-1.0, 1.0]:
		var spot := SpotLight3D.new()   # a lamp a side, down onto the pad
		spot.position = Vector3(side * 8.0, TALL - 1.6, 5.0)
		spot.light_color = Color("fff0d0")
		spot.light_energy = 3.5
		spot.light_specular = 0.3
		spot.spot_range = 30.0
		spot.spot_angle = 36.0
		spot.spot_attenuation = 0.4
		spot.transform = Transform3D(Basis.looking_at(Vector3(0.0, 3.0, 0.0) - spot.position, Vector3.UP), spot.position)
		add_child(spot)


## The pad: a turning plate in the floor, its rim in hazard paint and its quarters marked.
func _build_pad() -> void:
	var b := YardKit.Batch.new()
	b.cyl(PAD_R + 0.7, PAD_R + 0.7, 0.12, 40, Vector3(0.0, 0.06, 0.0), YardKit.hazard(1.4))
	b.build(self, false)
	_pad = Node3D.new()
	add_child(_pad)
	var top := YardKit.Batch.new()
	top.cyl(PAD_R, PAD_R, PAD_H, 40, Vector3(0.0, PAD_H * 0.5, 0.0), YardKit.skin("gate_plate", Color(0.62, 0.64, 0.7), 2.4, 0.6, 0.35, true))
	var white := YardKit.flat(Color("d8d8d0"))
	for k in range(12):
		var a := TAU * k / 12.0
		var long := 1.3 if k % 3 == 0 else 0.6
		top.box(Vector3(0.14, 0.02, long), Vector3(sin(a) * (PAD_R - 0.2 - long * 0.5), PAD_H + 0.01, cos(a) * (PAD_R - 0.2 - long * 0.5)), white, Vector3(0.0, a, 0.0))
	top.build(_pad)


## The service gantries either side of the pad: a tower of posts and decks, a rail on each deck, an
## arm out toward the Frame with a lamp on it.
func _build_gantries() -> void:
	var b := YardKit.Batch.new()
	var steel := YardKit.skin("badger_plate", Color(0.7, 0.72, 0.78), 2.0, 0.6, 0.3)
	var deck := YardKit.skin("gate_vent", Color(0.8, 0.82, 0.86), 1.6)
	var lamp := YardKit.glow(Color("fff1d0"), 3.0)
	for side in [-1.0, 1.0]:
		var x: float = side * (PAD_R + 2.3)
		for px in [-1.3, 1.3]:
			for pz in [-2.6, 0.2]:
				b.box(Vector3(0.28, 11.0, 0.28), Vector3(x + px, 5.5, pz - 3.4), steel)
		for level in [3.4, 7.0, 10.6]:
			b.box(Vector3(3.2, 0.2, 3.6), Vector3(x, level, -4.6), deck)
			b.box(Vector3(0.1, 1.0, 3.6), Vector3(x - side * 1.55, level + 0.6, -4.6), YardKit.hazard(0.8))   # the rail on the Frame's side
			b.box(Vector3(3.2, 0.1, 0.1), Vector3(x, level + 1.1, -6.35), steel)
			b.box(Vector3(2.0, 0.24, 0.5), Vector3(x - side * 2.5, level + 0.1, -4.0), steel)                 # the arm
			b.box(Vector3(0.5, 0.3, 0.5), Vector3(x - side * 3.4, level - 0.1, -4.0), lamp)
		for k in range(11):   # the ladder up its back
			b.box(Vector3(0.9, 0.08, 0.08), Vector3(x + side * 1.5, 0.5 + k * 1.0, -6.5), steel)
		_blink(Vector3(x, 11.9, -4.6), Color("ffb020"), 1.3 + 0.4 * side)
	b.build(self)


## What lies about the bay floor: tool carts, crates, a cradle of plate, the cables to the pad.
func _build_clutter() -> void:
	var b := YardKit.Batch.new()
	var red := YardKit.skin("clydesdale_panel", Color(0.75, 0.3, 0.2), 1.6)
	var crate := YardKit.skin("clydesdale_panel", Color(0.62, 0.52, 0.36), 1.8)
	var dark := YardKit.flat(Color("15181b"))
	for at in [Vector3(-7.4, 0.0, 1.2), Vector3(6.4, 0.0, 1.3), Vector3(-10.4, 0.0, -1.0)]:
		b.box(Vector3(1.5, 1.0, 0.8), at + Vector3(0.0, 0.6, 0.0), red)
		b.box(Vector3(1.6, 0.08, 0.9), at + Vector3(0.0, 1.14, 0.0), dark)
		for wx in [-0.6, 0.6]:
			b.cyl(0.14, 0.14, 0.1, 6, at + Vector3(wx, 0.14, 0.3), dark, Vector3(PI * 0.5, 0.0, 0.0))
	for k in range(5):
		b.box(Vector3(1.6, 1.4, 1.6), Vector3(10.0 + (k % 2) * 0.3, 0.7 + (1.4 if k > 2 else 0.0), -5.0 - (k % 3) * 1.8), crate)
	b.box(Vector3(3.0, 0.5, 1.4), Vector3(-9.0, 0.25, -6.5), YardKit.skin("badger_plate", Color(0.7, 0.72, 0.76)))
	b.box(Vector3(2.6, 0.9, 0.2), Vector3(-9.0, 0.9, -6.5), YardKit.skin("nemesis_plate"), Vector3(0.0, 0.0, 0.35))
	for k in range(3):   # the cables from the wall to the pad's rim
		var x := -3.0 + k * 3.0
		b.box(Vector3(0.14, 0.1, absf(WALL_Z) - PAD_R - 0.6), Vector3(x, 0.05, (WALL_Z - PAD_R - 0.4) * 0.5 + 0.2), dark)
	b.build(self)


func _build_crew() -> void:
	var up := _tech("mechanic", Vector3(-(PAD_R + 1.1), 3.5, -4.2))   # on the west gantry's first deck, at the Frame
	up.stand("work", -PI * 0.5)
	var low := _tech("mechanic", Vector3(PAD_R - 0.6, PAD_H, 3.0))      # down at the pad's rim
	low.stand("crouch", PI * 0.5)
	var cart := _tech("loader", Vector3(6.4, 0.0, 2.2))
	cart.stand("work", PI)
	var walker := _tech("loader", Vector3(-7.2, 0.0, 6.0))
	walker.walk([Vector3(7.2, 0.0, 6.6), Vector3(-7.2, 0.0, 6.0)], "stand", Tech.WALK_SPEED, true)
	var chief := _tech("marshal", Vector3(-(PAD_R - 0.2), 0.0, 3.4))
	chief.stand("talk", -PI * 0.25)
	var with := _tech("officer", Vector3(-(PAD_R + 0.8), 0.0, 4.0))
	with.stand("talk", -PI * 0.25 + PI)
	with.face(chief.position)
	chief.face(with.position)


func _tech(role: String, at: Vector3) -> Tech:
	var t := Tech.make(role, _techs.size() * 11 + 2)
	t.position = at
	add_child(t)
	_techs.append(t)
	return t


func _blink(at: Vector3, colour: Color, period: float) -> void:
	var mat := YardKit.own(YardKit.glow(colour, 4.0))
	YardKit.part(self, YardKit.box_mesh(Vector3(0.3, 0.25, 0.3)), mat, at, false)
	_blinks.append([mat, period])


# ---------------------------------------------------------------- the eye

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_FRUSTUM
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.near = NEAR
	_camera.far = 120.0
	_camera.size = 2.0 * NEAR * tan(deg_to_rad(FOV * 0.5))   # the near plane's width
	add_child(_camera)
	_camera.add_child(MechView3D.sheen_light())
	_camera.current = true
	_frame()
	_eye = _eye_goal
	_shift = _shift_goal
	_place_eye()


## Where the eye stands for the Frame on the pad and the glass as it is covered: looking at the
## Frame's middle from as near as its whole height and reach fit what is left of the glass, never
## nearer than NEAREST. The lens is shifted, as a view camera's, to stand the Frame's middle in the
## window's with the eye left at its own height.
func _frame() -> void:
	var p := deg_to_rad(PITCH)
	var back := Vector3(0.0, sin(p), cos(p))
	var top := _window.x + ROOM
	var foot := _view.y - _window.y - ROOM
	var h := _height()
	var r := _reach()
	var aim := Vector3(0.0, PAD_H + h * 0.5, 0.0)
	var shift := (top + foot) * 0.5 - _view.y * 0.5
	var d := NEAREST
	while d < FURTHEST:
		var eye := aim + back * d
		var head := _project(eye, aim, shift, Vector3(0.0, PAD_H + h, 0.0))
		var feet := _project(eye, aim, shift, Vector3(r, PAD_H, r))
		if head.y >= top and feet.y <= foot and feet.x <= _view.x - SIDE:
			break
		d += 0.5
	_aim = aim
	_eye_goal = aim + back * d
	_shift_goal = shift
	if _eye == Vector3.ZERO:
		_eye = _eye_goal
		_shift = _shift_goal


func _place_eye() -> void:
	_camera.transform = Transform3D(Basis.looking_at(_aim - _eye, Vector3.UP), _eye)
	_camera.frustum_offset = Vector2(0.0, _shift / _view.x * _camera.size)


## Where a point of the bay lands on the glass, in design pixels, seen from `eye` looking at `to`
## through a lens shifted `shift` pixels down the glass.
func _project(eye: Vector3, to: Vector3, shift: float, point: Vector3) -> Vector2:
	var basis := Basis.looking_at(to - eye, Vector3.UP)
	var local := basis.inverse() * (point - eye)
	var k := maxf(1e-4, -local.z) * tan(deg_to_rad(FOV * 0.5))
	return Vector2((local.x / k * 0.5 + 0.5) * _view.x, _view.y * 0.5 - local.y / k * _view.x * 0.5 + shift)


func tick(delta: float) -> void:
	_clock += delta
	_held = maxf(0.0, _held - delta)
	if idles and _held <= 0.0:
		_yaw = wrapf(_yaw + IDLE_TURN * delta, -PI, PI)
	_pad.rotation.y = _yaw
	if _actor != null:
		_actor.tick(delta)
	_flash = maxf(0.0, _flash - delta * 2.4)
	_flare.light_energy = 26.0 * _flash * (0.6 + 0.4 * sin(_clock * 70.0))
	var ease := 1.0 - exp(-delta * EYE_EASE)
	_eye = _eye.lerp(_eye_goal, ease)
	_shift = lerpf(_shift, _shift_goal, ease)
	_place_eye()
	for t in _techs:
		(t as Tech).tick(delta)
	for bl in _blinks:
		(bl[0] as StandardMaterial3D).emission_energy_multiplier = 4.0 if fmod(_clock, float(bl[1])) < float(bl[1]) * 0.4 else 0.2
