class_name ArrowLayer
extends Control

## Draws the foes' intent lines over the field, under the dice and the controls (the screen places
## it: SkirmishScreen._build). Ignores input. Points are in this control's local space. A line runs
## from under the middle of the foe's intent plate (UnitView.intent_anchor_global) to the top of its
## machine's gauges, no head on it, its dashes crawling toward the machine as the aim's tether does
## (Ryan, 24 November: "can we try adding some animation to enemy intent lines, like what the target
## drag does? ... doesn't need an arrowhead"). An intent's dashes run over a faint line of their own;
## a preview's (a lure that would turn the foe, 22 October, or the blow that spills to the next
## machine) run over nothing, so what would happen parts from what will by its structure.
## A line's number, what its blows take off that machine's shield and hull (Ryan, 10 December: "on the
## intent LINE show the resulting total on the target? That solves the 'all frames' scenario"), stands
## at its end on a dark plate edged in the line's colour, dashed on a preview's, over the gauges, drawn
## whether its line is or not (his question the same day: "Is there a case to be made for always
## displaying them even if no lines?"); a number the die in hand changes pulses on the coming chips'
## clock (UnitView.beat). Where the plates over one machine stand is the screen's
## (SkirmishScreen._lay_plates); how wide and how tall one is, and its rows' pitch, are here.

const DASH := 14.0       # a dash and the gap after it, in pixels
const GAP := 9.0
const WIDTH := 5.0
const CRAWL := 36.0      # pixels a second the dashes travel toward the machine
const LABEL_TEXT := 24   # a line's result, hot enough to read on a phone
const LABEL_H := 32.0
const LABEL_PAD := 6.0   # either side of the number: four plates of two digits fit one machine's pitch
const LABEL_MIN_W := 29.0   # a single digit's plate, no narrower
const LABEL_LIFT := 4.0  # the bottom row's foot over the gauges' top
const PLATE_GAP := 4.0   # between two plates side by side, and between two rows
const PLATE_ROW := 4     # plates a row over one machine (Ryan, 10 December: "two rows of 4")

var arrows: Array = []   # the lines: [from: Vector2, to: Vector2, color: Color, dashed: bool (optional)]
var plates: Array = []   # the numbers: [centre: Vector2, text: String, color: Color, dashed: bool, pulsing: bool, from: Vector2 (where its line leaves, drawn or not)]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Its lines and numbers; it draws every frame only while a line's dashes crawl or a number pulses.
func set_arrows(list: Array, numbers: Array = []) -> void:
	arrows = list
	plates = numbers
	set_process(not arrows.is_empty() or plates.any(func(p: Array) -> bool: return bool(p[4])))
	queue_redraw()


## How wide a plate holding `text` is drawn.
static func plate_width(text: String) -> float:
	return maxf(LABEL_MIN_W, Hud.display_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TEXT).x + LABEL_PAD * 2.0)


## The height of the centre of row `row`'s plates (0 the bottom) over gauges whose top is at `top`.
static func plate_y(top: float, row: int) -> float:
	return top - LABEL_LIFT - LABEL_H * 0.5 - row * (LABEL_H + PLATE_GAP)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var shift := fmod(Time.get_ticks_msec() / 1000.0 * CRAWL, DASH + GAP)
	var dark := Color(Palette.BG, 0.8)
	for a in arrows:
		var from: Vector2 = a[0]
		var to: Vector2 = a[1]
		var color: Color = a[2]
		var preview: bool = a.size() > 3 and bool(a[3])
		var length := from.distance_to(to)
		if length < 1.0:
			continue
		var dir := (to - from) / length
		if not preview:
			draw_line(from, to, Color(Palette.BG, 0.5), WIDTH + 2.0)
			draw_line(from, to, Color(color, 0.35), WIDTH - 1.0)
		var d := shift - (DASH + GAP)
		while d < length:
			var p := maxf(d, 0.0)
			var q := minf(d + DASH, length)
			if q > p:
				draw_line(from + dir * p, from + dir * q, dark, WIDTH + 3.0)
				draw_line(from + dir * p, from + dir * q, color, WIDTH)
			d += DASH + GAP
	# The numbers over every line, so no line crosses one.
	for p in plates:
		_plate(p[0], str(p[1]), p[2], bool(p[3]), bool(p[4]))


## A line's number on a dark plate centred on `at`, edged in the line's colour, in dashes for a
## preview's line.
func _plate(at: Vector2, text: String, color: Color, preview: bool, pulsing: bool) -> void:
	var font := Hud.display_bold()
	var w := plate_width(text)
	var rect := Rect2(at.x - w * 0.5, at.y - LABEL_H * 0.5, w, LABEL_H)
	var ink := Color(color, color.a * (UnitView.beat() if pulsing else 1.0))   # its marks pulse, never its plate
	Hud.fill_poly(self, Hud.cut(rect.grow(2.0), 6.0), Color(Palette.BG, 0.9))   # a dark edge outside the colour's, for any ground
	Hud.fill_poly(self, Hud.cut(rect, 5.0), Color(Palette.BG, 0.94))
	if preview:
		UnitView.dashed_rect(self, rect, ink, 2.5)
	else:
		Hud.stroke_poly(self, Hud.cut(rect, 5.0), ink, 2.5)
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TEXT).x
	draw_string(font, Vector2(at.x - tw * 0.5, at.y + LABEL_TEXT * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TEXT, ink)
