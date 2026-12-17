extends SceneTree

## How a walker's feet meet the floor over the hangar's Route (the Models tab's Show: Route; the
## page's own is tools/hangar_motion.js's Route), driven as the map drives a machine (Map3D._corner,
## _way_ahead and _turn_ahead over a curve of BattleMapView._curve_for's): two long moves that close
## a loop, each a turn onto its way from a stand, a set-off, corners of a sixth and of a third of a
## turn and a stop, with the turns on the spot between them, on hexes fitted to the machine at the
## pace its move gives it. It plays from its first stand until its first move has played twice:
## straight off from a stand, then through a turn onto its way. Every frame each foot's sole is read
## where it stands on the ground, how high and how it lies, with what the rig has the foot at and
## how its leg's joints turned, for what the eye calls wrong. A foot:
##   falls   its footfalls: each run of frames its sole is on the floor (within FLOOR of where it
##           stands at rest), read from TRIM frames after it lands to TRIM before it lifts (the
##           frames it comes down and peels off in are its swing's)
##   slide   the furthest a footfall strays over the ground from where it landed, its worst
##   slid    its footfalls that stray further than SLID
##   turned  the most its sole turns on the ground in one footfall, degrees
##   twist   the most an upright leg's knee swings about the vertical, against the body, from how it
##           stands, its foot down, degrees: a leg twisted, or leant over to a foot far aside of its
##           hip (a splayed leg swings so as it walks, and reads -)
##   tilt    the most a foot the rig holds down lies off the flat
##   sunk    the deepest its sole goes under the floor
##   snap    the most one of its leg's joints turns in a frame beyond the frames either side of it,
##           degrees: a jump, where a joint speeding up or slowing reads little
##   snaps   the frames one does by more than SNAP
##   step    the times it is stepped from where it stood, out of its gait, as the machine travels
##   early   the times it is lifted ahead of its gait as the machine travels (a walker that plans
##           its footfalls may)
## and the machine:
##   thin    the frames it travels on fewer feet than it ever does on its straights, at full speed
##   aloft   the longest it travels on no foot, frames (a run's flight; a walk has none)
##   fast    the fastest one of its feet travels through the air, its own sizes a second
## Lengths are hundredths of the machine's size, so one walker reads against another. No reading
## is a pass or a failure: every walker in content prints, so a new one is read against the ones
## Ryan has passed, and what stands out is looked at running (tools/gait_clip.gd films a gait).
## For scale: on the tree he faulted on 14 December (12969c0: the spiders' "really weird rotations
## with their ankles", the Ammit's "weird slides and jitters") a spider's pad read 56 degrees turned
## on the ground where it reads 1, and the Ammit's feet 8 hundredths of slide, 6 steps forced and 27
## frames aloft where they read under 1, none and 2.
##   perl -e 'alarm 900; exec @ARGV' godot --headless --path . -s tools/walk_floor.gd -- [ids,comma,separated] [--seat skirmish] [--stretch] [--list N] [--log]
## With no ids, every chassis in content whose model stands on legs (about half a minute). A
## machine whose gait steps no foot (a dash) is read where it stands and turns alone.
##   --seat     where the machine sits on its pivot, the point it turns about: as the map seats
##              it (the default, map: Map3D._machine_model, across by the middle and halfway there
##              along it, and where the hangar's Route stands it for Ryan to judge), as the
##              skirmish and the hangar's other modes do (skirmish: the middle of its shown parts
##              both ways) or bare (none, as the rig's tests hold it). A walker's feet step
##              differently about each.
##   --stretch  the readings by stretch of the Route (stand; spot, turning where it stands;
##              turn-on, turning onto its way with its move held; setoff; straight; corner; stop),
##              a footfall counted where it strays furthest
##   --list N   the N worst footfalls, the N largest snaps and the first N steps and early lifts,
##              each with its frames
##   --log      writes build/walk/<id>.json, every frame's drive and where it left every joint and
##              sole, for tools/walk_port.js, which drives the hangar's port (tools/hangar_motion.js)
##              by the same drive and says where the two part

const DT := 1.0 / 60.0
# The hangar's Route (tools/hangar_motion.js: ROUTE, FACE and its waits), each step a direction in
# degrees, 0 east and 90 north: north, a sixth of a turn right, one left and a third right; then
# south, two sixths right, a third left and straight on home.
const ROUTE := [[90.0, 90.0, 30.0, 30.0, 90.0, 90.0, -30.0, -30.0], [-90.0, -150.0, -150.0, 150.0, 150.0, -90.0, -90.0, -90.0]]
const FACE := [150.0, 30.0]   # where it turns to face at rest after each move: half round at the far corner, a third at home
const START_S := 0.6          # seconds it stands before its first move
const PAUSE_S := 1.2          # seconds it rests after a move, besides its turn
const FACE_AT_S := 0.6        # seconds after it stops that it starts to turn
const FACE_HOLD_S := 0.8      # seconds it stands once it has turned, before it sets off
const PASSES := 3             # the moves it plays: its first, its second and its first again

const FLOOR := 0.006     # a share of its size: a sole this near where it stands at rest is on the floor
const TRIM := 2          # frames: a footfall is read from this many after it lands to this many before it lifts
const SLID := 0.01       # a share of its size: a footfall that strays further is counted
const SNAP := 12.0       # degrees: a joint's turn in a frame standing out from the frames either side by more is counted
const MOVING := 0.5      # model units a second: under this it stands
const STRETCHES := ["stand", "spot", "turn-on", "setoff", "straight", "corner", "stop"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = []
	var seat_as := "map"
	var by_stretch := false
	var listed := 0
	var logs := false
	var i := 0
	while i < args.size():
		if args[i] == "--stretch":
			by_stretch = true
		elif args[i] == "--log":
			logs = true
		elif args[i] == "--seat" and i + 1 < args.size():
			seat_as = args[i + 1]
			i += 1
		elif args[i] == "--list" and i + 1 < args.size():
			listed = int(args[i + 1])
			i += 1
		else:
			for s in args[i].split(","):
				if not s.is_empty():
					ids.append(s)
		i += 1
	var db := ContentDB.load_default()
	var every := ids.is_empty()
	if every:
		ids = db.chassis.keys()
	for id in ids:
		if not ResourceLoader.exists("res://art/models/%s.glb" % id):
			if not every:
				print("%s: no model" % id)
			continue
		var r := read(str(id), db, seat_as, logs)
		if r.is_empty():
			if not every:
				print("%s: stands on no legs, or drifts or strafes as it turns (its turn is not its path's)" % id)
			continue
		print(report(r, by_stretch, listed))
	quit()


# ---------------------------------------------------------------- the Route

## The hangar's Route for one machine, a frame at a time, as the map would drive it through it:
## advance() gives what MechRig.drive takes ("speed", "aim", "turn", "left", "ahead") and leaves the
## machine's place and facing in `at` and `facing`. For a machine whose facing follows its path: one
## that oversteers or strafes turns otherwise (Map3D._corner), and is not read here.
class Route:
	var step := 0.0          # a hex's step, model units
	var top := 0.0           # full speed, model units a second
	var pace := 0.0          # radians a second it turns at standing (Map3D.turn_pace)
	var motion := {}         # the machine's motion numbers (its sidecar's `move`)
	var move := 0            # the move it is on, or comes to next
	var played := 0          # the moves it has finished
	var curve: MovePath = null
	var t := 0.0             # seconds into its move
	var pause := START_S
	var at := Vector2.ZERO   # where it stands: x east, y south (the ground's z)
	var facing := 0.0        # north
	var rest := 0.0          # the facing it settles to standing
	var turn_vel := 0.0
	var face_to := NAN       # the facing it will turn to once it has stood FACE_AT_S
	var rested := 0.0
	var from := 0.0          # the facing it set off from
	var first := NAN         # the turn it set off to make
	var setoff := 0.0        # the seconds its turn onto its way takes
	var _pos := Vector2.ZERO

	func _init(widest: float, size_class: String, movespeed: int, motion_numbers: Dictionary) -> void:
		var fit := Map3D.fit_for(size_class)
		step = sqrt(3.0) * widest / (2.0 * fit)
		top = MechRig.map_speed(widest, movespeed, fit)
		pace = Map3D.turn_pace(float(movespeed))
		motion = motion_numbers

	static func dir(deg: float) -> Vector2:
		return Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg)))

	static func yaw_of(d: Vector2) -> float:
		return atan2(-d.x, -d.y)

	## Whether its move is on (its hold at the start included), against resting between two.
	func moving() -> bool:
		return curve != null

	func advance(dt: float, reads: bool) -> Dictionary:
		var steps: Array = ROUTE[move]
		if curve == null:
			# At rest between moves: it eases to the facing it rests at, then sets off.
			rested += dt
			if not is_nan(face_to) and rested >= FACE_AT_S:
				rest = face_to
				face_to = NAN
			var settled := Map3D.turn_steady(facing, turn_vel, rest, pace, dt)
			facing = settled.x
			turn_vel = settled.y
			pause -= dt
			if pause <= 0.0:
				var centres: Array = [_pos]
				for deg in steps:
					centres.append((centres[-1] as Vector2) + dir(deg) * step)
				curve = MovePath.build(centres, top, float(motion.get("accel", MovePath.ACCEL_DEFAULT)), true, float(motion.get("decel", -1.0)), float(motion.get("turn", 0.0)))
				t = 0.0
				from = facing
				first = NAN
				# It turns onto its way first, its move held at its start until it has (Map3D.setoff_seconds).
				var onto := Map3D.setoff_turn(wrapf(yaw_of((centres[1] as Vector2) - (centres[0] as Vector2)) - facing, -PI, PI), pace)
				setoff = maxf(Map3D.SETOFF_S, onto)
				curve.hold_start(onto)
			return {"speed": 0.0, "aim": 0.0, "turn": turn_vel, "left": INF, "ahead": _turn_ahead(reads)}
		t += dt
		if t >= curve.duration:
			_pos = curve.points[curve.points.size() - 1]
			rest = yaw_of(dir(steps[-1]))
			face_to = yaw_of(dir(FACE[move]))
			rested = 0.0
			move = (move + 1) % ROUTE.size()
			played += 1
			curve = null
			pause = PAUSE_S + FACE_AT_S + absf(wrapf(face_to - rest, -PI, PI)) / pace + FACE_HOLD_S
			if move == 0:
				_pos = Vector2.ZERO
			at = _pos
			var stopped := Map3D.turn_steady(facing, turn_vel, rest, pace, dt)
			facing = stopped.x
			turn_vel = stopped.y
			return {"speed": 0.0, "aim": 0.0, "turn": turn_vel, "left": INF, "ahead": _turn_ahead(reads)}
		var a: Array = curve.at(t)
		at = a[0]
		var heading := yaw_of(a[1])
		var rate := lerpf(Map3D.SLIDE_RATE_SNAP, Map3D.SLIDE_RATE_FULL, clampf(float(motion.get("slide", 0.0)), 0.0, 1.0))
		if is_nan(first):
			first = wrapf(heading - from, -PI, PI)
		var turned := Map3D.turn_toward(facing, turn_vel, Map3D.setoff_aim([from, t, setoff, first], heading), rate, dt)
		facing = turned.x
		turn_vel = turned.y
		var ahead: Array = []
		if reads:
			var inv := Basis(Vector3.UP, -facing)
			var hd := heading
			var on := turned
			for i in range(1, Map3D.AHEAD_STEPS + 1):
				var b: Array = curve.at(t + i * MechRig.AHEAD_STEP)
				if (b[1] as Vector2).length_squared() > 1e-6:
					hd = yaw_of(b[1])
				on = Map3D.turn_toward(on.x, on.y, Map3D.setoff_aim([from, t + i * MechRig.AHEAD_STEP, setoff, first], hd), rate, MechRig.AHEAD_STEP)
				var way: Vector2 = (b[0] as Vector2) - (a[0] as Vector2)
				var l := inv * Vector3(way.x, 0.0, way.y)
				ahead.append(Vector3(l.x, l.z, on.x - facing))
		return {"speed": float(a[2]), "aim": wrapf(heading - facing, -PI, PI), "turn": turn_vel, "left": curve.length() - float(a[3]), "ahead": ahead}

	func _turn_ahead(reads: bool) -> Array:
		return Map3D._turn_ahead(facing, turn_vel, rest, pace) if reads and absf(turn_vel) > 1e-3 else []


# ---------------------------------------------------------------- a machine on its pivot

## A transform from `node`'s frame to `top`'s, by the chain between them: usable before either is in a tree.
static func in_frame(node: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != top:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## The box of a model's shown parts in its own frame, as a framing reads them (MechWeld.corners), or
## of every part with `hidden_too`, as the map's own bounds take them (Map3D._bounds).
static func bounds_of(model: Node3D, hidden_too: bool = false) -> AABB:
	var out := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not hidden_too and not (mi as MeshInstance3D).visible:
			continue
		var xf := in_frame(mi, model)
		for c in MechWeld.corners(mi):
			out = AABB(xf * c, Vector3.ZERO) if first else out.expand(xf * c)
			first = false
	return out


## A model on a pivot of its own at the point it turns about, in its own units: "skirmish" as the
## skirmish seats it and the hangar's page outside its Route (MechView3D: the middle of its shown parts both ways),
## "map" as the map and the hangar's Route do (Map3D._machine_model: across by the middle of its bounds, every part's,
## and halfway there along it, so a long reach ahead leans over its hex's front edge; the map takes
## a machine's fitted components in too, and this model is bare), anything else where it was built.
## Seat it before its rig is set up, which plants its feet about its body's parent. Returns the pivot.
static func seat(model: Node3D, how: String) -> Node3D:
	var pivot := Node3D.new()
	if how == "skirmish":
		var c := bounds_of(model).get_center()
		model.position = Vector3(-c.x, 0.0, -c.z)
	elif how == "map":
		var c := bounds_of(model, true).get_center()
		model.position = Vector3(-c.x, 0.0, -c.z * 0.5)
	pivot.add_child(model)
	return pivot


## Every limb a machine stands on: its own gait's, or those of the gait it turns on the spot in (a
## dash steps none of its own). None for a machine on wheels, tracks, a cushion or the air.
static func limbs_of(rig: MechRig) -> Array:
	var main: Array = rig._whole_plan("main")
	return main if not main.is_empty() else rig._whole_plan(rig._spot_key())


# ---------------------------------------------------------------- the walk

## A machine walked over the Route: {"id", "seat", "size", "widest", "top", "step", "stride", "limbs": their
## names, "chains": each one's joints, "upright": whether each stands under its hip, "steps":
## whether its own gait steps a foot, "frames": [{"stretch", "move", "speed", "turn", "left", "at", "facing", "up": its pivot stance,
## "limbs": [{"s": what the rig has it at ("d" held down, "o" off in its gait's swing, "s" stepped
## out of it, "-" its gait's own), "early", "short", "mid": its sole's middle in the pivot's frame,
## "world": that on the ground, "h": its lowest point over where it stands at rest, "tilt", "head":
## its heading on the ground, "twist", "turns": each of its joints' turn since the frame before, a
## turn's axis times its degrees}]}]}, with "joints", "drive" (what each frame told the rig) and
## "pose" (where each frame left every joint, and the body last) when `keep` asks. It plays `passes`
## of the Route's moves. What the rig is told is rounded to a hundred-thousandth first, so a log
## drives the hangar's port by the very numbers. Empty for a machine with no model, on no legs, or
## whose turn is not its path's.
static func walk(id: String, db: ContentDB, seat_as: String = "map", keep: bool = false, passes: int = PASSES) -> Dictionary:
	if not ResourceLoader.exists("res://art/models/%s.glb" % id):
		return {}
	var c: Dictionary = db.chassis.get(id, {})
	var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
	MechView3D.hide_beams(model, MechRig.load_sidecar(id))   # a part of light is out at rest, and out of its bounds (the page's, and MechView3D's)
	var widest := maxf(bounds_of(model).size.x, bounds_of(model).size.z)
	var pivot := seat(model, seat_as)
	var rig := MechRig.new()
	rig.setup(model, id, model, 7)
	var plan := limbs_of(rig)
	if plan.is_empty() or float(rig.move.get("oversteer", 0.0)) > 0.0 or float(rig.move.get("strafe", 0.0)) > 0.0:
		pivot.free()
		return {}
	var route := Route.new(widest, str(c.get("size", "")), int(c.get("movespeed", Unit.MECH_MOVE)), rig.move)
	rig.top_speed = route.top
	var size := rig._size
	var out := {"id": id, "seat": [seat_as, model.position.x, model.position.z], "size": size, "widest": widest, "top": route.top, "step": route.step, "stride": float(rig.gait.get("stride", 40.0)),
		"limbs": plan.map(func(p: Dictionary) -> String: return str(p["foot"])), "chains": plan.map(func(p: Dictionary) -> Array: return _chain(p)),
		"upright": plan.map(func(p: Dictionary) -> bool: return int(p["side"]) == 2), "steps": not rig._whole_plan("main").is_empty(), "frames": []}
	var names: Array = rig.joints.keys()
	names.sort()
	if keep:
		out["joints"] = names
		out["drive"] = []
		out["pose"] = []
	# How each limb stands at rest: its sole's spread, the axis of its foot that lies flattest (its
	# heading's) and the way its knee's axle points (its twist's).
	var stood: Array = []
	for p in plan:
		var foot_xf: Transform3D = rig.body.transform * rig._in_model(rig.joints[p["foot"]])
		var flattest := Vector3.FORWARD
		for axis in [Vector3.RIGHT, Vector3.UP, Vector3.FORWARD]:
			if absf((foot_xf.basis * (axis as Vector3)).normalized().y) < absf((foot_xf.basis * flattest).normalized().y):
				flattest = axis
		stood.append({"spread": _spread(rig._sole_points(p["sole"])), "axis": flattest, "axle": _axle(rig, p)})
	var was_turns: Array = []
	var top_met := false
	var extra := 0
	while route.played < passes or extra < int(round(FACE_AT_S / DT)):
		if route.played >= passes:
			extra += 1
		var was_moving := route.moving()
		var d := route.advance(DT, rig.reads_ahead())
		var speed := _r(float(d["speed"]))
		var aim := _r(float(d["aim"]))
		var turn := _r(float(d["turn"]))
		var left := float(d["left"]) if is_inf(float(d["left"])) else _r(float(d["left"]))
		var ahead: Array = []
		for v in d["ahead"]:
			ahead.append(Vector3(_r((v as Vector3).x), _r((v as Vector3).y), _r((v as Vector3).z)))
		rig.drive(speed, aim, turn, DT, left, ahead)
		if not route.moving() or not was_moving:
			top_met = false
		top_met = top_met or speed >= 0.97 * route.top
		var frame := {"stretch": _stretch(route, speed, turn, left, top_met), "move": route.move if route.moving() else -1, "speed": speed, "turn": turn, "left": left,
			"at": route.at, "facing": route.facing, "up": rig._pivot_up, "limbs": []}
		var states: Array = rig._plants.get("limbs", [])
		var of: Array = rig._plants.get("of", [])
		var turn_now: Array = []
		var ground := Transform3D(Basis(Vector3.UP, route.facing), Vector3(route.at.x, 0.0, route.at.y))
		for i in range(plan.size()):
			var p: Dictionary = plan[i]
			var st := {}
			for j in range(of.size()):
				if is_same(of[j], p) and j < states.size():
					st = states[j]
			var pts: Array = rig._sole_points(p["sole"])
			var mid: Vector3 = rig._sole_mid(p["sole"])
			var foot_xf: Transform3D = rig.body.transform * rig._in_model(rig.joints[p["foot"]])
			var along: Vector3 = ground.basis * (foot_xf.basis * (stood[i]["axis"] as Vector3))
			var quats: Array = []
			for jn in _chain(p):
				quats.append((rig.joints[jn] as Node3D).quaternion)
			turn_now.append(quats)
			frame["limbs"].append({"s": "s" if st.has("step") else ("o" if st.has("off") else ("d" if st.has("lock") else "-")), "early": st.has("early"), "short": st.has("short"),
				"mid": mid, "world": ground * mid, "h": rig._sole_low(p["sole"]) - float(p["floor"]), "tilt": _spread(pts) - float(stood[i]["spread"]),
				"head": atan2(-along.x, -along.z), "twist": _twist(_axle(rig, p), stood[i]["axle"]), "turns": _turns(quats, was_turns[i] if i < was_turns.size() else [])})
		was_turns = turn_now
		(out["frames"] as Array).append(frame)
		if keep:
			var flat: Array = []
			for v in ahead:
				flat.append_array([(v as Vector3).x, (v as Vector3).y, (v as Vector3).z])
			(out["drive"] as Array).append([speed, aim, turn, -1.0 if is_inf(left) else left, _r(route.at.x), _r(route.at.y), _r(route.facing), flat])
			var pose: Array = []
			for jn in names:
				var n: Node3D = rig.joints[jn]
				var q := n.quaternion
				pose.append_array([_r(q.x), _r(q.y), _r(q.z), _r(q.w), _r(n.position.x), _r(n.position.y), _r(n.position.z)])
			var bq := rig.body.quaternion
			pose.append_array([_r(bq.x), _r(bq.y), _r(bq.z), _r(bq.w), _r(rig.body.position.x), _r(rig.body.position.y), _r(rig.body.position.z)])
			(out["pose"] as Array).append(pose)
	pivot.free()
	return out


## The stretch of the Route a frame is in.
static func _stretch(route: Route, speed: float, turn: float, left: float, top_met: bool) -> String:
	if not route.moving():
		return "spot" if absf(turn) > 0.05 else "stand"
	if speed <= MOVING:
		return "turn-on"
	if not top_met:
		return "setoff"
	if left < 1.2 * route.step and speed < 0.97 * route.top and absf(turn) < 0.3:
		return "stop"
	return "corner" if absf(turn) > 0.3 else "straight"


## The joints of a limb: its three and the joint its foot turns at, where that is another.
static func _chain(p: Dictionary) -> Array:
	var out: Array = (p["trio"] as Array).duplicate()
	if not out.has(p["foot"]):
		out.append(p["foot"])
	return out


## How far a sole's points stand apart in height.
static func _spread(pts: Array) -> float:
	var lo := INF
	var hi := -INF
	for pt in pts:
		lo = minf(lo, (pt as Vector3).y)
		hi = maxf(hi, (pt as Vector3).y)
	return hi - lo if not pts.is_empty() else 0.0


## The way a limb's knee's axle points along the floor, in the pivot's frame.
static func _axle(rig: MechRig, p: Dictionary) -> Vector2:
	var u: Vector3 = (rig.body.transform * rig._in_model(rig.joints[p["trio"][1]])).basis * MechRig.axis_vector("pitch")
	return Vector2(u.x, u.z).normalized()


## The degrees an axle has turned about the vertical from where it stood, either way round.
static func _twist(now: Vector2, stood: Vector2) -> float:
	if now.length_squared() < 1e-6 or stood.length_squared() < 1e-6:
		return 0.0
	var a := absf(rad_to_deg(now.angle_to(stood)))
	return minf(a, 180.0 - a)   # an axle is a line, not an arrow


## Each joint's turn since the frame before, as a turn's axis times its degrees.
static func _turns(now: Array, was: Array) -> Array:
	var out: Array = []
	for k in range(now.size()):
		if k >= was.size():
			out.append(Vector3.ZERO)
			continue
		var dq: Quaternion = (now[k] as Quaternion) * (was[k] as Quaternion).inverse()
		if dq.w < 0.0:
			dq = -dq
		var axis := Vector3(dq.x, dq.y, dq.z)
		out.append(axis.normalized() * rad_to_deg(2.0 * atan2(axis.length(), dq.w)) if axis.length_squared() > 1e-12 else Vector3.ZERO)
	return out


static func _r(v: float) -> float:
	return snappedf(v, 0.00001)


# ---------------------------------------------------------------- the reading

## A walk read for what the eye calls wrong: {"feet": [{"falls", "slide", "slid", "turned", "twist",
## "tilt", "sunk", "snap", "snaps", "step", "early"} a limb], "thin", "aloft", "fast", "fewest": the
## fewest feet it travels on, "least": the fewest on its straights (-1 where it comes to none), "by":
## {stretch: {"frames", "slide", "slid", "turned", "twist", "snap", "snaps", "step", "early", "thin",
## "aloft", "fast"}}, "falls": [[how far it strayed, the limb, its first
## frame read, its last, the frame it strayed furthest, that frame's stretch, how far it turned]],
## "snapped": [[degrees, the limb, the frame, its stretch, the joint]] past half of SNAP, "stepped":
## [[the frame, its stretch, "step" or "early", the limb]]}. Lengths are shares of its size.
static func scan(w: Dictionary) -> Dictionary:
	var size := float(w["size"])
	var frames: Array = w["frames"]
	var count := frames.size()
	var n: int = (w["limbs"] as Array).size()
	var steps := bool(w["steps"])
	var by := {}
	for k in STRETCHES:
		by[k] = {"frames": 0, "slide": 0.0, "slid": 0, "turned": 0.0, "twist": 0.0, "snap": 0.0, "snaps": 0, "step": 0, "early": 0, "thin": 0, "aloft": 0, "fast": 0.0}
	var kinds: Array = []
	var travels: Array = []   # it travels, its pivot stance out: the frames its gait alone carries it
	var down: Array = []
	for fr in frames:
		kinds.append(str(fr["stretch"]))
		travels.append(float(fr["speed"]) > MOVING and float(fr["up"]) <= 0.01)
		down.append(0)
		by[kinds[-1]]["frames"] = int(by[kinds[-1]]["frames"]) + 1
	var feet: Array = []
	var falls: Array = []
	var snapped: Array = []
	var stepped: Array = []
	var fast := 0.0
	for i in range(n):
		var foot := {"falls": 0, "slide": 0.0, "slid": 0, "turned": 0.0, "twist": 0.0, "tilt": 0.0, "sunk": 0.0, "snap": 0.0, "snaps": 0, "step": 0, "early": 0}
		var upright := bool((w["upright"] as Array)[i])
		var chain: Array = (w["chains"] as Array)[i]
		var of: Array = []   # this limb, a frame at a time
		var on: Array = []   # its sole on the floor (a dash's feet are read only where it stands)
		for f in range(count):
			var l: Dictionary = frames[f]["limbs"][i]
			of.append(l)
			on.append(float(l["h"]) < FLOOR * size and (steps or float(frames[f]["speed"]) <= MOVING))
			if on[f]:
				down[f] = int(down[f]) + 1
			foot["sunk"] = maxf(float(foot["sunk"]), -float(l["h"]) / size)
		# Its footfalls, each read from the frames after it lands to the frames before it lifts.
		var f0 := 0
		while f0 < count:
			if not on[f0]:
				f0 += 1
				continue
			var f1 := f0
			while f1 + 1 < count and on[f1 + 1]:
				f1 += 1
			foot["falls"] = int(foot["falls"]) + 1
			var a := f0 + TRIM if f0 > 0 else f0
			var b := f1 - TRIM if f1 < count - 1 else f1
			if b > a:
				var from: Vector3 = of[a]["world"]
				var stray := 0.0
				var at := a
				var swung := 0.0
				for f in range(a, b + 1):
					var here: Vector3 = of[f]["world"]
					var d := Vector2(here.x - from.x, here.z - from.z).length() / size
					if d > stray:
						stray = d
						at = f
					swung = maxf(swung, absf(rad_to_deg(wrapf(float(of[f]["head"]) - float(of[a]["head"]), -PI, PI))))
					if upright:
						foot["twist"] = maxf(float(foot["twist"]), float(of[f]["twist"]))
						by[kinds[f]]["twist"] = maxf(float(by[kinds[f]]["twist"]), float(of[f]["twist"]))
				var k: Dictionary = by[kinds[at]]
				foot["slide"] = maxf(float(foot["slide"]), stray)
				k["slide"] = maxf(float(k["slide"]), stray)
				foot["turned"] = maxf(float(foot["turned"]), swung)
				k["turned"] = maxf(float(k["turned"]), swung)
				if stray > SLID:
					foot["slid"] = int(foot["slid"]) + 1
					k["slid"] = int(k["slid"]) + 1
				falls.append([stray, i, a, b, at, kinds[at], swung])
			f0 = f1 + 1
		for f in range(1, count):
			var la: Dictionary = of[f - 1]
			var lb: Dictionary = of[f]
			var k: Dictionary = by[kinds[f]]
			if str(lb["s"]) == "d" and str(la["s"]) == "d":
				foot["tilt"] = maxf(float(foot["tilt"]), float(lb["tilt"]) / size)
			var travelling := float(frames[f]["speed"]) > MOVING
			for what in ["step", "early"]:
				var is_now := str(lb["s"]) == "s" if what == "step" else bool(lb["early"])
				var was := str(la["s"]) == "s" if what == "step" else bool(la["early"])
				if travelling and is_now and not was:
					foot[what] = int(foot[what]) + 1
					k[what] = int(k[what]) + 1
					stepped.append([f, kinds[f], what, i])
			if steps and travelling and not on[f] and not on[f - 1]:
				var flew := Vector2((lb["world"] as Vector3).x - (la["world"] as Vector3).x, (lb["world"] as Vector3).z - (la["world"] as Vector3).z).length() / DT / size
				fast = maxf(fast, flew)
				k["fast"] = maxf(float(k["fast"]), flew)
			if f + 1 < count:
				# A joint's turn this frame against the frames either side: a jump stands out whole, a
				# change of pace by half, a steady speeding up not at all.
				var next: Array = of[f + 1]["turns"]
				for j in range((lb["turns"] as Array).size()):
					var out_by := ((lb["turns"][j] as Vector3) - ((la["turns"][j] as Vector3) + (next[j] as Vector3)) * 0.5).length()
					foot["snap"] = maxf(float(foot["snap"]), out_by)
					k["snap"] = maxf(float(k["snap"]), out_by)
					if out_by > SNAP:
						foot["snaps"] = int(foot["snaps"]) + 1
						k["snaps"] = int(k["snaps"]) + 1
					if out_by > SNAP * 0.5:
						snapped.append([out_by, i, f, kinds[f], chain[j]])
		feet.append(foot)
	# The feet it travels on, against the fewest its straights have it on.
	var least := -1
	for f in range(count):
		if steps and travels[f] and kinds[f] == "straight":
			least = int(down[f]) if least < 0 else mini(least, int(down[f]))
	var thin := 0
	var aloft := 0
	var fewest := n
	var run := 0
	for f in range(count):
		if not steps or not travels[f]:
			run = 0
			continue
		fewest = mini(fewest, int(down[f]))
		if int(down[f]) < least:
			thin += 1
			by[kinds[f]]["thin"] = int(by[kinds[f]]["thin"]) + 1
		run = run + 1 if int(down[f]) == 0 else 0
		aloft = maxi(aloft, run)
		by[kinds[f]]["aloft"] = maxi(int(by[kinds[f]]["aloft"]), run)
	falls.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	snapped.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	return {"feet": feet, "thin": thin, "aloft": aloft, "fast": fast, "fewest": fewest, "least": least, "by": by, "falls": falls, "snapped": snapped, "stepped": stepped}


## A walk as tools/walk_port.js reads it (a walk kept with `keep`): what each frame told the rig
## ("drive": speed, aim, turn, the way left or -1, its place, its facing, the way ahead flat), where
## it left every joint and the body ("pose": a turn as a quaternion and a place, seven numbers each,
## the joints in "joints"' order and the body last) and each limb's foot ("feet": what the rig has
## it at, "s", "o", "d" or "-" with "e" where it lifted early and "h" where it stepped short, and its
## sole's middle), all to a hundred-thousandth.
static func log_of(w: Dictionary) -> Dictionary:
	var feet: Array = []
	for fr in w["frames"]:
		var row: Array = []
		for l in fr["limbs"]:
			row.append_array([str(l["s"]) + ("e" if bool(l["early"]) else "") + ("h" if bool(l["short"]) else ""), _r((l["mid"] as Vector3).x), _r((l["mid"] as Vector3).y), _r((l["mid"] as Vector3).z)])
		feet.append(row)
	return {"id": w["id"], "seat": w["seat"], "size": w["size"], "widest": w["widest"], "top": w["top"], "step": w["step"], "limbs": w["limbs"], "joints": w["joints"],
		"drive": w["drive"], "pose": w["pose"], "feet": feet}


## A machine walked and read: its walk's head with its scan, and its log written when `logs` asks.
static func read(id: String, db: ContentDB, seat_as: String = "map", logs: bool = false, passes: int = PASSES) -> Dictionary:
	var w := walk(id, db, seat_as, logs, passes)
	if w.is_empty():
		return {}
	var r := scan(w)
	for key in ["id", "seat", "size", "top", "step", "stride", "limbs", "upright", "steps"]:
		r[key] = w[key]
	r["frames"] = (w["frames"] as Array).size()
	if logs:
		DirAccess.make_dir_recursive_absolute("res://build/walk")
		var f := FileAccess.open("res://build/walk/%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify(log_of(w)))
		f.close()
	return r


## A reading as text: a line a limb, the machine's own line, and by stretch and listed where asked.
static func report(r: Dictionary, by_stretch: bool = false, listed: int = 0) -> String:
	var seat_at: Array = r["seat"]
	var steps := bool(r["steps"])
	var out := "%s: size %.1f, %.1f a second, a stride of %.1f, %d frames, seated %s (%.2f across, %.2f along)\n" % [r["id"], float(r["size"]), float(r["top"]), float(r["stride"]), int(r["frames"]), seat_at[0], -float(seat_at[1]), -float(seat_at[2])]
	out += "  %-14s %5s %6s %5s %6s %6s %6s %6s %6s %5s %5s %5s\n" % ["", "falls", "slide", "slid", "turned", "twist", "tilt", "sunk", "snap", "snaps", "step", "early"]
	for i in range((r["feet"] as Array).size()):
		var l: Dictionary = r["feet"][i]
		out += "  %-14s %5d %6.2f %5d %6.1f %6s %6.2f %6.2f %6.1f %5d %5d %5d\n" % [r["limbs"][i], int(l["falls"]), float(l["slide"]) * 100.0, int(l["slid"]), float(l["turned"]),
			("%.1f" % float(l["twist"])) if (r["upright"] as Array)[i] else "-", float(l["tilt"]) * 100.0, float(l["sunk"]) * 100.0, float(l["snap"]), int(l["snaps"]), int(l["step"]), int(l["early"])]
	if steps:
		out += "  it travels on %d at the fewest, %s on its straights: thin %d; aloft %d; fast %.2f" % [int(r["fewest"]), str(int(r["least"])) if int(r["least"]) >= 0 else "-", int(r["thin"]), int(r["aloft"]), float(r["fast"])]
	else:
		out += "  its gait steps no foot: its feet are read where it stands and turns"
	if by_stretch:
		out += "\n  %-14s %6s %6s %5s %6s %6s %6s %5s %5s %5s %5s %5s %6s" % ["by stretch", "frames", "slide", "slid", "turned", "twist", "snap", "snaps", "step", "early", "thin", "aloft", "fast"]
		for k in STRETCHES:
			var s: Dictionary = r["by"][k]
			if int(s["frames"]) > 0:
				out += "\n  %-14s %6d %6.2f %5d %6.1f %6.1f %6.1f %5d %5d %5d %5d %5d %6s" % [k, int(s["frames"]), float(s["slide"]) * 100.0, int(s["slid"]), float(s["turned"]), float(s["twist"]), float(s["snap"]), int(s["snaps"]),
					int(s["step"]), int(s["early"]), int(s["thin"]), int(s["aloft"]), ("%.2f" % float(s["fast"])) if float(s["fast"]) > 0.0 else "-"]
	var limbs: Array = r["limbs"]
	for e in (r["falls"] as Array).slice(0, listed):
		out += "\n    footfall %s frames %d to %d: strays %.2f by frame %d (%s), turns %.1f" % [limbs[int(e[1])], int(e[2]), int(e[3]), float(e[0]) * 100.0, int(e[4]), e[5], float(e[6])]
	for e in (r["snapped"] as Array).slice(0, listed):
		out += "\n    snap %s frame %d (%s): %s %.1f" % [limbs[int(e[1])], int(e[2]), e[3], e[4], float(e[0])]
	for e in (r["stepped"] as Array).slice(0, listed):
		out += "\n    %s %s frame %d (%s)" % [e[2], limbs[int(e[3])], int(e[0]), e[1]]
	return out
