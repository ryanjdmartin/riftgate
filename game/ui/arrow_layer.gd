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
## A line carries at its end what its blows take off that machine's shield and hull (Ryan, 10
## December: "on the intent LINE show the resulting total on the target? That solves the 'all
## frames' scenario"), on a dark plate edged in the line's colour, dashed on a preview's, standing
## just over the gauges; a number the die in hand changes pulses on the coming chips' clock
## (UnitView.beat).

const DASH := 14.0       # a dash and the gap after it, in pixels
const GAP := 9.0
const WIDTH := 5.0
const CRAWL := 36.0      # pixels a second the dashes travel toward the machine
const LABEL_TEXT := 24   # a line's result, hot enough to read on a phone
const LABEL_H := 32.0
const LABEL_PAD := 8.0
const LABEL_LIFT := 4.0  # the plate's foot over the line's end, clear of the gauges

var arrows: Array = []   # [from: Vector2, to: Vector2, color: Color, dashed: bool, label: String ("" for none), pulsing: bool], the last three optional


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_arrows(list: Array) -> void:
	arrows = list
	set_process(not arrows.is_empty())
	queue_redraw()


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
	# The results over every line, so no line crosses a number.
	for a in arrows:
		var label := str(a[4]) if a.size() > 4 else ""
		if not label.is_empty():
			_label(a[1], label, a[2], a.size() > 3 and bool(a[3]), a.size() > 5 and bool(a[5]))


## A line's result at its end `at`: the number on a dark plate whose foot stands just over the
## gauges, centred on the line's end; edged in the line's colour, in dashes for a preview's line.
func _label(at: Vector2, text: String, color: Color, preview: bool, pulsing: bool) -> void:
	var font := Hud.display_bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TEXT).x + LABEL_PAD * 2.0
	var rect := Rect2(at.x - w * 0.5, at.y - LABEL_LIFT - LABEL_H, w, LABEL_H)
	var ink := Color(color, color.a * (UnitView.beat() if pulsing else 1.0))   # its marks pulse, never its plate
	Hud.fill_poly(self, Hud.cut(rect.grow(2.0), 6.0), Color(Palette.BG, 0.9))   # a dark edge outside the colour's, for any ground
	Hud.fill_poly(self, Hud.cut(rect, 5.0), Color(Palette.BG, 0.94))
	if preview:
		UnitView.dashed_rect(self, rect, ink, 2.5)
	else:
		Hud.stroke_poly(self, Hud.cut(rect, 5.0), ink, 2.5)
	draw_string(font, Vector2(rect.position.x + LABEL_PAD, rect.get_center().y + LABEL_TEXT * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TEXT, ink)
