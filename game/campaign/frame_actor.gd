class_name FrameActor
extends Node3D

## A Frame in one of the campaign's places: the model the battlefield and the skirmish show, in its
## maker's materials and wearing its fitted die on its pins, with its own rig. It is sized in metres
## by its class (YardKit.frame_metres, by the table its place gives it), its size set over its body
## and never on it. This node is its seat: on the ground for a Frame that stands on it, its lowest
## point for a flyer, which has no gear to stand on and so rests wherever it is put (a bay's
## cradle, a trailer's) or flies. The pivot under the seat turns to its facing.
##
## Up, it is as the map has it: a hovercraft rides its cushion, its fans turn, and it idles by its
## own acts where its rig's `idles` leaves them on. A cushion holds what it carries off the ground:
## however a hovercraft tips as it balances and leans into a move, its lowest point keeps clear.
## Stood down (a Frame between operations) its fans run down and a hovercraft settles onto the
## ground. A move on the ground is a route of
## points taken as the map takes one (`walk`): it turns onto its way where it stands, sets off
## along the route's curve (MovePath) by its own gait (MechRig.drive) at a taxi's pace, and comes
## to rest at its end. A flight is a route through the air (`fly`): it rises gently from rest,
## banks through its turns and, landing, eases down onto its end.

const TAXI_PACE := 0.3        # the share of its full speed on the map it taxis at
const TAXI_MIN := 1.1         # metres a second, at the least and at the most
const TAXI_MAX := 2.6
const TURN_PACE := 0.45       # the share of its standing turn's pace on the map it turns at
const SPLAY := 1.2           # a spider's feet reach this many times as far from its middle as it turns about as they do at rest
const AHEAD_STEPS := 24       # the moments of its way ahead a planned walker is given (Map3D.AHEAD_STEPS)
const POWER_S := 2.5          # seconds it takes to come up or to stand down: a cushion filling, a hovercraft settling
const CUSHION := 0.15         # metres a hovercraft's lowest point keeps off the ground on its cushion, however it tips
const AIR_ACCEL := 9.0        # metres a second squared it gathers and sheds speed by in the air
const AIR_EASE := Vector2(0.9, 0.3)   # leaving rest or coming to it in the air, its speed is this and this more a metre from its rest
const AIR_TURN := 1.5         # per second: how briskly its nose follows its way through the air
const AIR_PITCH := 0.55       # the share of its climb's angle its nose takes
const AIR_FINAL := 34.0       # metres of its way from where it comes down: within them a landing flyer's nose comes round to the facing it rests on,
const AIR_ABOUT := 0.7        # no faster than this, in radians a second
const FAR := 1000.0           # metres, past any Frame's own size

var chassis_id := ""
var rig: MechRig = null
var metres := 1.0             # metres a model unit
var extent := Vector3.ZERO    # its bounds in metres: across, up, along
var cruise := 2.0             # metres a second it taxis at
var flyer := false            # it flies, and rests on its lowest point
var hover := false            # it rides a cushion
var up := true                # up, or stood down
var moving := false           # on a route now, on the ground or through the air
var airborne := false         # flying a route now
var arrived: Callable = Callable()   # called once as a move ends
var pins: Dictionary = {}     # its pins by number (MechView3D.pins_of)
var guns: Array = []          # its weapons as it fires them on a range (`fire`): {"cid", "kind": its shot's (ShotTrail), "colour": its flare's, "flares": [[node, look, delay], ...], "aim": the joint that turns it}

var _pivot: Node3D
var _node: Node3D
var _low := 0.0               # its lowest point over its model's own ground, in model units
var _plumes: Array = []
var _path: MovePath = null
var _t := 0.0
var _turn_vel := 0.0
var _setoff: Array = []
var _turn_pace := 1.0
var _rest_yaw := 0.0
var _balance: HoverBalance = null
var _power := 1.0             # 0 stood down, 1 up
var _air: Curve3D = null      # the way it is flying,
var _air_at := 0.0            # how far along it,
var _air_speed := 0.0         # how fast,
var _air_cruise := 0.0        # the speed it makes for,
var _air_rose := false        # whether it left rest at the way's start,
var _air_lands := false       # whether it comes to rest at its end,
var _air_yaw := NAN           # and the facing it comes to rest on, where one is asked
var _shape := PackedVector3Array()   # its meshes' surfaces at rest, in metres about its middle and over its model's own ground (shape)


## The Frame of `chassis_id` wearing `plan` (MechView3D.plan_for) in `paint`, for `place` (a rig's:
## "map" where it moves about, "skirmish" where it stands to be looked at), sized by `bulk` (a
## class's bulk in metres: YardKit's tables). Null for a chassis with no model.
static func make(db: ContentDB, chassis: String, plan: Array = [], paint: Dictionary = {}, uid: int = 0, place: String = "map", bulk: Dictionary = YardKit.BULK_M) -> FrameActor:
	var model_id := MechView3D.model_for(chassis)
	if model_id.is_empty() or not MechView3D.has_model(model_id):
		return null
	var a := FrameActor.new()
	a.chassis_id = chassis
	var own := model_id == chassis
	var c: Dictionary = db.chassis.get(chassis, {})
	var side := MechRig.load_sidecar(model_id)
	var node: Node3D = (load("res://art/models/%s.glb" % model_id) as PackedScene).instantiate()
	MechView3D.hide_beams(node, side)
	MechView3D.toon(node, db.maker_of(chassis), "clean", paint, false)
	a.pins = MechView3D.pins_of(node)
	MechView3D.wear(a.pins, plan if own else [], "clean", paint, false, true, model_id)
	MechView3D.wear_burns(a.pins, MechView3D.burn_rows(model_id, plan if own else [], db, own), "clean", paint)
	MechView3D.launches_of(node, side)
	MechWeld.weld(node, MechWeld.kept_parts(model_id))
	var box := bounds_of(node)
	var size_class := str(c.get("size", ""))
	a.metres = YardKit.frame_metres(size_class, box, bulk)
	a.extent = box.size * a.metres
	a._low = box.position.y
	var traits: Array = c.get("traits", [])
	a.flyer = traits.has("flyer")
	a.hover = traits.has("hover")
	if a.hover:
		a._balance = HoverBalance.new(uid + 1)
	# Its size is set over its body, never on it: its rig moves its body in the model's own units
	# (a walk's dip, a foot planted short), which a body scaled itself would take as metres.
	node.position = Vector3(-box.get_center().x, -a._low if a.flyer else 0.0, -box.get_center().z)
	a._pivot = Node3D.new()
	a.add_child(a._pivot)
	var sized := Node3D.new()
	sized.scale = Vector3.ONE * a.metres
	a._pivot.add_child(sized)
	sized.add_child(node)
	a._node = node
	a.rig = MechRig.new()
	a.rig.place = place
	if MechView3D.PLUMES:
		for pl in side.get("plumes", []):
			a.rig.halo_skip.append(str(pl.get("part", "")))
	a.rig.setup(node, model_id, node, uid)
	var move := int(c.get("movespeed", Unit.MECH_MOVE))
	a.rig.top_speed = MechRig.map_speed(maxf(box.size.x, box.size.z), move, Map3D.fit_for(size_class))
	if MechView3D.PLUMES:
		a._plumes = MechView3D.setup_plumes(node, side, a.rig, 0.9)
	a.cruise = clampf(a.rig.top_speed * a.metres * TAXI_PACE, TAXI_MIN, TAXI_MAX)
	a._turn_pace = Map3D.turn_pace(float(move)) * (TURN_PACE if place == "map" else 1.0)
	a._fit_guns(db, model_id, node, side, plan if own else [], own)
	return a


## Its weapons as it fires them (`fire`): the muzzle flares each wears on its class, or at a fixed
## weapon's business end where its model is its own, hidden until it fires (as MechView3D hangs
## them, after its size is taken from its body); the shot that crosses the ground from it, as the
## skirmish draws one (ShotTrail.kind_for: a tracer, an arc or a beam), so a weapon that lunges
## fires nothing here; and the joint that turns it onto a target (MechRig.aim_joint_over).
func _fit_guns(db: ContentDB, model_id: String, node: Node3D, side: Dictionary, plan: Array, own: bool) -> void:
	var rows := MechView3D.wear_flares(pins, MechView3D.flare_rows(model_id, plan, db, own), db)
	if own:
		rows += MechView3D.wear_fx_flares(MechView3D.fx_of(node, side), side.get("fx", {}), db)
	var by := {}
	for row in rows:
		var cid := str(row[1])
		if not by.has(cid):
			var kind := ShotTrail.kind_for(db.components.get(cid, {}))
			if kind < 0:
				continue
			by[cid] = {"cid": cid, "kind": kind, "colour": MuzzleFlare.colour(str(row[2])), "flares": [], "aim": rig.aim_joint_over(row[0])}
			guns.append(by[cid])
		(by[cid]["flares"] as Array).append([row[0], str(row[2]), float(row[3])])


## Fire `gun` (one of `guns`) once, `lead` seconds from now: its muzzles flare on their looks'
## beats, and the joints carrying it kick back, or the whole Frame back along its line where it
## sits on the body (MechRig.strike).
func fire(gun: Dictionary, lead: float = 0.0) -> void:
	var only: Array = []
	var recoil := Vector3.ZERO
	for fl in gun["flares"]:
		var flare: MeshInstance3D = fl[0]
		rig.fire_flare(flare, str(fl[1]), lead + float(fl[2]))
		var owner := rig.joint_of(flare)
		if not owner.is_empty():
			if not only.has(owner):
				only.append(owner)
		elif rig.body != null and recoil == Vector3.ZERO:
			var mount := flare.get_parent() as Node3D
			var forward := (_frame_of(rig.body).basis.inverse() * _frame_of(mount).basis * Vector3(0.0, 0.0, -1.0)).normalized()
			recoil = rig.body.transform.basis * (-forward * MechRig.RECOIL_BODY)
	rig.strike(true, only, recoil, lead)


## Where `gun`'s shot leaves it now, in its place's space: the middle of its muzzle flares.
func muzzle(gun: Dictionary) -> Vector3:
	var sum := Vector3.ZERO
	for fl in gun["flares"]:
		sum += _frame_of(fl[0]).origin
	return sum / maxf(1.0, float((gun["flares"] as Array).size()))


## A node of it in its place's space (the space this seat stands in), in the tree or out of it.
func _frame_of(n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != get_parent():
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Stand at `at` facing `yaw` (radians; 0 faces -z), at once: on the ground there, or a flyer's
## lowest point resting there.
func put(at: Vector3, yaw_arg: float) -> void:
	position = at
	_pivot.rotation = Vector3(0.0, yaw_arg, 0.0)
	_rest_yaw = yaw_arg
	_turn_vel = 0.0
	_path = null
	_air = null
	moving = false
	airborne = false


func yaw() -> float:
	return _pivot.rotation.y


## The furthest its body reaches from its middle on the ground, in metres.
func radius() -> float:
	return 0.5 * Vector2(extent.x, extent.z).length()


## The furthest it reaches as it turns about on the spot: a spider's feet go wide of where they stand.
func sweep() -> float:
	return radius() * (SPLAY if rig.meta.values().any(func(m: Dictionary) -> bool: return m["radial"]) else 1.0)


## Stand down: its fans run down and a hovercraft settles onto the ground; `at_once` for one that
## has stood so all along.
func stand_down(at_once: bool = false) -> void:
	up = false
	rig.running = false
	if at_once:
		_power = 0.0
		rig._spin_k = 0.0
		_seat_body()


## Come up again: its fans run up and a hovercraft rises on its cushion.
func stand_up() -> void:
	up = true
	rig.running = true


## Whether it has finished coming up, or standing down.
func settled() -> bool:
	return is_equal_approx(_power, 1.0 if up else 0.0)


## Walk `route` (points on the ground, from where it stands) and come to rest at its end.
func walk(route: Array) -> void:
	var pts: Array = [Vector2(position.x, position.z)]
	for p in route:
		pts.append(Vector2((p as Vector3).x, (p as Vector3).z))
	var accel := float(rig.move.get("accel", MovePath.ACCEL_DEFAULT)) / TAXI_PACE
	var decel := float(rig.move.get("decel", -1.0))
	_path = MovePath.build(pts, cruise, accel, true, decel / TAXI_PACE if decel > 0.0 else -1.0)
	if _path.points.size() < 2:
		_path = null
		return
	var first: Vector2 = _path.at(0.0)[1]
	var turn := 0.0
	if float(rig.move.get("strafe", 0.0)) <= 0.0:
		turn = Map3D.setoff_turn(absf(wrapf(atan2(-first.x, -first.y) - _pivot.rotation.y, -PI, PI)), _turn_pace)
	_path.hold_start(turn)
	_setoff = [_pivot.rotation.y, 0.0, maxf(Map3D.SETOFF_S, turn)]
	_t = 0.0
	moving = true


## Fly `route` (points through the air, from where it is) at `speed` metres a second: from the
## speed `from` it has as the way starts, rising gently where that is nothing, and where `lands`
## easing down to rest at the way's end, turned to `rest_yaw` as it comes down where one is given.
func fly(route: Array, speed: float, lands: bool = false, from: float = 0.0, rest_yaw: float = NAN) -> void:
	var pts: Array = [position]
	pts.append_array(route)
	_air = Curve3D.new()
	_air.bake_interval = 1.0
	for i in range(pts.size()):
		var before: Vector3 = pts[maxi(0, i - 1)]
		var after: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var lean := (after - before) / 6.0   # the curve through its points, each passed along the line of its neighbours
		_air.add_point(pts[i], -lean, lean)
	_air_at = 0.0
	_air_speed = from
	_air_cruise = speed
	_air_rose = from <= 0.0
	_air_lands = lands
	_air_yaw = rest_yaw
	_path = null
	moving = true
	airborne = true


## Turn where it stands to face `yaw_arg`.
func turn_to(yaw_arg: float) -> void:
	_rest_yaw = yaw_arg


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	_power = move_toward(_power, 1.0 if up else 0.0, delta / POWER_S)
	rig.tick(delta)
	if airborne:
		_fly_on(delta)
	elif moving and _path != null:
		_advance(delta)
	else:
		var turned := Map3D.turn_steady(_pivot.rotation.y, _turn_vel, _rest_yaw, _turn_pace, delta)
		_pivot.rotation.y = turned.x
		_turn_vel = turned.y
		rig.drive(0.0, 0.0, _turn_vel, delta, INF, _turn_ahead() if rig.reads_ahead() and absf(_turn_vel) > 1e-3 else [])
	for pl in _plumes:
		(pl[0] as ShaderMaterial).set_shader_parameter("strength", MechView3D.plume_k((pl[1] as StandardMaterial3D).emission_energy_multiplier, float(pl[2])))
	if _balance != null:
		_balance.quiet = rig.in_act()
		if _power > 0.0:
			_balance.step(delta)
		_seat_body()


## A hovercraft's body by how far up it is: settled on its skirt stood down, on its cushion and
## balancing there up, and lifted by whatever its tipping and its lean would put under the ground.
func _seat_body() -> void:
	if _balance == null:
		return
	_pivot.rotation.x = _balance.pitch * _power
	_pivot.rotation.z = _balance.roll * _power
	_node.position.y = -_low * (1.0 - _power) + _balance.heave * _power
	if _power <= 0.0:
		return
	var low := rig._lowest_under(rig.model, _pivot.transform * (_node.get_parent() as Node3D).transform * _node.transform)
	if low < CUSHION * _power:
		_node.position.y += (CUSHION * _power - low) / (metres * _pivot.transform.basis.y.y)


## A frame of a move: where its curve has it now, its facing turned onto the curve's heading as the
## map turns a machine's (the set-off first, then a chase its slide loosens), and its rig driven
## at the speed it travels, with the way ahead for a walker that plans its footfalls.
func _advance(delta: float) -> void:
	_t += delta
	var at: Array = _path.at(_t)
	var pos: Vector2 = at[0]
	var dir: Vector2 = at[1]
	position = Vector3(pos.x, position.y, pos.y)
	var heading := atan2(-dir.x, -dir.y) if dir.length_squared() > 1e-6 else _pivot.rotation.y
	var rate := lerpf(Map3D.SLIDE_RATE_SNAP, Map3D.SLIDE_RATE_FULL, clampf(float(rig.move.get("slide", 0.0)), 0.0, 1.0))
	_setoff[1] = float(_setoff[1]) + delta
	if _setoff.size() < 4:
		_setoff.append(wrapf(heading - float(_setoff[0]), -PI, PI))
	var turned := Map3D.turn_toward(_pivot.rotation.y, _turn_vel, Map3D.setoff_aim(_setoff, heading), rate, delta)
	_pivot.rotation.y = turned.x
	_turn_vel = turned.y
	var left := (_path.length() - float(at[3])) / metres
	rig.drive(float(at[2]) / metres, wrapf(heading - _pivot.rotation.y, -PI, PI), _turn_vel, delta, left,
		_way_ahead(heading, rate) if rig.reads_ahead() else [])
	if _t >= _path.duration:
		_path = null
		_rest_yaw = _pivot.rotation.y
		_end_move()


## A frame of a flight: on along its way at the speed it has gathered, its nose following the way
## round and taking a share of its climb, its rig banking it through the turn.
func _fly_on(delta: float) -> void:
	var length := _air.get_baked_length()
	var want := _air_cruise
	if _air_rose:
		want = minf(want, AIR_EASE.x + AIR_EASE.y * _air_at)
	if _air_lands:
		want = minf(want, AIR_EASE.x + AIR_EASE.y * (length - _air_at))
	_air_speed = move_toward(_air_speed, want, AIR_ACCEL * delta)
	_air_at = minf(length, _air_at + _air_speed * delta)
	position = _air.sample_baked(_air_at, true)
	var probe := minf(length, _air_at + 1.0)
	var way := (_air.sample_baked(probe, true) - _air.sample_baked(probe - 1.0, true)).normalized()
	var level := Vector2(way.x, way.z).length()
	var was := _pivot.rotation.y
	if _air_lands and not is_nan(_air_yaw) and length - _air_at < AIR_FINAL:   # coming down: round onto the facing it rests on, and held there as it eases onto its place
		var turn := wrapf(_air_yaw - was, -PI, PI) * (1.0 - exp(-delta * AIR_TURN))
		_pivot.rotation.y = was + clampf(turn, -AIR_ABOUT * delta, AIR_ABOUT * delta)
	elif level > 0.3:   # going somewhere, not straight up or down: its nose comes round onto its way
		_pivot.rotation.y = lerp_angle(was, atan2(-way.x, -way.z), 1.0 - exp(-delta * AIR_TURN))
	_turn_vel = wrapf(_pivot.rotation.y - was, -PI, PI) / delta
	var fast := clampf(_air_speed / 12.0, 0.0, 1.0)
	_pivot.rotation.x = lerpf(_pivot.rotation.x, asin(clampf(way.y, -1.0, 1.0)) * AIR_PITCH * fast, 1.0 - exp(-delta * AIR_TURN))
	rig.drive(_air_speed / metres, 0.0, _turn_vel, delta)
	if _air_at >= length:
		_air = null
		airborne = false
		_pivot.rotation.x = 0.0
		_rest_yaw = _pivot.rotation.y
		_turn_vel = 0.0
		_end_move()


func _end_move() -> void:
	moving = false
	if arrived.is_valid():
		var done := arrived
		arrived = Callable()
		done.call()


## The way ahead from now, as MechRig.drive takes it: where it will stand at each moment on, in
## its own frame as it stands now and in model units, and the turn it will have made.
func _way_ahead(heading: float, rate: float) -> Array:
	var out: Array = []
	var from: Vector2 = _path.at(_t)[0]
	var facing := _pivot.rotation.y
	var inv := Basis(Vector3.UP, -facing)
	var turned := Vector2(facing, _turn_vel)
	for i in range(1, AHEAD_STEPS + 1):
		var a: Array = _path.at(_t + i * MechRig.AHEAD_STEP)
		var d: Vector2 = a[1]
		if d.length_squared() > 1e-6:
			heading = atan2(-d.x, -d.y)
		turned = Map3D.turn_toward(turned.x, turned.y, Map3D.setoff_aim([_setoff[0], float(_setoff[1]) + i * MechRig.AHEAD_STEP, _setoff[2], _setoff[3]], heading), rate, MechRig.AHEAD_STEP)
		var p: Vector2 = a[0]
		var l := inv * Vector3(p.x - from.x, 0.0, p.y - from.y) / maxf(0.0001, metres)
		out.append(Vector3(l.x, l.z, turned.x - facing))
	return out


## A standing Frame's turn ahead, the same way: the turn it will have made at each moment on.
func _turn_ahead() -> Array:
	var out: Array = []
	var turned := Vector2(_pivot.rotation.y, _turn_vel)
	for i in range(AHEAD_STEPS):
		turned = Map3D.turn_steady(turned.x, turned.y, _rest_yaw, _turn_pace, MechRig.AHEAD_STEP)
		out.append(Vector3(0.0, 0.0, turned.x - _pivot.rotation.y))
	return out


## The lowest point of what it shows now, over the ground it is in (its rig's reading of its model).
func lowest() -> float:
	return rig._lowest_under(rig.model, _node.global_transform)


## Where it will stand on the ground over the rest of its walk, from where it is now, a second
## apart, and where it ends; nothing when it is not walking.
func way_ahead() -> PackedVector2Array:
	var out := PackedVector2Array()
	if _path == null:
		return out
	var t := _t
	while t < _path.duration:
		out.append(_path.at(t)[0])
		t += 1.0
	out.append(_path.at(_path.duration)[0])
	return out


## The joints that turn its weapons to aim, each once (MechRig.aim_joint_over): what a weapons
## check traverses.
func aim_joints() -> Array:
	var out: Array = []
	for n in pins.keys():
		var joint := rig.aim_joint_over(pins[n])
		if not joint.is_empty() and not out.has(joint):
			out.append(joint)
	return out


## Its meshes' surfaces as it was built, three points to a triangle, in metres: across and along
## about its middle, and up from its model's own ground. Read once, for what is built to fit it (a
## cradle's saddles, a tower's gangway).
func shape() -> PackedVector3Array:
	if _shape.is_empty():
		for mi in _node.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			var shown := mesh != null
			var xf := Transform3D.IDENTITY
			var n: Node = mi
			while n != null and n != _node:
				if n is Node3D:
					xf = (n as Node3D).transform * xf
					shown = shown and (n as Node3D).visible
				n = n.get_parent()
			if not shown:
				continue
			xf = Transform3D(Basis.from_scale(Vector3.ONE * metres), Vector3(_node.position.x, 0.0, _node.position.z) * metres) * xf
			for s in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(s)
				var points: PackedVector3Array = xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				for i in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
					_shape.append(points[i])
	return _shape


## The corners of what there is of its surface inside `box`, in shape()'s space: a panel that runs
## on past the box is cut off at its sides.
func _surface_in(box: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sides := [Plane(Vector3.LEFT, -box.position.x), Plane(Vector3.DOWN, -box.position.y), Plane(Vector3.FORWARD, -box.position.z),
		Plane(Vector3.RIGHT, box.end.x), Plane(Vector3.UP, box.end.y), Plane(Vector3.BACK, box.end.z)]
	var points := shape()
	for i in range(0, points.size(), 3):
		var over := AABB(points[i], Vector3.ZERO).expand(points[i + 1]).expand(points[i + 2])
		if not box.intersects(over):
			continue
		var panel := points.slice(i, i + 3)
		if not box.encloses(over):
			for side in sides:
				panel = Geometry3D.clip_polygon(panel, side)
		out.append_array(panel)
	return out


## The lowest point of its body over a patch of the ground under it, in metres over its own
## lowest point: `across` and `along` the patch's middle from its own (along positive ahead), `half`
## the patch's reach each way. INF where none of it is over the patch.
func belly(across: float, along: float, half: Vector2) -> float:
	var low := INF
	for p in _surface_in(AABB(Vector3(across - half.x, -FAR, -along - half.y), Vector3(half.x, FAR, half.y) * 2.0)):
		low = minf(low, p.y)
	return low - _low * metres


## How far out to a `side` (-1 its left, 1 its right) its body reaches between two heights over
## its own lowest point, within `half` metres ahead and astern of `along`: what a gangway comes up to.
func reach(side: float, from: float, upto: float, along: float = 0.0, half: float = 2.0) -> float:
	var out := 0.0
	for p in _surface_in(AABB(Vector3(-FAR, _low * metres + from, -along - half), Vector3(2.0 * FAR, upto - from, 2.0 * half))):
		out = maxf(out, side * p.x)
	return out


## Every mesh's bounds under `node`, in the node's own space, before it is in the tree (a welded
## mesh's are its parts').
static func bounds_of(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != node:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for c in MechWeld.corners(mi):
			var p := xf * c
			out = AABB(p, Vector3.ZERO) if first else out.expand(p)
			first = false
	return out
