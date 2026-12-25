class_name StagingWorks
extends RefCounted

## The crew's work about a Frame on its site in the staging ground (StagingGround), built to the
## Frame: cones at its corners and, by its job, what the job needs and who does it. The jobs are
## what goes on between operations (Ryan, 13 December: "maintenance checks, repairs, adjustments,
## weapons checks, maybe some test flights"):
##   "repair"  a Frame in the shop: a mechanic up at the torch, its light and its sparks struck
##             and rested as the work goes, and a plate on trestles with a second at it;
##   "check"   an inspector with a slate walking round it, a mechanic down at its foot;
##   "adjust"  a mechanic up at it in a boom lift's basket or on a stand, or at a low one's flank,
##             a ground power cart cabled to it and two of the crew at the cart;
##   "arm"     a weapons check: an ammunition sled, a loader carrying from it and back, an
##             officer ahead of it and its weapons traversing;
##   "fuel"    a tanker alongside with its hose across, its driver at the valve;
##   "fire"    a weapons check on a range: up where it stands, its weapons fired down its lane
##             in strings at what the range sets up there (StagingSet.target), an officer astern
##             of it, and a loader carrying from its ammunition sled between strings (one with
##             nothing that fires is checked as "arm" is);
##   "flight"  a flyer on the pad between flights: a power cart, a mechanic and an officer;
##   "rest"    its cones alone.
## A mechanic gets up to a tall Frame by a tower of decks against its flank with a gangway in to
## where its body is, or by a boom lift; to a low one by a stand. A Frame that taxies out turns
## about on its site as it comes back: what is about it stands past where it turns, and no more
## reaches in to it than comes away before it moves (a cable, a hose, a lift that backs off and turns
## its boom along the flank), as its crew stand clear (`stand_clear`). Once it stands there again
## that comes back to it, and they to their work (`resume`).

const DECK_STEP := 2.5       # a tower's decks, one over another
const TOWER := Vector2(2.8, 3.4)   # a tower's foot: out from the Frame and along it
const CLEAR := 1.4           # what stands about a Frame stands this far off its widest
const PAST := 0.4            # and past where one that taxies out turns about, this far;
const WATCH := 2.0           # its crew stand this far past there while it moves,
const APART := 1.2           # and this far from each other
const ROOM := 0.7            # they walk this far round the Frame and round their own kit
const FRONT := StagingGround.SITE.y * 0.5 - 0.6   # and its crew no further ahead of its middle or behind it than this, inside its site's lines: past them is what drives
const TALL := 6.0            # a Frame this high and higher is worked on from a tower or a lift
const REEL := 2.2            # seconds a cable or a hose takes to reel in,
const BACK := 1.4            # metres a second a lift backs off at,
const SWING := 2.6           # and seconds it takes to turn its boom along the flank then
const SWEEP := 34.0          # degrees a weapon traverses either way in a weapons check
const TORCH_REACH := 9.0
const STRING := Vector2i(3, 6)      # bursts a string fires at one target, at the least and the most
const BURST := Vector2(0.6, 1.4)    # seconds between a string's bursts,
const LOBBED := Vector2(1.8, 3.0)   # and between an indirect weapon's, each shell seen down first
const ROUNDS := Vector2i(2, 4)      # rounds a gun's burst sends: a beam's and a launcher's send one
const ROUND_GAP := 0.09             # seconds between a burst's rounds
const LAY := 1.4                    # seconds a weapon takes to come onto a target before it fires
const AGAIN := 0.45                 # the chance a string goes on at another target rather than stopping for a case

var ground: StagingGround
var actor: FrameActor
var job := "rest"
var clear := false            # its crew stood clear now, or going
var crew: Array = []          # each {"tech", "at": where it works, "job", "face": what it looks at, "up": true on a deck or in a basket, where it stays}

var _root: Node3D             # on the ground under the Frame, turned as it faces: x to its right, -z ahead
var _half := Vector2.ZERO     # half what stands on the site, across and along: the Frame, and its trailer where it rests on one
var _top := 0.0               # the Frame's top over the ground
var _rest := 0.0              # its lowest point over the ground
var _kit := 1.0               # the flank its kit stands on: -1 its left, 1 its right
var _turn := 0.0              # how far out what is about it stands clear of its turning about: nothing for one that stays where it stands
var _solid: Array = []        # what its crew walk round: the ground the Frame and each piece of its kit covers, each a Rect2 across (x) and astern (y) in `_root`'s space
var _lines: Array = []        # its cable or its hose, a node that stands where it is reeled in to
var _lift: MeshInstance3D = null   # its boom lift,
var _lift_out := 0.0          # how far out that stands at work,
var _lift_back := 0.0         # and how far it backs off
var _drawn := 0.0             # seconds of its lines' reeling in and its lift's backing off gone by (`_draw_off`)
var _torch: OmniLight3D = null
var _spark: MeshInstance3D = null
var _shower: CPUParticles3D = null
var _phase := 0.0
var _rounds: Dictionary = {}  # the inspector's: {"tech", "corners", "next", "wait"}
var _porter: Dictionary = {}  # the loader's: {"tech", "from", "to", "wait", "out"}
var _aims: Array = []         # the joints a weapons check traverses
var _site: Dictionary = {}    # where it stands (StagingGround.site's)
var _range: Dictionary = {}   # a Frame firing on a range: {"state", "wait", "gun", "aim": the target (StagingSet.target), "left": bursts of the string to go}
var _clock := 0.0


## The works of `job` about `actor` where it stands on `site` (StagingGround.site's), its lowest
## point `rest` over the ground and `base` half the trailer under it where it has one; `goes` for
## one that taxies out and back.
static func make(on: StagingGround, frame: FrameActor, site: Dictionary, job_arg: String, goes: bool, rest: float = 0.0, base: Vector2 = Vector2.ZERO) -> StagingWorks:
	var w := StagingWorks.new()
	w.ground = on
	w.actor = frame
	w.job = job_arg
	w._kit = float(site.get("kit", 1.0))
	w._site = site
	if w.job == "fire" and frame.guns.is_empty():
		w.job = "arm"   # nothing of it fires: its weapons check is a traverse
	w._rest = rest
	w._half = Vector2(maxf(frame.extent.x * 0.5, base.x), maxf(frame.extent.z * 0.5, base.y))
	w._top = rest + frame.extent.y
	w._turn = frame.sweep() + PAST if goes else 0.0
	w._solid = [Rect2(-w._half, 2.0 * w._half)]
	w._phase = on.rng.randf() * 10.0
	w._root = Node3D.new()
	w._root.position = site["at"]
	w._root.rotation.y = float(site["yaw"])
	on.add_child(w._root)
	w._build()
	return w


## A point about the Frame on the ground it stands on: `across` to its right, `ahead` of its
## middle and `up`.
func at(across: float, ahead: float, up: float = 0.0) -> Vector3:
	return _root.transform * Vector3(across, up, -ahead)


func _build() -> void:
	var b := YardKit.Batch.new()
	_cones(b)
	match job:
		"repair":
			_repair(b)
		"check":
			_check(b)
		"adjust":
			_adjust(b)
		"arm":
			_arm(b)
		"fire":
			_fire(b)
		"fuel":
			_fuel()
		"flight":
			_flight()
	b.build(_root)
	for c in crew:
		var t: Tech = c["tech"]
		t.stand(str(c["job"]))
		t.face(c["face"])


## One of its crew at a place about the Frame, at `job_arg` and looking at the Frame's flank
## there, or at `face` where one is given. `up` for one on a deck or in a basket.
func _hand(role: String, across: float, ahead: float, job_arg: String, up: float = 0.0, face: Variant = null) -> Tech:
	var t := ground.tech(role, at(across, ahead, up))
	var look: Vector3 = face if face != null else at(0.0, ahead, up)
	crew.append({"tech": t, "at": t.position, "job": job_arg, "face": look, "up": up > 0.0})
	return t


## How far out on its kit's flank a thing stands that covers the ground from `z0` to `z1` along the
## Frame, its near side `near` metres off the Frame or more: past where the Frame turns about.
func _berth(near: float, z0: float, z1: float) -> float:
	var off := maxf(0.0, maxf(z0, -z1))   # the nearest of it, along the Frame, to its middle
	return maxf(_half.x + near, sqrt(maxf(0.0, _turn * _turn - off * off)))


## `node`, kit of its own, is put out on the kit's flank from where it stands along the Frame, its
## near side `near` metres off the Frame or more (`_berth`), and its crew walk round it.
func _put_out(node: Node3D, near: float) -> void:
	_root.add_child(node)
	var over := _covers(node)
	var inner := over.position.x if _kit > 0.0 else -over.end.x
	node.position.x += _kit * (_berth(near, over.position.y, over.end.y) - inner)
	_solid.append(_covers(node))


## The cones at its corners: at one that taxies out, far enough across for a long tail to swing in
## between them as it turns onto its line.
func _cones(b: YardKit.Batch) -> void:
	var cone := YardKit.flat(Color("ff6a14"))
	var band := YardKit.flat(Color("f4f4ee"))
	var across := maxf(_half.x + CLEAR, minf(_half.y, StagingGround.SITE.x * 0.5 - 0.6) if _turn > 0.0 else 0.0)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var c := Vector3(x * across, 0.0, z * (_half.y + CLEAR))
			b.cyl(0.04, 0.2, 0.62, 8, c + Vector3(0.0, 0.33, 0.0), cone)
			b.box(Vector3(0.44, 0.04, 0.44), c + Vector3(0.0, 0.02, 0.0), cone)
			b.cyl(0.1, 0.13, 0.12, 8, c + Vector3(0.0, 0.36, 0.0), band)


## How far out to its kit's flank the Frame's body reaches from a deck `level` over the ground to
## over the head of a mechanic on it, `ahead` of its middle.
func _body(level: float, ahead: float) -> float:
	return actor.reach(_kit, level - 0.2 - _rest, level + 1.9 - _rest, ahead, 1.6)


## The way up to the Frame for one at work on it: a tower of decks against a tall Frame's flank
## with a gangway in from its top deck to the body, or a stand with its steps against a low one.
## Returns where the mechanic stands: [across, ahead, up].
func _way_up(b: YardKit.Batch) -> Vector3:
	var ahead := _half.y * 0.25
	if _top < TALL:
		return _stand(b, ahead)
	var steel := YardKit.skin("badger_plate", Color(0.7, 0.72, 0.78), 2.0, 0.6, 0.3)
	var deck := YardKit.skin("gate_vent", Color(0.8, 0.82, 0.86), 1.6)
	var levels := maxi(1, int(floor(0.78 * _top / DECK_STEP)))
	var high := levels * DECK_STEP
	var cx := _kit * (_half.x + 0.6 + TOWER.x * 0.5)
	var cz := -ahead
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			b.box(Vector3(0.2, high + 1.1, 0.2), Vector3(cx + x * (TOWER.x * 0.5 - 0.1), (high + 1.1) * 0.5, cz + z * (TOWER.y * 0.5 - 0.1)), steel)
	for k in range(levels):
		var y := (k + 1) * DECK_STEP
		b.box(Vector3(TOWER.x, 0.14, TOWER.y), Vector3(cx, y - 0.07, cz), deck)
		b.box(Vector3(0.08, 0.08, TOWER.y), Vector3(cx + _kit * (TOWER.x * 0.5 - 0.1), y + 1.05, cz), steel)      # the rail on its far side
		for z in [-1.0, 1.0]:
			b.box(Vector3(TOWER.x, 0.08, 0.08), Vector3(cx, y + 1.05, cz + z * (TOWER.y * 0.5 - 0.1)), steel)
			b.box(Vector3(Vector2(TOWER.x, DECK_STEP).length(), 0.07, 0.07), Vector3(cx, y - DECK_STEP * 0.5, cz + z * (TOWER.y * 0.5 - 0.1)), steel,
				Vector3(0.0, 0.0, atan2(DECK_STEP, TOWER.x) * (1.0 if k % 2 == 0 else -1.0)))                           # a brace up each side
		if k < levels - 1:
			b.box(Vector3(0.08, 1.0, TOWER.y), Vector3(cx - _kit * (TOWER.x * 0.5 - 0.1), y + 0.6, cz), YardKit.hazard(0.8))   # shut toward the Frame below the top
	for k in range(int(high / 0.4)):   # the ladder up its far side
		b.box(Vector3(0.06, 0.05, 0.6), Vector3(cx + _kit * (TOWER.x * 0.5 + 0.12), 0.3 + k * 0.4, cz + 0.9), steel)
	b.box(Vector3(0.5, 0.3, 0.7), Vector3(cx, high + 1.25, cz + TOWER.y * 0.5 - 0.3), ground.lit(Color("fff1d0"), 3.4))   # its work lamp
	_solid.append(Rect2(Vector2(cx, cz) - TOWER * 0.5, TOWER).grow(0.15))
	# The gangway in from the top deck to where the body is.
	var body := _body(high, ahead)
	var inner := absf(cx) - TOWER.x * 0.5
	var reach := maxf(0.0, inner - body - 0.4)
	if reach > 0.3:
		var gx := _kit * (inner - reach * 0.5)
		b.box(Vector3(reach, 0.12, 1.1), Vector3(gx, high - 0.06, cz), deck)
		for z in [-0.5, 0.5]:
			b.box(Vector3(reach, 0.07, 0.07), Vector3(gx, high + 1.05, cz + z), steel)
			b.box(Vector3(0.07, 1.05, 0.07), Vector3(_kit * (inner - reach + 0.05), high + 0.52, cz + z), steel)
		b.box(Vector3(reach + 0.6, 0.16, 0.16), Vector3(gx + _kit * 0.3, high - 0.5, cz), steel, Vector3(0.0, 0.0, -_kit * 0.5))   # its strut
	return Vector3(_kit * (inner - reach + 0.5), ahead, high)


## A stand against a low Frame's flank: a deck on four legs with a rail on its far side and its
## steps down astern. Returns where the mechanic stands on it.
func _stand(b: YardKit.Batch, ahead: float) -> Vector3:
	var deck := clampf(_top * 0.42, 1.0, 2.5)
	var steel := YardKit.skin("gate_plate", Color(1.5, 1.3, 0.5), 1.6)
	var sx := _kit * (_half.x + 0.95)
	var sz := -ahead
	b.box(Vector3(1.3, 0.1, 2.2), Vector3(sx, deck, sz), steel)
	for x in [-0.58, 0.58]:
		for z in [-1.02, 1.02]:
			b.box(Vector3(0.09, deck, 0.09), Vector3(sx + x, deck * 0.5, sz + z), steel)
	for z in [-1.02, 1.02]:
		b.box(Vector3(0.06, 1.0, 0.06), Vector3(sx + _kit * 0.6, deck + 0.55, sz + z), steel)
	b.box(Vector3(0.06, 0.06, 2.1), Vector3(sx + _kit * 0.6, deck + 1.05, sz), steel)
	var steps := int(ceil(deck / 0.3))
	for k in range(steps):
		b.box(Vector3(0.8, 0.06, 0.32), Vector3(sx + _kit * 0.2, deck - (k + 1) * deck / float(steps + 1), sz + 1.25 + k * 0.3), steel)
	_solid.append(Rect2(sx - 0.65, sz - 1.1, 1.3, 2.2 + steps * 0.3))
	return Vector3(sx, ahead, deck + 0.05)


## A tool cart on the ground `ahead` of the Frame's middle, its near side `near` metres off the
## Frame or more (`_berth`).
func _cart(b: YardKit.Batch, near: float, ahead: float) -> void:
	var across := _kit * (_berth(near, -ahead - 0.8, -ahead + 0.8) + 0.45)
	var red := YardKit.skin("clydesdale_panel", Color(0.75, 0.3, 0.2), 1.6)
	var dark := YardKit.flat(Color("15181b"))
	var c := Vector3(across, 0.0, -ahead)
	b.box(Vector3(0.8, 1.0, 1.5), c + Vector3(0.0, 0.6, 0.0), red)
	b.box(Vector3(0.9, 0.08, 1.6), c + Vector3(0.0, 1.14, 0.0), dark)
	for z in [-0.6, 0.6]:
		b.cyl(0.14, 0.14, 0.1, 6, c + Vector3(0.3, 0.14, z), dark, Vector3(0.0, 0.0, PI * 0.5))
	_solid.append(Rect2(across - 0.45, -ahead - 0.8, 0.9, 1.6))


## A cable or a hose along the ground and up, thin lengths from point to point: it reels in to the
## first of them.
func _line(points: Array, thick: float, colour: Color) -> void:
	var b := YardKit.Batch.new()
	var mat := YardKit.flat(colour, 0.7)
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1] - points[0]
		var p: Vector3 = points[i] - points[0]
		var d := p - a
		if d.length() < 0.01:
			continue
		var flat_len := Vector2(d.x, d.z).length()
		b.box(Vector3(thick, thick, d.length() + thick), (a + p) * 0.5, mat, Vector3(atan2(d.y, flat_len), atan2(-d.x, -d.z), 0.0))
	var line := b.build(_root)
	line.position = points[0]
	_lines.append(line)


## A ground power cart on the kit's flank, its beacon turning and its cable across to the Frame:
## where it stands, across and ahead.
func _power(ahead: float) -> Vector2:
	var cart := ground.motor("cart_power")
	cart.position.z = -ahead
	cart.rotation.y = -_kit * PI * 0.5   # its reel toward the Frame
	_put_out(cart, 3.0)
	var across := cart.position.x
	var low := maxf(0.6, actor.reach(_kit, 0.2, 1.6, ahead, 1.2))
	_line([Vector3(across - _kit * 1.0, 0.95, -ahead), Vector3(across - _kit * 1.5, 0.05, -ahead), Vector3(_kit * (low + 0.3), 0.05, -ahead + 0.4), Vector3(_kit * low * 0.8, 0.9, -ahead + 0.4)], 0.09, Color("e8741a"))
	return Vector2(across, ahead)


## A Frame in the shop: a mechanic up at the torch, and a plate off it on trestles with another at it.
func _repair(b: YardKit.Batch) -> void:
	var up := _way_up(b)
	var welder := _hand("mechanic", up.x, up.y, "work", up.z)
	_torch_at(Vector3(up.x - _kit * 0.55, up.z + 1.25, -up.y))
	var px := _kit * (_half.x + 5.4)
	var pz := _half.y * 0.45
	var steel := YardKit.skin("gate_dark")
	for z in [-0.7, 0.7]:
		b.box(Vector3(1.5, 0.08, 0.08), Vector3(px, 0.8, pz + z), steel)
		for x in [-0.6, 0.6]:
			b.box(Vector3(0.07, 0.8, 0.07), Vector3(px + x, 0.4, pz + z), steel, Vector3(0.0, 0.0, -x * 0.3))
	b.box(Vector3(1.9, 0.14, 2.6), Vector3(px, 0.91, pz), YardKit.skin("nemesis_plate", Color.WHITE, 2.4, 0.6, 0.3), Vector3(0.0, 0.2, 0.0))
	_solid.append(Rect2(px - 1.2, pz - 1.45, 2.4, 2.9))
	_hand("mechanic", px - _kit * 1.5, -pz, "crouch", 0.0, at(px, -pz))
	_cart(b, 2.55, minf(-_half.y * 0.2, _half.y * 0.25 - TOWER.y * 0.5 - 1.1))   # astern of the tower
	welder.face(at(0.0, up.y, up.z))


## The torch: a light that spits where it is struck, a point of it and the sparks it throws.
func _torch_at(where: Vector3) -> void:
	_torch = ground.torch(_root, where)
	var m := QuadMesh.new()
	m.size = Vector2(0.9, 0.9)
	var mat := YardKit.own(YardKit.glow(Color(0.8, 0.9, 1.0, 0.9), 5.0, true))
	mat.albedo_texture = YardKit.falloff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_spark = YardKit.part(_root, m, mat, where, false)
	_shower = CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.07, 0.07)
	var hot := YardKit.own(YardKit.glow(Color(1.0, 0.82, 0.5, 1.0), 4.0, true))
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bit.material = hot
	_shower.mesh = bit
	_shower.amount = 14
	_shower.lifetime = 0.7
	_shower.direction = Vector3(_kit, 0.6, 0.0)
	_shower.spread = 50.0
	_shower.initial_velocity_min = 1.2
	_shower.initial_velocity_max = 3.4
	_shower.gravity = Vector3(0.0, -7.0, 0.0)
	_shower.position = where
	_shower.emitting = false
	_root.add_child(_shower)


## A maintenance check: an inspector walking round the Frame with a slate, stopping at each
## corner to read it, and a mechanic down at its foot with the tool cart.
func _check(b: YardKit.Batch) -> void:
	var out := Vector2(_half.x + 2.8, minf(_half.y + 2.8, FRONT))
	var corners: Array = [at(out.x, out.y), at(-out.x, out.y), at(-out.x, -out.y), at(out.x, -out.y)]
	var from := ground.rng.randi_range(0, 3)
	var inspector := ground.tech("officer", corners[from])
	inspector.stand("slate")
	inspector.face(_root.position)
	_rounds = {"tech": inspector, "corners": corners, "next": (from + 1) % 4, "wait": ground.rng.randf_range(3.0, 9.0)}
	var ahead := _half.y * 0.5
	var low := maxf(0.6, actor.reach(_kit, 0.1, 1.4, ahead, 1.4))
	_hand("mechanic", _kit * (low + 0.75), ahead, "crouch")
	_cart(b, 2.15, ahead - 1.8)


## An adjustment: a mechanic up at the Frame, in a boom lift's basket at a tall one and on a stand
## at a low one, or on the ground at a low one that taxies out; a power cart cabled to it and two of
## the crew at the cart.
func _adjust(b: YardKit.Batch) -> void:
	var ahead := -_half.y * 0.2
	if _top >= TALL:
		_lift_in(_half.y * 0.3)
		ahead = minf(-_half.y * 0.55, _half.y * 0.3 - 3.2)   # astern of the lift, whichever way that is turned
	elif _turn > 0.0:
		_hand("mechanic", _kit * (maxf(0.6, actor.reach(_kit, 0.2, 1.8, _half.y * 0.25, 1.4)) + 0.8), _half.y * 0.25, "work")
	else:
		var up := _stand(b, _half.y * 0.25)
		_hand("mechanic", up.x, up.y, "work", up.z)
	var cart := _power(ahead)
	var one := _hand("mechanic", cart.x + _kit * 0.2, cart.y - 1.7, "talk")
	var two := _hand("loader", cart.x + _kit * 0.6, cart.y - 2.9, "talk")
	_face_each(one, two)


## A boom lift on the kit's flank, `ahead` of the Frame's middle, its boom in to where the Frame's
## body is and a mechanic in its basket. Before its Frame moves it backs off until its basket is
## clear of the Frame's widest and its tracks are past where the Frame turns about (`_draw_off`).
func _lift_in(ahead: float) -> void:
	var high := minf(9.0, 0.7 * _top - 1.0)
	var body := _body(high, ahead)
	_lift_out = _half.x + 4.6
	var reach := _lift_out - body - 1.0
	_lift = YardWheels.lift(reach, high)
	_lift.position.z = -ahead
	_root.add_child(_lift)
	_solid.append(Rect2(_kit * _lift_out - 2.0, -ahead - 1.1, 4.0, 2.2))   # on its tracks: they walk under its boom
	if _turn > 0.0:
		_lift_back = maxf(maxf(0.0, _half.x + PAST - body - 0.5), _berth(0.0, -ahead - reach - 0.5, -ahead + 2.0) + 1.1 - _lift_out)
	crew.append({"tech": ground.rider("mechanic", _lift, Vector3(0.0, high, -reach)), "job": "work", "face": Vector3(0.0, high, -reach - 1.0), "up": true})
	_draw_off()


func _face_each(one: Tech, two: Tech) -> void:
	for c in crew:
		if c["tech"] == one:
			c["face"] = two.position
		elif c["tech"] == two:
			c["face"] = one.position


## A weapons check: the ammunition sled and cases by it, a loader carrying to the Frame and
## back, an officer with a slate ahead of it, and its weapons traversing slowly from side to side.
func _arm(b: YardKit.Batch) -> void:
	_ammunition(b)
	_hand("officer", -_kit * (_half.x * 0.4 + 1.5), minf(_half.y + 5.5, FRONT), "slate", 0.0, at(0.0, 0.0, _top * 0.6))
	_aims = actor.aim_joints()


## A weapons check on a range: the ammunition sled and the loader as `_arm` has them, an
## officer astern of the Frame on its other flank looking down its lane, and its firing (tick)
## from a moment after the scene opens, each Frame on its own beat.
func _fire(b: YardKit.Batch) -> void:
	_ammunition(b)
	_hand("officer", -_kit * (_half.x + 2.8), -(_half.y * 0.5 + 2.5), "point", 0.0, at(-_kit * 2.0, 60.0, 2.0))
	_range = {"state": "load", "wait": ground.rng.randf_range(0.5, 5.0)}


## The ammunition sled on the kit's flank and the cases by it, and the loader who carries
## from it to the Frame and back (`_porter`).
func _ammunition(b: YardKit.Batch) -> void:
	var ahead := _half.y * 0.4
	var sled := YardWheels.make("sled_cases")
	sled.position.z = -ahead
	_put_out(sled, 2.7)
	var across := sled.position.x
	_solid[-1] = (_solid[-1] as Rect2).merge(Rect2(across + _kit * 1.55 - 0.6, -ahead - 0.95, 1.2, 2.2))   # it and the cases by it
	var olive := YardKit.skin("clydesdale_panel", Color(0.42, 0.46, 0.34), 1.6)
	var band := YardKit.flat(Color("e8b820"))
	for k in range(5):
		var c := Vector3(across + _kit * (1.5 + (k % 2) * 0.1), 0.25 + (k / 3) * 0.5, -ahead + 0.9 - (k % 3) * 0.75)
		b.box(Vector3(1.1, 0.5, 0.62), c, olive)
		b.box(Vector3(1.14, 0.54, 0.08), c, band)
	var low := maxf(0.6, actor.reach(_kit, 0.2, 1.6, ahead, 1.4))
	var loader := ground.tech("loader", at(across - _kit * 1.1, ahead))
	_porter = {"tech": loader, "from": at(across - _kit * 1.1, ahead), "to": at(_kit * (low + 0.7), ahead - 0.6), "wait": ground.rng.randf_range(0.0, 4.0), "out": true}


## Fuelling: a tanker alongside, its valve to the Frame and its hose across the ground to it, its
## driver at the valve and a mechanic at the Frame's end of the hose.
func _fuel() -> void:
	var tanker := ground.motor("hauler_tank")
	tanker.position.z = 0.8
	tanker.rotation.y = PI if _kit > 0.0 else 0.0   # its right flank, where its valve is, toward the Frame
	_put_out(tanker, 2.3)
	_solid[-1] = (_solid[-1] as Rect2).grow_side(SIDE_LEFT if _kit > 0.0 else SIDE_RIGHT, 0.5)   # and its hose's fall from the valve
	var valve: Vector3 = tanker.transform * YardWheels.VALVE
	var ahead := -valve.z
	var low := maxf(0.6, actor.reach(_kit, 0.2, 1.8, ahead, 1.4))
	_line([valve, Vector3(valve.x - _kit * 0.5, 0.06, valve.z), Vector3(_kit * (low + 0.5), 0.06, valve.z + 0.5), Vector3(_kit * low * 0.85, 1.1, valve.z + 0.5)], 0.11, Color("1c1e22"))
	_hand("loader", valve.x - _kit * 0.8, ahead - 1.1, "stand", 0.0, at(valve.x, ahead, 1.2))
	_hand("mechanic", _kit * (low + 0.9), ahead - 0.5, "work")


## A flyer on the pad between flights: a power cart cabled to it, a mechanic at its flank and an
## officer with a slate off its nose.
func _flight() -> void:
	_power(-_half.y * 0.3)
	var low := maxf(_half.x * 0.3, actor.reach(_kit, 0.0, 1.9 - _rest, _half.y * 0.2, 1.4))
	_hand("mechanic", _kit * (low + 0.8), _half.y * 0.2, "work")
	_hand("officer", -_kit * (_half.x * 0.5 + 2.0), _half.y + 4.2, "slate", 0.0, at(0.0, 0.0, _rest + 1.0))


# ---------------------------------------------------------------- as its Frame moves

## Its crew leave their work and stand off clear of where the Frame turns and goes, what the Frame
## was doing for them stops, and what reaches in to it comes away once they are off (`tick`);
## `at_once` for a scene that opens so.
func stand_clear(at_once: bool = false) -> void:
	clear = true
	var taken: Array = []
	for t in _afoot():
		var to := _aside(t.position, taken)
		if at_once:
			t.position = to
			t.stand("stand")
			t.face(_root.position)
		else:
			_send(t, to, "stand", _root.position)
	for c in crew:
		if bool(c["up"]):
			(c["tech"] as Tech).stand("stand")
	if not _porter.is_empty():
		(_porter["tech"] as Tech).carry(false)
	if at_once:
		_drawn = _draw_s()
		_draw_off()
	for joint in _aims + _gun_joints():
		actor.rig.release_aim(joint)


## Those of its crew who work on the ground.
func _afoot() -> Array[Tech]:
	var out: Array[Tech] = []
	for c in crew:
		if not bool(c["up"]):
			out.append(c["tech"])
	for round_of in [_rounds, _porter]:
		if not (round_of as Dictionary).is_empty():
			out.append(round_of["tech"])
	return out


## Where one of its crew at `from` stands while the Frame moves: there, or at the nearest place on
## the same flank that is WATCH past where the Frame turns about, WATCH off its way out and clear
## of its kit, of its lift backed off, of what drives by and of those `taken` already, to which it
## is added.
func _aside(from: Vector3, taken: Array) -> Vector3:
	var on := from * _root.transform
	var here := Vector2(on.x, on.z)
	var side := _kit if is_zero_approx(here.x) else signf(here.x)
	var off := maxf(_turn, _half.length()) + WATCH
	var way: Array = _site.get("way", [])
	var leaves := -1.0 if way.is_empty() else signf(((way[0] as Vector3) * _root.transform).z)   # ahead, or astern
	var kept: Array = _solid.slice(1)
	if _lift != null:
		var boom := -_lift.get_aabb().position.z
		var out := _lift_out + _lift_back + 2.0
		kept.append(Rect2(minf(_kit * out, 0.0), _lift.position.z - boom, out, boom + 2.3))
	var places: Array = [here]
	for ring in range(4):
		for k in range(-15, 16):
			var r := off + ring * APART
			var z := FRONT * k / 15.0
			places.append(Vector2(side * (r if z * leaves > 0.0 else sqrt(maxf(0.0, r * r - z * z))), z))
	places.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(here) < q.distance_squared_to(here))
	for to in places:
		if (absf(to.x) if to.y * leaves > 0.0 else to.length()) < off - 0.01 or taken.any(func(p: Vector2) -> bool: return p.distance_to(to) < APART):
			continue
		var stands: Vector3 = _root.transform * Vector3(to.x, 0.0, to.y)
		if not kept.any(func(over: Rect2) -> bool: return StagingGround.clearance(to, Transform2D.IDENTITY, over) < ROOM) and not ground.driven(stands):
			taken.append(to)
			return stands
	return from


## How long what reaches in to the Frame takes to come away.
func _draw_s() -> float:
	return maxf(0.0 if _lines.is_empty() else REEL, 0.0 if _lift == null else _lift_back / BACK + SWING)


## What reaches in to the Frame, `_drawn` seconds into coming away: its lines reeling in, and its
## lift backing off along its tracks and then turning them, its boom going round to lie ahead along
## the flank.
func _draw_off() -> void:
	var left := 1.0 - clampf(_drawn / REEL, 0.0, 1.0)
	for line in _lines:
		line.visible = left > 0.0
		line.scale.x = maxf(left, 0.01)
	if _lift != null:
		_lift.position.x = _kit * (_lift_out + minf(_drawn * BACK, _lift_back))
		_lift.rotation.y = _kit * PI * 0.5 * (1.0 - smoothstep(0.0, SWING, _drawn - _lift_back / BACK))   # its nose and its boom toward the Frame at work


## The joints that turn its weapons onto a target as it fires (FrameActor.guns).
func _gun_joints() -> Array:
	var out: Array = []
	for g in actor.guns:
		if not str(g["aim"]).is_empty() and not out.has(str(g["aim"])):
			out.append(str(g["aim"]))
	return out


## Whether every one of them on the ground has got clear, and all that reached in to the Frame.
func stood_clear() -> bool:
	return clear and _off_work() and _drawn >= _draw_s()


func _off_work() -> bool:
	return not _afoot().any(func(t: Tech) -> bool: return t.moving)


## Back to their work, once what reaches in to the Frame has (`tick`).
func resume() -> void:
	clear = false
	if _drawn <= 0.0:
		_go_back()


func _go_back() -> void:
	for c in crew:
		var t: Tech = c["tech"]
		if bool(c["up"]):
			t.stand(str(c["job"]))
		else:
			_send(t, c["at"], str(c["job"]), c["face"])
	if not _rounds.is_empty():
		var corners: Array = _rounds["corners"]
		_send(_rounds["tech"], corners[int(_rounds["next"])], "slate", _root.position)
		_rounds["next"] = (int(_rounds["next"]) + 1) % corners.size()
		_rounds["wait"] = ground.rng.randf_range(5.0, 11.0)
	if not _porter.is_empty():
		_send(_porter["tech"], _porter["from"], "stand", _porter["to"])
		_porter["out"] = true
		_porter["wait"] = 2.0
	if not _range.is_empty():
		_range = {"state": "load", "wait": 2.0}


func _send(t: Tech, to: Vector3, then: String, look: Vector3) -> void:
	t.walk(_round(t.position, to), then)
	t.arrived = func() -> void: t.face(look)


## The way on foot from `from` to `to`: straight where that is clear, and the shortest way round
## the corners of the Frame and its kit (`_solid`) where it is not. Whoever stands nearer to one of
## them than ROOM comes and goes as near as that; who works under the Frame walks out from there.
func _round(from: Vector3, to: Vector3) -> Array:
	var ways := AStar2D.new()
	for p in [from, to]:
		var on: Vector3 = (p as Vector3) * _root.transform
		ways.add_point(ways.get_point_count(), Vector2(on.x, on.z))
	var bars: Array = []   # what neither goes through: a box each, for the test
	for r in _solid:
		var rect: Rect2 = r
		var room := ROOM
		for id in [0, 1]:
			room = minf(room, StagingGround.clearance(ways.get_point_position(id), Transform2D.IDENTITY, rect))
		if room <= 0.0:
			continue
		var bar := rect.grow(room - 0.05)
		bars.append(AABB(Vector3(bar.position.x, -1.0, bar.position.y), Vector3(bar.size.x, 2.0, bar.size.y)))
		var past := rect.grow(ROOM)
		for corner in [past.position, Vector2(past.end.x, past.position.y), past.end, Vector2(past.position.x, past.end.y)]:
			ways.add_point(ways.get_point_count(), corner)
	for i in range(ways.get_point_count()):
		for k in range(i):
			var a := ways.get_point_position(k)
			var z := ways.get_point_position(i)
			if not bars.any(func(bar: AABB) -> bool: return bar.intersects_segment(Vector3(a.x, 0.0, a.y), Vector3(z.x, 0.0, z.y)) != null):
				ways.connect_points(k, i)
	var out := Array(ways.get_point_path(0, 1)).slice(1, -1).map(func(p: Vector2) -> Vector3: return _root.transform * Vector3(p.x, 0.0, p.y))
	out.append(to)
	return out


## The ground a piece of kit on wheels covers where it stands under the Frame's `_root`.
static func _covers(node: Node3D) -> Rect2:
	var body := node as MeshInstance3D
	var over: AABB = body.transform * body.get_aabb()
	return Rect2(over.position.x, over.position.z, over.size.x, over.size.z)


## Everything of it leaves the place.
func free_all() -> void:
	for c in crew:
		ground.dismiss(c["tech"])
	if not _rounds.is_empty():
		ground.dismiss(_rounds["tech"])
	if not _porter.is_empty():
		ground.dismiss(_porter["tech"])
	for joint in _aims + _gun_joints():
		actor.rig.release_aim(joint)
	ground.forget(_root)
	_root.queue_free()


func tick(delta: float) -> void:
	_clock += delta
	if _spark != null:
		# The torch: struck for a few seconds and rested for a few, spitting while it is struck.
		var struck := not clear and fmod(_clock * 0.21 + _phase, 1.0) < 0.62
		var spit := 0.55 + 0.45 * sin(_clock * 47.0 + _phase) * sin(_clock * 31.0)
		if _torch != null:
			_torch.light_energy = 7.0 * spit if struck else 0.0
		_spark.visible = struck
		_spark.scale = Vector3.ONE * (0.6 + 0.8 * spit)
		if _shower.is_inside_tree() and _shower.emitting != struck:   # a ground built out of the tree throws no sparks
			_shower.emitting = struck
	if clear:
		if _drawn < _draw_s() and _off_work():
			_drawn = minf(_drawn + delta, _draw_s())
			_draw_off()
		return
	if _drawn > 0.0:
		_drawn = maxf(_drawn - delta, 0.0)
		_draw_off()
		if _drawn > 0.0:
			return
		_go_back()
	if not _rounds.is_empty():
		var inspector: Tech = _rounds["tech"]
		if not inspector.moving:
			_rounds["wait"] = float(_rounds["wait"]) - delta
			var corners: Array = _rounds["corners"]
			if float(_rounds["wait"]) <= 0.0 and not ground.in_way(inspector.position, (corners[int(_rounds["next"])] as Vector3) - inspector.position):   # stopped by a closed way, until its Frame has passed
				_send(inspector, corners[int(_rounds["next"])], "slate", _root.position)
				_rounds["next"] = (int(_rounds["next"]) + 1) % corners.size()
				_rounds["wait"] = ground.rng.randf_range(5.0, 11.0)
	if not _range.is_empty():
		_tick_fire(delta)
	elif not _porter.is_empty():
		var loader: Tech = _porter["tech"]
		if not loader.moving:
			_porter["wait"] = float(_porter["wait"]) - delta
			if float(_porter["wait"]) <= 0.0:
				var out: bool = _porter["out"]
				var look := _root.position
				loader.carry(out)
				loader.walk([_porter["to"] if out else _porter["from"]], "work" if out else "stand")
				loader.arrived = func() -> void:
					loader.carry(false)   # a case handed up at the Frame, and back for the next
					loader.face(look)
				_porter["out"] = not out
				_porter["wait"] = ground.rng.randf_range(2.5, 5.0)
	# A weapons check: each weapon's joint taken slowly to one side, held, across to the other and home.
	for i in range(_aims.size()):
		var turn := _clock * 0.11 + _phase + i * 0.23
		actor.rig.hold_aim(str(_aims[i]), SWEEP * clampf(1.7 * sin(turn * TAU), -1.0, 1.0))


## A frame of a weapons check on a range. Between strings the Frame's loader takes a case out to
## it and comes back; then it comes up where it stands, a weapon of its own comes onto what the
## range sets up down its lane (StagingSet.target), and it fires a string of bursts at it, each
## round's shot drawn across the ground by the range (StagingSet.shot); it goes on at another
## target, or stops for the next case.
func _tick_fire(delta: float) -> void:
	var r := _range
	r["wait"] = float(r["wait"]) - delta
	if float(r["wait"]) > 0.0:
		return
	var rng := ground.rng
	var loader: Tech = _porter["tech"]
	match str(r["state"]):
		"load":
			if loader.moving:
				return
			var look := _root.position
			if bool(_porter["out"]):
				loader.carry(true)
				loader.walk([_porter["to"]], "work")
				loader.arrived = func() -> void:
					loader.carry(false)   # a case handed up at the Frame
					loader.face(look)
				_porter["out"] = false
				r["wait"] = 1.5
			elif loader.position.distance_to(_porter["from"]) > 0.3:
				loader.walk([_porter["from"]], "stand")
				loader.arrived = func() -> void: loader.face(look)
			else:
				_porter["out"] = true
				r["state"] = "up"
		"up":
			if not actor.up:
				actor.stand_up()
			if actor.settled():
				_lay()
		"lay":
			r["state"] = "fire"
		"fire":
			var gun: Dictionary = r["gun"]
			var kind := int(gun["kind"])
			var rounds := rng.randi_range(ROUNDS.x, ROUNDS.y) if kind == ShotTrail.TRACER else 1
			for k in range(rounds):
				actor.fire(gun, k * ROUND_GAP)
				ground.place.shot(actor.muzzle(gun), r["aim"], kind, gun["colour"], k * ROUND_GAP)
			r["left"] = int(r["left"]) - 1
			var gap := LOBBED if kind == ShotTrail.ARC else BURST
			r["wait"] = rng.randf_range(gap.x, gap.y)
			if int(r["left"]) <= 0:
				if rng.randf() < AGAIN:
					r["state"] = "next"
				else:
					r["state"] = "load"
					r["wait"] = float(r["wait"]) + rng.randf_range(1.0, 3.0)
		"next":
			_lay()


## One of its weapons comes onto what the range sets up down its lane, for a string at it.
func _lay() -> void:
	var r := _range
	var rng := ground.rng
	var gun: Dictionary = actor.guns[rng.randi_range(0, actor.guns.size() - 1)]
	var aim: Dictionary = ground.place.target(_site)
	r["gun"] = gun
	r["aim"] = aim
	r["left"] = rng.randi_range(STRING.x, STRING.y)
	r["state"] = "lay"
	r["wait"] = LAY
	if not str(gun["aim"]).is_empty() and aim.has("at"):
		var to: Vector3 = (aim["at"] as Vector3) - actor.position
		actor.rig.hold_aim(str(gun["aim"]), rad_to_deg(wrapf(atan2(-to.x, -to.z) - actor.yaw(), -PI, PI)))
