class_name Tech
extends Node3D

## One of CARE's ground crew, as the campaign's places show them (Ryan, 12 December: "I wouldn't
## be opposed to low-poly humans, either. Techs with helmets on, so we don't have to deal with
## faces"; 13 December: "humans can be a little less low-poly. Our machines aren't that low-res",
## the Macaque his measure): a figure of shaped pieces in the makers' own flat-faced geometry,
## sized to stand beside a newer Frame and be looked at close. Its limbs taper, its hands have
## thumbs, its boots have soles; it wears a helmet, goggles, a respirator and gloves, so there is
## no face and no skin to draw, and its kit is its role's: a marshal's jacket, wands and radio, a
## mechanic's harness, tool pouch and lamp, a loader's vest and brace, an officer's slate. It
## stands 1.8 metres (YardKit.TECH_M), faces -z as a Frame does, has two joints a limb, an ankle
## and a neck, and is moved by its job. Nothing here is the game's: a tech carries no information,
## so its colours are chosen to be seen and are on no tuner.

const WALK_SPEED := 1.4      # metres a second
const BRISK_SPEED := 1.9     # with somewhere to be
const JOG_SPEED := 3.0
const STRIDE := 1.5          # metres its two steps cover, walking,
const JOG_STRIDE := 2.3      # and at a jog: its legs reach further, they do not only go quicker
const TURN_RATE := 7.0       # per second: how briskly it turns to where it is going
const REJOIN := 3.0          # metres it takes to come back onto its line from where it has gone round something
const ROUND := 1.0           # and no further than this off a corner of its route as it goes round somebody there, it has turned it
const EASE := 9.0            # per second: how briskly its joints take a new pose

const HIP := 0.9             # metres its hip joints stand over the ground
const HIP_SPAN := 0.1        # a hip joint from the middle
const KNEE := 0.45           # a thigh's length
const ANKLE := 0.38          # a shin's, knee to ankle; the sole lies SOLE under it
const SOLE := 0.07
const SHOULDER := Vector3(0.235, 0.535, 0.0)   # a shoulder from the hips' middle
const ELBOW := 0.3           # an upper arm's length
const NECK := 0.62           # the head's joint over the hips

const JOBS := ["stand", "walk", "wave", "halt", "work", "crouch", "talk", "sit", "point", "lean", "slate"]

const KITS := {
	# role: [coveralls, jacket or vest, helmet, band, gloves]
	"marshal": [Color("39424c"), Color("e6ff2a"), Color("f4f4ee"), Color("ff7a1a"), Color("e6ff2a")],
	"mechanic": [Color("3f5568"), Color("3f5568"), Color("ffc21a"), Color("d8dde2"), Color("b08a4e")],
	"loader": [Color("5a4a3a"), Color("ff7a1a"), Color("ff7a1a"), Color("f4f4ee"), Color("3a3f45")],
	"officer": [Color("232a31"), Color("232a31"), Color("2f3841"), Color("60ffb0"), Color("15181b")],
}

static var _casts: Dictionary = {}   # role -> {part: ArrayMesh}, sculpted once and worn by every tech of the role

var role := "mechanic"
var job := "stand"            # one of JOBS
var moving := false           # walking a route now
var speed := WALK_SPEED
var loop := false             # a route walked round and round
var carrying := false         # a loader with a crate in its arms, standing or walking
var held := false             # waiting where it stands for something to pass, its route kept
var aside := Vector3.ZERO     # the way it goes round whoever or whatever is before it, along the ground: nothing where it goes `onward`
var side := 0                 # the side it is going round that on, kept to until its way is clear: 1 or -1, 0 where it goes `onward`
var arrived: Callable = Callable()   # called once as a route ends

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arms: Array = []         # [upper, fore] a side, left then right
var _legs: Array = []         # [thigh, shin, foot] a side
var _props: Array = []        # [node, the jobs it shows in, true where it shows in every other job instead]
var _crate: Node3D = null
var _wand_mat: StandardMaterial3D = null
var _route: PackedVector3Array = PackedVector3Array()
var _leg := 0                 # the route's point it walks to,
var _from := Vector3.ZERO     # and where it set out for that point from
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
	t._build(seed_arg)
	return t


func _build(seed_arg: int) -> void:
	if not _casts.has(role):
		_casts[role] = _sculpt(role)
	var parts: Dictionary = _casts[role]
	_hips = Node3D.new()
	_hips.position = Vector3(0.0, HIP, 0.0)
	add_child(_hips)
	_hang(_hips, parts["hips"])
	_torso = Node3D.new()
	_hips.add_child(_torso)
	_hang(_torso, parts["torso"])
	_head = Node3D.new()
	_head.position = Vector3(0.0, NECK, 0.0)
	_torso.add_child(_head)
	_hang(_head, parts["head"])
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var upper := Node3D.new()
		upper.position = Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)
		_torso.add_child(upper)
		_hang(upper, parts["upper%d" % i])
		var fore := Node3D.new()
		fore.position = Vector3(0.0, -ELBOW, 0.0)
		upper.add_child(fore)
		_hang(fore, parts["fore%d" % i])
		_arms.append([upper, fore])
		var thigh := Node3D.new()
		thigh.position = Vector3(side * HIP_SPAN, 0.0, 0.0)
		_hips.add_child(thigh)
		_hang(thigh, parts["thigh%d" % i])
		var shin := Node3D.new()
		shin.position = Vector3(0.0, -KNEE, 0.0)
		thigh.add_child(shin)
		_hang(shin, parts["shin%d" % i])
		var foot := Node3D.new()
		foot.position = Vector3(0.0, -ANKLE, 0.0)
		shin.add_child(foot)
		_hang(foot, parts["foot"])
		_legs.append([thigh, shin, foot])
	match role:
		"marshal":
			_wand_mat = YardKit.own(YardKit.glow(Color("ff5a10"), 3.2))
			for arm in _arms:
				var wand := _hang(arm[1], parts["wand"], false)
				wand.set_surface_override_material(1, _wand_mat)   # its cone, lit; its grip is its own paint
				_props.append([wand, ["wave", "halt"], false])
			_props.append([_hang(_hips, parts["holster"]), ["wave", "halt"], true])
		"mechanic":
			_props.append([_hang(_arms[1][1], parts["wrench"]), ["work", "crouch"], false])
		"officer":
			_props.append([_hang(_arms[0][1], parts["slate"]), ["lean", "point"], true])
		"loader":
			_crate = _hang(_torso, parts["crate"])
			_crate.visible = false
	# No two of a crew are one size: a little taller or shorter, broader or slighter, by its seed.
	var tall := 0.955 + 0.085 * fposmod(float(seed_arg) * 0.377, 1.0)
	var broad := 0.95 + 0.11 * fposmod(float(seed_arg) * 0.613, 1.0)
	scale = Vector3(broad, tall, broad)
	_face = rotation.y


func _hang(parent: Node, mesh: Mesh, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- its shape

## A role's colours by what wears them.
static func _palette(role_arg: String) -> Dictionary:
	var kit: Array = KITS[role_arg]
	var cloth: Color = kit[0]
	var vest: Color = kit[1]
	var glove: Color = kit[4]
	return {
		"cloth": cloth, "seam": cloth.darkened(0.24), "flap": cloth.darkened(0.38),
		"vest": vest, "vest_seam": vest.darkened(0.16), "vest_flap": vest.darkened(0.3),
		"sleeve": vest if role_arg == "marshal" else cloth,
		"shell": kit[2], "band": kit[3], "glove": glove, "grip": glove.darkened(0.42),
		"web": Color("1d2023"), "case": Color("1c2024"), "plate": Color("343a41"),
		"boot": Color("1e2125"), "toe": Color("30353c"), "sole": Color("0b0c0e"),
		"hood": Color("1a1d21"), "mask": Color("5a626a"), "puck": Color("8b939b"), "glass": Color("0a0d12"),
		"steel": Color("a4acb4"), "pad": Color("23272c"), "cap": Color("4a5058"),
	}


## Every part of a role's figure, each in its joint's own space: the hips and all they carry at the
## hip joints' height, a limb's piece hanging from its joint down its own -y.
static func _sculpt(role_arg: String) -> Dictionary:
	var k := _palette(role_arg)
	var out := {
		"hips": _sculpt_hips(role_arg, k),
		"torso": _sculpt_torso(role_arg, k),
		"head": _sculpt_head(role_arg, k),
		"foot": _sculpt_foot(k),
	}
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		out["upper%d" % i] = _sculpt_upper(role_arg, k, side)
		out["fore%d" % i] = _sculpt_fore(role_arg, k, side)
		out["thigh%d" % i] = _sculpt_thigh(k, side)
		out["shin%d" % i] = _sculpt_shin(role_arg, k)
	match role_arg:
		"marshal":
			out["wand"] = _sculpt_wand(k)
			out["holster"] = _sculpt_holster(k)
		"mechanic":
			out["wrench"] = _sculpt_wrench(k)
		"officer":
			out["slate"] = _sculpt_slate(k)
		"loader":
			out["crate"] = _sculpt_crate()
	return out


static func _sculpt_hips(role_arg: String, k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[-0.1, 0.105, 0.09], [-0.03, 0.158, 0.106], [0.05, 0.162, 0.108], [0.095, 0.155, 0.104]], 8, Vector3.ZERO, k["cloth"], Vector3.ZERO, 0.8)
	c.lathe([[0.048, 0.167, 0.113], [0.09, 0.165, 0.111]], 8, Vector3.ZERO, k["web"], Vector3.ZERO, 0.8)   # the belt
	c.box(Vector3(0.046, 0.038, 0.012), Vector3(0.0, 0.069, -0.111), k["steel"])                             # and its buckle
	c.box(Vector3(0.07, 0.07, 0.01), Vector3(-0.07, -0.005, 0.103), k["seam"])                                # the seat's pockets
	c.box(Vector3(0.07, 0.07, 0.01), Vector3(0.07, -0.005, 0.103), k["seam"])
	match role_arg:
		"mechanic":
			c.box(Vector3(0.05, 0.12, 0.095), Vector3(-0.186, -0.005, 0.0), Color("7a5a34"), Vector3.ZERO, Vector2(0.056, 0.1))   # the tool pouch
			c.tube(0.011, 0.011, 0.075, 6, Vector3(-0.188, 0.088, -0.024), Color("c8281e"))                  # two drivers' handles in it
			c.tube(0.011, 0.011, 0.06, 6, Vector3(-0.188, 0.08, 0.004), Color("f0c020"))
			c.box(Vector3(0.008, 0.07, 0.022), Vector3(-0.188, 0.085, 0.03), k["steel"])                     # and a pair of pliers
			c.box(Vector3(0.018, 0.21, 0.024), Vector3(0.182, -0.075, 0.0), Color("9c7a4a"))                 # a hammer in its loop
			c.box(Vector3(0.032, 0.036, 0.09), Vector3(0.182, 0.045, 0.0), k["steel"])
			c.box(Vector3(0.024, 0.03, 0.03), Vector3(0.172, 0.06, 0.0), k["web"])
			c.box(Vector3(0.066, 0.12, 0.012), Vector3(0.072, -0.03, 0.113), Color("b02a20"), Vector3(0.1, 0.0, 0.06))   # a rag from the seat's pocket
		"marshal":
			c.box(Vector3(0.045, 0.095, 0.075), Vector3(0.186, 0.005, 0.0), k["case"])                        # the radio's spare cell
			c.box(Vector3(0.05, 0.02, 0.08), Vector3(0.186, 0.05, 0.0), k["plate"])
			c.box(Vector3(0.04, 0.08, 0.06), Vector3(-0.184, 0.0, 0.01), k["plate"])                         # a pouch of chocks' tags
		"loader":
			c.tube(0.034, 0.034, 0.14, 8, Vector3(-0.1, -0.01, 0.137), Color("c4d0da"))                      # a water bottle at its back
			c.tube(0.022, 0.018, 0.03, 8, Vector3(-0.1, 0.075, 0.137), k["web"])
			c.box(Vector3(0.04, 0.075, 0.06), Vector3(0.184, 0.0, 0.0), k["plate"])                          # a blade's pouch
			c.box(Vector3(0.012, 0.09, 0.07), Vector3(0.12, -0.03, 0.114), k["glove"])                        # spare gloves through the belt
		"officer":
			c.box(Vector3(0.04, 0.085, 0.07), Vector3(0.184, 0.0, 0.0), k["case"])                           # a key case
			c.finish = YardKit.Cast.BRIGHT
			c.box(Vector3(0.006, 0.012, 0.03), Vector3(0.206, 0.02, 0.0), k["band"])
			c.finish = YardKit.Cast.MATTE
	return c.mesh()


static func _sculpt_torso(role_arg: String, k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	var body: Color = k["vest"]
	var banded := role_arg == "marshal" or role_arg == "loader"
	c.lathe([[0.05, 0.154, 0.102], [0.2, 0.154, 0.103]], 8, Vector3.ZERO, k["cloth"], Vector3.ZERO, 0.8)     # the waist
	c.lathe([[0.15, 0.158, 0.112], [0.3, 0.168, 0.114], [0.43, 0.188, 0.118], [0.52, 0.19, 0.116], [0.578, 0.158, 0.098], [0.602, 0.08, 0.072]],
		8, Vector3.ZERO, [body, body, body, body, k["seam"]], Vector3.ZERO, 0.8)                                # the chest, to the shoulders
	c.lathe([[0.585, 0.084, 0.08], [0.64, 0.07, 0.07]], 8, Vector3.ZERO, k["seam"])                           # the collar
	c.box(Vector3(0.014, 0.37, 0.012), Vector3(0.0, 0.345, -0.108), k["vest_flap"])                           # the front's fastening
	for x in [-0.064, 0.064]:
		c.box(Vector3(0.082, 0.07, 0.014), Vector3(x, 0.21, -0.112), k["vest_seam"])                          # the lower pockets
		c.box(Vector3(0.086, 0.022, 0.018), Vector3(x, 0.24, -0.112), k["vest_flap"])
	if banded:
		# A reflective band twice round, and a brace over each shoulder, front and back.
		c.finish = YardKit.Cast.BRIGHT
		c.lathe([[0.255, 0.168, 0.1175], [0.29, 0.171, 0.118]], 8, Vector3.ZERO, k["band"], Vector3.ZERO, 0.8)
		c.lathe([[0.4, 0.1875, 0.1212], [0.435, 0.1922, 0.122]], 8, Vector3.ZERO, k["band"], Vector3.ZERO, 0.8)
		for x in [-0.082, 0.082]:
			c.box(Vector3(0.032, 0.125, 0.008), Vector3(x, 0.497, -0.1165), k["band"])
			c.box(Vector3(0.032, 0.125, 0.008), Vector3(x, 0.497, 0.1165), k["band"])
		c.finish = YardKit.Cast.MATTE
	match role_arg:
		"marshal":
			_radio_handset(c, k)
			_name_tape(c, k, false)
			_radio_pack(c, k)
		"loader":
			c.lathe([[0.06, 0.162, 0.11], [0.2, 0.164, 0.115]], 8, Vector3.ZERO, k["web"], Vector3.ZERO, 0.8)   # the back brace, round the waist
			c.box(Vector3(0.11, 0.1, 0.012), Vector3(0.0, 0.13, -0.112), k["plate"])
			c.box(Vector3(0.14, 0.11, 0.012), Vector3(0.0, 0.13, 0.112), k["plate"])
			_name_tape(c, k, false)
		"mechanic":
			# A harness: two straps over the shoulders and one across the chest, crossed behind.
			for x in [-0.05, 0.05]:
				c.box(Vector3(0.032, 0.4, 0.01), Vector3(x, 0.37, -0.116), k["web"])
			c.box(Vector3(0.2, 0.03, 0.01), Vector3(0.0, 0.41, -0.119), k["web"])
			c.box(Vector3(0.042, 0.036, 0.012), Vector3(0.0, 0.41, -0.123), k["steel"])
			for lean in [-0.36, 0.36]:
				c.box(Vector3(0.034, 0.44, 0.01), Vector3(0.0, 0.36, 0.117), k["web"], Vector3(0.0, 0.0, lean))
			c.box(Vector3(0.044, 0.044, 0.012), Vector3(0.0, 0.36, 0.124), k["steel"])
			c.box(Vector3(0.13, 0.05, 0.006), Vector3(0.0, 0.535, 0.108), k["band"])                          # the shop's name across the shoulders
		"officer":
			_radio_handset(c, k)
			_name_tape(c, k, true)
			_radio_pack(c, k)
			for x in [-0.15, 0.15]:
				c.box(Vector3(0.075, 0.01, 0.05), Vector3(x, 0.577, 0.0), k["plate"], Vector3(0.0, 0.0, -signf(x) * 0.5))   # the shoulder boards
			c.finish = YardKit.Cast.BRIGHT
			for x in [-0.15, 0.15]:
				c.box(Vector3(0.03, 0.006, 0.036), Vector3(x, 0.584, 0.0), k["band"], Vector3(0.0, 0.0, -signf(x) * 0.5))
			c.finish = YardKit.Cast.MATTE
	return c.mesh()


## A handset clipped high on the left of the chest, its lamp lit.
static func _radio_handset(c: YardKit.Cast, k: Dictionary) -> void:
	c.box(Vector3(0.036, 0.078, 0.026), Vector3(-0.068, 0.445, -0.126), k["case"])
	c.box(Vector3(0.008, 0.045, 0.008), Vector3(-0.057, 0.505, -0.128), k["case"])
	c.box(Vector3(0.024, 0.03, 0.006), Vector3(-0.068, 0.432, -0.141), k["plate"])
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.008, 0.008, 0.006), Vector3(-0.076, 0.472, -0.141), Color("58ff70"))
	c.finish = YardKit.Cast.MATTE


## A name's tape on the right of the chest; an officer's has its rank's bars under it.
static func _name_tape(c: YardKit.Cast, k: Dictionary, ranked: bool) -> void:
	c.box(Vector3(0.062, 0.02, 0.006), Vector3(0.066, 0.462, -0.115), Color("d9dcd6"))
	if ranked:
		c.finish = YardKit.Cast.BRIGHT
		for i in range(3):
			c.box(Vector3(0.014, 0.022, 0.006), Vector3(0.046 + i * 0.02, 0.428, -0.115), k["band"])
		c.finish = YardKit.Cast.MATTE


## The set on the back: its case, its plate and lamp, and an aerial past the helmet with a light at its tip.
static func _radio_pack(c: YardKit.Cast, k: Dictionary) -> void:
	c.box(Vector3(0.2, 0.25, 0.07), Vector3(0.0, 0.4, 0.152), k["case"], Vector3.ZERO, Vector2(0.17, 0.055))
	c.box(Vector3(0.12, 0.075, 0.008), Vector3(0.0, 0.42, 0.189), k["plate"])
	c.box(Vector3(0.022, 0.05, 0.022), Vector3(-0.07, 0.545, 0.16), k["plate"])
	c.box(Vector3(0.012, 0.44, 0.012), Vector3(0.075, 0.72, 0.165), k["case"])
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.014, 0.014, 0.006), Vector3(0.062, 0.49, 0.186), Color("ffb020"))
	c.box(Vector3(0.018, 0.022, 0.018), Vector3(0.075, 0.951, 0.165), Color("ff3a24"))
	c.finish = YardKit.Cast.MATTE


## The head in the neck joint's space: a hood under everything, a respirator and goggles where a
## face would be, the helmet over them, and what the role hangs on it.
static func _sculpt_head(role_arg: String, k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[-0.03, 0.058, 0.062], [0.05, 0.055, 0.06]], 8, Vector3.ZERO, k["hood"])                        # the neck
	c.lathe([[0.03, 0.06, 0.07, 0.0, -0.005], [0.075, 0.074, 0.088, 0.0, -0.008], [0.13, 0.08, 0.095, 0.0, -0.004], [0.19, 0.078, 0.093]], 8, Vector3.ZERO, k["hood"])
	# The respirator: a cup over the nose and mouth, a filter on each cheek.
	c.box(Vector3(0.078, 0.058, 0.044), Vector3(0.0, 0.068, -0.094), k["mask"], Vector3.ZERO, Vector2(0.058, 0.03))
	c.box(Vector3(0.03, 0.014, 0.012), Vector3(0.0, 0.058, -0.118), k["pad"])
	for x in [-0.052, 0.052]:
		c.tube(0.025, 0.025, 0.024, 8, Vector3(x, 0.06, -0.088), k["puck"], Vector3(PI * 0.5, -signf(x) * 0.75, 0.0))
		c.tube(0.016, 0.016, 0.028, 8, Vector3(x, 0.06, -0.088), k["pad"], Vector3(PI * 0.5, -signf(x) * 0.75, 0.0))
	c.lathe([[0.062, 0.079, 0.094, 0.0, -0.004], [0.078, 0.079, 0.094, 0.0, -0.004]], 8, Vector3.ZERO, k["pad"])   # its strap
	# The goggles: a frame, and three panes of dark glass round the front.
	c.box(Vector3(0.13, 0.062, 0.014), Vector3(0.0, 0.135, -0.089), k["pad"])
	for x in [-0.079, 0.079]:
		c.box(Vector3(0.07, 0.058, 0.014), Vector3(x, 0.135, -0.06), k["pad"], Vector3(0.0, -signf(x) * 0.95, 0.0))
	c.lathe([[0.124, 0.083, 0.098, 0.0, -0.004], [0.146, 0.083, 0.098, 0.0, -0.004]], 8, Vector3.ZERO, k["web"])
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(0.118, 0.05, 0.014), Vector3(0.0, 0.135, -0.097), k["glass"])
	for x in [-0.083, 0.083]:
		c.box(Vector3(0.06, 0.046, 0.014), Vector3(x, 0.135, -0.066), k["glass"], Vector3(0.0, -signf(x) * 0.95, 0.0))
	c.finish = YardKit.Cast.MATTE
	# The helmet: its shell, a stripe round its rim, a peak, a ridge over its crown.
	var back := 0.004
	c.lathe([[0.158, 0.112, 0.128, 0.0, back], [0.2, 0.116, 0.132, 0.0, back], [0.24, 0.106, 0.122, 0.0, back], [0.268, 0.08, 0.094, 0.0, back],
		[0.284, 0.042, 0.05, 0.0, back], [0.29, 0.0, 0.0, 0.0, back]], 12, Vector3.ZERO, k["shell"])
	c.lathe([[0.156, 0.1175, 0.1335, 0.0, back], [0.178, 0.1185, 0.1345, 0.0, back]], 12, Vector3.ZERO, k["band"])
	c.box(Vector3(0.16, 0.012, 0.075), Vector3(0.0, 0.16, -0.152), k["shell"], Vector3(-0.16, 0.0, 0.0))
	c.box(Vector3(0.028, 0.014, 0.11), Vector3(0.0, 0.289, back), k["shell"])
	c.box(Vector3(0.028, 0.014, 0.075), Vector3(0.0, 0.268, -0.078), k["shell"], Vector3(-0.52, 0.0, 0.0))
	c.box(Vector3(0.028, 0.014, 0.075), Vector3(0.0, 0.268, 0.086), k["shell"], Vector3(0.52, 0.0, 0.0))
	for x in [-1.0, 1.0]:
		# An ear defender a side: its cup, its cap in the role's colour, the arm that clips it to the shell.
		c.lathe([[-0.024, 0.05, 0.04], [0.0, 0.056, 0.046], [0.024, 0.044, 0.036]], 8, Vector3(x * 0.118, 0.112, 0.012), k["case"], Vector3(0.0, 0.0, PI * 0.5))
		c.tube(0.028, 0.028, 0.008, 8, Vector3(x * 0.145, 0.112, 0.012), k["band"], Vector3(0.0, 0.0, PI * 0.5))
		c.box(Vector3(0.012, 0.055, 0.016), Vector3(x * 0.124, 0.168, 0.012), k["steel"])
		c.box(Vector3(0.005, 0.036, 0.05), Vector3(x * 0.1105, 0.212, 0.01), k["band"])                       # the role's block on the shell's side
	match role_arg:
		"marshal", "officer":
			# A microphone on a boom from the left cup round to the mouth.
			c.box(Vector3(0.008, 0.008, 0.134), Vector3(-0.082, 0.088, -0.055), k["case"], Vector3(0.18, -0.58, 0.0))
			c.box(Vector3(0.022, 0.022, 0.026), Vector3(-0.046, 0.076, -0.112), k["web"])
			if role_arg == "officer":
				c.finish = YardKit.Cast.BRIGHT
				c.box(Vector3(0.1, 0.006, 0.004), Vector3(0.0, 0.152, -0.1055), k["band"])                    # the line a display throws across its glass
				c.box(Vector3(0.05, 0.012, 0.004), Vector3(0.0, 0.203, -0.1245), k["band"])
				c.finish = YardKit.Cast.MATTE
		"mechanic":
			# A lamp at the brow on a strap round the shell.
			c.lathe([[0.196, 0.119, 0.135, 0.0, back], [0.212, 0.118, 0.134, 0.0, back]], 12, Vector3.ZERO, k["web"])
			c.box(Vector3(0.046, 0.036, 0.03), Vector3(0.0, 0.212, -0.132), k["case"])
			c.finish = YardKit.Cast.BRIGHT
			c.box(Vector3(0.032, 0.024, 0.006), Vector3(0.0, 0.212, -0.149), Color("fff2c8"))
			c.finish = YardKit.Cast.MATTE
		"loader":
			c.box(Vector3(0.07, 0.04, 0.005), Vector3(0.0, 0.208, 0.1335), k["band"])                         # its number's plate behind
	return c.mesh()


static func _sculpt_upper(role_arg: String, k: Dictionary, side: float) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[-0.31, 0.055, 0.059], [-0.2, 0.062, 0.067], [-0.05, 0.074, 0.078], [0.012, 0.076, 0.08], [0.048, 0.056, 0.06], [0.064, 0.0, 0.0]], 8, Vector3.ZERO, k["sleeve"])
	c.box(Vector3(0.006, 0.055, 0.05), Vector3(side * 0.068, -0.085, 0.0), k["band"] if role_arg != "officer" else k["plate"])   # the unit's patch
	match role_arg:
		"marshal", "loader":
			c.finish = YardKit.Cast.BRIGHT
			c.lathe([[-0.215, 0.0645, 0.0695], [-0.185, 0.0665, 0.0715]], 8, Vector3.ZERO, k["band"])
			c.finish = YardKit.Cast.MATTE
		"mechanic":
			c.box(Vector3(0.066, 0.09, 0.028), Vector3(0.0, -0.3, 0.056), k["pad"])                           # an elbow's pad
			if side < 0.0:
				c.box(Vector3(0.008, 0.075, 0.042), Vector3(side * 0.065, -0.185, 0.0), k["seam"])            # the sleeve's pen pocket
				var pens := [Color("e8e8e0"), Color("c8281e"), Color("2a5ac8")]
				for i in range(3):
					c.box(Vector3(0.008, 0.03, 0.008), Vector3(side * 0.07, -0.142, -0.013 + i * 0.013), pens[i])
		"officer":
			if side < 0.0:
				c.finish = YardKit.Cast.BRIGHT
				c.lathe([[-0.15, 0.0675, 0.0725], [-0.11, 0.0705, 0.0755]], 8, Vector3.ZERO, k["band"])       # the watch's armband
				c.finish = YardKit.Cast.MATTE
	return c.mesh()


static func _sculpt_fore(role_arg: String, k: Dictionary, side: float) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[0.02, 0.056, 0.06], [-0.06, 0.058, 0.062], [-0.2, 0.047, 0.05], [-0.25, 0.045, 0.048]], 8, Vector3.ZERO, k["sleeve"])
	c.lathe([[-0.212, 0.052, 0.055], [-0.268, 0.047, 0.05]], 8, Vector3.ZERO, k["grip"])                     # the glove's cuff
	c.box(Vector3(0.04, 0.095, 0.088), Vector3(0.0, -0.312, -0.004), k["glove"])                               # the palm
	c.box(Vector3(0.034, 0.082, 0.08), Vector3(-side * 0.012, -0.392, -0.008), k["glove"], Vector3(0.0, 0.0, -side * 0.28))   # the fingers, curled in
	c.box(Vector3(0.03, 0.066, 0.032), Vector3(-side * 0.004, -0.32, -0.057), k["glove"], Vector3(0.45, 0.0, 0.0))            # the thumb, ahead
	c.box(Vector3(0.01, 0.06, 0.07), Vector3(side * 0.024, -0.307, -0.004), k["grip"])                     # the knuckles' guard
	if role_arg == "officer" and side > 0.0:
		c.box(Vector3(0.012, 0.034, 0.052), Vector3(side * 0.051, -0.185, 0.0), k["case"])                   # a wrist set
		c.finish = YardKit.Cast.BRIGHT
		c.box(Vector3(0.004, 0.024, 0.04), Vector3(side * 0.058, -0.185, 0.0), k["band"])
		c.finish = YardKit.Cast.MATTE
	return c.mesh()


static func _sculpt_thigh(k: Dictionary, side: float) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[-0.47, 0.068, 0.074], [-0.3, 0.08, 0.088], [-0.1, 0.096, 0.104], [0.03, 0.09, 0.098]], 8, Vector3.ZERO, k["cloth"])
	c.box(Vector3(0.016, 0.13, 0.1), Vector3(side * 0.087, -0.225, 0.0), k["seam"])                          # the cargo pocket
	c.box(Vector3(0.02, 0.032, 0.106), Vector3(side * 0.088, -0.168, 0.0), k["flap"])
	return c.mesh()


static func _sculpt_shin(role_arg: String, k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[0.03, 0.07, 0.076], [-0.09, 0.072, 0.084, 0.0, 0.008], [-0.25, 0.058, 0.062], [-0.33, 0.056, 0.06]], 8, Vector3.ZERO, k["cloth"])
	c.lathe([[-0.3, 0.063, 0.067], [-0.35, 0.068, 0.073], [-0.374, 0.06, 0.064]], 8, Vector3.ZERO, k["seam"])   # the cuff, bloused over the boot
	if role_arg != "officer":
		c.box(Vector3(0.115, 0.125, 0.03), Vector3(0.0, -0.01, -0.081), k["pad"], Vector3.ZERO, Vector2(0.092, 0.03))   # the knee's pad, its cap, its strap
		c.box(Vector3(0.076, 0.07, 0.016), Vector3(0.0, -0.012, -0.101), k["cap"])
		c.lathe([[-0.048, 0.075, 0.084, 0.0, 0.004], [-0.022, 0.075, 0.084, 0.0, 0.004]], 8, Vector3.ZERO, k["web"])
	if role_arg == "marshal" or role_arg == "loader":
		c.finish = YardKit.Cast.BRIGHT
		c.lathe([[-0.2, 0.0665, 0.0715], [-0.168, 0.069, 0.075]], 8, Vector3.ZERO, k["band"])
		c.finish = YardKit.Cast.MATTE
	return c.mesh()


## A boot in the ankle's space: its shaft, its body sloping to a capped toe, a sole and a heel.
static func _sculpt_foot(k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.lathe([[-0.03, 0.056, 0.062], [0.05, 0.059, 0.064]], 8, Vector3.ZERO, k["boot"])
	c.box(Vector3(0.11, 0.064, 0.21), Vector3(0.0, -0.019, -0.03), k["boot"], Vector3.ZERO, Vector2(0.094, 0.12), Vector2(0.0, 0.04))
	c.box(Vector3(0.11, 0.046, 0.074), Vector3(0.0, -0.028, -0.166), k["toe"], Vector3.ZERO, Vector2(0.094, 0.05), Vector2(0.0, 0.01))
	c.box(Vector3(0.116, 0.02, 0.286), Vector3(0.0, -SOLE + 0.01, -0.064), k["sole"])
	c.box(Vector3(0.11, 0.012, 0.085), Vector3(0.0, -SOLE + 0.024, 0.036), k["sole"])
	for i in range(3):
		c.box(Vector3(0.056, 0.006, 0.012), Vector3(0.0, 0.004 - i * 0.012, -0.072 - i * 0.026), k["cap"], Vector3(0.42, 0.0, 0.0))   # its laces
	return c.mesh()


## A marshal's wand in the forearm's space, down past the fist: a grip (matte) and a cone (bright,
## the one surface a tech lights by itself).
static func _sculpt_wand(k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.tube(0.018, 0.018, 0.14, 6, Vector3(0.0, -0.365, -0.012), k["case"])
	c.finish = YardKit.Cast.BRIGHT
	c.lathe([[-0.425, 0.03, 0.03], [-0.455, 0.038, 0.038], [-0.8, 0.024, 0.024], [-0.825, 0.0, 0.0]], 6, Vector3(0.0, 0.0, -0.012), Color("ff5a10"))
	return c.mesh()


## The wands hung from the belt behind the right hip, dark, while the hands are free of them.
static func _sculpt_holster(k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	for i in range(2):
		var at := Vector3(0.07 + i * 0.062, 0.0, 0.13)
		var lean := Vector3(-0.12, 0.0, 0.1 - i * 0.2)
		c.tube(0.018, 0.018, 0.1, 6, at + Vector3(0.0, 0.04, 0.0), k["case"], lean)
		c.lathe([[-0.02, 0.03, 0.03], [-0.05, 0.038, 0.038], [-0.36, 0.024, 0.024], [-0.385, 0.0, 0.0]], 6, at, Color("a8431a"), lean)
	return c.mesh()


## A mechanic's spanner in the right forearm's space, out of the fist along the arm.
static func _sculpt_wrench(k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	c.finish = YardKit.Cast.GLOSS
	c.box(Vector3(0.012, 0.21, 0.028), Vector3(0.0, -0.455, -0.012), k["steel"])
	c.box(Vector3(0.014, 0.046, 0.062), Vector3(0.0, -0.578, -0.012), k["steel"])
	c.box(Vector3(0.014, 0.036, 0.018), Vector3(0.0, -0.615, -0.034), k["steel"])
	c.box(Vector3(0.014, 0.036, 0.018), Vector3(0.0, -0.615, 0.01), k["steel"])
	return c.mesh()


## An officer's slate in the left forearm's space, flat in the palm: its case, its lit glass and
## the lines on it.
static func _sculpt_slate(k: Dictionary) -> ArrayMesh:
	var c := YardKit.Cast.new()
	var band: Color = k["band"]
	c.box(Vector3(0.012, 0.21, 0.15), Vector3(0.027, -0.4, -0.03), k["case"])
	c.finish = YardKit.Cast.BRIGHT
	c.box(Vector3(0.003, 0.186, 0.128), Vector3(0.0345, -0.4, -0.03), band.darkened(0.72))
	for i in range(5):
		c.box(Vector3(0.004, 0.01, 0.06 + 0.04 * float((i * 3) % 2)), Vector3(0.036, -0.335 - i * 0.028, -0.04 + 0.02 * float(i % 2)), band)
	c.box(Vector3(0.004, 0.03, 0.03), Vector3(0.036, -0.46, 0.0), band.lightened(0.3))
	return c.mesh()


## A loader's crate in the torso's space, held to the chest in both arms.
static func _sculpt_crate() -> ArrayMesh:
	var c := YardKit.Cast.new()
	var at := Vector3(0.0, 0.3, -0.29)
	c.box(Vector3(0.38, 0.22, 0.27), at, Color("6f7766"))
	c.box(Vector3(0.39, 0.03, 0.28), at + Vector3(0.0, 0.122, 0.0), Color("565d50"))
	c.box(Vector3(0.384, 0.05, 0.274), at + Vector3(0.0, -0.02, 0.0), Color("e0b21a"))
	for x in [-1.0, 1.0]:
		c.box(Vector3(0.014, 0.03, 0.11), at + Vector3(x * 0.197, 0.05, 0.0), Color("1d2023"))
		for z in [-1.0, 1.0]:
			c.box(Vector3(0.03, 0.226, 0.03), at + Vector3(x * 0.18, 0.0, z * 0.125), Color("3c423a"))
	c.box(Vector3(0.09, 0.06, 0.004), at + Vector3(0.08, 0.05, -0.137), Color("e8e8e0"))
	return c.mesh()


# ---------------------------------------------------------------- what it does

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
	_from = position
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


## From where it stands to the next point of its route, along the ground: nothing where it walks none.
func bound() -> Vector3:
	return Vector3(_route[_leg].x - position.x, 0.0, _route[_leg].z - position.z) if moving else Vector3.ZERO


## The points it has still to come to, in their order, and round again to where it is on one it
## walks round and round. None where it walks nowhere.
func before() -> PackedVector3Array:
	if not moving:
		return PackedVector3Array()
	return _route.slice(_leg) + (_route.slice(0, _leg) if loop else PackedVector3Array())


## The way it goes where nothing is before it: along the line to the next point of its route, and
## back onto that line from where it has gone aside, so what stands beside the line stays clear of
## it. Nothing where it walks none, or stands at the very point it walks to.
func onward() -> Vector3:
	var left := bound()
	var line := left + position - _from
	line.y = 0.0
	var length := line.length()
	if length < 0.01:
		return left.normalized()
	var on := line / length
	var along := minf((position - _from).dot(on) + REJOIN, length)
	return (left - on * (length - along)).normalized()


## Take a crate up in both arms, or put it down: a loader's, and no other role has one.
func carry(on: bool) -> void:
	carrying = on and _crate != null


func tick(delta: float) -> void:
	_clock += delta
	if moving and not held:
		_step(delta)
	rotation.y = lerp_angle(rotation.y, _face, 1.0 - exp(-delta * TURN_RATE))
	_set_pose()
	var k := 1.0 - exp(-delta * EASE)
	for name in _pose.keys():
		var to: Vector3 = _pose[name]
		var at: Vector3 = _now.get(name, to)
		at = at.lerp(to, k)
		_now[name] = at
	for name in _now.keys():
		if not _pose.has(name):
			_now.erase(name)   # a joint the job no longer sets goes back to its own rule
	_apply()
	for p in _props:
		(p[0] as Node3D).visible = (p[1] as Array).has(job) != bool(p[2])
	if _crate != null:
		_crate.visible = carrying
	if _wand_mat != null:
		_wand_mat.emission_energy_multiplier = 3.2 if job != "halt" else 2.2 + 2.0 * absf(sin(_clock * 9.0))


func _step(delta: float) -> void:
	var d := bound()
	var go := speed * delta
	var by := _by_corner(d, go)
	if by or d.length() <= go:
		if not by:
			position += d
		_from = position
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
	var way := onward() if aside == Vector3.ZERO else aside
	position += way * go
	_face = atan2(-way.x, -way.z)
	_phase += go / lerpf(STRIDE, JOG_STRIDE, clampf(inverse_lerp(WALK_SPEED, JOG_SPEED, speed), 0.0, 1.0)) * TAU


## Whether one going round somebody who stands at a corner of its route, `d` from here, is level
## with that corner or past it, and so round it.
func _by_corner(d: Vector3, go: float) -> bool:
	if side == 0 or d.length() > ROUND or (_leg == _route.size() - 1 and not loop):
		return false
	var line := d + position - _from
	return d.dot(Vector3(line.x, 0.0, line.z).normalized()) <= go


## The pose its job asks for now, joint by joint: "hips" (its height, its lean ahead, its roll),
## "torso" and "head" (a lean or a nod ahead, a turn, a tilt), an arm's upper and fore and a leg's
## thigh and shin by side (0 left, 1 right), and "foot" by side where a job sets one (a foot is
## otherwise kept near level under its leg). Angles in radians: a limb's x swings it ahead, an
## arm's z out to its side.
func _set_pose() -> void:
	var t := _clock + _seed
	var p := {"hips": Vector3(HIP, 0.0, 0.0), "torso": Vector3.ZERO, "head": Vector3.ZERO,
		"upper0": Vector3(0.0, 0.0, -0.08), "upper1": Vector3(0.0, 0.0, 0.08), "fore0": Vector3(0.15, 0.0, 0.0), "fore1": Vector3(0.15, 0.0, 0.0),
		"thigh0": Vector3.ZERO, "thigh1": Vector3.ZERO, "shin0": Vector3.ZERO, "shin1": Vector3.ZERO}
	match "stand" if held and job == "walk" else job:
		"walk":
			var s := sin(_phase)
			var c := cos(_phase)
			var brisk := clampf(inverse_lerp(WALK_SPEED, JOG_SPEED, speed), 0.0, 1.0)   # 0 a walk, 1 a jog
			var reach := lerpf(0.5, 0.85, brisk)
			p["hips"] = Vector3(HIP + absf(c) * 0.03 - 0.02, lerpf(0.015, 0.07, brisk), s * 0.03)
			p["torso"] = Vector3(0.03, s * lerpf(0.1, 0.16, brisk), 0.0)
			p["head"] = Vector3(0.0, -s * 0.06, 0.0)
			p["thigh0"] = Vector3(s * reach, 0.0, 0.0)
			p["thigh1"] = Vector3(-s * reach, 0.0, 0.0)
			p["shin0"] = Vector3(-maxf(0.0, c) * reach * 1.7, 0.0, 0.0)
			p["shin1"] = Vector3(-maxf(0.0, -c) * reach * 1.7, 0.0, 0.0)
			p["upper0"] = Vector3(-s * reach * 0.8, 0.0, -0.08)
			p["upper1"] = Vector3(s * reach * 0.8, 0.0, 0.08)
			p["fore0"] = Vector3(lerpf(0.3, 0.9, brisk) + maxf(0.0, -s) * 0.4, 0.0, 0.0)
			p["fore1"] = Vector3(lerpf(0.3, 0.9, brisk) + maxf(0.0, s) * 0.4, 0.0, 0.0)
		"wave":
			# Come ahead: both arms out, the wands swept up from the elbow and back, again and again.
			var up := 0.95 + 0.75 * sin(t * 5.2)
			p["head"] = Vector3(-0.3, 0.0, 0.0)
			p["upper0"] = Vector3(0.0, 0.0, -1.45)
			p["upper1"] = Vector3(0.0, 0.0, 1.45)
			p["fore0"] = Vector3(0.0, 0.0, -up)
			p["fore1"] = Vector3(0.0, 0.0, up)
		"halt":
			# Stop: the wands crossed over the helmet, held.
			p["head"] = Vector3(-0.25, 0.0, 0.0)
			p["upper0"] = Vector3(0.0, 0.0, -2.55)
			p["upper1"] = Vector3(0.0, 0.0, 2.55)
			p["fore0"] = Vector3(0.0, 0.0, -1.3)
			p["fore1"] = Vector3(0.0, 0.0, 1.3)
		"work":
			# At something in front of it at chest height: one arm up to it and working, the other steadying.
			var turn := sin(t * 6.0) * 0.25
			p["torso"] = Vector3(0.12, 0.0, 0.0)
			p["head"] = Vector3(0.1, sin(t * 0.7) * 0.1, 0.0)
			p["upper1"] = Vector3(1.25 + turn * 0.3, 0.0, 0.1)
			p["fore1"] = Vector3(0.5 + turn, 0.0, 0.0)
			p["upper0"] = Vector3(0.9, 0.0, -0.15)
			p["fore0"] = Vector3(0.7, 0.0, 0.0)
		"crouch":
			# Down at something low: a knee on the ground, both hands in it.
			var fuss := sin(t * 4.0) * 0.2
			p["hips"] = Vector3(0.5, 0.35, 0.0)
			p["head"] = Vector3(0.3, sin(t * 0.6) * 0.12, 0.0)
			p["thigh0"] = Vector3(1.5, 0.0, 0.0)
			p["shin0"] = Vector3(-1.6, 0.0, 0.0)
			p["thigh1"] = Vector3(0.2, 0.0, 0.0)
			p["shin1"] = Vector3(-1.75, 0.0, 0.0)
			p["foot1"] = Vector3(0.75, 0.0, 0.0)   # on its toes behind
			p["upper0"] = Vector3(0.9 + fuss * 0.3, 0.0, -0.1)
			p["upper1"] = Vector3(0.8 - fuss * 0.3, 0.0, 0.1)
			p["fore0"] = Vector3(0.6 + fuss, 0.0, 0.0)
			p["fore1"] = Vector3(0.7 - fuss, 0.0, 0.0)
		"talk":
			# At ease with someone: a hand up now and then, the weight shifting, a nod.
			var say := maxf(0.0, sin(t * 0.9)) * (0.5 + 0.5 * sin(t * 4.3))
			p["hips"] = Vector3(HIP, 0.0, sin(t * 0.45) * 0.03)
			p["torso"] = Vector3(0.0, sin(t * 0.6) * 0.12, 0.0)
			p["head"] = Vector3(0.06 + 0.07 * sin(t * 2.3) * say, sin(t * 0.5) * 0.18, 0.0)
			p["upper1"] = Vector3(0.5 * say, 0.0, 0.12)
			p["fore1"] = Vector3(0.3 + 1.4 * say, 0.0, 0.0)
			p["upper0"] = Vector3(-0.1, 0.0, -0.3)
			p["fore0"] = Vector3(0.9, 0.0, 0.5)
		"sit":
			# On a seat, its hands out to a wheel.
			p["hips"] = Vector3(0.5, -0.08, 0.0)
			p["head"] = Vector3(0.0, sin(t * 0.4) * 0.25, 0.0)
			p["thigh0"] = Vector3(1.42, 0.0, 0.0)
			p["thigh1"] = Vector3(1.42, 0.0, 0.0)
			p["shin0"] = Vector3(-1.3, 0.0, 0.0)
			p["shin1"] = Vector3(-1.3, 0.0, 0.0)
			p["upper0"] = Vector3(0.75, 0.0, -0.1)
			p["upper1"] = Vector3(0.75, 0.0, 0.1)
			p["fore0"] = Vector3(0.75 + sin(t * 1.3) * 0.06, 0.0, 0.0)
			p["fore1"] = Vector3(0.75 - sin(t * 1.3) * 0.06, 0.0, 0.0)
		"point":
			# Showing someone a thing ahead and below: an arm out to it, moved as it talks, the head down to it.
			var sweep := sin(t * 0.8) * 0.18
			p["torso"] = Vector3(0.14, sweep * 0.5, 0.0)
			p["head"] = Vector3(0.28, sweep, 0.0)
			p["upper1"] = Vector3(1.05 + sin(t * 1.7) * 0.06, 0.0, 0.1 - sweep)
			p["fore1"] = Vector3(0.18, 0.0, 0.0)
			p["upper0"] = Vector3(-0.15, 0.0, -0.38)
			p["fore0"] = Vector3(0.75, 0.0, 0.75)
		"lean":
			# Both hands on an edge at its waist, over what lies on it, the weight going from arm to arm.
			var shift := sin(t * 0.5) * 0.05
			p["hips"] = Vector3(HIP - 0.02, 0.1, shift * 0.4)
			p["torso"] = Vector3(0.42, shift, 0.0)
			p["head"] = Vector3(0.22, sin(t * 0.33) * 0.3, 0.0)
			p["upper0"] = Vector3(0.38, 0.0, -0.32)
			p["upper1"] = Vector3(0.38, 0.0, 0.32)
			p["fore0"] = Vector3(0.22, 0.0, 0.12)
			p["fore1"] = Vector3(0.22, 0.0, -0.12)
		"slate":
			# Reading the slate in its left hand, the right hand at its glass.
			var tap := maxf(0.0, sin(t * 3.1)) * 0.12
			p["torso"] = Vector3(0.06, 0.0, 0.0)
			p["head"] = Vector3(0.42, -0.12, 0.0)
			p["upper0"] = Vector3(0.3, 0.0, -0.1)
			p["fore0"] = Vector3(1.3, 0.0, 0.45)
			p["upper1"] = Vector3(0.32, 0.0, 0.16)
			p["fore1"] = Vector3(1.35 + tap, 0.0, -0.55)
		_:
			# Standing: breathing, the weight on one leg and then the other, a look about.
			p["hips"] = Vector3(HIP, 0.0, sin(t * 0.37) * 0.025)
			p["torso"] = Vector3(0.0, sin(t * 0.5) * 0.08, sin(t * 0.37) * 0.02)
			p["head"] = Vector3(0.0, sin(t * 0.31) * 0.45 * maxf(0.0, sin(t * 0.13 + 1.0)), 0.0)
			p["upper0"] = Vector3(sin(t * 0.8) * 0.04, 0.0, -0.1)
			p["upper1"] = Vector3(-sin(t * 0.8) * 0.04, 0.0, 0.1)
	if carrying:
		# A crate in both arms, whatever the legs are doing.
		p["torso"] = Vector3(-0.06, 0.0, 0.0)
		p["upper0"] = Vector3(0.42, 0.0, -0.16)
		p["upper1"] = Vector3(0.42, 0.0, 0.16)
		p["fore0"] = Vector3(1.0, 0.0, 0.32)
		p["fore1"] = Vector3(1.0, 0.0, -0.32)
	_pose = p


func _apply() -> void:
	var hips: Vector3 = _now.get("hips", Vector3(HIP, 0.0, 0.0))
	_hips.position.y = hips.x
	_hips.rotation = Vector3(-hips.y, 0.0, hips.z)
	var torso: Vector3 = _now.get("torso", Vector3.ZERO)
	_torso.rotation = Vector3(-torso.x, torso.y, torso.z)
	var head: Vector3 = _now.get("head", Vector3.ZERO)
	_head.rotation = Vector3(-head.x, head.y, head.z)
	for side in range(2):
		var upper: Vector3 = _now.get("upper%d" % side, Vector3.ZERO)
		var fore: Vector3 = _now.get("fore%d" % side, Vector3.ZERO)
		(_arms[side][0] as Node3D).rotation = upper
		(_arms[side][1] as Node3D).rotation = fore
		var thigh: Vector3 = _now.get("thigh%d" % side, Vector3.ZERO)
		var shin: Vector3 = _now.get("shin%d" % side, Vector3.ZERO)
		(_legs[side][0] as Node3D).rotation = Vector3(thigh.x, 0.0, 0.0)
		(_legs[side][1] as Node3D).rotation = Vector3(shin.x, 0.0, 0.0)
		# A foot keeps most of the way to level whatever its leg is at, so a stride lands on a heel
		# and leaves from a toe; a job that sets one has it as set.
		var foot := clampf((hips.y - thigh.x - shin.x) * 0.72, -0.75, 0.75)
		if _now.has("foot%d" % side):
			foot = (_now["foot%d" % side] as Vector3).x
		(_legs[side][2] as Node3D).rotation = Vector3(foot, 0.0, 0.0)
