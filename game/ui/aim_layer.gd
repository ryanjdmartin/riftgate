class_name AimLayer
extends Control

## The aim of a die in hand (Ryan, 22 November: "when dragging a die, the finger covers the
## preview making it worthless. I think instead of dragging the die, it stays stationary, and
## instead we drag a targeting crosshairs, with a dashed line tethering it to the center of the
## die face"): the die stays in its tray showing what it will deal, a crosshair rides the finger,
## and a dashed tether runs between them. Over somewhere the die may be spent the crosshair locks
## (drawn in, heavier, bracket corners breathing round it); a spend
## waiting on its second target (a Swap) keeps the crosshair pinned on its first.
##
## The tether runs from under the die to the crosshair, so what the die will deal stays whole
## (Ryan, 5 December: "move the crosshair line to under the die instead of over", where on 24
## November it had run over the die from its middle: "lock in 'over' for the tether and remove the
## control"): its dashes leave from the face's edge, laid and crawling as if from its middle, and
## the layer stays over the controls and the machines, so a tether to REBOOT or to a Frame stays
## whole. The whole aim is drawn in the HUD's colour, and heavy corners wrap the die's own face,
## never the chips on its rail (24 November). `die` is the face's rect and `to` the finger, in this
## layer's space; nothing shows while `active` is false.

## The crosshair rides under the finger, large, so it shows all round a fingertip (Ryan, 22
## November: "Crosshair under finger, but it can be large for visibility"; 24 November: "can be
## bigger. Don't shrink the reticle when hovering a target").
const RADIUS := 70.0        # its ring, the same over a target, its brackets outside it there
const DASH := 12.0
const GAP := 8.0
const TETHER_W := 4.0
const RATE := 6.0           # the dashes' crawl toward the crosshair and the lock's breath, radians a second
const CORNER := 16.0        # the arms of the die's corners, short of the chips at the rail's head and foot
const CORNER_OUT := 3.0     # how far outside the face they stand

var active := false
var from := Vector2.ZERO
var die := Rect2()          # the die in hand's rect
var to := Vector2.ZERO
var locked := false         # over somewhere the die may be spent
var pinned := false         # held on a Swap's first target
var colour := Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func aim(die_rect: Rect2, at_to: Vector2, is_locked: bool, col: Color, is_pinned: bool = false) -> void:
	active = true
	die = die_rect
	from = die_rect.get_center()
	to = at_to
	locked = is_locked
	pinned = is_pinned
	colour = col
	set_process(true)
	queue_redraw()


func clear() -> void:
	if not active:
		return
	active = false
	set_process(false)
	queue_redraw()


func _process(_delta: float) -> void:
	if active:
		queue_redraw()


## The tether's dashes `t` seconds in, each a pair of points: from where the line leaves the die's
## face to the crosshair's ring, crawling toward it, the dashes laid from the face's middle so they
## come out from under the die.
func tether_dashes(t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var span := to - from
	var length := span.length()
	if length <= RADIUS + 4.0:
		return out
	var dir := span / length
	var start := _leaves(die, from, dir)
	var run := length - RADIUS - 2.0
	var d := fmod(t * RATE * 6.0, DASH + GAP) - (DASH + GAP)
	while d < run:
		var a := maxf(d, start)
		var b := minf(d + DASH, run)
		if b > a:
			out.append(from + dir * a)
			out.append(from + dir * b)
		d += DASH + GAP
	return out


## How far from `p`, inside `rect`, a line toward `dir` (a unit vector) runs before it leaves it.
static func _leaves(rect: Rect2, p: Vector2, dir: Vector2) -> float:
	var best := INF
	for axis in range(2):
		if absf(dir[axis]) > 0.0001:
			var edge := rect.end[axis] if dir[axis] > 0.0 else rect.position[axis]
			best = minf(best, (edge - p[axis]) / dir[axis])
	return maxf(best, 0.0) if best < INF else 0.0


func _draw() -> void:
	if not active:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var dark := Color(Palette.BG, 0.85)
	var col := colour if locked or pinned else Color(colour, 0.85)
	var r := RADIUS
	# The tether, each dash on a dark edge so it holds on the sky, the field and the tray alike.
	var dashes := tether_dashes(t)
	for k in range(0, dashes.size(), 2):
		draw_line(dashes[k], dashes[k + 1], dark, TETHER_W + 3.0)
		draw_line(dashes[k], dashes[k + 1], col, TETHER_W)
	# The die in hand: heavy corners round it.
	Hud.brackets(self, die.grow(CORNER_OUT), CORNER, dark, 7.0)
	Hud.brackets(self, die.grow(CORNER_OUT), CORNER, col, 4.0)
	# The crosshair: a ring, four ticks reaching in, and a dot at its heart; locked, heavier, with
	# bracket corners breathing round it.
	var w := 5.0 if locked or pinned else 4.0
	draw_arc(to, r, 0.0, TAU, 48, dark, w + 3.0, true)
	draw_arc(to, r, 0.0, TAU, 48, col, w, true)
	for k in range(4):
		var u := Vector2.RIGHT.rotated(k * PI * 0.5)
		draw_line(to + u * (r + 9.0), to + u * (r * 0.45), dark, w + 3.0)
		draw_line(to + u * (r + 9.0), to + u * (r * 0.45), col, w)
	draw_circle(to, 6.0, dark)
	draw_circle(to, 4.0, col)
	if locked or pinned:
		var breath := 0.5 + 0.5 * sin(t * RATE)
		var box := Rect2(to - Vector2.ONE * (r + 14.0 + 5.0 * breath), Vector2.ONE * 2.0 * (r + 14.0 + 5.0 * breath))
		Hud.brackets(self, box, 20.0, dark, 8.0)
		Hud.brackets(self, box, 20.0, col, 5.0)

