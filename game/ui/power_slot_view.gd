class_name PowerSlotView
extends Control

## A commander's power in its slot, on the row the log strip stood on (the bible's section 8; Ryan,
## 3 December: "Go with two slots, they can go where the log is, and log can move to a button
## popup"), as tall as the buttons beside it (Ryan, 4 December: "They and the log/view/target
## buttons should be the same height"). A plate in the dice's own frame, laid along its height: the
## power's mark at its left, holding its number where it reads one (Recalibrate's rerolls), its name
## beside it, its cooldown at its right. Its states are told apart by structure, never by the colour
## alone: up with a use to make now, a solid edge and bracket corners; up with nothing it can do now,
## a faint plain edge; dark, a dashed edge, a dark component's stripes and, in the cooldown's place, a
## plate with the rounds it has left; in hand, lit, heavy-edged, while the screen draws the aim from
## it.
##
## Gestures (the dice's, Ryan, 30 October), as the screen reads them:
##   tap         -> `tapped`         read the power: its readout opens, or closes; one aimed at nothing
##                                   (Recalibrate) is used instead while it may be (Ryan, 4 December)
##   double-tap  -> `double_tapped`  read it, any power: a power has no whole to show
##   drag        -> `drag_started` / `drag_moved(pos)` / `drag_ended(pos)`   aim it at a die, a Frame or a
##                                   Sprite: the one way to use any other, as a drag is the one way to spend
## A tap lands once the double-tap window has passed with no second touch, so a double-tap never
## shows a tap's work; the plate lights from the touch, so the beat never reads as lag.

signal tapped
signal double_tapped
signal drag_started
signal drag_moved(global_pos: Vector2)
signal drag_ended(global_pos: Vector2)

const CUT := 14.0
const MARK_W := 36.0         # the power's mark, at the plate's left
const MARK_X := 12.0         # its left edge
const NAME_GAP := 8.0        # from the mark to the name
const NAME_MAX := 20         # the name's size, stepped down until it fits, then onto two lines
const NAME_MIN := 14         # a name of one word fits at it on a slot at an end of the row (SkirmishScreen.POWER_W)
const COST_ICON := 14.0      # the cooldown at the right: its clock,
const COST_SIZE := 16        # and its number
const VALUE_SIZE := 18       # the number inside the mark
const STRIPE := 14.0         # a dark power's stripes, as a dark component's
const PLATE_H := 32.0        # a dark power's plate of rounds left, in the cooldown's place,
const PLATE_SIZE := 22       # and its number

var power_name: String = ""
var effect: String = ""
var value: int = 0           # the number its effect reads (Recalibrate's rerolls), inside its mark; 0 for none
var cooldown: int = 0        # the rounds a use darkens it, at the right
var dark: int = 0            # the rounds it has left dark, this one included (Skirmish.power_dark_rounds); 0 up
var usable: bool = false     # up with a use to make now
var armed: bool = false      # in hand: the screen draws the aim from it
var can_tap: bool = true
var can_drag: bool = true

var _pressed := false
var _press_pos := Vector2.ZERO
var _dragging := false
var _last_tap_at := -10.0
var _tap_due := -1.0         # when a tap waiting out the double-tap window lands; negative, none
var _second := false         # this touch came inside the window after a tap: its release is the double-tap


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)


## The mark each effect wears (Commander.EFFECTS): the lock a die locked in wears, the reroll's own
## for the rerolls, the shield and the vent for the gauges they fill and empty, the mark of what it
## grants or lays (Terms: Barrier, Primed, Exposed, Lure, Regenerating, Coolant's vent, Phased,
## Pinned) or the cleanse it brings, and the commander's own three (Retask, Direct Order, Feint).
static func glyph_for(fx: String) -> String:
	return str({"hold": "lock", "retask": "retask", "call": "call", "rerolls": "reroll",
		"shield_fill": "shield", "heat_dump": "vent", "team_cleanse": "cleanse", "barrier_ward": "barrier",
		"primers": "primed", "expose": "exposed", "lure": "lure", "team_regen": "regenerating",
		"team_cooling": "vent", "phase": "phased", "pin_sear": "pin_brittle", "rank_flip": "ranks"}.get(fx, "star"))


## The slot drawn from a fight's power record (Skirmish.powers) as the fight stands.
func show_power(p: Dictionary, dark_rounds: int, can_use: bool) -> void:
	power_name = str(p.get("name", ""))
	effect = str(p.get("effect", ""))
	value = int(p.get("value", 0))
	cooldown = int(p.get("cooldown", 0))
	dark = dark_rounds
	usable = can_use and dark_rounds <= 0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragging = false
			_press_pos = event.global_position
			var now := Time.get_ticks_msec() / 1000.0
			_second = now - _last_tap_at <= DieFaceView.DOUBLE_TAP_SECONDS
		else:
			if _dragging:
				drag_ended.emit(event.global_position)
			elif _pressed:
				var now := Time.get_ticks_msec() / 1000.0
				if _second:
					_second = false
					_last_tap_at = -10.0
					_tap_due = -1.0   # the double-tap stands in for its first tap
					double_tapped.emit()
				else:
					_last_tap_at = now
					_land_tap()
					_tap_due = now + DieFaceView.DOUBLE_TAP_SECONDS
			_pressed = false
			_dragging = false
			queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		if not _dragging and can_drag and event.global_position.distance_to(_press_pos) > DieFaceView.DRAG_THRESHOLD:
			_dragging = true
			_tap_due = -1.0   # a tap and then a drag is the drag
			drag_started.emit()
		if _dragging:
			drag_moved.emit(event.global_position)
		accept_event()


func _process(_delta: float) -> void:
	if _tap_due >= 0.0 and not _pressed and Time.get_ticks_msec() / 1000.0 >= _tap_due:
		_land_tap()
	if armed:
		queue_redraw()


## A tap waiting out the double-tap window lands now, if one is waiting.
func _land_tap() -> void:
	if _tap_due < 0.0:
		return
	_tap_due = -1.0
	queue_redraw()
	if can_tap:
		tapped.emit()


func _lit() -> bool:
	return armed or (_pressed and not _dragging) or _tap_due >= 0.0


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hud := Palette.HUD
	var up := dark <= 0
	var lit := _lit()
	var a := 1.0 if (usable or lit) else (0.55 if up else 0.45)
	var ink := Color(hud, a)
	Hud.fill_poly(self, Hud.cut(Rect2(Vector2(4, 6), size), CUT), Color(0, 0, 0, 0.4))   # its shadow, as a die's
	Hud.fill_poly(self, Hud.cut(rect, CUT), Palette.PANEL)
	if lit:
		Hud.fill_poly(self, Hud.cut(rect.grow(-1.5), CUT), Color(hud, 0.24))
	if up:
		Hud.stroke_poly(self, Hud.cut(rect, CUT), ink, 3.0 if lit else (2.0 if usable else 1.2))
		if usable or lit:
			Hud.brackets(self, rect.grow(5.0), 14.0, ink, 2.5 if armed else 2.0)
	else:
		_stripes(rect)
		_dashes(Hud.cut(rect, CUT), Color(hud, 0.7), 1.6)
	# The mark, its number inside it where the effect reads one.
	var mc := Vector2(MARK_X + MARK_W * 0.5, size.y * 0.5)
	var glyph := glyph_for(effect)
	Glyphs.draw(self, glyph, mc, MARK_W * (0.9 if glyph == "reroll" else 0.8), ink, 2.4)
	if value > 0:
		var vt := str(value)
		var vf := Hud.display_bold()
		var vw := vf.get_string_size(vt, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE).x
		draw_string(vf, Vector2(mc.x - vw * 0.5, mc.y + vf.get_ascent(VALUE_SIZE) * 0.36), vt, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE, ink)
	# The name beside it, stepped down to fit, onto two lines past the smallest size.
	var font := Hud.display_bold()
	var x0 := MARK_X + MARK_W + NAME_GAP
	var fit := name_fit(power_name.to_upper(), font, name_room())
	var lines: Array = fit[0]
	var px: int = fit[1]
	var step := float(px) * 1.08
	var mid := size.y * 0.5
	var y := mid - step * (lines.size() - 1) * 0.5 + font.get_ascent(px) * 0.36
	for line in lines:
		draw_string(font, Vector2(x0, y), str(line), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.INK, a))
		y += step
	# At the right: its cooldown as a die's cost, or, dark, the rounds it has left in a plate.
	var mono := Hud.mono()
	if up:
		var ct := str(cooldown)
		var cw := mono.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE).x
		var cy := size.y * 0.5
		var right := size.x - 12.0
		draw_string(mono, Vector2(right - cw, cy + mono.get_ascent(COST_SIZE) * 0.36), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE, ink)
		Glyphs.draw(self, "cooldown", Vector2(right - cw - 4.0 - COST_ICON * 0.5, cy), COST_ICON, ink, 1.8)
	else:
		var count := str(dark)
		var plate := _plate_rect(count)
		Hud.box(self, plate, 5.0, Color(Palette.BG, 0.95), Palette.INK, 2.5)
		Glyphs.draw(self, "cooldown", plate.position + Vector2(17.0, PLATE_H * 0.5), 20, Palette.INK, 2.4)
		draw_string(Hud.display_bold(), Vector2(plate.position.x + 32.0, plate.end.y - 8.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, PLATE_SIZE, Palette.INK)


## The name's room: from beside the mark to short of the widest plate its cooldown can show, so the
## name never changes as the power darkens.
func name_room() -> float:
	return _plate_rect(str(cooldown + 1)).position.x - 8.0 - (MARK_X + MARK_W + NAME_GAP)


## The plate a dark power shows `count` rounds left in, at the right edge, centred on the slot's
## height: the cooldown's place.
func _plate_rect(count: String) -> Rect2:
	var w := 34.0 + Hud.display_bold().get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, PLATE_SIZE).x + 4.0
	return Rect2(Vector2(size.x - 10.0 - w, (size.y - PLATE_H) * 0.5), Vector2(w, PLATE_H))


## A name fitted to `room`: one line at the largest size that fits, else two lines split at a
## space at the largest size both fit, else one line at the smallest. [lines, size].
static func name_fit(text: String, font: Font, room: float) -> Array:
	for px in range(NAME_MAX, NAME_MIN - 1, -1):
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
			return [[text], px]
	var cut := text.rfind(" ")
	if cut > 0:
		var two := [text.substr(0, cut), text.substr(cut + 1)]
		for px in range(NAME_MAX, NAME_MIN - 1, -1):
			if two.all(func(t) -> bool: return font.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room):
				return [two, px]
	return [[text], NAME_MIN]


## A dark power's stripes at 45 degrees, clipped to the plate by their ends.
func _stripes(rect: Rect2) -> void:
	var r := rect.grow(-3.0)
	var k := -r.size.y
	while k < r.size.x:
		var a := r.position + Vector2(maxf(0.0, k), maxf(0.0, -k))
		var run := minf(r.end.x - a.x, r.end.y - a.y)   # down and right until an edge
		if run > 0.0:
			draw_line(a, a + Vector2(run, run), Color(Palette.INK, 0.12), 4.0)
		k += STRIPE


## An edge drawn in dashes, about as long whatever the side.
func _dashes(pts: PackedVector2Array, col: Color, width: float) -> void:
	for k in range(pts.size()):
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var step := 12.0 / maxf(1.0, a.distance_to(b))
		var t := 0.0
		while t < 1.0:
			draw_line(a.lerp(b, t), a.lerp(b, minf(1.0, t + step * 0.55)), col, width)
			t += step
