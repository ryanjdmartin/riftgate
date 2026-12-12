class_name Tech
extends Node3D

## One of CARE's ground crew, as the campaign's places show them (Ryan, 12 December: "I wouldn't
## be opposed to low-poly humans, either. Techs with helmets on, so we don't have to deal with
## faces"): a helmet and a visor on a body of a dozen boxes, in the makers' own flat-faced
## nineties geometry, with two joints a limb so a walk bends its knees and a marshal's wands come
## up from the elbow. It stands 1.8 metres (YardKit.TECH_M), faces -z as a Frame does, and is
## moved by its job: standing, walking a route, waving a Frame in, holding it, working at
## something in front of it, crouched at something low. Nothing here is the game's: a tech
## carries no information, so its colours are chosen to be seen and are on no tuner.

const WALK_SPEED := 1.4      # metres a second
const JOG_SPEED := 3.0
const STRIDE := 1.5          # metres its two steps cover, walking
const TURN_RATE := 7.0       # per second: how briskly it turns to where it is going
const EASE := 9.0            # per second: how briskly its joints take a new pose

const KITS := {
	# role: [coveralls, vest, helmet, band]
	"marshal": [Color("39424c"), Color("e6ff2a"), Color("f4f4ee"), Color("ff7a1a")],
	"mechanic": [Color("3f5568"), Color("3f5568"), Color("ffc21a"), Color("d8dde2")],
	"loader": [Color("5a4a3a"), Color("ff7a1a"), Color("ff7a1a"), Color("f4f4ee")],
	"officer": [Color("20262c"), Color("20262c"), Color("2c343c"), Color("60ffb0")],
}

var role := "mechanic"
var job := "stand"            # "stand", "walk", "wave", "halt", "work", "crouch", "talk"
var moving := false           # walking a route now
var speed := WALK_SPEED
var loop := false             # a route walked round and round
var arrived: Callable = Callable()   # called once as a route ends

var _hips: Node3D
var _torso: Node3D
var _arms: Array = []         # [upper, fore] a side, left then right
var _legs: Array = []         # [thigh, shin] a side
var _wands: Array = []
var _wand_mat: StandardMaterial3D
var _route: PackedVector3Array = PackedVector3Array()
var _leg := 0                 # the route's point it walks to
var _then := "stand"          # the job it takes up where the route ends
var _phase := 0.0
var _clock := 0.0
var _face := 0.0              # the yaw it turns to
var _pose: Dictionary = {}    # joint name -> the Vector3 it eases to (radians)
var _now: Dictionary = {}
var _seed := 0.0


static func make(role_arg: String, seed_arg: int = 0) -> Tech:
	var t := Tech.new()
	t.role = role_arg if KITS.has(role_arg) else "mechanic"
	t._seed = float(seed_arg % 97) * 0.61
	t._build()
	return t


func _build() -> void:
	var kit: Array = KITS[role]
	var cloth := YardKit.flat(kit[0])
	var vest := YardKit.flat(kit[1])
	var shell := YardKit.flat(kit[2], 0.4)
	var band := YardKit.glow(kit[3], 0.9) if role != "mechanic" else YardKit.flat(kit[3])
	var boot := YardKit.flat(Color("15181b"))
	var visor := YardKit.flat(Color("0a0d12"), 0.1, 0.6)
	_hips = Node3D.new()
	_hips.position = Vector3(0.0, 0.9, 0.0)
	add_child(_hips)
	_torso = Node3D.new()
	_hips.add_child(_torso)
	var body := YardKit.Batch.new()
	body.box(Vector3(0.36, 0.2, 0.22), Vector3(0.0, 0.08, 0.0), cloth)             # the hips
	body.box(Vector3(0.44, 0.42, 0.26), Vector3(0.0, 0.38, 0.0), vest)             # the chest
	body.box(Vector3(0.46, 0.05, 0.28), Vector3(0.0, 0.3, 0.0), band)              # its bands
	body.box(Vector3(0.46, 0.05, 0.28), Vector3(0.0, 0.46, 0.0), band)
	body.box(Vector3(0.12, 0.08, 0.12), Vector3(0.0, 0.62, 0.0), cloth)            # the neck
	body.ball(0.17, Vector3(0.0, 0.77, 0.0), shell, Vector3(1.0, 0.95, 1.1))       # the helmet
	body.box(Vector3(0.3, 0.03, 0.36), Vector3(0.0, 0.73, -0.02), shell)           # its brim
	body.box(Vector3(0.24, 0.1, 0.06), Vector3(0.0, 0.72, -0.16), visor)           # the visor
	body.box(Vector3(0.07, 0.11, 0.1), Vector3(0.18, 0.72, 0.0), boot)             # the ear defenders
	body.box(Vector3(0.07, 0.11, 0.1), Vector3(-0.18, 0.72, 0.0), boot)
	if role == "marshal" or role == "officer":
		body.box(Vector3(0.26, 0.3, 0.1), Vector3(0.0, 0.4, 0.17), boot)           # a radio pack
		body.box(Vector3(0.015, 0.34, 0.015), Vector3(0.1, 0.72, 0.2), boot)       # and its aerial
	body.build(_torso)
	_wand_mat = YardKit.own(YardKit.glow(Color("ff5a10"), 3.2))
	for side in [-1.0, 1.0]:
		var upper := Node3D.new()
		upper.position = Vector3(side * 0.28, 0.54, 0.0)
		_torso.add_child(upper)
		YardKit.part(upper, YardKit.box_mesh(Vector3(0.12, 0.34, 0.13)), vest if role == "marshal" else cloth, Vector3(0.0, -0.15, 0.0))
		var fore := Node3D.new()
		fore.position = Vector3(0.0, -0.32, 0.0)
		upper.add_child(fore)
		YardKit.part(fore, YardKit.box_mesh(Vector3(0.1, 0.3, 0.11)), cloth, Vector3(0.0, -0.14, 0.0))
		YardKit.part(fore, YardKit.box_mesh(Vector3(0.11, 0.1, 0.12)), boot, Vector3(0.0, -0.33, 0.0))   # the glove
		_arms.append([upper, fore])
		if role == "marshal":
			var wand := YardKit.part(fore, YardKit.box_mesh(Vector3(0.06, 0.5, 0.06)), _wand_mat, Vector3(0.0, -0.62, 0.0), false)
			_wands.append(wand)
		var thigh := Node3D.new()
		thigh.position = Vector3(side * 0.11, 0.0, 0.0)
		_hips.add_child(thigh)
		YardKit.part(thigh, YardKit.box_mesh(Vector3(0.17, 0.46, 0.19)), cloth, Vector3(0.0, -0.22, 0.0))
		var shin := Node3D.new()
		shin.position = Vector3(0.0, -0.45, 0.0)
		thigh.add_child(shin)
		YardKit.part(shin, YardKit.box_mesh(Vector3(0.15, 0.38, 0.17)), cloth, Vector3(0.0, -0.19, 0.0))
		YardKit.part(shin, YardKit.box_mesh(Vector3(0.17, 0.1, 0.3)), boot, Vector3(0.0, -0.4, -0.05))
		_legs.append([thigh, shin])
	_face = rotation.y


## Stand and take up `job_arg` here, turned to `yaw` (radians) when one is given.
func stand(job_arg: String = "stand", yaw: float = NAN) -> void:
	moving = false
	job = job_arg
	_route = PackedVector3Array()
	if not is_nan(yaw):
		_face = yaw


## Walk `route` from where it stands, then take up `then`; `loop_arg` walks it round for good.
func walk(route: Array, then: String = "stand", pace: float = WALK_SPEED, loop_arg: bool = false) -> void:
	_route = PackedVector3Array(route)
	_leg = 0
	_then = then
	speed = pace
	loop = loop_arg
	moving = not _route.is_empty()
	if moving:
		job = "walk"


## Turn to look at a place.
func face(at: Vector3) -> void:
	var d := at - position
	if Vector2(d.x, d.z).length_squared() > 1e-4:
		_face = atan2(-d.x, -d.z)


func tick(delta: float) -> void:
	_clock += delta
	if moving:
		_step(delta)
	rotation.y = lerp_angle(rotation.y, _face, 1.0 - exp(-delta * TURN_RATE))
	_set_pose()
	var k := 1.0 - exp(-delta * EASE)
	for name in _pose.keys():
		var to: Vector3 = _pose[name]
		var at: Vector3 = _now.get(name, to)
		at = at.lerp(to, k)
		_now[name] = at
	_apply()
	for w in _wands:
		(w as MeshInstance3D).visible = job == "wave" or job == "halt"
	if not _wands.is_empty():
		_wand_mat.emission_energy_multiplier = 3.2 if job != "halt" else 2.2 + 2.0 * absf(sin(_clock * 9.0))


func _step(delta: float) -> void:
	var to := _route[_leg]
	var d := Vector3(to.x - position.x, 0.0, to.z - position.z)
	var go := speed * delta
	if d.length() <= go:
		position = Vector3(to.x, position.y, to.z)
		_leg += 1
		if _leg >= _route.size():
			if loop:
				_leg = 0
			else:
				moving = false
				job = _then
				if arrived.is_valid():
					var done := arrived
					arrived = Callable()
					done.call()
		return
	position += d.normalized() * go
	_face = atan2(-d.x, -d.z)
	_phase += go / STRIDE * TAU


## The pose its job asks for now, joint by joint: "hips" (its height, its lean, its turn), "torso",
## an arm's upper and fore and a leg's thigh and shin by side (0 left, 1 right). Angles in radians:
## a limb's x swings it ahead, an arm's z out to its side.
func _set_pose() -> void:
	var t := _clock + _seed
	var p := {"hips": Vector3(0.9, 0.0, 0.0), "torso": Vector3.ZERO,
		"upper0": Vector3(0.0, 0.0, -0.08), "upper1": Vector3(0.0, 0.0, 0.08), "fore0": Vector3(0.15, 0.0, 0.0), "fore1": Vector3(0.15, 0.0, 0.0),
		"thigh0": Vector3.ZERO, "thigh1": Vector3.ZERO, "shin0": Vector3.ZERO, "shin1": Vector3.ZERO}
	match job:
		"walk":
			var s := sin(_phase)
			var c := cos(_phase)
			var reach := 0.5 if speed <= WALK_SPEED * 1.2 else 0.85
			p["hips"] = Vector3(0.9 + absf(c) * 0.03 - 0.02, 0.06 if speed > WALK_SPEED * 1.2 else 0.0, 0.0)
			p["thigh0"] = Vector3(s * reach, 0.0, 0.0)
			p["thigh1"] = Vector3(-s * reach, 0.0, 0.0)
			p["shin0"] = Vector3(-maxf(0.0, c) * reach * 1.7, 0.0, 0.0)
			p["shin1"] = Vector3(-maxf(0.0, -c) * reach * 1.7, 0.0, 0.0)
			p["upper0"] = Vector3(-s * reach * 0.8, 0.0, -0.08)
			p["upper1"] = Vector3(s * reach * 0.8, 0.0, 0.08)
			p["fore0"] = Vector3(0.3 + maxf(0.0, -s) * 0.4, 0.0, 0.0)
			p["fore1"] = Vector3(0.3 + maxf(0.0, s) * 0.4, 0.0, 0.0)
		"wave":
			# Come ahead: both arms out, the wands swept up from the elbow and back, again and again.
			var up := 0.95 + 0.75 * sin(t * 5.2)
			p["upper0"] = Vector3(0.0, 0.0, -1.45)
			p["upper1"] = Vector3(0.0, 0.0, 1.45)
			p["fore0"] = Vector3(0.0, 0.0, -up)
			p["fore1"] = Vector3(0.0, 0.0, up)
		"halt":
			# Stop: the wands crossed over the helmet, held.
			p["upper0"] = Vector3(0.0, 0.0, -2.55)
			p["upper1"] = Vector3(0.0, 0.0, 2.55)
			p["fore0"] = Vector3(0.0, 0.0, -1.3)
			p["fore1"] = Vector3(0.0, 0.0, 1.3)
		"work":
			# At something in front of it at chest height: one arm up to it and working, the other steadying.
			var turn := sin(t * 6.0) * 0.25
			p["torso"] = Vector3(0.12, 0.0, 0.0)
			p["upper1"] = Vector3(1.25 + turn * 0.3, 0.0, 0.1)
			p["fore1"] = Vector3(0.5 + turn, 0.0, 0.0)
			p["upper0"] = Vector3(0.9, 0.0, -0.15)
			p["fore0"] = Vector3(0.7, 0.0, 0.0)
		"crouch":
			# Down at something low: a knee on the ground, both hands in it.
			var fuss := sin(t * 4.0) * 0.2
			p["hips"] = Vector3(0.5, 0.35, 0.0)
			p["thigh0"] = Vector3(1.5, 0.0, 0.0)
			p["shin0"] = Vector3(-1.6, 0.0, 0.0)
			p["thigh1"] = Vector3(0.2, 0.0, 0.0)
			p["shin1"] = Vector3(-1.75, 0.0, 0.0)
			p["upper0"] = Vector3(0.9 + fuss * 0.3, 0.0, -0.1)
			p["upper1"] = Vector3(0.8 - fuss * 0.3, 0.0, 0.1)
			p["fore0"] = Vector3(0.6 + fuss, 0.0, 0.0)
			p["fore1"] = Vector3(0.7 - fuss, 0.0, 0.0)
		"talk":
			# At ease with someone: a hand up now and then, the weight shifting.
			var say := maxf(0.0, sin(t * 0.9)) * (0.5 + 0.5 * sin(t * 4.3))
			p["torso"] = Vector3(0.0, sin(t * 0.6) * 0.12, 0.0)
			p["upper1"] = Vector3(0.5 * say, 0.0, 0.12)
			p["fore1"] = Vector3(0.3 + 1.4 * say, 0.0, 0.0)
			p["upper0"] = Vector3(-0.1, 0.0, -0.3)
			p["fore0"] = Vector3(0.9, 0.0, 0.5)
		_:
			# Standing: breathing, the weight on one leg and then the other.
			p["torso"] = Vector3(0.0, sin(t * 0.5) * 0.08, sin(t * 0.37) * 0.02)
			p["upper0"] = Vector3(sin(t * 0.8) * 0.04, 0.0, -0.1)
			p["upper1"] = Vector3(-sin(t * 0.8) * 0.04, 0.0, 0.1)
	_pose = p


func _apply() -> void:
	var hips: Vector3 = _now.get("hips", Vector3(0.9, 0.0, 0.0))
	_hips.position.y = hips.x
	_hips.rotation.x = -hips.y
	var torso: Vector3 = _now.get("torso", Vector3.ZERO)
	_torso.rotation = Vector3(-torso.x, torso.y, torso.z)
	for side in range(2):
		var upper: Vector3 = _now.get("upper%d" % side, Vector3.ZERO)
		var fore: Vector3 = _now.get("fore%d" % side, Vector3.ZERO)
		(_arms[side][0] as Node3D).rotation = Vector3(upper.x, upper.y, upper.z)
		(_arms[side][1] as Node3D).rotation = Vector3(fore.x, fore.y, fore.z)
		var thigh: Vector3 = _now.get("thigh%d" % side, Vector3.ZERO)
		var shin: Vector3 = _now.get("shin%d" % side, Vector3.ZERO)
		(_legs[side][0] as Node3D).rotation = Vector3(thigh.x, 0.0, 0.0)
		(_legs[side][1] as Node3D).rotation = Vector3(shin.x, 0.0, 0.0)
