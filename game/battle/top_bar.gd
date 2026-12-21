class_name TopBar
extends Control

## The battle's top bar (Ryan, 9 November: "The fracture meter needs to be a prominent, always
## visible UI component. I would rework the top bar, the three important pieces of information
## that always needs to be visible is the gate/wall integrity, the rift spawn bar and the fracture
## bar"): three gauges side by side, always on screen whatever the map's scroll, where the gate's
## and the rift's bars on the map scrolled away with their ground.
##
##   GATE       the wall's integrity, a true bar with its scale; the loss colour under a third
##   RIFT       Rift Pressure toward the next spawn, a box a turn of the beat, filled as it builds
##   FRACTURES  the Rupture meter: the menace killed toward the last Fracture, a notch at each,
##              the ones earned lit; THE RUPTURE once the seal is broken
##
## The two violet gauges part by structure, boxes against a fill with notches, and by their words,
## never by hue alone (Ryan is colourblind). A gauge flashes whenever its number moves (Ryan, 9
## December: "The fracture, spawn, and rift meters don't draw enough attention when they change.
## Might need a colour highlight or flash or something, especially the gate health"): the gate
## struck or mended, a box of the rift filling or the rift sending, the meter rising or a Fracture
## earned; the gate's loss loudest, its plate flooding in the loss colour and shaking, the hit
## falling from it as a number. No turn number and no READY count: the board under the map says
## both. Drawn in screen space; reads the battle as it stands every frame. RIFTGATE_GAUGE_DEBUG=1
## moves each gauge in turn every GAUGE_DEBUG_EVERY seconds, to judge the flashes running.

var battle: Battle
var gate_only := false        # the loss display's: the gate's gauge alone, the whole width (BattleScreen._show_outcome)
var fractures_only := false   # the fight's summary's: the Fractures' gauge alone, the whole width (FightSummary)
## The meter as the fight in hand will leave it, read in place of the battle's (FightSummary: the
## fight's pay, before the battle is told). While it is set, the Fractures earned, their count and
## the seal are read off the fill as it grows, so each notch lights as the fill passes it.
var preview_meter := -1.0
var ease_rate := EASE         # the easing's rate; the summary's grows slower, to be watched

const GAP := 8.0          # between two gauges
const PAD := 8.0          # a gauge's margin inside its plate
const FONT_PX := 13
const BAR_H := 12.0
const BOX_GAP := 3.0      # between two of the rift's boxes
const FLASH_S := 1.6      # a gauge's flash, seconds
const HIT_S := 1.4        # the gate's loss, falling from its plate as a number, seconds
const SHAKE_S := 0.5      # the gate's plate shaking as it is struck, seconds
const GAUGE_DEBUG_EVERY := 2.2
static var GAUGE_DEBUG := OS.get_environment("RIFTGATE_GAUGE_DEBUG") == "1"

var _flash: Dictionary = {}   # "gate" | "rift" | "fractures" -> seconds since it began
var _flash_col: Dictionary = {}   # the colour a flash floods in, where it is not its gauge's own (the gate's loss)
var _goal: Dictionary = {}    # key -> the number last read, so a move is seen as it starts
var _hits: Array = []         # the gate's losses falling from its plate: [the loss, seconds since]
var _shake := -1.0            # seconds since the gate was struck, -1 at rest
var _debug_t := 0.0
var _debug_k := 0
var _t := 0.0

## What the gauges draw, easing toward the battle's numbers (Ryan, 2 December: "The rupture and
## rift meters also need to have animated increases with highlights when they rise", and the wall's
## bar "flashes or something to show the damage being taken"): "gate", "pressure" and "meter" as
## floats, each a stretch behind the number until it arrives, the stretch it is gaining or losing
## drawn bright (rising) for RISE_S after. While the screen holds the bar (hold), the gate eases
## only toward what the strikes shown so far have taken (strike), so the bar falls as each hit is
## shown on the map and not as the engine resolves the turn; and the rift stands as it was, its
## boxes too, until the round's tick is shown (tick_rift) and the rift is seen to send
## (release_rift). release lets the bar read the battle again.
const EASE := 7.0          # the easing's rate: most of the way in about a third of a second
const RISE_S := 1.4        # the highlight on a stretch just gained or lost, seconds (0.9 until 9 December's "don't draw enough attention")
var _shown: Dictionary = {}   # key -> the value drawn
var _from: Dictionary = {}    # key -> the value the current move began from
var _moved: Dictionary = {}   # key -> seconds since the shown value last moved
var _held := false
var _held_gate := 0
var _held_rift := false
var _held_pressure := 0.0
var _held_boxes := 1


## The numbers the gauges ease toward now.
func targets() -> Dictionary:
	if battle == null:
		return {}
	var f := battle.field
	return {"gate": float(_held_gate if _held else f.gate_hp), "pressure": _held_pressure if _held_rift else float(f.rift_pressure), "meter": preview_meter if preview_meter >= 0.0 else float(battle.meter())}


## The rift's boxes, a box a turn of the beat: as they stood while the rift is held.
func rift_boxes() -> int:
	return _held_boxes if _held_rift else maxi(1, battle.field.rift_pressure_max)


## What a gauge draws now.
func shown(key: String) -> float:
	return float(_shown.get(key, targets().get(key, 0.0)))


## Whether a gauge is moving or just moved: its highlight shows.
func rising(key: String) -> bool:
	return _moved.has(key)


## The gate's bar and the rift's stand as they are while the enemy's turn plays, however the engine
## has moved them: called before the engine takes the turn.
func hold() -> void:
	if battle == null:
		return
	_held_gate = int(shown("gate"))
	_held = true
	_held_pressure = float(battle.field.rift_pressure)
	_held_boxes = maxi(1, battle.field.rift_pressure_max)
	_held_rift = true


## A strike shown on the map: the bar falls by its hit, flashing.
func strike(n: int) -> void:
	_held_gate = maxi(0, _held_gate - n)
	flash("gate")


## The round's tick shown (its plate's rift filling to `to`): the held rift fills to it, its boxes
## full at most; at a peak it stands full until the rift sends.
func tick_rift(to: float) -> void:
	if _held_rift:
		_held_pressure = minf(to, float(_held_boxes))


## The rift seen to send: its gauge reads the battle again, its boxes emptying.
func release_rift() -> void:
	_held_rift = false


## The enemy's turn shown: the bar reads the battle again.
func release() -> void:
	_held = false
	_held_rift = false


## The gauges stand at their numbers at once, as at first sight, with nothing lit (the fight's
## summary, played again).
func snap() -> void:
	_shown.clear()
	_goal.clear()
	_moved.clear()
	_from.clear()


func _ease(delta: float) -> void:
	var t := targets()
	for k in t.keys():
		var goal := float(t[k])
		if _goal.has(k) and absf(goal - float(_goal[k])) > 0.001:
			_changed(k, goal - float(_goal[k]))
		_goal[k] = goal
		if not _shown.has(k):
			_shown[k] = goal   # first sight: no animation
			continue
		var v := float(_shown[k])
		if absf(v - goal) > 0.001:
			if not _moved.has(k) or (_from.has(k) and signf(goal - v) != signf(goal - float(_from[k]))):
				_from[k] = v   # a new move begins from here
			var nv := lerpf(v, goal, 1.0 - exp(-ease_rate * delta))
			if absf(nv - goal) < 0.02:
				nv = goal
			_shown[k] = nv
			_moved[k] = 0.0
		elif _moved.has(k):
			_moved[k] = float(_moved[k]) + delta
			if float(_moved[k]) > RISE_S:
				_moved.erase(k)
				_from.erase(k)


## The highlight's strength on a gauge: whole while it moves, fading over RISE_S once it stands.
func _rise_alpha(key: String) -> float:
	if not _moved.has(key):
		return 0.0
	return 1.0 - clampf(float(_moved[key]) / RISE_S, 0.0, 1.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	_ease(delta)
	for k in _flash.keys():
		_flash[k] = float(_flash[k]) + delta
		if float(_flash[k]) > FLASH_S:
			_flash.erase(k)
			_flash_col.erase(k)
	for h in _hits:
		h[1] = float(h[1]) + delta
	_hits = _hits.filter(func(h: Array) -> bool: return float(h[1]) < HIT_S)
	if _shake >= 0.0:
		_shake += delta
		if _shake > SHAKE_S:
			_shake = -1.0
	if GAUGE_DEBUG and battle != null:
		_debug_t += delta
		if _debug_t > GAUGE_DEBUG_EVERY:
			_debug_t = 0.0
			_debug_move()
	queue_redraw()


## A gauge flashes: its plate floods bright and three rings breathe out past it, twice, by motion
## as well as light, so a change is seen without reading the number (hot, for the phone). `col`
## floods it in a colour of its own (the gate's loss); none, in the gauge's.
func flash(which: String, col: Color = Color(0, 0, 0, 0)) -> void:
	_flash[which] = 0.0
	if col.a > 0.0:
		_flash_col[which] = col
	else:
		_flash_col.erase(which)
	queue_redraw()


## A gauge's number moved by `delta` (its first sight is no move): it flashes, the gate's loss
## loudest, in the loss colour, its plate shaking and the hit falling from it as a number.
func _changed(key: String, delta: float) -> void:
	match key:
		"gate":
			if delta < 0.0:
				flash("gate", Palette.LOSS)
				_shake = 0.0
				_hits.append([maxi(1, roundi(-delta)), 0.0])
			else:
				flash("gate")
		"pressure":
			flash("rift")
		"meter":
			if delta > 0.0:
				flash("fractures")


## The debug switch's move: each gauge in turn shows a change it did not have, its stretch lit as a
## move's is, and flashes as one does. The battle is untouched.
func _debug_move() -> void:
	var keys := ["gate", "pressure", "meter"]
	var k: String = keys[_debug_k % keys.size()]
	_debug_k += 1
	var now := shown(k)
	match k:
		"gate":
			_from[k] = minf(now + 3.0, float(maxi(1, battle.field.gate_hp_max)))
			_changed(k, -3.0)
		"pressure":
			_from[k] = maxf(0.0, now - 1.0)
			_changed(k, 1.0)
		"meter":
			_from[k] = maxf(0.0, now - 2.0)
			_changed(k, 2.0)
	_moved[k] = 0.0


## The three gauges' rects, left to right: the gate, the rift, the Fractures.
func gauge_rects() -> Array:
	var w := (size.x - GAP * 2.0) / 3.0
	return [Rect2(0.0, 0.0, w, size.y), Rect2(w + GAP, 0.0, w, size.y), Rect2((w + GAP) * 2.0, 0.0, w, size.y)]


func _draw() -> void:
	if battle == null:
		return
	if gate_only:
		_draw_gate(Rect2(Vector2.ZERO, size))
		return
	if fractures_only:
		_draw_fractures(Rect2(Vector2.ZERO, size))
		return
	var rects := gauge_rects()
	_draw_gate(rects[0])
	_draw_rift(rects[1])
	_draw_fractures(rects[2])


## The gate: its integrity as a fill with its scale, the HUD's light, the loss colour under a third.
## The fill eases to the number it shows (shown; held through the round until each strike is
## shown), the stretch being lost drawn in the loss colour while it falls and fading after.
func _draw_gate(r: Rect2) -> void:
	var f := battle.field
	var top := maxf(1.0, float(f.gate_hp_max))
	var now := shown("gate")
	var frac := now / top
	var col := Palette.HUD if frac > 0.34 else Palette.LOSS
	if _shake >= 0.0:
		# Struck: the plate shakes, hard at once and settling.
		var k := 1.0 - _shake / SHAKE_S
		r.position += Vector2(sin(_shake * 70.0) * 6.0 * k, cos(_shake * 55.0) * 2.0 * k)
	var bar := _plate(r, col, "gate", Templates.say("hud.gate"), Templates.say("hud.of", {"n": roundi(now), "total": f.gate_hp_max}))
	draw_rect(bar, Color(col, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(frac, 0.0, 1.0), bar.size.y)), col)
	var a := _rise_alpha("gate")
	if a > 0.0 and _from.has("gate"):
		var from := clampf(float(_from["gate"]) / top, 0.0, 1.0)
		var lo := minf(from, frac)
		var hi := maxf(from, frac)
		var lost := from > frac
		# The stretch lost blinks between the loss colour and white as it drains, by motion as well
		# as colour; a stretch mended stands white.
		var blink := lost and fmod(_t * 7.0, 1.0) < 0.5
		draw_rect(Rect2(bar.position.x + bar.size.x * lo, bar.position.y - 2.0, bar.size.x * (hi - lo), bar.size.y + 4.0), Color(Palette.LOSS if lost and not blink else Color.WHITE, 0.95 * a))
	Hud.ticks(self, bar, roundi(now), f.gate_hp_max, col)
	# Each loss falls from the plate as its number, large, in the loss colour, fading as it goes.
	var font := Hud.mono()
	for h in _hits:
		var p := float(h[1]) / HIT_S
		var txt := Templates.say("hud.loss", {"n": int(h[0])})
		var px := 34
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := Vector2(r.get_center().x - w * 0.5, r.end.y + 30.0 + 24.0 * p)
		var c := Color(Palette.LOSS, 1.0 - p * p * p)
		draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(Palette.BG, c.a))
		draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


## The rift: a box a turn of the beat, filled as Rift Pressure builds; when the last fills, it sends.
func _draw_rift(r: Rect2) -> void:
	var n := rift_boxes()
	var left := maxi(0, n - int(targets()["pressure"]))
	var col := Palette.ENEMY
	var bar := _plate(r, col, "rift", Templates.say("hud.rift"), Templates.say("hud.spawn_in", {"n": left}))
	var now := shown("pressure")   # a box fills as the pressure eases up, the one filling lit white
	draw_boxes(self, bar, n, now, float(_from.get("pressure", now)), _rise_alpha("pressure"))


## The rift's boxes in `bar`, a box a turn of the beat: `n` of them, filled to `now`, those from
## `lit_from` up drawn toward white by `a` (the stretch just gained). The round's overlay draws the
## same, growing with the seam (RoundRift).
static func draw_boxes(ci: CanvasItem, bar: Rect2, n: int, now: float, lit_from: float, a: float, line := 1.5) -> void:
	var col := Palette.ENEMY
	n = maxi(1, n)
	var bw := (bar.size.x - BOX_GAP * float(n - 1)) / float(n)
	for k in range(n):
		var box := Rect2(bar.position.x + float(k) * (bw + BOX_GAP), bar.position.y, bw, bar.size.y)
		var fill := clampf(now - float(k), 0.0, 1.0)
		ci.draw_rect(box, Color(col, 0.16))
		if fill > 0.0:
			var lit := a > 0.0 and k >= int(floor(minf(now, lit_from)))
			ci.draw_rect(Rect2(box.position, Vector2(box.size.x * fill, box.size.y)), col.lerp(Color.WHITE, 0.8 * a) if lit else col)
		if fill < 1.0:
			ci.draw_rect(box, Color(col, 0.8), false, line)


## The Fractures: the menace killed toward the last threshold as one fill, a notch at each
## Fracture, those earned drawn long and bright and those ahead short and dim; THE RUPTURE once
## the seal is broken, full. A battle with no meter (a quick battle's with no boss) shows it empty.
func _draw_fractures(r: Rect2) -> void:
	var col := Palette.ENEMY
	var thresholds: Array = battle.thresholds
	if thresholds.is_empty():
		var empty := _plate(r, Color(col, 0.5), "fractures", Templates.say("hud.fractures"), Templates.say("hud.none"))
		draw_rect(empty, Color(col, 0.1))
		return
	var last := maxi(1, int(thresholds[thresholds.size() - 1]))
	var earned_n := fractures_shown()
	var sealed := battle.is_sealed() and (preview_meter < 0.0 or earned_n < thresholds.size())
	var bar := _plate(r, col, "fractures", Templates.say("hud.fractures" if sealed else "hud.the_rupture"), Templates.say("hud.of", {"n": earned_n, "total": thresholds.size()}) if sealed else Templates.say("hud.seal_broken"))
	var frac := clampf(shown("meter") / float(last), 0.0, 1.0) if sealed else 1.0
	draw_rect(bar, Color(col, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	var a := _rise_alpha("meter")
	if sealed and a > 0.0 and _from.has("meter"):
		# The stretch just gained, bright, fading as it settles.
		var from := clampf(float(_from["meter"]) / float(last), 0.0, 1.0)
		if frac > from:
			draw_rect(Rect2(bar.position.x + bar.size.x * from, bar.position.y, bar.size.x * (frac - from), bar.size.y), Color(Color.WHITE, 0.9 * a))
	for k in range(thresholds.size()):
		var x := bar.position.x + bar.size.x * clampf(float(int(thresholds[k])) / float(last), 0.0, 1.0)
		var earned := k < earned_n or not sealed
		var reach := 4.0 if earned else 1.0
		draw_line(Vector2(x, bar.position.y - reach), Vector2(x, bar.end.y + reach), Palette.BG, 4.0)
		draw_line(Vector2(x, bar.position.y - reach), Vector2(x, bar.end.y + reach), Palette.INK if earned else Color(col, 0.9), 2.0)


## The Fractures the gauge shows earned: the battle's, or with a preview set, those the fill has
## passed as it grows (a battle's Fracture is earned as the meter reaches its threshold).
func fractures_shown() -> int:
	if battle == null:
		return 0
	if preview_meter < 0.0:
		return battle.fractures
	var n := 0
	var at := shown("meter")
	for k in range(battle.thresholds.size()):
		if at + 0.001 >= float(int(battle.thresholds[k])):
			n = k + 1
	return maxi(n, battle.fractures)


## A gauge's plate: a dark box edged in its colour, its name at the left and its number at the
## right on the first line, and the bar's rect under them, returned. Flashing, the box floods and a
## ring breathes out past it.
func _plate(r: Rect2, col: Color, key: String, name: String, value: String) -> Rect2:
	var hot := 0.0
	var fc: Color = _flash_col.get(key, col)
	if _flash.has(key):
		var p := float(_flash[key]) / FLASH_S
		hot = (0.5 + 0.5 * cos(p * TAU * 2.0)) * (1.0 - p)   # two beats, fading
		# Three rings breathing out wide and heavy (twelve pixels and two wide until 9 December).
		for k in range(3):
			var ph := fmod(p * 2.0 + k / 3.0, 1.0)
			var grow := 3.0 + 24.0 * ph
			Hud.box(self, r.grow(grow), 6.0 + grow * 0.3, Color(0, 0, 0, 0), Color(fc, 0.95 * (1.0 - ph) * (1.0 - p)), 3.5 - 2.0 * ph)
	# The plate floods in the flash's colour, white at the height of each beat.
	var flood := Color(Palette.BG, 0.94).lerp(Color(fc, 0.8), hot).lerp(Color(Color.WHITE, 0.9), 0.3 * hot * hot)
	Hud.box(self, r, 6.0, flood, Color(fc, 0.75 + 0.25 * hot).lerp(Color.WHITE, 0.5 * hot), 1.5 + 2.5 * hot)
	var font := Hud.mono()
	var y := r.position.y + PAD + font.get_ascent(FONT_PX) - 2.0
	var ink := Palette.INK.lerp(Color.WHITE, hot)
	var title := Color(col, 1.0).lerp(Color.WHITE, hot)
	if hot > 0.05:
		# Over the flood the words wear the ground's dark round them, so they stay read.
		draw_string_outline(font, Vector2(r.position.x + PAD, y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, 4, Color(Palette.BG, hot))
		draw_string_outline(font, Vector2(r.position.x + PAD, y), value, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - PAD * 2.0, FONT_PX, 4, Color(Palette.BG, hot))
	draw_string(font, Vector2(r.position.x + PAD, y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, title)
	draw_string(font, Vector2(r.position.x + PAD, y), value, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - PAD * 2.0, FONT_PX, ink)
	return Rect2(r.position.x + PAD, r.end.y - PAD - BAR_H, r.size.x - PAD * 2.0, BAR_H)
