class_name FrameActor
extends Node3D

## A Frame standing in one of the campaign's places and walking about it: the model the
## battlefield and the skirmish show, in its maker's materials and wearing its fitted die on its
## pins, with its own rig, so it idles, steps round and walks here by the gaits it has on the map
## (MechRig.drive), at a yard's pace. Sized in metres by its class (YardKit.frame_metres). This
## node is its seat on the ground; the pivot under it turns to its facing. A move is a route of
## points on the ground, taken as the map takes one: it turns onto its way where it stands, then
## sets off along the route's curve (MovePath) and comes to rest at its end.

const YARD_PACE := 0.42       # the share of its full speed on the map it taxis at
const YARD_SPEED_MIN := 1.6   # metres a second, at the least and at the most
const YARD_SPEED_MAX := 4.2
const FLY_HEIGHT := 0.42      # a flyer rides this share of its span above the ground
const AHEAD_STEPS := 24       # the moments of its way ahead a planned walker is given (Map3D.AHEAD_STEPS)

var chassis_id := ""
var rig: MechRig = null
var metres := 1.0             # metres a model unit
var extent := Vector3.ZERO    # its bounds in metres: across, up, along
var cruise := 2.4             # metres a second it taxis at
var moving := false
var arrived: Callable = Callable()   # called once as a move ends

var _pivot: Node3D
var _node: Node3D
var _plumes: Array = []
var _path: MovePath = null
var _t := 0.0
var _turn_vel := 0.0
var _setoff: Array = []
var _turn_pace := 1.0
var _rest_yaw := 0.0
var _balance: HoverBalance = null
var _aloft := 0.0
var _flying := false          # a flyer in the air: it bobs and banks as the map's do
var _clock := 0.0
var _seed := 0


## The Frame of `chassis_id` wearing `plan` (MechView3D.plan_for) in `paint`, for `place` (a rig's:
## "map" where it walks about, "skirmish" where it stands to be looked at). `grounded` sets a flyer
## down on its own lowest point (a bay's cradle). Null for a chassis with no model.
static func make(db: ContentDB, chassis: String, plan: Array = [], paint: Dictionary = {}, uid: int = 0, place: String = "map", grounded: bool = false) -> FrameActor:
	var model_id := MechView3D.model_for(chassis)
	if model_id.is_empty() or not MechView3D.has_model(model_id):
		return null
	var a := FrameActor.new()
	a.chassis_id = chassis
	a._seed = uid
	var own := model_id == chassis
	var c: Dictionary = db.chassis.get(chassis, {})
	var side := MechRig.load_sidecar(model_id)
	var node: Node3D = (load("res://art/models/%s.glb" % model_id) as PackedScene).instantiate()
	MechView3D.hide_beams(node, side)
	MechView3D.toon(node, db.maker_of(chassis), "clean", paint, false)
	var pins := MechView3D.pins_of(node)
	MechView3D.wear(pins, plan if own else [], "clean", paint, false, true, model_id)
	MechView3D.wear_burns(pins, MechView3D.burn_rows(model_id, plan if own else [], db, own), "clean", paint)
	MechView3D.launches_of(node, side)
	MechWeld.weld(node, MechWeld.kept_parts(model_id))
	var box := bounds_of(node)
	var size_class := str(c.get("size", ""))
	a.metres = YardKit.frame_metres(size_class, box)
	a.extent = box.size * a.metres
	var traits: Array = c.get("traits", [])
	if traits.has("flyer"):
		a._flying = not grounded
		a._aloft = maxf(a.extent.x, a.extent.z) * FLY_HEIGHT if a._flying else maxf(0.0, -box.position.y) * a.metres + 0.3
	if traits.has("hover"):
		a._balance = HoverBalance.new(uid + 1)
	node.scale = Vector3.ONE * a.metres
	node.position = Vector3(-box.get_center().x, 0.0, -box.get_center().z) * a.metres + Vector3(0.0, a._aloft, 0.0)
	a._pivot = Node3D.new()
	a.add_child(a._pivot)
	a._pivot.add_child(node)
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
	a.cruise = clampf(a.rig.top_speed * a.metres * YARD_PACE, YARD_SPEED_MIN, YARD_SPEED_MAX)
	a._turn_pace = Map3D.turn_pace(float(move))
	return a


## Stand at `at` on the ground facing `yaw` (radians; 0 faces -z), at once.
func put(at: Vector3, yaw: float) -> void:
	position = Vector3(at.x, 0.0, at.z)
	_pivot.rotation.y = yaw
	_rest_yaw = yaw
	_turn_vel = 0.0
	_path = null
	moving = false


func yaw() -> float:
	return _pivot.rotation.y


## The furthest its body reaches from its middle on the ground, in metres.
func radius() -> float:
	return 0.5 * Vector2(extent.x, extent.z).length()


## Walk `route` (points on the ground, from where it stands) and come to rest at its end.
func walk(route: Array) -> void:
	var pts: Array = [Vector2(position.x, position.z)]
	for p in route:
		pts.append(Vector2((p as Vector3).x, (p as Vector3).z))
	var accel := float(rig.move.get("accel", MovePath.ACCEL_DEFAULT)) / YARD_PACE
	var decel := float(rig.move.get("decel", -1.0))
	_path = MovePath.build(pts, cruise, accel, true, decel / YARD_PACE if decel > 0.0 else -1.0)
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


## Turn where it stands to face `yaw`.
func turn_to(yaw_arg: float) -> void:
	_rest_yaw = yaw_arg


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	rig.tick(delta)
	if moving and _path != null:
		_advance(delta)
	else:
		var settled := Map3D.turn_steady(_pivot.rotation.y, _turn_vel, _rest_yaw, _turn_pace, delta)
		_pivot.rotation.y = settled.x
		_turn_vel = settled.y
		rig.drive(0.0, 0.0, _turn_vel, delta, INF, _turn_ahead() if rig.reads_ahead() and absf(_turn_vel) > 1e-3 else [])
	for pl in _plumes:
		(pl[0] as ShaderMaterial).set_shader_parameter("strength", MechView3D.plume_k((pl[1] as StandardMaterial3D).emission_energy_multiplier, float(pl[2])))
	if _balance != null:
		_balance.quiet = rig.in_act()
		_balance.step(delta)
		_pivot.rotation.x = _balance.pitch
		_pivot.rotation.z = _balance.roll
		_node.position.y = _aloft + _balance.heave * metres
	elif _flying:
		var ph := float(_seed) * 1.7
		_pivot.rotation.z = sin(_clock * 1.6 + ph) * 0.035
		_pivot.rotation.x = sin(_clock * 1.1 + ph * 0.7) * 0.02
		_node.position.y = _aloft + sin(_clock * 2.1 + ph) * 0.12


## A frame of a move: where its curve has it now, its facing turned onto the curve's heading as the
## map turns a machine's (the set-off first, then a chase its slide loosens), and its rig driven
## at the speed it travels, with the way ahead for a walker that plans its footfalls.
func _advance(delta: float) -> void:
	_t += delta
	var at: Array = _path.at(_t)
	var pos: Vector2 = at[0]
	var dir: Vector2 = at[1]
	position = Vector3(pos.x, 0.0, pos.y)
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
		moving = false
		_path = null
		_rest_yaw = _pivot.rotation.y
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
