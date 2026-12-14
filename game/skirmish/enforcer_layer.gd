class_name EnforcerLayer
extends Control

## The White Rhino's Enforcer in flight over the skirmish's field (its Drone: Ryan's kit of 27
## November, its attach his of 14 December; the twin-boom his pick of 29 November; the launch his of 29
## November: "the launch platform rise up from within the bay for the drone to take off from, and sink
## back in once it docks"). One drone a machine that flies one (Effects.flies_drone), each following the
## Sprite its machine's Enforced is on (Skirmish.drone_of), which the round's start sets
## (Skirmish._attach_drones):
## - docked while its Enforced is on no Sprite, part of its machine's model in the bay;
## - launched the first time it has one: its machine's form drone_out plays (the halves slide, the
##   lift rises) and, as the docked drone drops out of sight, the flying one lifts off the pad at
##   its docked size and grows as it climbs;
## - across the field on a shallow banking arc, nose first, never a jump, quicker for a shorter hop,
##   and onto a new Sprite the same way whenever it attaches to another;
## - round its Sprite in a tight ring, slow and bobbing, its lens turned in, behind the Sprite on the
##   far side and in front on the near, following it when it moves;
## - home when its Enforced is on no Sprite (its Sprite fell: a beat's hang over the slot first), onto
##   the pad, the form played back as it lands (the lift sinks, the halves close);
## - down when its machine is wrecked: its lights gutter and it drops.
## A Suppress on its Sprite that it brings (the Magnetic Inversion Field's Resolve on its Sprite,
## Peacekeeper's) dips it in and sparks across to the Sprite (zap). A spend's blows land before a drone
## reads the fight again (hold), and so does the enemy's whole turn (`replaying`), its machine's wreck
## dropping its drone as the wreck plays (machine_lost). Its far side draws on `back`, a layer the
## screen keeps under the foes' views; the near side and the hops on this one, over them and the machines.
## RIFTGATE_DRONE_DEBUG=1 keeps every drone busy (a new Sprite every hop, home every fourth, a zap
## every lap), to judge it running (CLAUDE.md: a visual effect is judged running, never from a still).
##
## It draws the Magnetic Inversion Field's beam too, the field's shot (fire): the look Ryan set for the
## seal the field once held (30 November: "The seal should be represented as some kind of tether or beam
## between the two"; "This is a machine effect so it should have a degree of realism"; "can it be two
## beams from the prongs that meet?"), kept for the field as a shot (his, 14 December: "We can adapt the
## existing visuals to the new kit, no need to throw them out completely. Not the turret aim hold,
## obviously"). A beam of light from its Frame's prongs (PRONGS, the parts at their tips; the muzzle of
## the field's entry where the model has none): an arm from each tip, joining in a focus ahead of the
## Frame, clear above its gauges (his "Let's try meeting ahead of the rhino, but maybe far enough up
## that it dodges the gauges"), and one beam on to the Sprite, a white-hot core in a turbulent sheath
## with confinement rings running out along it, and a containment ring round the Sprite whose far half
## passes behind it as the drone's ring does (field_glow.gdshader, over the soft dark of
## field_shade.gdshader so it reads on the bright grounds). It leaves the prongs as the field fires and
## reaches the Sprite as the shot lands, the ring snapping in once it arrives; it holds a beat (HOLD)
## and lets go. The beam and the ring's near half draw on `field_front`, a layer the screen keeps over
## the foes and under the dice, the controls and the machines (his "is there a way to draw it behind
## the die layer?"), the far half on `back`. Palette.FIELD on FIELD_EDGE.
## RIFTGATE_FIELD_DEBUG=1 has the first Frame with the field fire it at one Sprite after another, its
## turret turned onto each first as a use turns it, to judge it running.

static var DEBUG := OS.get_environment("RIFTGATE_DRONE_DEBUG") == "1"
static var FIELD_DEBUG := OS.get_environment("RIFTGATE_FIELD_DEBUG") == "1"

const MODEL := "white_rhino_drone"   # its model (art/models); a placeholder glyph where there is none, and headless
const SEAT := "drone_seat"           # the joint its docked self rides on its machine's lift
const FORM := "drone_out"            # its machine's form: the bay open, the lift up, the seat empty
const HANDOFF := 0.8                 # seconds into the form when the docked drone drops and the flying one lifts off
const DOCK_K := 1.15                 # the docked drone's build scale beside the flying model's (the look's)
const FRAME := Vector2i(144, 144)    # its render's frame, design px: about twice what it is drawn at aloft, since the view's outline and traces are a fixed pixel wide and at its drawn size they swallow its booms and fans
const FLY_SPAN := 64.0               # design px its longest reach spans aloft (lean hotter: docked it is a fifth of that, too small to read on a phone)
const CRUISE := 950.0                # design px a second across the field, so a short hop is quicker
const HOP_MIN := 0.45                # seconds the shortest hop takes
const HOP_MAX := 0.95                # and the longest: under a second, whatever the distance
const ARC := 0.2                     # how far a hop bows up, as a share of its length
const CLIMB := 40.0                  # and the most it bows, past that share, design px
const LAP := 4.6                     # seconds a lap round its Sprite
const RING := 0.55                   # the ring's half-width, as a share of its Sprite's drawing's width
const RING_MIN := 56.0               # the least half-width, design px
const RING_TILT := 0.5               # the ring's height beside its width (the floor seen from 30 degrees)
const RING_AT := 0.42                # the ring's height on its Sprite, down its drawing from the top
const BOB := 4.0                     # design px it bobs
const FOLLOW := 6.0                  # how quickly the ring follows its Sprite (a share a second)
const HANG := 0.45                   # seconds over a fallen Sprite's slot before it heads home
const FALL := 0.9                    # seconds a wrecked machine's drone takes to drop and go out
const ZAP := 0.34                    # seconds of the spark and dip
const DIP := 0.45                    # how far the dip takes it toward its Sprite's middle
const BANK_MAX := 26.0               # degrees it banks at most
const NOSE := 8.0                    # degrees its nose drops at cruise
const OUTLINE := 1.0                 # design px of its render's outline (the machines' 2 swallows its booms at its size)
const LIFT_LIGHT := 1.4              # how much its drawing is lifted: its seams and panels average dark at its size, and it should read as the grey machine it is
const ZAP_COLOUR := Color("78f4ff")  # the spark: the prongs' tesla cyan (no gameplay information: CLAUDE.md's weapon effects)
const REACH := 0.28                  # seconds the beam takes to reach the Sprite where the shot's landing gives none
const REACH_MIN := 0.16              # the least it takes, and the most: it arrives as the shot lands, within these
const REACH_MAX := 0.6
const HOLD := 0.7                    # seconds it holds on its Sprite once it arrives
const LET_GO := 0.4                  # and to fade as it lets go
const FIELD_DEBUG_EVERY := 2.4       # seconds between the debug cycle's shots
const SNAP := 0.22                   # seconds the ring takes to snap in once the beam arrives
const BEAM_W := 26.0                 # the beam's light's half-width at the Sprite, design px, its glow included (lean hotter: it reads across the field on a phone)
const BEAM_NEAR := 0.3               # its width at the emitter, a share of that
const PRONGS := ["prong_l_core", "prong_r_core"]   # the White Rhino's prongs' parts at their tips, where its field's two beams leave it
const BEAM_BOW := 0.12               # how far each arm bows out from the line to the focus, a share of its length,
const BEAM_BOW_MAX := 9.0            # and never more, design px
const BEAM_SEGS := 18                # quads along the beam on to the Sprite, and half as many along an arm
const GAUGE_CLEAR := 30.0            # design px the focus stands above its Frame's gauges, so the arms show joining in it
const FOCUS_R := 18.0                # the focus's glow's radius, design px
const CLAMP_AT := 0.6                # the ring's height on its Sprite, down its drawing from the top
const CLAMP := 0.62                  # its half-width, as a share of its Sprite's drawing's width
const CLAMP_MIN := 40.0              # and never less, design px
const CLAMP_TILT := 0.4              # its height beside its width
const CLAMP_PAD := 1.35              # its quad's half-size, in radii: room for its glow
const GLOW_SHADER := preload("res://game/skirmish/field_glow.gdshader")
const SHADE_SHADER := preload("res://game/skirmish/field_shade.gdshader")

enum { DOCKED, LAUNCH, HOP, RING_ON, HANG_ON, HOME, FALLING, GONE }

## One machine's drone.
class Drone:
	var mi := -1
	var view: MechView3D = null   # its render; null for the placeholder
	var node: Control = null      # its drawing (DroneSprite), on this layer or `back`
	var state := 0                # DOCKED
	var goal: Foe = null
	var pos := Vector2.ZERO
	var from := Vector2.ZERO
	var t := 0.0
	var span := 1.0
	var launched := false         # this hop left the pad (its size grows from docked)
	var angle := 0.0
	var centre := Vector2.ZERO
	var centred := false
	var heading := 180.0          # the turntable's yaw, degrees
	var bank := 0.0
	var nose := 0.0
	var grow := 0.0               # how far it has grown from its docked size to its size aloft
	var timer := 0.0
	var zap_at := -1.0
	var zap_t := -1.0
	var fall_v := Vector2.ZERO
	var spin := 0.0
	var alpha := 1.0
	var phase := 0.0
	var behind := false
	var hops := 0                 # the debug cycle's count
	var debug_goal: Foe = null    # and its Sprite
	var debug_next := 0.0         # when it moves on
	var last_c := Vector2.ZERO    # its Sprite's ring as last seen: where it hangs once the Sprite's view has gone
	var last_r := Vector2.ZERO


## The field's beam, one shot: the Sprite it reaches, its Frame, how far it has reached (0 to 1), the
## seconds that takes, its ring's snap, how long it has held, whether it is fading, its own clock, and its
## drawings.
class Tether:
	var foe: Foe = null
	var mi := -1
	var k := 0.0
	var reach_s := 0.28          # seconds to reach its Sprite: it arrives as the shot lands
	var ring_k := 0.0
	var held := 0.0
	var fading := false
	var t := 0.0
	var last_c := Vector2.ZERO   # its ring's middle on its Sprite as last seen, where it ends once the view has gone
	var last_rx := 0.0
	var nodes: Array = []        # [beam shade, beam light, far shade, far light, near shade, near light, focus shade, focus light]


## One of a beam's drawings: the quads its shader paints, each [points, uvs] (the beams in strips
## along them, or the ring round its Sprite in one).
class FieldShape:
	extends Node2D
	var quads: Array = []

	func _draw() -> void:
		var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		for q in quads:
			draw_polygon(q[0], white, q[1])


## A drone's drawing: its render, or the placeholder glyph, centred on its place.
class DroneSprite:
	extends Control
	var drone = null
	var layer = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # drawn down from its render: smooth, never stepped

	func _draw() -> void:
		if drone == null or layer == null:
			return
		layer.draw_drone(self, drone)


var sk: Skirmish
var back: Control = null                    # the layer under the foes' views (the rings' far sides)
var field_front: Control = null             # the layer over the foes and under the dice and the machines (the field's beam, its ring's near side)
var foe_view: Callable = Callable()         # Foe -> its UnitView or null (the screen's _foe_view_for)
var mech_view: Callable = Callable()        # machine index -> its UnitView
var mech_3d: Callable = Callable()          # machine index -> its MechView3D or null
var replaying: Callable = Callable()        # -> true while the enemy's turn plays back
var bearing: Callable = Callable()          # (machine index, Foe) -> degrees the machine turns to its left to face the foe (the screen's aim: the debug cycle's turn)
var scan_y: Callable = Callable()           # -> the screen's scan band, in this layer's space, which lights the traces as it lights the machines'
var _drones: Array = []
var _tethers: Array = []                    # the beams drawn now (Tether)
var _fires: Array = []                      # the beams to come: [when, machine index, Foe, seconds to reach]
var _fields := false                        # a machine whose die carries the field: its beam may be fired
var _clock := 0.0
var _hold_until := 0.0
var _field_debug_at := 0.0
var _field_debug_n := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A drone for every machine that flies one; nothing to do for a squad with none.
func setup(skirmish: Skirmish) -> void:
	sk = skirmish
	_drones.clear()
	for i in range(sk.mechs.size()):
		var ms: Skirmish.MechState = sk.mechs[i]
		if not Effects.flies_drone(ms.unit):
			continue
		var d := Drone.new()
		d.mi = i
		d.phase = float(i) * 1.7
		d.angle = PI * 0.5
		d.node = DroneSprite.new()
		d.node.drone = d
		d.node.layer = self
		d.node.visible = false
		add_child(d.node)
		var look := MechView3D.look_setting()
		if not look.is_empty() and MechView3D.has_model(MODEL):
			# Made as the skirmish's machines are, so its traces are theirs (a spinning view is the codex's,
			# its traces ink), then framed as a spinning model is, so it fits at every heading, and flown.
			var v := MechView3D.make(MODEL, "minerva", look, MODEL, 180.0, FRAME, false)
			v.spin = true
			v.set_sheen(MechView3D.SHEEN_SKIRMISH)
			v.set_outline(OUTLINE)
			d.view = v
			v.ready.connect(func() -> void:
				v.spin = false
				v.steered = true)
			add_child(v)   # its render stays here; only its drawing changes layer
		if not ms.alive():
			d.state = GONE
		_drones.append(d)
	_fields = FIELD_DEBUG
	for ms in sk.mechs:
		if _field_entry(ms) != null:
			_fields = true
	set_process(has_work())


func has_drones() -> bool:
	return not _drones.is_empty()


## Whether there is anything for it to fly or draw: a drone, or a field a machine's die may fire.
func has_work() -> bool:
	return not _drones.is_empty() or _fields


## Whether an entry is the field this layer draws the shot of: the one whose Resolve Suppresses a
## Sprite carrying Enforced (the White Rhino's Magnetic Inversion Field), its beam the Enforcer's partner.
static func fires_field(f: Face) -> bool:
	return f != null and f.suppress_enforced and f.is_attack()


## The field's entry on a machine's die (fires_field), or null: its muzzle is where the beam leaves a
## Frame whose model has no prongs.
static func _field_entry(ms: Skirmish.MechState) -> Face:
	if ms == null or ms.die == null:
		return null
	for f in ms.die.faces:
		if fires_field(f):
			return f
	return null


## Whether this layer draws the shot machine `i` fires with component `cid` (its field's beam), so the
## screen draws no trail of its own for it.
func draws_shot(i: int, cid: String) -> bool:
	if i < 0 or i >= sk.mechs.size():
		return false
	var f := _field_entry(sk.mechs[i])
	return f != null and f.component == cid


## The field fires (the screen's spend: machine `i` used it on `foe`): its beam leaves the prongs `leaves`
## seconds from now and reaches the Sprite as the shot lands, `lands` seconds from now; its ring snaps in,
## holds HOLD and lets go.
func fire(i: int, foe: Foe, leaves: float, lands: float) -> void:
	if foe == null or i < 0 or i >= sk.mechs.size():
		return
	_fires.append([_clock + maxf(0.0, leaves), i, foe, clampf(lands - leaves, REACH_MIN, REACH_MAX)])


## No drone reads the fight again for `seconds` (a spend's blows land first: its Drone moves on the
## Resolve, once the use is done).
func hold(seconds: float) -> void:
	_hold_until = maxf(_hold_until, _clock + seconds)


## A Suppress its Enforcer brings lands on the Sprite machine `i`'s drone circles (the field's Resolve,
## Peacekeeper's), `at` seconds from now: it dips in and sparks across.
func zap(i: int, at: float) -> void:
	for d in _drones:
		if d.mi == i:
			d.zap_at = _clock + maxf(0.0, at)


## Machine `i` is wrecked, its death playing now: a drone aloft drops and goes out, a docked one
## goes down with its machine.
func machine_lost(i: int) -> void:
	for tt in _tethers:
		if tt.mi == i:
			tt.fading = true   # its beam goes with it
	_fires = _fires.filter(func(fire: Array) -> bool: return int(fire[1]) != i)
	for d in _drones:
		if d.mi != i or d.state == GONE or d.state == FALLING:
			continue
		if d.state == DOCKED or d.state == LAUNCH:
			d.state = GONE
			d.node.visible = false
			continue
		d.state = FALLING
		d.timer = 0.0
		d.fall_v = Vector2(signf(cos(d.angle)) * 30.0, -60.0)
		if d.view != null:
			d.view.lose()


func _held() -> bool:
	return _clock < _hold_until or (replaying.is_valid() and bool(replaying.call()))


## The Sprite a drone should be on now: the one its machine's Enforced is on, standing and drawn; none
## for a machine wrecked.
func _want(d: Drone) -> Foe:
	if DEBUG:
		return _debug_goal(d)
	var ms: Skirmish.MechState = sk.mechs[d.mi]
	if not ms.alive():
		return null
	var f := sk.drone_of(ms)
	if f == null or not f.alive() or _view_of(f) == null:
		return null
	return f


## The debug cycle: the next live Sprite after the one it rings, most of a lap after it arrives,
## with a zap on the way round; home every fourth hop, out again a beat after it docks.
func _debug_goal(d: Drone) -> Foe:
	if d.debug_goal != null and (not d.debug_goal.alive() or _view_of(d.debug_goal) == null):
		d.debug_goal = null
	if _clock < d.debug_next or not (d.state == RING_ON or d.state == DOCKED):
		return d.debug_goal
	var foes: Array = []
	for f in sk.field_foes():
		if f.alive() and _view_of(f) != null:
			foes.append(f)
	d.hops += 1
	if foes.is_empty() or (d.state == RING_ON and d.hops % 4 == 0):
		d.debug_goal = null
		d.debug_next = _clock + 1.5
	else:
		d.debug_goal = foes[(foes.find(d.debug_goal) + 1) % foes.size()]
		d.debug_next = _clock + HOP_MAX + LAP * 0.8
		d.zap_at = _clock + HOP_MAX + LAP * 0.4
	return d.debug_goal


func _view_of(f: Foe) -> UnitView:
	if f == null or not foe_view.is_valid():
		return null
	var v = foe_view.call(f)
	return v if v is UnitView and (v as UnitView).visible else null


func _process(delta: float) -> void:
	_clock += delta
	for d in _drones:
		_step(d, delta)
	_tether_step(delta)
	queue_redraw()


## The field's beams: each fired one leaves its prongs when its time comes (fire) and reaches its
## Sprite, its ring snapping in once it arrives; it holds HOLD and lets go.
func _tether_step(dt: float) -> void:
	if FIELD_DEBUG and _fields:
		_field_debug()
	for k in range(_fires.size() - 1, -1, -1):
		var fire: Array = _fires[k]
		if _clock < float(fire[0]):
			continue
		_fires.remove_at(k)
		var foe: Foe = fire[2]
		if not sk.mechs[int(fire[1])].alive() or _view_of(foe) == null:
			continue
		var fresh := Tether.new()
		fresh.foe = foe
		fresh.mi = int(fire[1])
		fresh.reach_s = float(fire[3])
		_dress_tether(fresh)
		_tethers.append(fresh)
	for k in range(_tethers.size() - 1, -1, -1):
		var tt: Tether = _tethers[k]
		tt.t += dt
		if tt.fading:
			tt.k -= dt / LET_GO
			if tt.k <= 0.0:
				_free_tether(tt)
				_tethers.remove_at(k)
				continue
		else:
			tt.k = minf(1.0, tt.k + dt / maxf(0.05, tt.reach_s))
			if tt.k >= 1.0:
				tt.ring_k = minf(1.0, tt.ring_k + dt / SNAP)
				tt.held += dt
				if tt.held >= HOLD:
					tt.fading = true
		_place_tether(tt)


## A beam's drawings: its shade and light, each half of its ring's, its focus's.
func _dress_tether(tt: Tether) -> void:
	var front: Control = field_front if field_front != null else self
	var far: Control = back if back != null else self
	tt.nodes = [_field_node(front, false, 0, 1.0), _field_node(front, true, 0, 1.0),
		_field_node(far, false, 1, -1.0), _field_node(far, true, 1, -1.0),
		_field_node(front, false, 1, 1.0), _field_node(front, true, 1, 1.0),
		_field_node(front, false, 2, 1.0), _field_node(front, true, 2, 1.0)]


func _field_node(parent: Control, light: bool, mode: int, half: float) -> FieldShape:
	var n := FieldShape.new()
	var m := ShaderMaterial.new()
	m.shader = GLOW_SHADER if light else SHADE_SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("half_dir", half)
	m.set_shader_parameter("pad", CLAMP_PAD)
	m.set_shader_parameter("near_w", BEAM_NEAR)
	if light:
		m.set_shader_parameter("tint", Palette.FIELD)
	else:
		m.set_shader_parameter("shade", Palette.FIELD_EDGE)
	n.material = m
	parent.add_child(n)
	return n


func _free_tether(tt: Tether) -> void:
	for n in tt.nodes:
		if is_instance_valid(n):
			n.queue_free()
	tt.nodes = []


## A beam's drawings where it stands now: the beam from its Frame's emitter to its ring's middle,
## lit as far as it has reached; the ring round its Sprite, snapped in once the beam arrives; all of it
## fading as it lets go.
func _place_tether(tt: Tether) -> void:
	if tt.nodes.size() < 8:
		return
	var tips := _emitter_points(tt.mi)
	var v := _view_of(tt.foe)
	if v != null:
		var r := v.drawing_rect()
		tt.last_c = _local(v.get_global_transform() * Vector2(r.get_center().x, r.position.y + r.size.y * CLAMP_AT))
		tt.last_rx = maxf(CLAMP_MIN, r.size.x * CLAMP)
	var c := tt.last_c
	var reach := 1.0 if tt.fading else _ease(clampf(tt.k, 0.0, 1.0))
	var fade := clampf(tt.k, 0.0, 1.0) if tt.fading else 1.0
	var seen := c != Vector2.ZERO and not tips.is_empty() and c.distance_to(tips[0]) > 4.0
	for n in tt.nodes:
		(n as FieldShape).visible = seen
	if not seen:
		return
	var j := _focus_point(tt.mi, tips, c)
	var arm := (tips[0] as Vector2).distance_to(j)
	var share := arm / maxf(1.0, arm + j.distance_to(c))   # the arms' share of the way, so the light reaches the focus first
	var beams := _beam_quads(tips, j, c, share)
	var rx := tt.last_rx * CLAMP_PAD
	var ry := tt.last_rx * CLAMP_TILT * CLAMP_PAD
	var square := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	var ring := [[PackedVector2Array([c + Vector2(-rx, -ry), c + Vector2(rx, -ry), c + Vector2(rx, ry), c + Vector2(-rx, ry)]), square]]
	var f := FOCUS_R
	var focus := [[PackedVector2Array([j + Vector2(-f, -f), j + Vector2(f, -f), j + Vector2(f, f), j + Vector2(-f, f)]), square]]
	var focus_k := smoothstep(share - 0.02, share + 0.06, reach)
	for k in range(8):
		var n: FieldShape = tt.nodes[k]
		n.quads = beams if k < 2 else (ring if k < 6 else focus)
		var m := n.material as ShaderMaterial
		m.set_shader_parameter("reach", reach if k < 2 else (tt.ring_k if k < 6 else focus_k))
		m.set_shader_parameter("fade", fade)
		if k % 2 == 1:
			m.set_shader_parameter("clock", tt.t)
			m.set_shader_parameter("span", arm + j.distance_to(c))
		n.queue_redraw()


## Where its arms join: on the way from its prongs to its Sprite, clear above its Frame's gauges (the top
## of what the Frame's view draws), never past two thirds of the way.
func _focus_point(mi: int, tips: Array, c: Vector2) -> Vector2:
	var m: Vector2 = tips[0]
	if tips.size() > 1:
		m = ((tips[0] as Vector2) + (tips[1] as Vector2)) * 0.5
	var way := c - m
	var n := way.length()
	if n < 8.0:
		return m
	var u := way / n
	var along := n * 0.3
	var mv = mech_view.call(mi) if mech_view.is_valid() else null
	if mv is UnitView and u.y < -0.05:
		var top := _local((mv as UnitView).get_global_transform() * Vector2(0.0, (mv as UnitView).drawn_top())).y - GAUGE_CLEAR
		along = (m.y - top) / -u.y
	return m + u * clampf(along, 24.0, n * 0.66)


## The field's beam as strips of quads: an arm from each prong's tip to the focus `j`, bowing a little
## out from the line between them, away from the other prong, and one beam on from the focus to the
## Sprite. UV.x runs from the tips to the Sprite along the whole way, the arms its first `share`, so the
## shader's taper, flow, rings and reach follow it from the prongs through the focus; UV.y runs across.
func _beam_quads(tips: Array, j: Vector2, c: Vector2, share: float) -> Array:
	var quads: Array = []
	var middle: Vector2 = tips[0]
	if tips.size() > 1:
		middle = ((tips[0] as Vector2) + (tips[1] as Vector2)) * 0.5
	if tips.size() > 1:
		for p: Vector2 in tips:
			var axis := j - p
			var n := axis.length()
			if n < 2.0:
				continue
			var u := axis / n
			var off := p - middle
			off -= u * off.dot(u)
			var bow := off.normalized() * minf(n * BEAM_BOW, BEAM_BOW_MAX) if off.length() > 0.5 else Vector2.ZERO
			_strip(quads, p, (p + j) * 0.5 + bow, j, 0.0, share, BEAM_SEGS / 2)
	else:
		_strip(quads, middle, (middle + j) * 0.5, j, 0.0, share, BEAM_SEGS / 2)
	_strip(quads, j, (j + c) * 0.5, c, share, 1.0, BEAM_SEGS)
	return quads


## A strip of quads along a curve from `a` through `ctrl` to `b`, its UV.x running from `x0` to `x1`.
func _strip(quads: Array, a: Vector2, ctrl: Vector2, b: Vector2, x0: float, x1: float, segs: int) -> void:
	var at := a
	var side := _bez_d(a, ctrl, b, 0.0).normalized().orthogonal() * BEAM_W
	for k in range(1, segs + 1):
		var t := float(k) / float(segs)
		var u0 := lerpf(x0, x1, float(k - 1) / float(segs))
		var u1 := lerpf(x0, x1, t)
		var next := _bez(a, ctrl, b, t)
		var next_side := _bez_d(a, ctrl, b, t).normalized().orthogonal() * BEAM_W
		quads.append([PackedVector2Array([at - side, next - next_side, next + next_side, at + side]),
			PackedVector2Array([Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)])])
		at = next
		side = next_side


## Where a Frame's field leaves it: its two prongs' tips (PRONGS) on its model as it stands now (they
## turn with the turret), or its entry's muzzle alone where the model has no prongs.
func _emitter_points(mi: int) -> Array:
	var mv = mech_view.call(mi) if mech_view.is_valid() else null
	var v3 = mech_3d.call(mi) if mech_3d.is_valid() else null
	var out: Array = []
	if mv is UnitView and v3 is MechView3D:
		for part in PRONGS:
			var px = (v3 as MechView3D).part_tip_px(part)
			if px is Vector2:
				out.append(_local((mv as UnitView).get_global_transform() * ((mv as UnitView).sprite_at.position + px)))
	if out.is_empty():
		var a := _emitter_point(mi)
		if a != Vector2.ZERO:
			out.append(a)
	return out


## The debug cycle: the first machine with the field, or the first machine, firing it at one live
## Sprite after another, FIELD_DEBUG_EVERY apart, its turret turned onto each first as a use turns it.
func _field_debug() -> void:
	if _clock < _field_debug_at:
		return
	_field_debug_at = _clock + FIELD_DEBUG_EVERY
	var mi := 0
	for k in range(sk.mechs.size()):
		if _field_entry(sk.mechs[k]) != null:
			mi = k
			break
	var foes: Array = []
	for f in sk.field_foes():
		if f.alive() and _view_of(f) != null:
			foes.append(f)
	if foes.is_empty() or not sk.mechs[mi].alive():
		return
	_field_debug_n += 1
	var foe: Foe = foes[_field_debug_n % foes.size()]
	var turn := 0.0
	var entry := _field_entry(sk.mechs[mi])
	var v3 = mech_3d.call(mi) if mech_3d.is_valid() else null
	if entry != null and v3 is MechView3D and bearing.is_valid():
		var view := v3 as MechView3D
		var deg := wrapf(float(bearing.call(mi, foe)) - view.aim_rest(entry.component), -180.0, 180.0)
		if view.aim_at(entry.component, deg, REACH + HOLD):
			turn = MechRig.AIM_UP
	fire(mi, foe, turn, turn + REACH)


func _step(d: Drone, dt: float) -> void:
	if d.state == GONE:
		return
	if d.state == FALLING:
		_fall(d, dt)
		return
	var ms: Skirmish.MechState = sk.mechs[d.mi]
	if not ms.alive() and not _held():
		machine_lost(d.mi)   # its wreck played with no word (a screen laid again over it)
		return
	var want: Foe = d.goal if _held() else _want(d)
	if d.goal != null and not d.goal.alive() and not _held():
		want = null
	match d.state:
		DOCKED:
			if want != null:
				_launch(d, want)
		LAUNCH:
			d.timer += dt
			if want == null and not _held():
				d.state = DOCKED   # recalled before it left: the bay shuts on it
				_key(d, false)
				return
			if want != null:
				d.goal = want
			if d.timer >= HANDOFF:
				d.pos = _dock_point(d)
				d.node.visible = true
				_hop(d, d.goal)
		HOP:
			if want != d.goal:
				if want == null:
					_head_home(d)
				else:
					_hop(d, want)
			_fly(d, dt, _entry(d))
			if d.t >= 1.0:
				d.state = RING_ON
				d.launched = false
		RING_ON:
			if want != d.goal:
				if want == null:
					d.state = HANG_ON
					d.timer = 0.0
				else:
					_hop(d, want)
			else:
				_ring(d, dt)
		HANG_ON:
			d.timer += dt
			d.bank = lerpf(d.bank, 0.0, minf(1.0, dt * 6.0))
			if want != null:
				_hop(d, want)
			elif d.timer >= HANG:
				_head_home(d)
		HOME:
			if want != null:
				_hop(d, want)
			else:
				_fly(d, dt, _dock_point(d))
				if d.t >= 1.0:
					_dock(d)
					return
	_zap_step(d, dt)
	_place(d)


## Out of the bay: the form plays, and the flying drone takes over at HANDOFF.
func _launch(d: Drone, goal: Foe) -> void:
	d.goal = goal
	d.state = LAUNCH
	d.timer = 0.0
	d.grow = 0.0
	d.alpha = 1.0
	if not _key(d, true):
		d.timer = HANDOFF   # a machine drawn without the form: straight off its back
	else:
		Sound.play("vent", -10.0)   # the halves sliding open


func _key(d: Drone, on: bool) -> bool:
	var v3 = mech_3d.call(d.mi) if mech_3d.is_valid() else null
	return v3 is MechView3D and (v3 as MechView3D).key_form(FORM, on)


## Onto a Sprite from wherever it is: a shallow arc, its time by its length.
func _hop(d: Drone, goal: Foe) -> void:
	var was_launch := d.state == LAUNCH
	d.goal = goal
	d.state = HOP
	d.from = d.pos
	d.t = 0.0
	d.centred = false
	d.launched = was_launch
	var ring := _ring_of(d)
	var c: Vector2 = ring[0]
	var r: Vector2 = ring[1]
	# It joins the ring where the line from it meets the ring, on the near side.
	var off := d.pos - c
	d.angle = atan2(maxf(0.25, off.y / maxf(1.0, r.y)), off.x / maxf(1.0, r.x))
	d.span = clampf(d.pos.distance_to(_entry(d)) / CRUISE, HOP_MIN, HOP_MAX)


func _head_home(d: Drone) -> void:
	d.goal = null
	d.state = HOME
	d.from = d.pos
	d.t = 0.0
	d.span = clampf(d.pos.distance_to(_dock_point(d)) / CRUISE, HOP_MIN, HOP_MAX)


## Back on the pad: the flying drone gone and the form played back (the seat comes up with the
## docked drone, the lift sinks, the halves close).
func _dock(d: Drone) -> void:
	d.state = DOCKED
	d.node.visible = false
	d.goal = null
	_key(d, false)


## A hop's step: along the arc from where it left to `to` (live: a Sprite that moves, a turret that
## turns), nose along the path, banking into the turn; its size up as it climbs off the pad and down
## as it comes onto it.
func _fly(d: Drone, dt: float, to: Vector2) -> void:
	d.t = minf(1.0, d.t + dt / maxf(0.05, d.span))
	var s := d.t * d.t * (3.0 - 2.0 * d.t)
	var ctrl := _arc_ctrl(d.from, to)
	var was := d.pos
	d.pos = _bez(d.from, ctrl, to, s)
	var dir := _bez_d(d.from, ctrl, to, s)
	if dir.length() > 1.0:
		var want := _yaw_of(dir)
		var turn := wrapf(want - d.heading, -180.0, 180.0)
		d.heading = d.heading + turn * minf(1.0, dt * 10.0)
		d.bank = lerpf(d.bank, clampf(turn * 0.9, -BANK_MAX, BANK_MAX), minf(1.0, dt * 8.0))
	var speed := (d.pos - was).length() / maxf(0.001, dt)
	d.nose = lerpf(d.nose, -NOSE * clampf(speed / CRUISE, 0.0, 1.0), minf(1.0, dt * 6.0))
	if d.state == HOME:
		d.grow = 1.0 - _ease(clampf((d.t - 0.35) / 0.65, 0.0, 1.0))
	elif d.launched:
		d.grow = _ease(clampf(d.t / 0.6, 0.0, 1.0))
	else:
		d.grow = 1.0
	d.behind = false


## Round its Sprite: slow, its lens turned in, bobbing, the ring following the Sprite.
func _ring(d: Drone, dt: float) -> void:
	var ring := _ring_of(d)
	var c: Vector2 = ring[0]
	if not d.centred:
		d.centre = c
		d.centred = true
	d.centre = d.centre.lerp(c, minf(1.0, dt * FOLLOW))
	d.angle = wrapf(d.angle + dt * TAU / LAP, 0.0, TAU)
	var r: Vector2 = ring[1]
	var dip := _dip(d)
	var at := d.centre + Vector2(cos(d.angle) * r.x, sin(d.angle) * r.y) * (1.0 - DIP * dip)
	at.y += sin(_clock * 2.3 + d.phase) * BOB + 10.0 * dip
	d.pos = at
	var inward := d.centre - d.pos
	if inward.length() > 1.0:
		var want := _yaw_of(inward)
		d.heading = d.heading + wrapf(want - d.heading, -180.0, 180.0) * minf(1.0, dt * 9.0)   # its lens held on its Sprite all the way round
	# It strafes round with its lens in, always sliding to its own left: it leans that way.
	d.bank = lerpf(d.bank, 9.0, minf(1.0, dt * 4.0))
	d.nose = lerpf(d.nose, -3.0 - 10.0 * dip, minf(1.0, dt * 6.0))
	d.grow = lerpf(d.grow, 1.0, minf(1.0, dt * 4.0))
	# The far side of the ring is behind its Sprite.
	var s := sin(d.angle)
	if d.behind and s > 0.08:
		d.behind = false
	elif not d.behind and s < -0.08:
		d.behind = true


func _dip(d: Drone) -> float:
	if d.zap_t < 0.0:
		return 0.0
	return sin(clampf(d.zap_t / ZAP, 0.0, 1.0) * PI)


func _zap_step(d: Drone, dt: float) -> void:
	if d.zap_at >= 0.0 and _clock >= d.zap_at:
		d.zap_at = -1.0
		if d.state == RING_ON:
			d.zap_t = 0.0
			if d.view != null and d.view.rig != null:
				d.view.rig.play("zap")
	if d.zap_t >= 0.0:
		d.zap_t += dt
		if d.zap_t >= ZAP:
			d.zap_t = -1.0


func _fall(d: Drone, dt: float) -> void:
	d.timer += dt
	d.fall_v.y += 1100.0 * dt
	d.pos += d.fall_v * dt
	d.spin += dt * 260.0 * signf(d.fall_v.x if d.fall_v.x != 0.0 else 1.0)
	d.bank = d.spin
	d.nose = lerpf(d.nose, -35.0, minf(1.0, dt * 3.0))
	d.alpha = clampf(1.0 - (d.timer - FALL * 0.45) / (FALL * 0.55), 0.0, 1.0)
	if d.timer >= FALL:
		d.state = GONE
		d.node.visible = false
		return
	_place(d)


## Where its drawing goes: its place, its layer (behind its Sprite on the ring's far side), its
## render steered.
func _place(d: Drone) -> void:
	var home: Control = back if d.behind and back != null else self
	if d.node.get_parent() != home:
		d.node.get_parent().remove_child(d.node)
		home.add_child(d.node)
	var size := _draw_size(d)
	d.node.position = d.pos - size * 0.5
	d.node.size = size
	d.node.modulate.a = d.alpha
	if d.view != null:
		d.view.steer_deg = Vector3(d.nose, d.heading, d.bank)
		if scan_y.is_valid() and size.y > 0.0:
			d.view.set_sweep_screen((float(scan_y.call()) - d.node.position.y) / maxf(1.0, d.node.size.y) * float(d.view.size.y))
	d.node.queue_redraw()


## Its drawn size: its render at its docked size on the pad (the seat's scale on its machine's model
## beside its own), and aloft at FLY_SPAN across its longest reach (its frame holds that reach at the
## view's FILL), grown between the two as it climbs and shrunk as it comes down.
func _draw_size(d: Drone) -> Vector2:
	if d.view == null or d.view.texture == null:
		return Vector2(56.0, 56.0) * lerpf(0.5, 1.0, d.grow)
	var tex := Vector2(d.view.size) / d.view.density
	var aloft := FLY_SPAN / maxf(1.0, tex.x * MechView3D.FILL)
	return tex * lerpf(_scale(d), aloft, d.grow)


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


func _scale(d: Drone) -> float:
	var own := d.view.unit_px() if d.view != null else 0.0
	var v3 = mech_3d.call(d.mi) if mech_3d.is_valid() else null
	var docked := (v3 as MechView3D).seat_unit_px(SEAT) if v3 is MechView3D else 0.0
	if own <= 0.0 or docked <= 0.0:
		return 0.62
	return docked * DOCK_K / own


## Its drawing (DroneSprite's): the render, or the placeholder glyph in its maker's ink.
func draw_drone(ci: Control, d: Drone) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	if d.view != null and d.view.texture != null:
		ci.draw_texture_rect(d.view.texture, r, false, Color(LIFT_LIGHT, LIFT_LIGHT, LIFT_LIGHT, 1.0))
		return
	Glyphs.draw(ci, "drone", r.get_center(), r.size.x * 0.8, Color(Palette.HUD, 0.95), 2.5)


## The Enforcer's spark (zap): a jagged arc from the drone's fork to its Sprite's middle, redrawn each
## frame while it lasts (the field's beams are nodes of their own: _place_tether).
func _draw() -> void:
	for d in _drones:
		if d.zap_t < 0.0 or d.goal == null:
			continue
		var to: Vector2 = d.last_c + Vector2(0.0, 8.0)
		var from: Vector2 = d.pos
		var k := 1.0 - clampf(d.zap_t / ZAP, 0.0, 1.0)
		var pts := PackedVector2Array()
		var n := 7
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_clock * 30.0) + d.mi * 97
		var side := (to - from).orthogonal().normalized()
		for j in range(n + 1):
			var u := float(j) / float(n)
			var jitter := 0.0 if j == 0 or j == n else rng.randf_range(-9.0, 9.0)
			pts.append(from.lerp(to, u) + side * jitter)
		draw_polyline(pts, Color(ZAP_COLOUR, 0.35 * k), 9.0, true)
		draw_polyline(pts, Color(ZAP_COLOUR, 0.95 * k), 3.0, true)
		draw_polyline(pts, Color(Color.WHITE, 0.9 * k), 1.2, true)


## Where a Frame's field leaves it: the muzzle of the field's entry on its model, as it stands now
## (the prongs turn with the turret); the top of its drawing where it has no model.
func _emitter_point(mi: int) -> Vector2:
	var mv = mech_view.call(mi) if mech_view.is_valid() else null
	if not (mv is UnitView):
		return Vector2.ZERO
	var v := mv as UnitView
	var v3 = mech_3d.call(mi) if mech_3d.is_valid() else null
	var lock := _field_entry(sk.mechs[mi])
	var px := Vector2.ZERO
	if v3 is MechView3D and lock != null:
		px = v.sprite_at.position + (v3 as MechView3D).muzzle_px(lock.component)
	else:
		var r := v.drawing_rect()
		px = Vector2(r.get_center().x, r.position.y + r.size.y * 0.2)
	return _local(v.get_global_transform() * px)


## Where the pad is on the screen: the seat on its machine's lift, as its model stands now; the top
## of its machine's drawing where it has no model.
func _dock_point(d: Drone) -> Vector2:
	var mv = mech_view.call(d.mi) if mech_view.is_valid() else null
	if not (mv is UnitView):
		return d.pos
	var v := mv as UnitView
	var v3 = mech_3d.call(d.mi) if mech_3d.is_valid() else null
	var px := Vector2.ZERO
	if v3 is MechView3D:
		px = v.sprite_at.position + (v3 as MechView3D).seat_px(SEAT)
	else:
		var r := v.drawing_rect()
		px = Vector2(r.get_center().x, r.position.y + r.size.y * 0.3)
	return _local(v.get_global_transform() * px)


## Its ring on its Sprite, [middle, half-size]: the middle up the Sprite's drawing, where its body
## is; the half-width the drawing's at a share, never tighter than RING_MIN, the height tilted to the
## floor's angle. Where the Sprite's view has gone (a kill clears its slot at once, its death played
## by a stand-in), the ring as it was last seen, so it hangs where its Sprite fell.
func _ring_of(d: Drone) -> Array:
	var v := _view_of(d.goal)
	if v != null:
		var r := v.drawing_rect()
		d.last_c = _local(v.get_global_transform() * Vector2(r.get_center().x, r.position.y + r.size.y * RING_AT))
		var w := maxf(RING_MIN, r.size.x * RING)
		d.last_r = Vector2(w, w * RING_TILT)
	elif d.last_r == Vector2.ZERO:
		d.last_c = d.pos
		d.last_r = Vector2(RING_MIN, RING_MIN * RING_TILT)
	return [d.last_c, d.last_r]


## Where a hop to its Sprite ends: the point on the ring it joins.
func _entry(d: Drone) -> Vector2:
	if d.goal == null:
		return _dock_point(d)
	var ring := _ring_of(d)
	var c: Vector2 = ring[0]
	var r: Vector2 = ring[1]
	return c + Vector2(cos(d.angle) * r.x, sin(d.angle) * r.y)


func _local(global: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * global


## The arc's bow: off the line between its ends to the side that is up the screen (to the left on a
## climb straight up), a share of its length and never more than twice CLIMB, so a hop across
## climbs and comes down and a hop up the field swings round.
static func _arc_ctrl(a: Vector2, b: Vector2) -> Vector2:
	var line := b - a
	var n := line.length()
	if n < 1.0:
		return a
	var side := line.orthogonal() / n
	if side.y > 0.0 or (is_zero_approx(side.y) and side.x > 0.0):
		side = -side
	return (a + b) * 0.5 + side * minf(n * ARC, CLIMB * 2.0)


static func _bez(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u + c * 2.0 * u * t + b * t * t


static func _bez_d(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return (c - a) * 2.0 * (1.0 - t) + (b - c) * 2.0 * t


## The turntable's yaw for a nose pointing along `dir` on the screen (up the screen is away from the
## camera, foreshortened by the floor's 30 degrees): its front faces the camera at nought, and the
## camera looks at the model from its front, so the screen's right is the model's -x (a yaw of 90
## points the nose to the right of the screen).
static func _yaw_of(dir: Vector2) -> float:
	return rad_to_deg(atan2(dir.x, dir.y / sin(deg_to_rad(MechView3D.PITCH))))
