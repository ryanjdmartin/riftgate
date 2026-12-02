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
## never by hue alone (Ryan is colourblind). A gauge that changes flashes (flash): the gate struck,
## the rift sending, a Fracture earned. No turn number and no READY count: the board under the map
## says both. Drawn in screen space; reads the battle as it stands every frame.

var battle: Battle
var gate_only := false        # the loss display's: the gate's gauge alone, the whole width (BattleScreen._show_outcome)

const GAP := 8.0          # between two gauges
const PAD := 8.0          # a gauge's margin inside its plate
const FONT_PX := 13
const BAR_H := 12.0
const BOX_GAP := 3.0      # between two of the rift's boxes
const FLASH_S := 1.6      # a gauge's flash, seconds

var _flash: Dictionary = {}   # "gate" | "rift" | "fractures" -> seconds since it began
var _t := 0.0

## What the gauges draw, easing toward the battle's numbers (Ryan, 2 December: "The rupture and
## rift meters also need to have animated increases with highlights when they rise", and the wall's
## bar "flashes or something to show the damage being taken"): "gate", "pressure" and "meter" as
## floats, each a stretch behind the number until it arrives, the stretch it is gaining or losing
## drawn bright (rising) for RISE_S after. While the screen holds the bar (hold), the gate eases
## only toward what the strikes shown so far have taken (strike), so the bar falls as each hit is
## shown on the map and not as the engine resolves the turn; release lets it read the battle again.
const EASE := 7.0          # the easing's rate: most of the way in about a third of a second
const RISE_S := 0.9        # the highlight on a stretch just gained or lost, seconds
var _shown: Dictionary = {}   # key -> the value drawn
var _from: Dictionary = {}    # key -> the value the current move began from
var _moved: Dictionary = {}   # key -> seconds since the shown value last moved
var _held := false
var _held_gate := 0


## The numbers the gauges ease toward now.
func targets() -> Dictionary:
	if battle == null:
		return {}
	var f := battle.field
	return {"gate": float(_held_gate if _held else f.gate_hp), "pressure": float(f.rift_pressure), "meter": float(battle.meter())}


## What a gauge draws now.
func shown(key: String) -> float:
	return float(_shown.get(key, targets().get(key, 0.0)))


## Whether a gauge is moving or just moved: its highlight shows.
func rising(key: String) -> bool:
	return _moved.has(key)


## The gate's bar stands as it is while the round plays, however the engine has moved the gate.
func hold() -> void:
	if battle == null:
		return
	_held_gate = int(shown("gate"))
	_held = true


## A strike shown on the map: the bar falls by its hit, flashing.
func strike(n: int) -> void:
	_held_gate = maxi(0, _held_gate - n)
	flash("gate")


## The round shown: the bar reads the battle again.
func release() -> void:
	_held = false


func _ease(delta: float) -> void:
	var t := targets()
	for k in t.keys():
		var goal := float(t[k])
		if not _shown.has(k):
			_shown[k] = goal   # first sight: no animation
			continue
		var v := float(_shown[k])
		if absf(v - goal) > 0.001:
			if not _moved.has(k) or (_from.has(k) and signf(goal - v) != signf(goal - float(_from[k]))):
				_from[k] = v   # a new move begins from here
			var nv := lerpf(v, goal, 1.0 - exp(-EASE * delta))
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
	queue_redraw()


## A gauge flashes: its plate floods bright and a ring breathes out past it, twice, by motion as
## well as light, so a change is seen without reading the number (hot, for the phone).
func flash(which: String) -> void:
	_flash[which] = 0.0
	queue_redraw()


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
	var bar := _plate(r, col, "gate", Templates.say("hud.gate"), Templates.say("hud.of", {"n": roundi(now), "total": f.gate_hp_max}))
	draw_rect(bar, Color(col, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(frac, 0.0, 1.0), bar.size.y)), col)
	var a := _rise_alpha("gate")
	if a > 0.0 and _from.has("gate"):
		var from := clampf(float(_from["gate"]) / top, 0.0, 1.0)
		var lo := minf(from, frac)
		var hi := maxf(from, frac)
		var lost := from > frac
		draw_rect(Rect2(bar.position.x + bar.size.x * lo, bar.position.y, bar.size.x * (hi - lo), bar.size.y), Color(Palette.LOSS if lost else Color.WHITE, 0.9 * a))
	Hud.ticks(self, bar, roundi(now), f.gate_hp_max, col)


## The rift: a box a turn of the beat, filled as Rift Pressure builds; when the last fills, it sends.
func _draw_rift(r: Rect2) -> void:
	var f := battle.field
	var n := maxi(1, f.rift_pressure_max)
	var left := maxi(0, f.rift_pressure_max - f.rift_pressure)
	var col := Palette.ENEMY
	var bar := _plate(r, col, "rift", Templates.say("hud.rift"), Templates.say("hud.spawn_in", {"n": left}))
	var bw := (bar.size.x - BOX_GAP * float(n - 1)) / float(n)
	var now := shown("pressure")   # a box fills as the pressure eases up, the one filling lit white
	var a := _rise_alpha("pressure")
	for k in range(n):
		var box := Rect2(bar.position.x + float(k) * (bw + BOX_GAP), bar.position.y, bw, bar.size.y)
		var fill := clampf(now - float(k), 0.0, 1.0)
		draw_rect(box, Color(col, 0.16))
		if fill > 0.0:
			var lit := a > 0.0 and k >= int(floor(minf(now, float(_from.get("pressure", now)))))
			draw_rect(Rect2(box.position, Vector2(box.size.x * fill, box.size.y)), col.lerp(Color.WHITE, 0.8 * a) if lit else col)
		if fill < 1.0:
			draw_rect(box, Color(col, 0.8), false, 1.5)


## The Fractures: the menace killed toward the last threshold as one fill, a notch at each
## Fracture, those earned drawn long and bright and those ahead short and dim; THE RUPTURE once
## the seal is broken, full. A battle with no meter (the harness's with no boss) shows it empty.
func _draw_fractures(r: Rect2) -> void:
	var col := Palette.ENEMY
	var thresholds: Array = battle.thresholds
	if thresholds.is_empty():
		var empty := _plate(r, Color(col, 0.5), "fractures", Templates.say("hud.fractures"), Templates.say("hud.none"))
		draw_rect(empty, Color(col, 0.1))
		return
	var last := maxi(1, int(thresholds[thresholds.size() - 1]))
	var sealed := battle.is_sealed()
	var bar := _plate(r, col, "fractures", Templates.say("hud.fractures" if sealed else "hud.the_rupture"), Templates.say("hud.of", {"n": battle.fractures, "total": thresholds.size()}) if sealed else Templates.say("hud.seal_broken"))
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
		var earned := k < battle.fractures or not sealed
		var reach := 4.0 if earned else 1.0
		draw_line(Vector2(x, bar.position.y - reach), Vector2(x, bar.end.y + reach), Palette.BG, 4.0)
		draw_line(Vector2(x, bar.position.y - reach), Vector2(x, bar.end.y + reach), Palette.INK if earned else Color(col, 0.9), 2.0)


## A gauge's plate: a dark box edged in its colour, its name at the left and its number at the
## right on the first line, and the bar's rect under them, returned. Flashing, the box floods and a
## ring breathes out past it.
func _plate(r: Rect2, col: Color, key: String, name: String, value: String) -> Rect2:
	var hot := 0.0
	if _flash.has(key):
		var p := float(_flash[key]) / FLASH_S
		hot = (0.5 + 0.5 * cos(p * TAU * 2.0)) * (1.0 - p)   # two beats, fading
		for k in range(2):
			var ph := fmod(p * 2.0 + k * 0.5, 1.0)
			var grow := 2.0 + 10.0 * ph
			Hud.box(self, r.grow(grow), 6.0, Color(0, 0, 0, 0), Color(col, 0.8 * (1.0 - ph) * (1.0 - p)), 2.0)
	Hud.box(self, r, 6.0, Color(Palette.BG, 0.94).lerp(Color(col, 0.45), hot), Color(col, 0.75 + 0.25 * hot), 1.5 + 1.5 * hot)
	var font := Hud.mono()
	var y := r.position.y + PAD + font.get_ascent(FONT_PX) - 2.0
	var ink := Palette.INK.lerp(Color.WHITE, hot)
	draw_string(font, Vector2(r.position.x + PAD, y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, Color(col, 1.0).lerp(Color.WHITE, hot))
	draw_string(font, Vector2(r.position.x + PAD, y), value, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - PAD * 2.0, FONT_PX, ink)
	return Rect2(r.position.x + PAD, r.end.y - PAD - BAR_H, r.size.x - PAD * 2.0, BAR_H)
