class_name YardWheels
extends RefCounted

## What moves about a place and what stands parked in it, built as the Frames are: a hover tug and
## the sleds it tows, a tracked hauler under a cargo box or a tank, a tracked loader, a hover power
## cart, the city's hover pods, and the maglev stock of the rail head and the city's line. Each is
## one mesh of flat painted faces (YardKit.Cast), sculpted once and shared by every one of its
## kind; its nose is toward -z and its origin is on the ground under it. What hovers rides HOVER
## over the ground on its lift's glow; maglev stock rides a guide beam whose head is RAIL_TOP over
## the ground, its skirts down either side of it. Two are built to what they serve, one a time: a
## flyer's cradle sled (`cradle`) and a boom lift reaching up to a Frame (`lift`).

const RAIL_TOP := 0.2        # a guide beam's head over the ground
const GAUGE := 0.72          # a beam's edge from its track's middle
const WAGON_PITCH := 14.7    # a wagon's length over its couplings
const LOCO_PITCH := 18.0     # the locomotive's
const METRO_PITCH := 18.6    # a car of the city's line over its couplings
const HOVER := 0.14          # the foot of a hover's skirt over the ground

const SEAT := {"tug": Vector3(0.0, 0.73, 0.1), "loader": Vector3(0.0, 0.77, 0.5)}   # where its driver sits, by kind
const BEACON := {"tug": Vector3(0.0, 2.36, -0.03), "loader": Vector3(0.0, 2.47, 0.3), "hauler_tank": Vector3(0.0, 3.25, -2.55), "cart_power": Vector3(0.0, 1.62, 0.2)}   # where its beacon stands
const DECK := 0.95           # a cradle sled's deck over the ground
const VALVE := Vector3(1.2, 1.2, 3.1)   # a tank hauler's valve, on its right flank at its tail: where its hose leaves it
const LIFT_PIVOT := Vector3(0.0, 1.75, 0.7)   # where a boom lift's boom leaves its turret

const PAINT := Color("e8b820")
const ORANGE := Color("e8741a")
const DARK := Color("1c1e22")
const TREAD := Color("121316")
const STEEL := Color("8a8f96")
const PLATE := Color("c8ccd0")
const GUN := Color("2a2c30")
const DECKING := Color("4a4f56")
const GLASS := Color("1a2a3a")
const LAMP := Color("fff4d0")
const TAIL := Color("ff2a1a")
const LIFT := Color("7fe8ff")    # a hover's lift, glowing under it
const OLIVE := Color("59604c")
const RED := Color("b0382a")
const BLUE := Color("2a4e7a")
const SLATE := Color("39424c")
const MINT := Color("49c890")
const PODS := {"grey": Color("6a7078"), "blue": Color("2e4a6e"), "red": Color("8a2e26"), "white": Color("d8dade")}   # a city pod's paint, by its kind

static var _meshes: Dictionary = {}


## One of `kind`: "tug", "sled_cases", "sled_drums", "hauler_cargo", "hauler_tank", "loader",
## "cart_power", "wagon_flat", "wagon_crates", "wagon_boxes", "wagon_tarp", "wagon_tank", "loco",
## a pod of the city's ("pod_grey", "pod_blue", "pod_red", "pod_white"), its van ("pod_van"), or a
## car of the city's line ("metro").
static func make(kind: String) -> MeshInstance3D:
	if not _meshes.has(kind):
		_meshes[kind] = _sculpt(kind)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[kind]
	return mi


static func _sculpt(kind: String) -> ArrayMesh:
	var c := YardKit.Cast.new()
	match kind:
		"tug":
			_tug(c)
		"sled_cases", "sled_drums":
			_sled(c, kind == "sled_drums")
		"hauler_cargo", "hauler_tank":
			_hauler(c, kind == "hauler_tank")
		"loader":
			_loader(c)
		"cart_power":
			_power_cart(c)
		"loco":
			_loco(c)
		"pod_van":
			_pod(c, Color("d8dce0"), true)
		"metro":
			_metro(c)
		_:
			if kind.begins_with("pod_"):
				_pod(c, PODS.get(kind.trim_prefix("pod_"), STEEL), false)
			else:
				_wagon(c, kind.trim_prefix("wagon_"))
	return c.mesh()


## A strip of light either side of the middle: `at` its right one's place.
static func _lights(c: YardKit.Cast, at: Vector3, size: Vector3, colour: Color) -> void:
	c.finish = YardKit.Cast.BRIGHT
	for side in [-1.0, 1.0]:
		c.box(size, Vector3(side * at.x, at.y, at.z), colour)
	c.finish = YardKit.Cast.MATTE


## One strip of light across the middle.
static func _strip(c: YardKit.Cast, size: Vector3, at: Vector3, colour: Color, rot: Vector3 = Vector3.ZERO) -> void:
	c.finish = YardKit.Cast.BRIGHT
	c.box(size, at, colour, rot)
	c.finish = YardKit.Cast.MATTE


## What a hover rides on: a skirt `wide` by `long` at its top, drawn in toward its foot HOVER over
## the ground, its top `top` over it, and the lift's glow in its mouth. `z` is its middle along.
static func _skirt(c: YardKit.Cast, wide: float, long: float, top: float, z: float = 0.0) -> void:
	var high := top - HOVER
	c.box(Vector3(wide - 0.3, high, long - 0.3), Vector3(0.0, HOVER + high * 0.5, z), DARK, Vector3.ZERO, Vector2(wide, long))
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(wide - 0.46, 0.05, long - 0.46), Vector3(0.0, HOVER - 0.01, z), LIFT)
	for side in [-1.0, 1.0]:
		c.box(Vector3(0.03, 0.05, long * 0.7), Vector3(side * (wide * 0.5 - 0.08), HOVER + high * 0.5, z), LIFT, Vector3(0.0, 0.0, -side * atan2(0.15, high)))
	c.finish = YardKit.Cast.MATTE


## A track: its belt from `z0` back to `z1` at `x`, `high` and `wide`, its ends raked, its wheels
## showing on its outer side under a guard in `guard`.
static func _tread(c: YardKit.Cast, x: float, z0: float, z1: float, high: float, wide: float, guard: Color) -> void:
	var long := z1 - z0
	var mid := (z0 + z1) * 0.5
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	c.box(Vector3(wide, high, long - high * 1.1), Vector3(x, high * 0.5, mid), TREAD, Vector3.ZERO, Vector2(wide, long))
	var out := x + signf(x) * (wide * 0.5 + 0.02)
	var r := high * 0.3
	var count := maxi(2, int(round((long - high * 1.4) / (r * 2.6))))
	for k in range(count):
		var z := lerpf(z0 + high * 0.75, z1 - high * 0.75, float(k) / float(count - 1))
		c.tube(r, r, 0.05, 8, Vector3(out, r + 0.04, z), STEEL, rot)
		c.tube(r * 0.4, r * 0.4, 0.08, 6, Vector3(out, r + 0.04, z), GUN, rot)
	for z in [z0 + high * 0.42, z1 - high * 0.42]:
		c.tube(r * 0.8, r * 0.8, 0.05, 8, Vector3(out, high * 0.68, z), STEEL, rot)
	c.box(Vector3(wide + 0.12, 0.08, long - 0.1), Vector3(x, high + 0.04, mid), guard, Vector3.ZERO, Vector2(wide + 0.12, long - high * 0.9))


## A sealed case: its shell drawn in at its lid, a dark seam round it and its seal's light.
static func _case(c: YardKit.Cast, size: Vector3, at: Vector3, colour: Color) -> void:
	c.box(size, at, colour, Vector3.ZERO, Vector2(size.x - 0.1, size.z - 0.1))
	c.box(Vector3(size.x + 0.03, 0.06, size.z + 0.03), at + Vector3(0.0, size.y * 0.18, 0.0), DARK)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			c.box(Vector3(0.1, size.y * 0.5, 0.1), at + Vector3(x * (size.x - 0.06), -size.y * 0.25, z * (size.z - 0.06)), DARK)
	_strip(c, Vector3(size.x * 0.22, 0.05, 0.03), at + Vector3(0.0, size.y * 0.32, -size.z * 0.5 + 0.03), MINT)


## The tug: a plated wedge on its lift, its driver under a hoop behind a raked screen, its
## thrusters at its tail over the hitch.
static func _tug(c: YardKit.Cast) -> void:
	_skirt(c, 1.56, 3.6, 0.42)
	c.box(Vector3(1.6, 0.36, 3.7), Vector3(0.0, 0.58, 0.0), PAINT, Vector3.ZERO, Vector2(1.5, 3.56))
	for z in [-1.0, 1.0]:   # its lift's pods, a pair a side
		for x in [-0.72, 0.72]:
			c.box(Vector3(0.2, 0.22, 0.9), Vector3(x, 0.52, z), GUN, Vector3.ZERO, Vector2(0.12, 0.7))
	c.box(Vector3(1.4, 0.56, 1.3), Vector3(0.0, 1.03, -1.15), PAINT, Vector3.ZERO, Vector2(1.1, 0.5), Vector2(0.0, 0.38))   # the nose, raked
	c.box(Vector3(1.0, 0.16, 0.06), Vector3(0.0, 0.66, -1.84), DARK)
	_strip(c, Vector3(1.1, 0.07, 0.05), Vector3(0.0, 0.84, -1.8), LAMP)
	for x in [-0.56, 0.56]:   # its hazard bands
		c.box(Vector3(0.03, 0.2, 0.5), Vector3(x * 1.36, 0.6, -0.3), DARK, Vector3(0.6, 0.0, 0.0))
		c.box(Vector3(0.03, 0.2, 0.5), Vector3(x * 1.36, 0.6, 0.3), DARK, Vector3(0.6, 0.0, 0.0))
	c.box(Vector3(1.34, 0.04, 1.0), Vector3(0.0, 0.775, -0.2), DARK)                 # the footwell
	c.box(Vector3(0.6, 0.14, 0.52), Vector3(0.0, 1.07, 0.22), DARK)                  # the seat
	c.box(Vector3(0.6, 0.6, 0.12), Vector3(0.0, 1.42, 0.52), DARK, Vector3(0.12, 0.0, 0.0))
	c.box(Vector3(0.5, 0.1, 0.3), Vector3(0.0, 1.36, -0.55), GUN, Vector3(0.5, 0.0, 0.0))   # its console
	_strip(c, Vector3(0.36, 0.02, 0.2), Vector3(0.0, 1.42, -0.54), MINT, Vector3(0.5, 0.0, 0.0))
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(1.2, 0.62, 0.04), Vector3(0.0, 1.6, -0.72), GLASS, Vector3(-0.5, 0.0, 0.0))   # the screen
	c.finish = YardKit.Cast.MATTE
	for x in [-0.66, 0.66]:   # the hoop over the seat
		c.box(Vector3(0.12, 1.5, 0.34), Vector3(x, 1.5, 0.72), PAINT, Vector3(0.1, 0.0, 0.0), Vector2(0.12, 0.2))
		c.box(Vector3(0.08, 0.9, 0.08), Vector3(x, 1.86, -0.6), DARK, Vector3(-0.5, 0.0, 0.0))
	c.box(Vector3(1.44, 0.1, 1.6), Vector3(0.0, 2.25, -0.03), PAINT, Vector3.ZERO, Vector2(1.2, 1.3))
	c.box(Vector3(1.3, 0.5, 1.05), Vector3(0.0, 1.0, 1.25), PAINT, Vector3.ZERO, Vector2(1.1, 0.8), Vector2(0.0, -0.08))   # the engine deck
	for x in [-0.3, 0.0, 0.3]:
		c.box(Vector3(0.14, 0.03, 0.6), Vector3(x, 1.26, 1.2), DARK)
	for x in [-0.42, 0.42]:   # its thrusters
		c.tube(0.24, 0.2, 0.36, 6, Vector3(x, 0.98, 1.72), GUN, Vector3(PI * 0.5, 0.0, 0.0))
		c.finish = YardKit.Cast.BRIGHT
		c.tube(0.14, 0.14, 0.03, 6, Vector3(x, 0.98, 1.91), LIFT, Vector3(PI * 0.5, 0.0, 0.0))
		c.finish = YardKit.Cast.MATTE
	c.box(Vector3(0.22, 0.14, 0.36), Vector3(0.0, 0.52, 1.98), STEEL)                # the hitch
	_lights(c, Vector3(0.62, 0.62, 1.86), Vector3(0.26, 0.07, 0.04), TAIL)


## A sled behind a tug: a low deck on its lift under sealed cases, or under canisters.
static func _sled(c: YardKit.Cast, drums: bool) -> void:
	_skirt(c, 1.36, 2.46, 0.5)
	c.box(Vector3(1.4, 0.12, 2.5), Vector3(0.0, 0.56, 0.0), DECKING)
	for z in [-1.25, 1.25]:
		c.box(Vector3(1.4, 0.3, 0.05), Vector3(0.0, 0.77, z), PAINT, Vector3.ZERO, Vector2(1.2, 0.05))
	c.box(Vector3(0.1, 0.1, 0.9), Vector3(0.0, 0.45, -1.65), STEEL)
	if drums:
		for x in [-0.34, 0.34]:
			for z in [-0.7, 0.0, 0.7]:
				c.lathe([[0.0, 0.26, 0.26], [0.08, 0.3, 0.3], [0.34, 0.3, 0.3], [0.4, 0.27, 0.27], [0.74, 0.27, 0.27], [0.8, 0.3, 0.3], [0.88, 0.2, 0.2]], 6,
					Vector3(x, 0.62, z), [GUN, BLUE, GUN, PLATE, GUN, GUN])
				_strip(c, Vector3(0.12, 0.03, 0.12), Vector3(x, 1.5, z), MINT)
	else:
		_case(c, Vector3(1.1, 0.7, 1.0), Vector3(0.0, 0.97, -0.62), PLATE)
		_case(c, Vector3(0.95, 0.5, 0.95), Vector3(0.08, 0.87, 0.6), OLIVE)
		_case(c, Vector3(0.6, 0.4, 0.6), Vector3(-0.12, 1.32, 0.55), RED)


## A tracked hauler: an armoured cab over its nose and a long bed between its tracks, under a
## sealed cargo box or carrying a tank.
static func _hauler(c: YardKit.Cast, tank: bool) -> void:
	var cab := PLATE if tank else OLIVE
	for x in [-1.0, 1.0]:
		_tread(c, x, -3.5, 3.55, 1.0, 0.5, cab.darkened(0.25))
	c.box(Vector3(1.5, 0.5, 6.8), Vector3(0.0, 0.8, 0.05), GUN)                      # the hull between them
	c.box(Vector3(2.4, 1.3, 1.9), Vector3(0.0, 1.72, -2.55), cab)                    # the cab, its brow drawn in over its slit
	c.box(Vector3(2.4, 0.72, 1.9), Vector3(0.0, 2.73, -2.55), cab, Vector3.ZERO, Vector2(2.0, 1.4), Vector2(0.0, 0.2))
	c.box(Vector3(2.2, 0.9, 0.5), Vector3(0.0, 1.3, -3.62), cab.darkened(0.2), Vector3.ZERO, Vector2(2.3, 0.2), Vector2(0.0, 0.12))   # its prow
	c.box(Vector3(1.5, 0.3, 0.06), Vector3(0.0, 1.9, -3.53), DARK)
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(2.0, 0.42, 0.06), Vector3(0.0, 2.6, -3.42), GLASS, Vector3(-0.3, 0.0, 0.0))
	for x in [-1.16, 1.16]:
		c.box(Vector3(0.06, 0.4, 0.9), Vector3(x, 2.62, -2.75), GLASS, Vector3(0.0, 0.0, -signf(x) * 0.26))
	c.finish = YardKit.Cast.MATTE
	_lights(c, Vector3(0.9, 1.52, -3.72), Vector3(0.44, 0.08, 0.05), LAMP)
	_lights(c, Vector3(1.0, 1.2, 3.62), Vector3(0.3, 0.08, 0.05), TAIL)
	c.box(Vector3(2.5, 0.2, 5.0), Vector3(0.0, 1.25, 1.05), DARK)                    # the bed
	if tank:
		var shell := Color("d8dde2")
		c.lathe([[-2.45, 0.5, 0.4], [-2.2, 1.12, 0.92], [-0.6, 1.12, 0.92], [0.6, 1.12, 0.92], [2.2, 1.12, 0.92], [2.45, 0.5, 0.4]], 8,
			Vector3(0.0, 2.37, 1.05), [shell, shell, ORANGE, shell, shell], Vector3(PI * 0.5, 0.0, 0.0), 0.35)
		c.box(Vector3(0.6, 0.08, 4.0), Vector3(0.0, 3.3, 1.05), STEEL)
		for z in [0.2, 1.9]:
			c.tube(0.3, 0.24, 0.16, 6, Vector3(0.0, 3.4, z), GUN)
		for z in [-0.9, 1.05, 3.0]:
			c.box(Vector3(2.36, 1.2, 0.2), Vector3(0.0, 1.95, z), GUN, Vector3.ZERO, Vector2(2.1, 0.2))   # its cradles
		c.box(Vector3(2.3, 0.6, 0.4), Vector3(0.0, 1.65, 3.4), cab)
		c.box(Vector3(0.2, 0.34, 0.34), Vector3(VALVE.x - 0.06, VALVE.y, VALVE.z), STEEL)
		_strip(c, Vector3(0.04, 0.1, 0.1), VALVE + Vector3(0.05, 0.3, 0.0), MINT)
	else:
		c.box(Vector3(2.46, 1.5, 4.9), Vector3(0.0, 2.1, 1.05), SLATE)
		c.box(Vector3(2.46, 0.4, 4.9), Vector3(0.0, 3.05, 1.05), SLATE, Vector3.ZERO, Vector2(2.0, 4.5))
		for k in range(5):
			c.box(Vector3(2.54, 1.52, 0.12), Vector3(0.0, 2.1, -1.25 + k * 1.15), SLATE.darkened(0.3))
		c.box(Vector3(2.5, 0.2, 4.92), Vector3(0.0, 1.62, 1.05), MINT)
		c.box(Vector3(2.0, 1.3, 0.06), Vector3(0.0, 2.1, 3.52), SLATE.darkened(0.4))   # its doors
		c.box(Vector3(0.06, 1.3, 0.08), Vector3(0.0, 2.1, 3.54), STEEL)


## The loader: a tracked lifter, its driver under a hoop behind the mast, a sealed case on its forks.
static func _loader(c: YardKit.Cast) -> void:
	for x in [-0.52, 0.52]:
		_tread(c, x, -0.75, 1.6, 0.6, 0.3, ORANGE)
	c.box(Vector3(0.9, 0.34, 2.0), Vector3(0.0, 0.48, 0.4), GUN)
	c.box(Vector3(1.2, 0.3, 0.8), Vector3(0.0, 0.8, -0.1), ORANGE)                   # the footwell
	c.box(Vector3(1.2, 0.5, 0.9), Vector3(0.0, 0.9, 0.75), ORANGE, Vector3.ZERO, Vector2(1.1, 0.8))   # the hood under the seat
	c.box(Vector3(1.24, 0.8, 0.5), Vector3(0.0, 1.0, 1.42), GUN, Vector3.ZERO, Vector2(1.0, 0.3), Vector2(0.0, -0.08))   # the counterweight
	c.box(Vector3(0.5, 0.12, 0.5), Vector3(0.0, 1.13, 0.62), DARK)                   # the seat
	c.box(Vector3(0.5, 0.5, 0.1), Vector3(0.0, 1.44, 0.9), DARK, Vector3(0.1, 0.0, 0.0))
	c.box(Vector3(0.44, 0.1, 0.26), Vector3(0.0, 1.4, -0.3), GUN, Vector3(0.5, 0.0, 0.0))   # its console
	_strip(c, Vector3(0.3, 0.02, 0.16), Vector3(0.0, 1.46, -0.29), MINT, Vector3(0.5, 0.0, 0.0))
	for x in [-0.54, 0.54]:
		c.box(Vector3(0.1, 1.5, 0.3), Vector3(x, 1.7, 1.02), ORANGE, Vector3(0.08, 0.0, 0.0), Vector2(0.1, 0.16))   # the hoop over the seat
		c.box(Vector3(0.07, 1.5, 0.07), Vector3(x, 1.65, -0.44), DARK)
		c.box(Vector3(0.14, 2.5, 0.18), Vector3(x * 0.78, 1.5, -0.68), GUN)          # the mast
		c.box(Vector3(0.12, 0.05, 1.1), Vector3(x * 0.52, 0.72, -1.36), STEEL)       # a fork
	c.box(Vector3(1.16, 0.08, 1.62), Vector3(0.0, 2.41, 0.3), ORANGE, Vector3.ZERO, Vector2(1.0, 1.3))
	for y in [0.4, 1.4, 2.7]:
		c.box(Vector3(0.94, 0.1, 0.1), Vector3(0.0, y, -0.68), GUN)
	c.box(Vector3(0.12, 1.6, 0.1), Vector3(0.0, 1.3, -0.6), STEEL)
	c.box(Vector3(1.0, 0.5, 0.06), Vector3(0.0, 0.95, -0.78), DARK)                  # the carriage and its rest
	c.box(Vector3(1.0, 0.5, 0.04), Vector3(0.0, 1.45, -0.78), STEEL)
	c.box(Vector3(1.1, 0.1, 1.0), Vector3(0.0, 0.8, -1.4), DECKING)
	_case(c, Vector3(1.0, 0.8, 0.9), Vector3(0.0, 1.25, -1.4), OLIVE)
	_lights(c, Vector3(0.4, 2.33, -0.52), Vector3(0.3, 0.06, 0.05), LAMP)
	_lights(c, Vector3(0.42, 1.1, 1.69), Vector3(0.24, 0.06, 0.04), TAIL)


## A ground power cart: a cell in its plated housing on its lift, its panel lit at its nose, a coil
## of cable at its tail and its drawbar down.
static func _power_cart(c: YardKit.Cast) -> void:
	_skirt(c, 1.26, 2.0, 0.46, 0.1)
	c.box(Vector3(1.3, 0.12, 2.1), Vector3(0.0, 0.52, 0.1), DARK)
	c.box(Vector3(1.24, 0.86, 1.6), Vector3(0.0, 1.01, 0.0), PAINT, Vector3.ZERO, Vector2(1.0, 1.3))
	c.box(Vector3(0.8, 0.06, 1.1), Vector3(0.0, 1.47, 0.0), DARK)
	for x in [-0.58, 0.58]:
		for z in [-0.4, 0.0, 0.4]:
			c.box(Vector3(0.04, 0.5, 0.2), Vector3(x, 1.0, z), GUN, Vector3(0.0, 0.0, -signf(x) * 0.14))   # its fins
	c.tube(0.36, 0.36, 0.3, 6, Vector3(0.0, 0.95, 1.0), DARK, Vector3(0.0, 0.0, PI * 0.5))   # the coil
	c.tube(0.2, 0.2, 0.34, 6, Vector3(0.0, 0.95, 1.0), ORANGE, Vector3(0.0, 0.0, PI * 0.5))
	c.box(Vector3(0.08, 0.08, 1.1), Vector3(0.0, 0.42, -1.45), STEEL, Vector3(-0.2, 0.0, 0.0))   # the drawbar, down
	_strip(c, Vector3(0.6, 0.2, 0.03), Vector3(0.0, 1.16, -0.76), Color("60ffb0"), Vector3(-0.12, 0.0, 0.0))   # its panel, lit
	_strip(c, Vector3(1.0, 0.04, 0.03), Vector3(0.0, 0.72, -0.81), LIFT)


## A flyer's cradle sled, built to the one it carries (a flyer hovers and has no gear to stand
## on): a low deck `long` by `wide` on its lift with its drawbar at its nose, a leg down at each
## corner where it stands, and saddles across it, each [where along the deck it stands (positive
## ahead), how high over the ground its pad holds the flyer's belly, how wide the pad]. Its origin
## is on the ground under its middle, its nose toward -z.
static func cradle(long: float, wide: float, saddles: Array) -> MeshInstance3D:
	var c := YardKit.Cast.new()
	var half := long * 0.5
	_skirt(c, wide - 0.2, long - 0.3, DECK - 0.3)
	c.box(Vector3(wide, 0.16, long), Vector3(0.0, DECK - 0.08, 0.0), DECKING)
	c.box(Vector3(wide * 0.8, 0.2, long - 0.4), Vector3(0.0, DECK - 0.24, 0.0), GUN)   # its spine
	for x in [-1.0, 1.0]:
		c.box(Vector3(0.1, 0.22, long), Vector3(x * (wide * 0.5 - 0.05), DECK - 0.09, 0.0), PAINT)
	for z in [-half, half]:
		c.box(Vector3(wide, 0.22, 0.1), Vector3(0.0, DECK - 0.09, z), PAINT)
	c.box(Vector3(0.14, 0.14, 2.4), Vector3(0.0, 0.6, -half - 1.1), STEEL, Vector3(-0.1, 0.0, 0.0))   # the drawbar
	c.box(Vector3(0.3, 0.1, 0.3), Vector3(0.0, 0.48, -half - 2.3), GUN)
	for x in [-1.0, 1.0]:   # a leg at each corner, down
		for z in [-half + 0.3, half - 0.3]:
			c.box(Vector3(0.16, DECK - 0.1, 0.16), Vector3(x * (wide * 0.5 + 0.1), (DECK - 0.1) * 0.5, z), STEEL)
			c.box(Vector3(0.4, 0.06, 0.4), Vector3(x * (wide * 0.5 + 0.1), 0.03, z), DARK)
	for sd in saddles:
		var z := -float(sd[0])
		var top := float(sd[1])
		var pad := minf(float(sd[2]), wide - 0.2)
		for x in [-1.0, 1.0]:
			c.box(Vector3(0.3, top - DECK - 0.16, 0.5), Vector3(x * (pad * 0.5 - 0.15), (top - 0.16 + DECK) * 0.5, z), PAINT, Vector3.ZERO, Vector2(0.16, 0.3))
		c.box(Vector3(pad, 0.12, 0.5), Vector3(0.0, top - 0.1, z), PAINT)
		c.box(Vector3(pad - 0.1, 0.06, 0.6), Vector3(0.0, top - 0.03, z), DARK)                                            # the pad
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh()
	return mi


## A boom lift on its tracks, built to where it is to reach: its basket's floor `height` over the
## ground and `reach` ahead of its own middle, at the end of a boom out of its turret. Its origin
## is on the ground under its middle, its nose toward -z.
static func lift(reach: float, height: float) -> MeshInstance3D:
	var c := YardKit.Cast.new()
	for x in [-0.84, 0.84]:
		_tread(c, x, -1.6, 1.6, 0.78, 0.42, ORANGE)
	c.box(Vector3(1.3, 0.4, 3.0), Vector3(0.0, 0.6, 0.0), GUN)
	c.box(Vector3(1.7, 0.24, 2.4), Vector3(0.0, 1.0, 0.0), DARK, Vector3.ZERO, Vector2(1.5, 2.0))
	c.box(Vector3(1.3, 0.75, 1.5), Vector3(0.0, 1.5, 0.75), ORANGE, Vector3.ZERO, Vector2(1.1, 1.2))   # the turret and its counterweight
	c.box(Vector3(1.4, 0.6, 0.6), Vector3(0.0, 1.35, 1.7), GUN, Vector3.ZERO, Vector2(1.2, 0.4))
	var foot := LIFT_PIVOT
	var head := Vector3(0.0, height + 0.25, -reach + 0.75)   # the boom's end, at the basket's back
	var span := head - foot
	var tilt := atan2(span.y, -span.z)
	c.box(Vector3(0.42, 0.42, span.length() * 0.6), foot + span * 0.3, ORANGE, Vector3(tilt, 0.0, 0.0))
	c.box(Vector3(0.3, 0.3, span.length() * 0.55), foot + span * 0.72, PLATE, Vector3(tilt, 0.0, 0.0))
	c.box(Vector3(0.2, 0.5, 0.2), head + Vector3(0.0, -0.1, 0.0), DARK)
	# The basket: its floor and a plated wall round it, open above.
	var floor_at := Vector3(0.0, height, -reach)
	c.box(Vector3(1.5, 0.08, 1.0), floor_at + Vector3(0.0, -0.04, 0.0), DARK)
	for x in [-0.72, 0.72]:
		for z in [-0.47, 0.47]:
			c.box(Vector3(0.06, 1.1, 0.06), floor_at + Vector3(x, 0.55, z), ORANGE)
		c.box(Vector3(0.04, 0.06, 0.94), floor_at + Vector3(x, 1.1, 0.0), ORANGE)
		c.box(Vector3(0.03, 0.5, 0.94), floor_at + Vector3(x, 0.25, 0.0), ORANGE)
	for z in [-0.47, 0.47]:
		c.box(Vector3(1.44, 0.06, 0.04), floor_at + Vector3(0.0, 1.1, z), ORANGE)
		c.box(Vector3(1.44, 0.5, 0.03), floor_at + Vector3(0.0, 0.25, z), ORANGE)
	_lights(c, Vector3(0.5, 0.98, -1.22), Vector3(0.36, 0.07, 0.05), LAMP)
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh()
	return mi


## What maglev stock rides on, under a body `wide` and from `z0` back to `z1`: a skirt down
## either side of the guide beam, the lift's light along each foot, a keel over the beam and a
## magnet's housing at each of `trucks` along it.
static func _maglev(c: YardKit.Cast, wide: float, z0: float, z1: float, trucks: Array) -> void:
	var long := z1 - z0
	var mid := (z0 + z1) * 0.5
	var foot := RAIL_TOP - 0.06
	c.box(Vector3(0.5, 0.4, long - 0.4), Vector3(0.0, 0.92, mid), DARK)
	for side in [-1.0, 1.0]:
		var x: float = side * (GAUGE + 0.34)
		c.box(Vector3(0.3, 1.1 - foot, long - 0.5), Vector3(x, (1.1 + foot) * 0.5, mid), GUN, Vector3.ZERO, Vector2(wide * 0.5 - GAUGE - 0.1, long))
		c.finish = YardKit.Cast.BRIGHT
		c.box(Vector3(0.05, 0.06, long - 1.0), Vector3(x + side * 0.16, foot + 0.1, mid), LIFT)
		c.finish = YardKit.Cast.MATTE
	for z in trucks:
		c.box(Vector3(wide - 0.3, 0.7, 2.6), Vector3(0.0, 0.75, float(z)), DARK, Vector3.ZERO, Vector2(wide - 0.1, 3.0))
		for side in [-1.0, 1.0]:
			c.box(Vector3(0.06, 0.3, 1.6), Vector3(side * (wide * 0.5 - 0.14), 0.72, float(z)), STEEL)


## A wagon's or a locomotive's end: its coupling.
static func _coupling(c: YardKit.Cast, z: float, y: float) -> void:
	c.box(Vector3(0.4, 0.3, 0.56), Vector3(0.0, y, z + signf(z) * 0.26), GUN)
	c.box(Vector3(0.6, 0.4, 0.1), Vector3(0.0, y, z + signf(z) * 0.03), STEEL)


## A flat wagon, 13.6 long over its deck: bare with its stakes up ("flat"), or under sealed cases
## ("crates"), two containers ("boxes"), a Frame's bulk sheeted over ("tarp") or a tank ("tank").
static func _wagon(c: YardKit.Cast, load: String) -> void:
	c.box(Vector3(2.9, 0.2, 13.6), Vector3(0.0, 1.22, 0.0), DECKING)
	for x in [-1.42, 1.42]:
		c.box(Vector3(0.08, 0.3, 13.6), Vector3(x, 1.2, 0.0), PAINT)
	_maglev(c, 2.9, -6.8, 6.8, [-4.6, 4.6])
	for z in [-6.8, 6.8]:
		_coupling(c, z, 1.0)
	match load:
		"crates":
			var paints := [PLATE, OLIVE, Color("70767c"), SLATE]
			for k in range(4):
				var tall := 1.5 + 0.5 * float(k % 2)
				_case(c, Vector3(2.4, tall, 2.7), Vector3(0.0, 1.32 + tall * 0.5, -4.8 + k * 3.2), paints[k])
		"boxes":
			var paints := [Color("8c3a2a"), BLUE]
			for k in range(2):
				var at := Vector3(0.0, 2.62, -3.2 + k * 6.4)
				c.box(Vector3(2.44, 2.2, 6.06), at + Vector3(0.0, -0.2, 0.0), paints[k])
				c.box(Vector3(2.44, 0.4, 6.06), at + Vector3(0.0, 1.1, 0.0), paints[k], Vector3.ZERO, Vector2(2.1, 5.8))
				for x in [-1.2, 1.2]:
					for z in [-3.0, -1.0, 1.0, 3.0]:
						c.box(Vector3(0.14, 2.24, 0.2), at + Vector3(x, -0.2, z), paints[k].darkened(0.35))
				_strip(c, Vector3(0.5, 0.08, 0.04), at + Vector3(0.0, 0.5, 3.05), MINT)
		"tarp":
			var sheet := Color("5d6450")
			c.box(Vector3(2.7, 1.7, 10.6), Vector3(0.0, 2.17, 0.0), sheet, Vector3.ZERO, Vector2(2.2, 9.2))
			c.box(Vector3(2.1, 1.5, 4.4), Vector3(0.0, 3.76, -0.8), sheet, Vector3.ZERO, Vector2(1.1, 2.4))
			c.box(Vector3(1.9, 0.8, 2.6), Vector3(0.0, 3.4, 3.2), sheet, Vector3.ZERO, Vector2(1.2, 1.6))
			for k in range(6):
				c.box(Vector3(2.76, 1.72, 0.08), Vector3(0.0, 2.17, -4.2 + k * 1.68), sheet.lightened(0.22), Vector3.ZERO, Vector2(2.26, 0.08))
		"tank":
			c.lathe([[-6.2, 0.6, 0.6], [-5.8, 1.3, 1.3], [-1.0, 1.3, 1.3], [1.0, 1.3, 1.3], [5.8, 1.3, 1.3], [6.2, 0.6, 0.6]], 8,
				Vector3(0.0, 2.72, 0.0), [DECKING, DECKING, ORANGE, DECKING, DECKING], Vector3(PI * 0.5, 0.0, 0.0), 0.35)
			c.tube(0.5, 0.4, 0.4, 6, Vector3(0.0, 4.15, 0.0), GUN)
			c.box(Vector3(0.7, 0.06, 6.0), Vector3(0.0, 4.04, 0.0), STEEL)
			for z in [-4.4, 0.0, 4.4]:
				c.box(Vector3(2.7, 1.5, 0.3), Vector3(0.0, 2.05, z), GUN, Vector3.ZERO, Vector2(2.4, 0.3))
		_:
			for k in range(7):
				for x in [-1.4, 1.4]:
					c.box(Vector3(0.1, 0.8, 0.1), Vector3(x, 1.72, -6.0 + k * 2.0), STEEL)


## The locomotive: a long plated body in CARE's slate with its band, its nose raked back from its
## prow to the screen, its fins along its back.
static func _loco(c: YardKit.Cast) -> void:
	c.box(Vector3(2.9, 0.5, 16.6), Vector3(0.0, 1.3, 0.0), DARK)
	_maglev(c, 2.9, -8.1, 8.1, [-5.2, 0.0, 5.2])
	for z in [-8.3, 8.3]:
		_coupling(c, z, 1.1)
	c.box(Vector3(2.9, 2.5, 12.3), Vector3(0.0, 2.8, 2.15), SLATE)                   # the body
	c.box(Vector3(2.9, 0.4, 12.3), Vector3(0.0, 4.25, 2.15), Color("2a3038"), Vector3.ZERO, Vector2(2.1, 11.8))
	c.box(Vector3(2.94, 0.32, 12.3), Vector3(0.0, 2.1, 2.15), MINT)
	c.box(Vector3(2.9, 2.9, 4.3), Vector3(0.0, 3.0, -6.15), SLATE, Vector3.ZERO, Vector2(2.1, 1.0), Vector2(0.0, 1.65))   # the nose, raked
	c.box(Vector3(2.94, 0.32, 4.0), Vector3(0.0, 2.1, -6.0), MINT)
	c.box(Vector3(2.7, 0.7, 0.5), Vector3(0.0, 1.2, -8.2), PAINT, Vector3(0.35, 0.0, 0.0))    # the prow under it
	c.box(Vector3(2.7, 0.6, 0.3), Vector3(0.0, 1.15, 8.2), DARK, Vector3(-0.3, 0.0, 0.0))
	var rake := -atan2(2.9, 3.3)
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(2.0, 0.06, 2.0), Vector3(0.0, 3.65, -6.02), GLASS, Vector3(rake, 0.0, 0.0))   # the screen, on the rake
	for x in [-1.47, 1.47]:
		c.box(Vector3(0.05, 0.6, 1.6), Vector3(x, 3.5, -3.2), GLASS)
	c.finish = YardKit.Cast.MATTE
	for x in [-1.46, 1.46]:
		for z in [0.2, 3.2, 6.2]:
			c.box(Vector3(0.04, 1.1, 2.2), Vector3(x, 3.15, z), Color("2a3038"))           # the body's grilles
	for k in range(6):
		c.box(Vector3(1.4, 0.4, 0.14), Vector3(0.0, 4.6, 0.4 + k * 1.2), GUN, Vector3(0.3, 0.0, 0.0))   # the fins
	_strip(c, Vector3(2.2, 0.1, 0.06), Vector3(0.0, 1.75, -8.2), LAMP)
	_strip(c, Vector3(0.8, 0.06, 0.2), Vector3(0.0, 2.62, -7.22), LAMP, Vector3(rake, 0.0, 0.0))
	_lights(c, Vector3(0.9, 1.9, 8.31), Vector3(0.5, 0.1, 0.06), TAIL)


## A pod of the city's, in `paint`: a faceted shell on its lift, glass over its cabin, or a van,
## taller and longer with a blind side.
static func _pod(c: YardKit.Cast, paint: Color, van: bool) -> void:
	var long := 5.0 if van else 4.4
	var half := long * 0.5
	var rot := Vector3(-PI * 0.5, 0.0, 0.0)   # a lathe's rings run from its nose (+) to its tail (-)
	_skirt(c, 1.6, long - 0.5, 0.46)
	if van:
		c.lathe([[half, 0.5, 0.2, 0.0, 0.62], [half - 0.5, 0.9, 0.5, 0.0, 0.9], [half - 1.4, 0.9, 0.82, 0.0, 1.22], [-half + 0.3, 0.9, 0.82, 0.0, 1.22],
			[-half, 0.8, 0.6, 0.0, 1.1]], 8, Vector3.ZERO, paint, rot, 0.6)
	else:
		c.lathe([[half, 0.4, 0.12, 0.0, 0.58], [half - 0.7, 0.9, 0.3, 0.0, 0.7], [0.3, 0.9, 0.36, 0.0, 0.76], [-half + 0.5, 0.9, 0.36, 0.0, 0.76],
			[-half, 0.62, 0.2, 0.0, 0.74]], 8, Vector3.ZERO, paint, rot, 0.6)
	c.box(Vector3(1.84, 0.1, long - 0.9), Vector3(0.0, 0.52, 0.0), DARK)             # its sill
	c.finish = YardKit.Cast.GLOSS
	if van:
		c.box(Vector3(1.5, 0.06, 0.9), Vector3(0.0, 1.5, -half + 0.95), GLASS, Vector3(-0.72, 0.0, 0.0))
		for x in [-0.86, 0.86]:
			c.box(Vector3(0.06, 0.4, 0.9), Vector3(x, 1.5, -half + 1.9), GLASS)
	else:
		c.lathe([[1.1, 0.3, 0.06, 0.0, 0.98], [0.3, 0.72, 0.3, 0.0, 1.1], [-0.8, 0.72, 0.32, 0.0, 1.1], [-1.5, 0.4, 0.08, 0.0, 1.0]], 8, Vector3.ZERO, GLASS, rot, 0.5)
	c.finish = YardKit.Cast.MATTE
	_strip(c, Vector3(1.0, 0.06, 0.05), Vector3(0.0, 0.72 if not van else 0.8, -half + 0.12), LAMP, Vector3(-0.5, 0.0, 0.0))
	_strip(c, Vector3(1.2, 0.06, 0.05), Vector3(0.0, 0.84 if not van else 1.3, half - 0.02), TAIL)


## A car of the city's line: a long body riding its guide beam, glass down its sides, its nose and
## its tail raked, its roof's gear and its band in the city's colour.
static func _metro(c: YardKit.Cast) -> void:
	var long := METRO_PITCH - 1.2
	var body := Color("c8ccd2")
	var mid := long - 3.6
	c.box(Vector3(2.8, 2.9, mid), Vector3(0.0, 2.55, 0.0), body)
	c.box(Vector3(2.84, 0.3, mid), Vector3(0.0, 1.75, 0.0), BLUE)
	c.box(Vector3(2.6, 0.3, mid - 0.6), Vector3(0.0, 4.15, 0.0), Color("8a9098"), Vector3.ZERO, Vector2(2.0, mid - 1.0))
	for side in [-1.0, 1.0]:   # its ends, raked
		var z: float = side * (mid * 0.5 + 0.9)
		c.box(Vector3(2.8, 2.9, 1.8), Vector3(0.0, 2.55, z), body, Vector3.ZERO, Vector2(2.2, 0.6), Vector2(0.0, -side * 0.6))
		c.box(Vector3(2.84, 0.3, 1.7), Vector3(0.0, 1.75, z - side * 0.05), BLUE)
		c.finish = YardKit.Cast.GLOSS
		c.box(Vector3(1.9, 0.06, 1.5), Vector3(0.0, 3.2, z + side * 0.09), GLASS, Vector3(side * atan2(2.9, 1.2), 0.0, 0.0))
		c.finish = YardKit.Cast.MATTE
	c.box(Vector3(2.84, 0.3, long), Vector3(0.0, 1.25, 0.0), DARK)
	_maglev(c, 2.8, -long * 0.5, long * 0.5, [-long * 0.36, long * 0.36])
	for z in [-long * 0.25, long * 0.25]:
		c.box(Vector3(1.6, 0.4, 2.4), Vector3(0.0, 4.45, z), DARK, Vector3.ZERO, Vector2(1.3, 2.0))   # its roof's gear
	c.finish = YardKit.Cast.GLOSS
	for x in [-1.42, 1.42]:
		c.box(Vector3(0.05, 1.05, mid - 1.0), Vector3(x, 2.85, 0.0), GLASS)
	c.finish = YardKit.Cast.MATTE
	_strip(c, Vector3(2.0, 0.1, 0.05), Vector3(0.0, 1.5, -long * 0.5 - 0.03), LAMP)
	_strip(c, Vector3(2.0, 0.1, 0.05), Vector3(0.0, 1.5, long * 0.5 + 0.03), TAIL)
