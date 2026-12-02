class_name ShotTrail
extends Node2D

## The shot crossing the field, the game's own (Ryan, 14 November, on the simple version he had
## tabled on 3 November as maybe too busy: "Shot trails adds a lot to both immersion and to
## readibility. Let's keep it"). From the firing machine to what it fires at, a tracer for a
## direct shot, an arc for a launcher's, a beam held for the blow's length, nothing for a weapon
## that lunges (MuzzleFlare.lunges; its lunge is the travel), landing when the blow's sound says
## it lands. Its colour is the shot's flare's (MuzzleFlare), which carries no meaning in play.
## A status a machine lays from its model's parts flies as one too (Ryan, 2 December, of the
## Echidna: "is there a way to actually incorporate the spines into when it applies Sonic
## Needle"): a needle, a thin hot streak off a bead that rings where it buries itself, and the bolt
## its needles fire, a jagged arc snapping from the bristle to every conductor, held a beat.

enum { TRACER, ARC, BEAM, NEEDLE, BOLT }
const STREAK := 0.28      # a tracer's streak, this share of its run
const HOLD := 0.18        # a beam held this long past the blow's landing
const FADE := 0.12        # and anything gone this long after
const MIN_FLIGHT := 0.12  # the shortest a shot takes, for a blow whose sound lands at once
const NEEDLE_STREAK := 0.45   # a needle's streak, this share of its run: longer and thinner than a tracer's
const RING := 0.3         # a needle's ring spreading where it lands, this long
const JAG := 0.05         # a bolt's arc snaps to a new path this often

var kind := TRACER
var from := Vector2.ZERO
var to := Vector2.ZERO
var colour := Color.WHITE
var start := 0.0      # seconds from now that it leaves the muzzle
var flight := 0.2     # seconds it takes to land
var _t := 0.0
var _rng := RandomNumberGenerator.new()   # a bolt's jags
var _jag_at := -1.0                       # when its arc last snapped to a new path
var _jags := PackedVector2Array()         # and that path


## The trail a component's shot takes: none for a weapon that lunges (MuzzleFlare.lunges: melee
## with nothing that crosses the field; the lunge is the travel), a beam for a laser's (its tag),
## an arc for an indirect weapon's (its reach: lobbed over the front), else a tracer, a shotgun
## tagged melee among them; -1 for none.
static func kind_for(c: Dictionary) -> int:
	var tags = c.get("tags", [])
	tags = tags if tags is Array else []
	if MuzzleFlare.lunges(tags, str(c.get("shape", ""))):
		return -1
	if (tags as Array).has("beam"):
		return BEAM
	var face = c.get("face", {})
	if face is Dictionary and str(face.get("reach", "direct")) == "indirect":
		return ARC
	return TRACER


static func make(k: int, a: Vector2, b: Vector2, col: Color, leaves: float, lands: float) -> ShotTrail:
	var s := ShotTrail.new()
	s.kind = k
	s.from = a
	s.to = b
	s.colour = col
	s.start = maxf(0.0, leaves)
	s.flight = maxf(MIN_FLIGHT, lands - leaves)
	s.z_index = 20
	return s


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > start + flight + maxf(HOLD, RING if kind == NEEDLE else 0.0) + FADE:
		queue_free()


## Where an arc stands `s` of the way along: a lobbed shell rises over the field and drops onto
## its target. The field runs up the glass, so a rise straight up would lie along the shot and
## read as a tracer: it bows out to the side it came from as well, and peaks above the target.
func arc_at(s: float) -> Vector2:
	var d := from.distance_to(to)
	var side := 1.0 if from.x >= to.x else -1.0
	var mid := (from + to) * 0.5 + Vector2(side * 0.25 * d, -0.5 * d)
	var u := 1.0 - s
	return from * u * u + mid * 2.0 * u * s + to * s * s


func _draw() -> void:
	var u := (_t - start) / flight
	if u < 0.0:
		return
	var after := maxf(0.0, _t - start - flight)
	# Drawn hot (a phone's glass wants every mark louder than the desk suggests): a soft glow
	# under a bright line, a white-hot head.
	match kind:
		BEAM:
			var a := 1.0 if after <= HOLD else clampf(1.0 - (after - HOLD) / FADE, 0.0, 1.0)
			var flick := 0.8 + 0.2 * sin(_t * 70.0)
			draw_line(from, to, Color(colour, 0.35 * a * flick), 16.0, true)
			draw_line(from, to, Color(colour, 0.95 * a), 6.0, true)
			draw_line(from, to, Color(1.0, 1.0, 1.0, 0.85 * a), 2.0, true)
		ARC:
			if u > 1.0 + FADE / flight:
				return
			var head := clampf(u, 0.0, 1.0)
			var pts := PackedVector2Array()
			for k in range(9):
				pts.append(arc_at(clampf(head - STREAK + STREAK * float(k) / 8.0, 0.0, 1.0)))
			var a2 := clampf(1.0 - after / FADE, 0.0, 1.0)
			draw_polyline(pts, Color(colour, 0.3 * a2), 14.0, true)
			draw_polyline(pts, Color(colour, 0.95 * a2), 6.0, true)
			draw_circle(arc_at(head), 7.0, Color(1.0, 1.0, 0.9, a2))
		NEEDLE:
			# A fine streak, hot to its sharp head, then a thin double ring spreading where it buries
			# itself. Fine and a little see-through, the one mark drawn quieter than the rest (Ryan,
			# 2 December, of its first cut, hot and wide in amber: "needle is good, but a bit too much
			# ... sharper effects (i.e. less wide), a little translucency"); its core is its colour
			# paled toward white (core_of).
			var h2 := clampf(u, 0.0, 1.0)
			var a4 := clampf(1.0 - after / FADE, 0.0, 1.0)
			var core4 := core_of(colour)
			if a4 > 0.0:
				var tail2 := from.lerp(to, clampf(h2 - NEEDLE_STREAK, 0.0, 1.0))
				var tip2 := from.lerp(to, h2)
				draw_line(tail2, tip2, Color(colour, 0.25 * a4), 6.0, true)
				draw_line(tail2, tip2, Color(colour, 0.8 * a4), 2.5, true)
				draw_line(tail2.lerp(tip2, 0.5), tip2, Color(core4, 0.85 * a4), 1.2, true)
				draw_circle(tip2, 2.2, Color(core4, 0.9 * a4))
			if after > 0.0 and after < RING:
				var r := after / RING
				for k in range(2):
					var rk := clampf(r * 1.3 - 0.3 * k, 0.0, 1.0)
					if rk > 0.0:
						var ra := 1.0 - rk
						draw_arc(to, 6.0 + 30.0 * rk, 0.0, TAU, 40, Color(colour, 0.3 * ra), 4.0 - k, true)
						draw_arc(to, 6.0 + 30.0 * rk, 0.0, TAU, 40, Color(core4, 0.75 * ra), 1.5 - 0.5 * k, true)
		BOLT:
			# A jagged arc grown from the bristle to the conductor over its flight, snapping to a new
			# path every JAG, held a beat past its landing and gone; fine and a little see-through, as
			# the needles it fires are.
			var a5 := 1.0 if after <= HOLD else clampf(1.0 - (after - HOLD) / FADE, 0.0, 1.0)
			if a5 <= 0.0:
				return
			if _jag_at < 0.0 or _t - _jag_at >= JAG:
				_jag_at = _t
				_jags = jags(from, to, _rng)
			var reach := clampf(u, 0.0, 1.0)
			var shown := PackedVector2Array()
			var n := _jags.size() - 1
			for k in range(_jags.size()):
				var at := float(k) / float(n)
				if at > reach:
					shown.append(_jags[k - 1].lerp(_jags[k], (reach - float(k - 1) / float(n)) * float(n)))
					break
				shown.append(_jags[k])
			if shown.size() < 2:
				return
			var flick := 0.75 + 0.25 * sin(_t * 90.0)
			draw_polyline(shown, Color(colour, 0.25 * a5 * flick), 5.0, true)
			draw_polyline(shown, Color(colour, 0.8 * a5), 2.0, true)
			draw_polyline(shown, Color(core_of(colour), 0.85 * a5), 1.0, true)
		_:
			if u > 1.0 + FADE / flight:
				return
			var h := clampf(u, 0.0, 1.0)
			var tail := from.lerp(to, clampf(h - STREAK, 0.0, 1.0))
			var tip := from.lerp(to, h)
			var a3 := clampf(1.0 - after / FADE, 0.0, 1.0)
			draw_line(tail, tip, Color(colour, 0.3 * a3), 14.0, true)
			draw_line(tail, tip, Color(colour, 0.95 * a3), 6.0, true)
			draw_circle(tip, 5.0, Color(1.0, 1.0, 0.9, a3))


## The hot core of a needle's or a bolt's colour: the colour most of the way to white, so a blue
## line burns a blue-white at its heart rather than the tracers' warm white.
static func core_of(col: Color) -> Color:
	return Color(col.lerp(Color.WHITE, 0.7), 1.0)


## A bolt's path from `a` to `b`: a point every 22 pixels or so, each pushed off the line to one
## side or the other, the ends where they are.
static func jags(a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var d := a.distance_to(b)
	var n := clampi(int(d / 22.0), 4, 18)
	var side := (b - a).orthogonal().normalized()
	var reach := minf(16.0, d * 0.08)
	var out := PackedVector2Array()
	for k in range(n + 1):
		var p := a.lerp(b, float(k) / float(n))
		if k > 0 and k < n:
			p += side * rng.randf_range(-reach, reach)
		out.append(p)
	return out
