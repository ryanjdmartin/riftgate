class_name YardWheels
extends RefCounted

## What drives about a place and what stands parked in it: a tug and its trailers, a lorry under a
## tilt or a tank, a forklift, a power cart, the rail head's wagons and its locomotive, and the
## airfield's transport. Each is one mesh of flat painted faces (YardKit.Cast), sculpted once and
## shared by every one of its kind; its nose is toward -z and it stands on the ground at its own
## origin, a wagon and a locomotive on rails whose heads are RAIL_TOP over it. Two are built to what
## they serve, one a time: a flyer's cradle trailer (`cradle`) and a boom lift reaching up to a
## Frame (`lift`).

const RAIL_TOP := 0.2        # a rail's head over the ground
const GAUGE := 0.72          # a rail from its track's middle
const WAGON_PITCH := 14.7    # a wagon's length over its couplings
const LOCO_PITCH := 18.0     # the locomotive's

const SEAT := {"tug": Vector3(0.0, 0.73, 0.1), "forklift": Vector3(0.0, 0.77, 0.5)}   # where its driver sits, by kind
const BEACON := {"tug": Vector3(0.0, 2.36, -0.03), "forklift": Vector3(0.0, 2.47, 0.3), "lorry_tank": Vector3(0.0, 3.25, -2.55), "cart_power": Vector3(0.0, 1.62, 0.2)}   # where its beacon stands
const DECK := 0.95           # a cradle trailer's deck over the ground
const VALVE := Vector3(1.2, 1.2, 3.1)   # a tank lorry's valve, on its right flank at its tail: where its hose leaves it
const LIFT_PIVOT := Vector3(0.0, 1.75, 0.7)   # where a boom lift's boom leaves its turret

const PAINT := Color("e8b820")
const DARK := Color("1c1e22")
const TYRE := Color("121316")
const STEEL := Color("8a8f96")
const GLASS := Color("1a2a3a")
const LAMP := Color("fff4d0")
const TAIL := Color("ff2a1a")
const WOOD := Color("8a6a42")
const OLIVE := Color("59604c")
const RED := Color("b0382a")
const BLUE := Color("2a4e7a")
const SLATE := Color("39424c")
const MINT := Color("49c890")
const CARS := {"grey": Color("6a7078"), "blue": Color("2e4a6e"), "red": Color("8a2e26"), "white": Color("d8dade")}   # a city car's paint, by its kind
const METRO_PITCH := 18.6    # a car of the city's line over its couplings
const WINGTIP := Vector3(32.1, 8.8, -0.2)      # a transport's right wingtip (its left the other side), where its strobe flashes
const TOP_BEACON := Vector3(0.0, 10.9, 4.0)    # its beacon, on its back behind the wing
const LANDING_LAMP := Vector3(0.0, 2.6, -24.8) # its landing lamps, on its nose gear
const AFT_AXLE := 4.2        # its aftmost main wheels behind its origin: what it rocks back on, nose up on the ground

static var _meshes: Dictionary = {}


## One of `kind`: "tug", "trailer_crates", "trailer_drums", "lorry_tilt", "lorry_tank", "forklift",
## "cart_power", "wagon_flat", "wagon_crates", "wagon_boxes", "wagon_tarp", "wagon_tank", "loco",
## a car of the city's ("car_grey", "car_blue", "car_red", "car_white"), a van ("van"), a car of
## the city's line ("metro"), or a transport ("transport", "transport_open" with its ramp down and
## "transport_gear", its gear, a mesh of its own to put away in the air).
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
		"trailer_crates", "trailer_drums":
			_trailer(c, kind == "trailer_drums")
		"lorry_tilt", "lorry_tank":
			_lorry(c, kind == "lorry_tank")
		"forklift":
			_forklift(c)
		"cart_power":
			_power_cart(c)
		"loco":
			_loco(c)
		"van":
			_car(c, Color("d8dce0"), true)
		"metro":
			_metro(c)
		"transport", "transport_open":
			_transport(c, kind == "transport_open")
		"transport_gear":
			_transport_gear(c)
		_:
			if kind.begins_with("car_"):
				_car(c, CARS.get(kind.trim_prefix("car_"), STEEL), false)
			else:
				_wagon(c, kind.trim_prefix("wagon_"))
	return c.mesh()


static func _wheel(c: YardKit.Cast, at: Vector3, radius: float, width: float, hub: Color = STEEL) -> void:
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	c.tube(radius, radius, width, 12, at, TYRE, rot)
	c.tube(radius * 0.56, radius * 0.5, width + 0.05, 8, at, hub, rot)


static func _lights(c: YardKit.Cast, at: Vector3, size: Vector3, colour: Color) -> void:
	c.finish = YardKit.Cast.BRIGHT
	for side in [-1.0, 1.0]:
		c.box(size, Vector3(side * at.x, at.y, at.z), colour)
	c.finish = YardKit.Cast.MATTE


## A case strapped down: its box and two bands round it.
static func _case(c: YardKit.Cast, size: Vector3, at: Vector3, colour: Color, band: Color = DARK) -> void:
	c.box(size, at, colour)
	for k in [-0.28, 0.28]:
		c.box(Vector3(size.x + 0.04, size.y + 0.04, 0.07), at + Vector3(0.0, 0.0, k * size.z), band)


## The tug: an open tractor under a canopy, a ballast deck behind its seat and a hitch.
static func _tug(c: YardKit.Cast) -> void:
	c.box(Vector3(1.5, 0.34, 3.5), Vector3(0.0, 0.56, 0.0), PAINT)
	for z in [-1.84, 1.84]:
		c.box(Vector3(1.62, 0.2, 0.18), Vector3(0.0, 0.46, z), DARK)
	c.box(Vector3(1.3, 0.5, 1.05), Vector3(0.0, 0.98, -1.2), PAINT, Vector3.ZERO, Vector2(1.2, 0.85), Vector2(0.0, 0.06))   # the bonnet
	c.box(Vector3(1.0, 0.3, 0.06), Vector3(0.0, 0.95, -1.74), DARK)
	c.box(Vector3(1.34, 0.04, 1.0), Vector3(0.0, 0.745, -0.2), DARK)                 # the footwell
	c.box(Vector3(0.6, 0.14, 0.52), Vector3(0.0, 1.07, 0.22), DARK)                  # the seat
	c.box(Vector3(0.6, 0.6, 0.12), Vector3(0.0, 1.42, 0.52), DARK, Vector3(0.12, 0.0, 0.0))
	c.tube(0.03, 0.03, 0.56, 6, Vector3(0.0, 1.3, -0.58), STEEL, Vector3(0.7, 0.0, 0.0))    # the column and the wheel
	c.tube(0.2, 0.2, 0.04, 10, Vector3(0.0, 1.5, -0.4), DARK, Vector3(0.7, 0.0, 0.0))
	for x in [-0.64, 0.64]:
		for z in [-0.7, 0.64]:
			c.box(Vector3(0.07, 1.46, 0.07), Vector3(x, 1.47, z), DARK)                 # the canopy's posts
	c.box(Vector3(1.44, 0.07, 1.54), Vector3(0.0, 2.23, -0.03), PAINT)
	c.box(Vector3(1.5, 0.3, 1.05), Vector3(0.0, 0.88, 1.2), PAINT)                   # the ballast deck
	_case(c, Vector3(0.9, 0.36, 0.5), Vector3(0.0, 1.21, 1.22), RED)
	c.box(Vector3(0.22, 0.14, 0.36), Vector3(0.0, 0.52, 1.98), STEEL)                # the hitch
	for x in [-0.8, 0.8]:
		for z in [-1.15, 1.15]:
			_wheel(c, Vector3(x, 0.38, z), 0.38, 0.3)
			c.box(Vector3(0.36, 0.07, 0.95), Vector3(x * 1.07, 0.84, z), DARK)
	_lights(c, Vector3(0.48, 1.0, -1.75), Vector3(0.2, 0.14, 0.05), LAMP)
	_lights(c, Vector3(0.6, 0.62, 1.77), Vector3(0.16, 0.1, 0.05), TAIL)


## A trailer behind a tug: a low deck on four small wheels under cases, or under drums.
static func _trailer(c: YardKit.Cast, drums: bool) -> void:
	c.box(Vector3(1.4, 0.1, 2.5), Vector3(0.0, 0.57, 0.0), Color("4a4f56"))
	for z in [-1.25, 1.25]:
		c.box(Vector3(1.4, 0.3, 0.05), Vector3(0.0, 0.77, z), PAINT)
	c.box(Vector3(0.08, 0.08, 0.9), Vector3(0.0, 0.45, -1.65), STEEL)
	for x in [-0.62, 0.62]:
		for z in [-0.85, 0.85]:
			_wheel(c, Vector3(x, 0.24, z), 0.24, 0.16)
	if drums:
		for x in [-0.34, 0.34]:
			for z in [-0.7, 0.0, 0.7]:
				c.lathe([[0.0, 0.29, 0.29], [0.3, 0.3, 0.3], [0.36, 0.3, 0.3], [0.88, 0.29, 0.29]], 10, Vector3(x, 0.62, z), [BLUE, Color("c8ccd0"), BLUE])
	else:
		_case(c, Vector3(1.1, 0.7, 1.0), Vector3(0.0, 0.97, -0.62), WOOD)
		_case(c, Vector3(0.95, 0.5, 0.95), Vector3(0.08, 0.87, 0.6), OLIVE)
		_case(c, Vector3(0.6, 0.4, 0.6), Vector3(-0.12, 1.32, 0.55), RED)


## A cab-over lorry, under a canvas tilt or carrying a tank.
static func _lorry(c: YardKit.Cast, tank: bool) -> void:
	var cab := Color("c8ccd0") if tank else OLIVE
	c.box(Vector3(1.1, 0.26, 7.0), Vector3(0.0, 0.82, 0.1), DARK)
	for x in [-1.02, 1.02]:
		_wheel(c, Vector3(x, 0.5, -2.45), 0.5, 0.34)
		for z in [1.5, 2.65]:
			_wheel(c, Vector3(x * 0.93, 0.5, z), 0.5, 0.56)
		c.box(Vector3(0.44, 0.08, 1.3), Vector3(x * 1.02, 1.08, -2.45), DARK)
		c.box(Vector3(0.5, 0.5, 1.1), Vector3(x * 0.96, 0.98, -0.55), STEEL)             # a tank a side, under the bed
		c.box(Vector3(0.08, 0.42, 0.2), Vector3(x * 1.4, 2.5, -3.3), DARK)               # a mirror
	c.box(Vector3(2.4, 1.85, 1.9), Vector3(0.0, 2.0, -2.55), cab)
	c.box(Vector3(2.4, 0.22, 1.9), Vector3(0.0, 3.035, -2.55), cab, Vector3.ZERO, Vector2(2.2, 1.6))
	c.box(Vector3(2.5, 0.36, 0.3), Vector3(0.0, 0.95, -3.55), DARK)
	c.box(Vector3(1.5, 0.5, 0.05), Vector3(0.0, 1.5, -3.52), DARK)
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(2.1, 0.85, 0.05), Vector3(0.0, 2.42, -3.51), GLASS)
	for x in [-1.21, 1.21]:
		c.box(Vector3(0.05, 0.7, 1.0), Vector3(x, 2.47, -2.8), GLASS)
	c.finish = YardKit.Cast.MATTE
	_lights(c, Vector3(0.92, 1.45, -3.53), Vector3(0.3, 0.2, 0.06), LAMP)
	_lights(c, Vector3(1.0, 1.05, 3.62), Vector3(0.24, 0.16, 0.06), TAIL)
	c.box(Vector3(2.5, 0.2, 5.0), Vector3(0.0, 1.25, 1.05), DARK)                    # the bed
	if tank:
		var shell := Color("d8dde2")
		c.lathe([[-2.45, 0.0, 0.0], [-2.3, 1.12, 0.92], [-0.6, 1.12, 0.92], [0.6, 1.12, 0.92], [2.3, 1.12, 0.92], [2.45, 0.0, 0.0]], 12,
			Vector3(0.0, 2.37, 1.05), [shell, shell, Color("e8741a"), shell, shell], Vector3(PI * 0.5, 0.0, 0.0))
		c.box(Vector3(0.6, 0.06, 4.0), Vector3(0.0, 3.32, 1.05), STEEL)
		for z in [0.2, 1.9]:
			c.tube(0.3, 0.3, 0.16, 8, Vector3(0.0, 3.38, z), STEEL)
		for z in [-0.6, 2.7]:
			c.box(Vector3(2.0, 0.5, 0.3), Vector3(0.0, 1.6, z), DARK)
		c.box(Vector3(2.3, 0.6, 0.5), Vector3(0.0, 1.65, 3.3), cab)
		for x in [-1.14, 1.14]:
			c.box(Vector3(0.04, 0.5, 0.5), Vector3(x, 2.37, 1.05), RED, Vector3(PI * 0.25, 0.0, 0.0))
	else:
		var canvas := Color("6b6f58")
		c.box(Vector3(2.46, 1.35, 4.9), Vector3(0.0, 2.03, 1.05), canvas)
		c.box(Vector3(2.46, 0.5, 4.9), Vector3(0.0, 2.955, 1.05), canvas, Vector3.ZERO, Vector2(1.3, 4.9))
		for k in range(5):
			c.box(Vector3(2.52, 1.37, 0.08), Vector3(0.0, 2.03, -1.25 + k * 1.15), canvas.darkened(0.25))
		c.box(Vector3(2.3, 1.2, 0.04), Vector3(0.0, 2.0, 3.51), canvas.darkened(0.4))


## A forklift, a case on a pallet on its forks.
static func _forklift(c: YardKit.Cast) -> void:
	var paint := Color("e8741a")
	c.box(Vector3(1.2, 0.3, 0.8), Vector3(0.0, 0.6, -0.1), paint)                    # the footwell
	c.box(Vector3(1.2, 0.62, 0.9), Vector3(0.0, 0.78, 0.75), paint)                  # the hood under the seat
	c.box(Vector3(1.24, 0.75, 0.5), Vector3(0.0, 0.85, 1.42), Color("2a2c30"), Vector3.ZERO, Vector2(1.1, 0.4))   # the counterweight
	c.box(Vector3(1.2, 0.5, 0.1), Vector3(0.0, 0.7, -0.52), DARK)
	c.box(Vector3(0.5, 0.12, 0.5), Vector3(0.0, 1.13, 0.62), DARK)                   # the seat
	c.box(Vector3(0.5, 0.5, 0.1), Vector3(0.0, 1.44, 0.9), DARK, Vector3(0.1, 0.0, 0.0))
	c.tube(0.03, 0.03, 0.8, 6, Vector3(0.0, 1.15, -0.22), STEEL, Vector3(0.45, 0.0, 0.0))
	c.tube(0.17, 0.17, 0.04, 10, Vector3(0.0, 1.52, -0.04), DARK, Vector3(0.45, 0.0, 0.0))
	for x in [-0.54, 0.54]:
		c.box(Vector3(0.07, 1.6, 0.07), Vector3(x, 1.6, -0.44), DARK)                # the guard over the seat
		c.box(Vector3(0.07, 1.3, 0.07), Vector3(x, 1.75, 1.08), DARK)
		c.box(Vector3(0.1, 2.5, 0.14), Vector3(x * 0.78, 1.5, -0.68), DARK)           # the mast
		c.box(Vector3(0.12, 0.05, 1.1), Vector3(x * 0.52, 0.72, -1.36), STEEL)       # a fork
		_wheel(c, Vector3(x * 1.07, 0.33, -0.3), 0.33, 0.26)
		_wheel(c, Vector3(x * 0.93, 0.27, 1.0), 0.27, 0.2)
	c.box(Vector3(1.16, 0.06, 1.62), Vector3(0.0, 2.4, 0.3), DARK)
	for y in [0.4, 1.4, 2.7]:
		c.box(Vector3(0.94, 0.1, 0.1), Vector3(0.0, y, -0.68), DARK)
	c.tube(0.05, 0.05, 1.6, 6, Vector3(0.0, 1.3, -0.6), STEEL)
	c.box(Vector3(1.0, 0.5, 0.06), Vector3(0.0, 0.95, -0.78), DARK)                  # the carriage and its rest
	c.box(Vector3(1.0, 0.5, 0.04), Vector3(0.0, 1.45, -0.78), STEEL)
	c.box(Vector3(1.1, 0.12, 1.0), Vector3(0.0, 0.81, -1.4), WOOD)
	_case(c, Vector3(1.0, 0.8, 0.9), Vector3(0.0, 1.27, -1.4), OLIVE)
	_lights(c, Vector3(0.45, 2.28, -0.5), Vector3(0.16, 0.12, 0.06), LAMP)
	_lights(c, Vector3(0.45, 1.0, 1.68), Vector3(0.14, 0.1, 0.05), TAIL)


## A ground power cart: a generator in its housing on two wheels and a jockey wheel, its drawbar
## down, a reel of cable at its tail.
static func _power_cart(c: YardKit.Cast) -> void:
	c.box(Vector3(1.3, 0.12, 2.1), Vector3(0.0, 0.52, 0.1), DARK)
	c.box(Vector3(1.24, 0.86, 1.6), Vector3(0.0, 1.01, 0.0), PAINT, Vector3.ZERO, Vector2(1.16, 1.5))
	c.box(Vector3(1.0, 0.06, 1.3), Vector3(0.0, 1.47, 0.0), DARK)
	for x in [-0.63, 0.63]:
		c.box(Vector3(0.04, 0.5, 1.0), Vector3(x, 1.0, 0.0), Color("2a2c30"))      # its grilles
		_wheel(c, Vector3(x * 1.1, 0.3, 0.25), 0.3, 0.2)
	c.tube(0.36, 0.36, 0.3, 10, Vector3(0.0, 0.95, 1.0), DARK, Vector3(0.0, 0.0, PI * 0.5))   # the reel
	c.tube(0.2, 0.2, 0.34, 8, Vector3(0.0, 0.95, 1.0), Color("e8741a"), Vector3(0.0, 0.0, PI * 0.5))
	c.box(Vector3(0.08, 0.08, 1.1), Vector3(0.0, 0.42, -1.45), STEEL, Vector3(-0.2, 0.0, 0.0))   # the drawbar, down
	_wheel(c, Vector3(0.0, 0.14, -0.9), 0.14, 0.1)
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.5, 0.2, 0.03), Vector3(0.0, 1.2, -0.77), Color("60ffb0"))    # its panel, lit
	c.finish = YardKit.Cast.MATTE


## A flyer's cradle trailer, built to the one it carries (a flyer hovers and has no gear to stand
## on): a low deck `long` by `wide` on its axles with its drawbar at its nose, chocked where it
## stands, and saddles across it, each [where along the deck it stands (positive ahead), how high
## over the ground its pad holds the flyer's belly, how wide the pad]. Its origin is on the ground
## under its middle, its nose toward -z.
static func cradle(long: float, wide: float, saddles: Array) -> MeshInstance3D:
	var c := YardKit.Cast.new()
	var half := long * 0.5
	c.box(Vector3(wide, 0.16, long), Vector3(0.0, DECK - 0.08, 0.0), Color("4a4f56"))
	c.box(Vector3(wide * 0.5, 0.34, long - 0.6), Vector3(0.0, DECK - 0.33, 0.0), DARK)   # its spine
	for x in [-1.0, 1.0]:
		c.box(Vector3(0.1, 0.22, long), Vector3(x * (wide * 0.5 - 0.05), DECK - 0.09, 0.0), PAINT)
	for z in [-half, half]:
		c.box(Vector3(wide, 0.22, 0.1), Vector3(0.0, DECK - 0.09, z), PAINT)
	var axles: Array = [half - 1.0, half - 2.1, -half + 1.1] if long > 7.0 else [half - 1.0, -half + 1.1]
	for z in axles:
		c.box(Vector3(wide - 0.3, 0.14, 0.14), Vector3(0.0, 0.44, z), DARK)
		for x in [-1.0, 1.0]:
			for k in [0.0, 0.38]:
				_wheel(c, Vector3(x * (wide * 0.5 - 0.3 - k), 0.44, float(z)), 0.44, 0.3)
			c.box(Vector3(0.5, 0.2, 0.3), Vector3(x * (wide * 0.5 - 0.45), 0.1, float(z) + 0.56), PAINT, Vector3.ZERO, Vector2(0.5, 0.06), Vector2(0.0, -0.12))   # a chock
	c.box(Vector3(0.12, 0.12, 2.4), Vector3(0.0, 0.6, -half - 1.1), STEEL, Vector3(-0.1, 0.0, 0.0))   # the drawbar
	c.tube(0.14, 0.14, 0.06, 8, Vector3(0.0, 0.48, -half - 2.3), STEEL)
	for x in [-1.0, 1.0]:   # a jack at each corner, down
		for z in [-half + 0.3, half - 0.3]:
			c.box(Vector3(0.12, DECK - 0.1, 0.12), Vector3(x * (wide * 0.5 + 0.1), (DECK - 0.1) * 0.5, z), STEEL)
			c.box(Vector3(0.34, 0.05, 0.34), Vector3(x * (wide * 0.5 + 0.1), 0.025, z), DARK)
	for sd in saddles:
		var z := -float(sd[0])
		var top := float(sd[1])
		var pad := minf(float(sd[2]), wide - 0.2)
		for x in [-1.0, 1.0]:
			c.box(Vector3(0.16, top - DECK - 0.16, 0.16), Vector3(x * (pad * 0.5 - 0.1), (top - 0.16 + DECK) * 0.5, z), PAINT)
			c.box(Vector3(0.1, 0.1, Vector2(top - DECK - 0.3, 0.9).length()), Vector3(x * (pad * 0.5 - 0.1), (top + DECK) * 0.5 - 0.1, z + 0.5), STEEL, Vector3(atan2(top - DECK - 0.3, 0.9), 0.0, 0.0))   # its brace
		c.box(Vector3(pad, 0.12, 0.5), Vector3(0.0, top - 0.1, z), PAINT)
		c.box(Vector3(pad - 0.1, 0.06, 0.6), Vector3(0.0, top - 0.03, z), DARK)                                            # the pad
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh()
	return mi


## A boom lift, built to where it is to reach: its basket's floor `height` over the ground and
## `reach` ahead of its own middle, at the end of a boom out of its turret. Its origin is on the
## ground under its middle, its nose toward -z.
static func lift(reach: float, height: float) -> MeshInstance3D:
	var c := YardKit.Cast.new()
	var paint := Color("e8741a")
	c.box(Vector3(1.9, 0.5, 3.2), Vector3(0.0, 0.7, 0.0), paint)
	c.box(Vector3(1.7, 0.2, 2.4), Vector3(0.0, 1.05, 0.0), DARK)
	for x in [-0.98, 0.98]:
		for z in [-1.1, 1.1]:
			_wheel(c, Vector3(x, 0.42, z), 0.42, 0.32)
	c.box(Vector3(1.3, 0.75, 1.5), Vector3(0.0, 1.5, 0.75), paint, Vector3.ZERO, Vector2(1.1, 1.2))   # the turret and its counterweight
	c.box(Vector3(1.4, 0.6, 0.6), Vector3(0.0, 1.35, 1.7), Color("2a2c30"))
	var foot := LIFT_PIVOT
	var head := Vector3(0.0, height + 0.25, -reach + 0.75)   # the boom's end, at the basket's back
	var span := head - foot
	var tilt := atan2(span.y, -span.z)
	c.box(Vector3(0.42, 0.42, span.length() * 0.6), foot + span * 0.3, paint, Vector3(tilt, 0.0, 0.0))
	c.box(Vector3(0.3, 0.3, span.length() * 0.55), foot + span * 0.72, Color("c8ccd0"), Vector3(tilt, 0.0, 0.0))
	c.box(Vector3(0.2, 0.5, 0.2), head + Vector3(0.0, -0.1, 0.0), DARK)
	# The basket: its floor, a kick plate round it and a rail on four posts.
	var floor_at := Vector3(0.0, height, -reach)
	c.box(Vector3(1.5, 0.08, 1.0), floor_at + Vector3(0.0, -0.04, 0.0), DARK)
	for x in [-0.72, 0.72]:
		for z in [-0.47, 0.47]:
			c.box(Vector3(0.06, 1.1, 0.06), floor_at + Vector3(x, 0.55, z), paint)
		c.box(Vector3(0.04, 0.04, 0.94), floor_at + Vector3(x, 1.1, 0.0), paint)
		c.box(Vector3(0.04, 0.04, 0.94), floor_at + Vector3(x, 0.6, 0.0), paint)
		c.box(Vector3(0.03, 0.2, 0.94), floor_at + Vector3(x, 0.1, 0.0), paint)
	for z in [-0.47, 0.47]:
		c.box(Vector3(1.44, 0.04, 0.04), floor_at + Vector3(0.0, 1.1, z), paint)
		c.box(Vector3(1.44, 0.2, 0.03), floor_at + Vector3(0.0, 0.1, z), paint)
	_lights(c, Vector3(0.7, 0.8, -1.62), Vector3(0.2, 0.14, 0.05), LAMP)
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh()
	return mi


## A rail wheel: its tread and its flange.
static func _rail_wheel(c: YardKit.Cast, at: Vector3, radius: float) -> void:
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	c.tube(radius, radius, 0.14, 12, at, Color("5a5f66"), rot)
	c.tube(radius + 0.05, radius + 0.05, 0.04, 12, at - Vector3(signf(at.x) * 0.08, 0.0, 0.0), Color("3a3f45"), rot)


## A wagon's or a locomotive's end: its buffers and its coupling.
static func _buffers(c: YardKit.Cast, z: float, y: float) -> void:
	var rot := Vector3(PI * 0.5, 0.0, 0.0)
	for x in [-0.88, 0.88]:
		c.tube(0.13, 0.13, 0.5, 8, Vector3(x, y, z + signf(z) * 0.25), DARK, rot)
		c.tube(0.24, 0.24, 0.06, 10, Vector3(x, y, z + signf(z) * 0.52), STEEL, rot)
	c.box(Vector3(0.3, 0.3, 0.6), Vector3(0.0, y - 0.1, z + signf(z) * 0.2), DARK)


## A bogie under a wagon or a locomotive: its frame, and a pair of wheels at each of `axles` along it.
static func _bogie(c: YardKit.Cast, z: float, axles: Array, radius: float) -> void:
	var y := RAIL_TOP + radius
	var long := (float(axles[axles.size() - 1]) - float(axles[0])) + radius * 2.0 + 0.3
	c.box(Vector3(2.0, 0.26, long), Vector3(0.0, y + 0.05, z), Color("2a2c30"))
	for a in axles:
		for x in [-GAUGE, GAUGE]:
			_rail_wheel(c, Vector3(x, y, z + float(a)), radius)
			c.box(Vector3(0.2, 0.28, 0.3), Vector3(x * 1.36, y, z + float(a)), DARK)


## A flat wagon, 13.6 long over its deck: bare with its stakes up ("flat"), or under cases
## ("crates"), two containers ("boxes"), a Frame's bulk sheeted over ("tarp") or a tank ("tank").
static func _wagon(c: YardKit.Cast, load: String) -> void:
	var deck := Color("6a4a3c")
	c.box(Vector3(2.9, 0.2, 13.6), Vector3(0.0, 1.22, 0.0), deck)
	c.box(Vector3(0.5, 0.45, 13.0), Vector3(0.0, 0.92, 0.0), DARK)
	for x in [-1.3, 1.3]:
		c.box(Vector3(0.16, 0.4, 13.2), Vector3(x, 0.95, 0.0), DARK)
	for z in [-4.6, 4.6]:
		_bogie(c, z, [-0.85, 0.85], 0.46)
	for z in [-6.8, 6.8]:
		_buffers(c, z, 1.05)
	match load:
		"crates":
			var paints := [WOOD, OLIVE, Color("70767c"), WOOD]
			for k in range(4):
				var tall := 1.5 + 0.5 * float(k % 2)
				_case(c, Vector3(2.4, tall, 2.7), Vector3(0.0, 1.32 + tall * 0.5, -4.8 + k * 3.2), paints[k], PAINT)
		"boxes":
			var paints := [Color("8c3a2a"), BLUE]
			for k in range(2):
				var at := Vector3(0.0, 2.62, -3.2 + k * 6.4)
				c.box(Vector3(2.44, 2.6, 6.06), at, paints[k])
				for x in [-1.2, 1.2]:
					for z in [-3.0, 3.0]:
						c.box(Vector3(0.14, 2.64, 0.14), at + Vector3(x, 0.0, z), paints[k].darkened(0.35))
				for x in [-0.5, 0.5]:
					c.box(Vector3(0.06, 2.3, 0.06), at + Vector3(x, 0.0, 3.05), STEEL)
		"tarp":
			var sheet := Color("5d6450")
			c.box(Vector3(2.7, 1.7, 10.6), Vector3(0.0, 2.17, 0.0), sheet, Vector3.ZERO, Vector2(2.2, 9.2))
			c.box(Vector3(2.1, 1.5, 4.4), Vector3(0.0, 3.76, -0.8), sheet, Vector3.ZERO, Vector2(1.1, 2.4))
			c.box(Vector3(1.9, 0.8, 2.6), Vector3(0.0, 3.4, 3.2), sheet, Vector3.ZERO, Vector2(1.2, 1.6))
			for k in range(6):
				c.box(Vector3(2.76, 1.72, 0.08), Vector3(0.0, 2.17, -4.2 + k * 1.68), sheet.lightened(0.22), Vector3.ZERO, Vector2(2.26, 0.08))
		"tank":
			var shell := Color("4a4f56")
			c.lathe([[-6.2, 0.0, 0.0], [-5.9, 1.3, 1.3], [-1.0, 1.3, 1.3], [1.0, 1.3, 1.3], [5.9, 1.3, 1.3], [6.2, 0.0, 0.0]], 12,
				Vector3(0.0, 2.72, 0.0), [shell, shell, Color("e8741a"), shell, shell], Vector3(PI * 0.5, 0.0, 0.0))
			c.tube(0.5, 0.5, 0.4, 10, Vector3(0.0, 4.15, 0.0), shell)
			c.box(Vector3(0.7, 0.05, 6.0), Vector3(0.0, 4.06, 0.0), STEEL)
			for z in [-4.4, 4.4]:
				c.box(Vector3(2.4, 0.5, 0.4), Vector3(0.0, 1.55, z), DARK)
		_:
			for k in range(7):
				for x in [-1.4, 1.4]:
					c.box(Vector3(0.1, 0.8, 0.1), Vector3(x, 1.72, -6.0 + k * 2.0), STEEL)


## The locomotive: a cab at its nose and a long hood behind it, in CARE's slate with its band.
static func _loco(c: YardKit.Cast) -> void:
	c.box(Vector3(2.9, 0.5, 16.6), Vector3(0.0, 1.3, 0.0), DARK)
	for z in [-5.2, 5.2]:
		_bogie(c, z, [-1.5, 0.0, 1.5], 0.52)
	c.lathe([[-1.8, 0.0, 0.0], [-1.6, 0.62, 0.62], [1.6, 0.62, 0.62], [1.8, 0.0, 0.0]], 10, Vector3(0.0, 0.92, 0.0), Color("2a2c30"), Vector3(PI * 0.5, 0.0, 0.0))   # the tank between its bogies
	for z in [-8.3, 8.3]:
		_buffers(c, z, 1.15)
	c.box(Vector3(2.8, 2.4, 11.6), Vector3(0.0, 2.75, 2.4), SLATE)                   # the hood
	c.box(Vector3(2.84, 0.32, 11.6), Vector3(0.0, 2.1, 2.4), MINT)
	c.box(Vector3(2.4, 0.2, 11.2), Vector3(0.0, 4.05, 2.4), Color("2a3038"), Vector3.ZERO, Vector2(1.8, 10.8))
	c.box(Vector3(3.0, 2.75, 2.7), Vector3(0.0, 2.93, -4.85), SLATE)                 # the cab
	c.box(Vector3(3.04, 0.32, 2.7), Vector3(0.0, 2.1, -4.85), MINT)
	c.box(Vector3(3.0, 0.24, 2.7), Vector3(0.0, 4.42, -4.85), Color("2a3038"), Vector3.ZERO, Vector2(2.4, 2.3))
	c.box(Vector3(2.7, 1.6, 1.9), Vector3(0.0, 2.35, -7.15), PAINT, Vector3.ZERO, Vector2(2.5, 1.5), Vector2(0.0, 0.2))   # the nose
	c.box(Vector3(2.8, 0.5, 0.3), Vector3(0.0, 0.75, -8.2), PAINT, Vector3(0.3, 0.0, 0.0))    # the pilot under it
	c.box(Vector3(2.8, 0.5, 0.3), Vector3(0.0, 0.75, 8.2), DARK, Vector3(-0.3, 0.0, 0.0))
	c.finish = YardKit.Cast.GLOSS
	for x in [-0.7, 0.7]:
		c.box(Vector3(1.2, 0.8, 0.05), Vector3(x, 3.62, -6.21), GLASS)
		c.box(Vector3(1.2, 0.8, 0.05), Vector3(x, 3.62, -3.49), GLASS)
	for x in [-1.51, 1.51]:
		c.box(Vector3(0.05, 0.75, 1.3), Vector3(x, 3.6, -4.85), GLASS)
	c.finish = YardKit.Cast.MATTE
	for x in [-1.41, 1.41]:
		for z in [0.2, 3.2, 6.2]:
			c.box(Vector3(0.04, 1.1, 2.2), Vector3(x, 3.15, z), Color("2a3038"))           # the hood's grilles
		c.box(Vector3(0.3, 0.1, 0.9), Vector3(x * 1.02, 1.15, -4.85), STEEL)             # the cab's step
	for z in [1.0, 3.6, 6.2]:
		c.tube(0.62, 0.62, 0.16, 10, Vector3(0.0, 4.2, z), DARK)                       # the fans
	c.box(Vector3(0.7, 0.4, 1.2), Vector3(0.0, 4.32, -1.6), DARK)                    # the exhaust
	_lights(c, Vector3(0.9, 1.95, -8.13), Vector3(0.32, 0.22, 0.06), LAMP)
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.44, 0.2, 0.06), Vector3(0.0, 4.2, -6.22), LAMP)
	c.finish = YardKit.Cast.MATTE
	_lights(c, Vector3(0.9, 1.8, 8.22), Vector3(0.24, 0.16, 0.06), TAIL)


## A car of the city's, in `paint`: a saloon with its glass all round, or a van, taller and longer
## with a blind side.
static func _car(c: YardKit.Cast, paint: Color, van: bool) -> void:
	var long := 5.0 if van else 4.4
	var high := 2.05 if van else 1.42
	c.box(Vector3(1.8, 0.55, long), Vector3(0.0, 0.62, 0.0), paint)                 # the body below the glass
	c.box(Vector3(1.84, 0.2, long + 0.06), Vector3(0.0, 0.42, 0.0), DARK)            # the sills and the bumpers
	if van:
		c.box(Vector3(1.78, high - 0.9, long - 1.1), Vector3(0.0, 0.9 + (high - 0.9) * 0.5, 0.45), paint)
		c.box(Vector3(1.76, 0.7, 1.0), Vector3(0.0, 1.25, -long * 0.5 + 0.62), paint, Vector3.ZERO, Vector2(1.6, 0.5), Vector2(0.0, 0.2))
	else:
		c.box(Vector3(1.6, 0.52, 2.3), Vector3(0.0, 1.16, 0.2), paint, Vector3.ZERO, Vector2(1.4, 1.6))   # the cabin
	c.finish = YardKit.Cast.GLOSS
	if van:
		c.box(Vector3(1.6, 0.5, 0.05), Vector3(0.0, 1.32, -long * 0.5 + 0.15), GLASS, Vector3(-0.45, 0.0, 0.0))
		for x in [-0.9, 0.9]:
			c.box(Vector3(0.04, 0.46, 0.8), Vector3(x, 1.3, -long * 0.5 + 0.9), GLASS)
	else:
		c.box(Vector3(1.4, 0.42, 0.05), Vector3(0.0, 1.14, -0.98), GLASS, Vector3(-0.6, 0.0, 0.0))
		c.box(Vector3(1.4, 0.4, 0.05), Vector3(0.0, 1.14, 1.36), GLASS, Vector3(0.55, 0.0, 0.0))
		for x in [-0.81, 0.81]:
			c.box(Vector3(0.04, 0.38, 1.9), Vector3(x, 1.14, 0.2), GLASS)
	c.finish = YardKit.Cast.MATTE
	for x in [-0.82, 0.82]:
		for z in [-long * 0.32, long * 0.32]:
			_wheel(c, Vector3(x, 0.33, z), 0.33, 0.22)
	_lights(c, Vector3(0.62, 0.72, -long * 0.5 - 0.01), Vector3(0.3, 0.14, 0.05), LAMP)
	_lights(c, Vector3(0.66, 0.78, long * 0.5 + 0.01), Vector3(0.24, 0.14, 0.05), TAIL)


## A car of the city's line: a long body on two bogies, glass down its sides, its roof's gear, a cab
## at its nose and its band in the city's colour.
static func _metro(c: YardKit.Cast) -> void:
	var long := METRO_PITCH - 1.2
	var body := Color("c8ccd2")
	c.box(Vector3(2.8, 2.9, long), Vector3(0.0, 2.25, 0.0), body)
	c.box(Vector3(2.84, 0.36, long), Vector3(0.0, 1.0, 0.0), DARK)
	c.box(Vector3(2.86, 0.3, long), Vector3(0.0, 1.55, 0.0), BLUE)
	c.box(Vector3(2.6, 0.3, long - 1.0), Vector3(0.0, 3.85, 0.0), Color("8a9098"), Vector3.ZERO, Vector2(2.0, long - 1.4))
	for z in [-long * 0.3, long * 0.3]:
		c.box(Vector3(1.6, 0.5, 2.4), Vector3(0.0, 4.15, z), DARK)                    # its roof's gear
		_bogie(c, z * 1.2, [-1.0, 1.0], 0.42)
	c.finish = YardKit.Cast.GLOSS
	for x in [-1.42, 1.42]:
		c.box(Vector3(0.05, 1.05, long - 2.6), Vector3(x, 2.55, 0.0), GLASS)
	c.box(Vector3(2.3, 1.1, 0.05), Vector3(0.0, 2.6, -long * 0.5 - 0.02), GLASS)
	c.finish = YardKit.Cast.MATTE
	_lights(c, Vector3(0.95, 1.3, -long * 0.5 - 0.03), Vector3(0.34, 0.2, 0.05), LAMP)
	_lights(c, Vector3(0.95, 1.3, long * 0.5 + 0.03), Vector3(0.3, 0.18, 0.05), TAIL)


## A transport, high-winged on four engines under a T-tail, 62 metres long and 64 across: its
## hull on the sponsons its gear folds into, its tail swept up over its ramp, and its lamps of
## passage (red on its left tip, green on its right, white at its tail). `open` has its ramp down
## onto the ground behind it under the hold. Its gear is a mesh of its own ("transport_gear").
static func _transport(c: YardKit.Cast, open: bool) -> void:
	var skin := Color("8b9199")
	var under := Color("70767e")
	var nose := Color("2f3338")
	var band := Color("2e4a6e")
	var rot := Vector3(-PI * 0.5, 0.0, 0.0)   # a lathe's rings run from its nose (+) to its tail (-)
	c.lathe([[31.0, 0.35, 0.35, 0.0, 5.0], [30.2, 1.7, 1.8, 0.0, 5.0], [28.4, 3.0, 3.2, 0.0, 5.2], [25.0, 3.85, 3.95, 0.0, 5.5],
		[20.0, 4.05, 4.15, 0.0, 5.6], [-8.0, 4.05, 4.15, 0.0, 5.6], [-16.0, 3.6, 3.4, 0.0, 6.4], [-24.0, 2.4, 2.2, 0.0, 7.6],
		[-30.0, 0.95, 0.9, 0.0, 8.4], [-31.2, 0.3, 0.3, 0.0, 8.6]], 14, Vector3.ZERO, [nose, skin, skin, skin, skin, skin, skin, skin, skin], rot, 0.18)
	for side in [-1.0, 1.0]:
		c.box(Vector3(0.06, 0.45, 32.0), Vector3(side * 4.06, 6.4, -8.0), band)                        # its cheat line
		c.box(Vector3(2.0, 2.6, 13.0), Vector3(side * 4.0, 2.4, 0.5), under, Vector3.ZERO, Vector2(1.4, 11.0))   # a sponson
		c.box(Vector3(0.95, 31.0, 7.2), Vector3(side * 16.5, 9.9, -2.5), skin, Vector3(0.0, 0.0, -side * PI * 0.5), Vector2(0.36, 3.0), Vector2(1.1 * side, 3.46))   # a wing
		c.box(Vector3(0.45, 9.6, 4.6), Vector3(side * 5.2, 20.25, 27.6), skin, Vector3(0.0, 0.0, -side * PI * 0.5), Vector2(0.25, 2.2), Vector2(-0.2 * side, 1.4))   # a tailplane
		for out in [10.5, 19.5]:   # its engines, each under the wing on its pylon
			var u: float = (out - 1.0) / 31.0
			var under_wing := 9.9 - 1.1 * u - lerpf(0.95, 0.36, u) * 0.5
			var lead := -6.1 + 5.56 * u
			var pod := Vector3(side * out, under_wing - 1.9, lead - 0.8)
			c.lathe([[3.1, 1.05, 1.05], [2.9, 1.3, 1.3], [1.6, 1.38, 1.38], [-1.6, 1.25, 1.25], [-3.1, 0.8, 0.8]], 12, pod, [nose, skin, skin, nose], rot)
			c.box(Vector3(0.4, under_wing - pod.y - 1.0, 4.2), Vector3(pod.x, (pod.y + 1.1 + under_wing) * 0.5, pod.z + 0.9), under)
	c.box(Vector3(3.6, 1.4, 9.0), Vector3(0.0, 10.1, -2.2), skin, Vector3.ZERO, Vector2(2.4, 7.2))          # the wing's fairing on its back
	c.box(Vector3(0.7, 10.8, 11.0), Vector3(0.0, 14.6, 23.5), skin, Vector3.ZERO, Vector2(0.38, 5.6), Vector2(0.0, 4.2))   # the fin
	c.box(Vector3(0.74, 1.6, 5.8), Vector3(0.0, 19.3, 27.3), band)                                           # its band, under the tailplane
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(2.9, 0.1, 2.2), Vector3(0.0, 7.75, -29.0), GLASS, Vector3(-0.72, 0.0, 0.0))                # the windscreen
	for side in [-1.0, 1.0]:
		c.box(Vector3(0.08, 0.6, 1.5), Vector3(side * 2.62, 7.45, -27.6), GLASS, Vector3(0.0, side * 0.25, 0.0))
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.3, 0.3, 0.5), Vector3(-WINGTIP.x, WINGTIP.y, WINGTIP.z), Color("ff2a1a"))
	c.box(Vector3(0.3, 0.3, 0.5), WINGTIP, Color("30ff70"))
	c.box(Vector3(0.3, 0.3, 0.3), Vector3(0.0, 8.6, 31.3), LAMP)
	c.finish = YardKit.Cast.MATTE
	if open:
		c.box(Vector3(4.2, 0.3, 10.0), Vector3(0.0, 0.95, 14.9), under, Vector3(0.19, 0.0, 0.0))                # the ramp, down
		for side in [-1.0, 1.0]:
			c.box(Vector3(0.12, 0.25, 10.0), Vector3(side * 2.0, 1.2, 14.9), PAINT, Vector3(0.19, 0.0, 0.0))     # its edges
		c.box(Vector3(4.4, 0.12, 14.6), Vector3(0.0, 3.15, 17.0), Color("2a2620"), Vector3(-0.245, 0.0, 0.0))   # the hold open over it


## A transport's gear: three pairs of main wheels a side under its sponsons, and its nose wheels.
static func _transport_gear(c: YardKit.Cast) -> void:
	for side in [-1.0, 1.0]:
		for z in [-AFT_AXLE, 0.0, AFT_AXLE]:
			c.box(Vector3(0.3, 0.9, 0.3), Vector3(side * 3.9, 1.05, z), DARK)
			for x in [3.35, 4.45]:
				_wheel(c, Vector3(side * x, 0.65, z), 0.65, 0.5)
	c.box(Vector3(0.28, 1.1, 0.28), Vector3(0.0, 1.06, -24.0), STEEL)
	for x in [-0.42, 0.42]:
		_wheel(c, Vector3(x, 0.52, -24.0), 0.52, 0.36)
