class_name LightsLayer
extends Control

## The siege battery's lights over the enemy's slots (Ryan, 30 November: "It fires all 4 cannons at full
## power, which create a series of glowing lights in a pattern over the enemy ranks (like in a Gundam
## anime) ... At the end of the round, the lights explode"):
## - standing, from the use until the round ends: each light a star of its own over its slot, a soft
##   dark disc under it (Palette.LIGHTS_EDGE) so it reads on the bright grounds, its core breathing,
##   four rays off it and a ring running out from it again and again, so a lit slot reads by its
##   motion and its shape as well as its colour;
## - aimed: while the die in hand holds the lights over a slot, the wave's slots show where they would
##   stand, dashed rings turning, no core;
## - bursting, as the round ends (the screen's replay of the enemy's turn, its last beat): each flares,
##   a flash filling its slot and a ring thrown out over the slots its Spread and Penetrate reach, and
##   is gone.
## Lean hotter on a phone (CLAUDE.md): every size here starts at the big end. RIFTGATE_LIGHTS_DEBUG=1
## lays a wave, bursts it every few seconds and lays the other, to judge it running (CLAUDE.md: a
## visual effect is judged running, never from a still).

static var DEBUG := OS.get_environment("RIFTGATE_LIGHTS_DEBUG") == "1"

const CORE := 11.0           # design px, the core's radius at rest
const HALO := 34.0           # its glow's, and the dark disc's under it
const RAY := 46.0            # its four rays' reach
const RING := 58.0           # how far its running ring runs out
const BREATH := 1.4          # seconds a breath of the core
const RUN := 1.0             # seconds a ring takes to run out
const BURST := 0.8           # seconds a burst flashes and fades
const DEBUG_EVERY := 3.0     # seconds between the debug switch's bursts
const RISE := 0.6            # the light's height in its slot, a share of the slot from its top: over the Sprite's body, clear of its intent plate above and its chips below

## The slot's rect in global coordinates, func(rank: int, col: int) -> Rect2 (the screen's).
var slot_rect: Callable
var columns := 4
var standing: Array[Vector2i] = []
var aimed: Array[Vector2i] = []
var _bursts: Array = []      # [slot, seconds since it burst; under nought, still waiting]
var _held := {}              # slot -> the layer's clock when its light shows: laid by a shot still on its way (hold)
var _t := 0.0
var _debug_t := 0.0
var _debug_parity := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


## The lights standing and the wave the die in hand is aimed at, as the screen reads them.
func show_lights(lit: Array[Vector2i], aim: Array[Vector2i]) -> void:
	if DEBUG:
		return   # the switch lays its own
	standing = lit
	aimed = aim
	queue_redraw()


## Lights a shot has laid but not yet reached: each shows `seconds` on, as the shot lands.
func hold(slots: Array[Vector2i], seconds: float) -> void:
	for s in slots:
		_held[s] = _t + seconds


## The lights bursting, `delay` seconds on: each flares on its slot and is gone.
func burst(slots: Array[Vector2i], delay := 0.0) -> void:
	for s in slots:
		_bursts.append([s, -delay])
		standing.erase(s)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	for b in _bursts:
		b[1] = float(b[1]) + delta
	_bursts = _bursts.filter(func(b: Array) -> bool: return float(b[1]) < BURST)
	if DEBUG:
		_debug_t += delta
		if standing.is_empty() and _bursts.is_empty():
			standing = _wave(_debug_parity)
			_debug_parity = 1 - _debug_parity
			_debug_t = 0.0
		elif _debug_t >= DEBUG_EVERY and not standing.is_empty():
			burst(standing.duplicate())
	queue_redraw()


## One wave across the columns, its slots by parity (Skirmish.light_wave's).
func _wave(parity: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in [0, 1]:
		for c in range(columns):
			if (r + c) % 2 == parity:
				out.append(Vector2i(r, c))
	return out


## Where a light stands over its slot, in this layer's own coordinates; and the slot's width.
func _at(s: Vector2i) -> Vector2:
	if not slot_rect.is_valid():
		return Vector2.ZERO
	var r: Rect2 = slot_rect.call(s.x, s.y)
	return get_global_transform().affine_inverse() * (r.position + Vector2(r.size.x * 0.5, r.size.y * RISE))


func _span(s: Vector2i) -> float:
	if not slot_rect.is_valid():
		return 100.0
	var r: Rect2 = slot_rect.call(s.x, s.y)
	return (get_global_transform().affine_inverse().basis_xform(r.size)).x


func _draw() -> void:
	for s in aimed:
		if not standing.has(s):
			_draw_aim(_at(s))
	for i in range(standing.size()):
		if float(_held.get(standing[i], -1.0)) <= _t:
			_draw_light(_at(standing[i]), float(i) * 0.23)
	for b in _bursts:
		if float(b[1]) >= 0.0:
			_draw_burst(_at(b[0]), _span(b[0]), float(b[1]) / BURST)


## A standing light: the dark disc, the glow, the breathing core, its four rays and a ring running
## out. `phase` staggers the lights so the wave shimmers rather than pulsing as one.
func _draw_light(c: Vector2, phase: float) -> void:
	var breath := 0.5 + 0.5 * sin(TAU * (_t / BREATH + phase))
	draw_circle(c, HALO, Color(Palette.LIGHTS_EDGE, 0.62))
	for k in range(4):
		var r := HALO * (1.0 - 0.18 * k)
		draw_circle(c, r, Color(Palette.LIGHTS, 0.06 + 0.04 * k + 0.05 * breath))
	var core := CORE * (0.9 + 0.3 * breath)
	draw_circle(c, core + 3.0, Palette.LIGHTS_EDGE)
	draw_circle(c, core, Palette.LIGHTS)
	for k in range(4):
		var a := PI * 0.25 + k * PI * 0.5 + 0.2 * sin(TAU * _t / (BREATH * 3.0))
		var dir := Vector2(cos(a), sin(a))
		var reach := RAY * (0.8 + 0.25 * breath)
		draw_line(c + dir * (core + 2.0), c + dir * reach, Palette.LIGHTS_EDGE, 6.0)
		draw_line(c + dir * (core + 2.0), c + dir * reach, Palette.LIGHTS, 2.5)
	var run := fposmod(_t / RUN + phase, 1.0)
	var rr := lerpf(core, RING, run)
	var fade := 1.0 - run
	draw_arc(c, rr, 0.0, TAU, 40, Color(Palette.LIGHTS_EDGE, 0.7 * fade), 6.0)
	draw_arc(c, rr, 0.0, TAU, 40, Color(Palette.LIGHTS, fade), 3.0)


## Where a light would stand: a dashed ring turning, on its dark edge, no core.
func _draw_aim(c: Vector2) -> void:
	var dashes := 10
	var turn := _t * 0.8
	for k in range(dashes):
		var a0 := turn + k * TAU / dashes
		var a1 := a0 + TAU / dashes * 0.55
		draw_arc(c, HALO * 0.8, a0, a1, 6, Palette.LIGHTS_EDGE, 7.0)
		draw_arc(c, HALO * 0.8, a0, a1, 6, Palette.LIGHTS, 3.5)
	draw_circle(c, 4.0, Palette.LIGHTS)


## A light bursting, `k` from nought to one: a flash filling its slot and a ring thrown out as far as
## the slots beside it, both gone as it ends.
func _draw_burst(c: Vector2, span: float, k: float) -> void:
	var fade := 1.0 - k
	var flash := lerpf(CORE * 2.0, span * 0.55, minf(1.0, k * 2.5))
	draw_circle(c, flash, Color(Palette.LIGHTS_EDGE, 0.45 * fade))
	draw_circle(c, flash * 0.85, Color(Palette.LIGHTS, 0.85 * fade))
	var ring := lerpf(CORE, span * 1.1, k)
	draw_arc(c, ring, 0.0, TAU, 48, Color(Palette.LIGHTS_EDGE, 0.6 * fade), 9.0)
	draw_arc(c, ring, 0.0, TAU, 48, Color(Palette.LIGHTS, fade), 4.0)
