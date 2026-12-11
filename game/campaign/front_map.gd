class_name FrontMap
extends Control

## The mission map's drawing (the bible's section 3: the capital centred, four cities round it): a
## hexagon a city on a spoke to the capital, the capital's gate the one bar. A city under a rift
## wears the rift's violet ring, broken and turning, with its tier and the turns its gate holds; a
## fallen city is struck through and its horde marches down its spoke on the capital; the front
## chosen stands in white brackets. Every state is a shape or a motion as well as a colour. A tap
## on a city chooses its front.

signal city_tapped(id: String)

const HEIGHT := 384.0
const CITY_R := 30.0
const CAPITAL_R := 42.0
const TAP_R := 70.0

var run: Campaign
var db: ContentDB
var chosen := ""
var _t := 0.0


## A city's name on the map and its cards: a city is its maker's and has no name of its own yet,
## so the maker's stands for it, and the capital is the capital.
static func city_name(content: ContentDB, r: Campaign, id: String) -> String:
	var c: Campaign.City = r.cities.get(id) if r != null else null
	if c != null and c.capital:
		return "THE CAPITAL"
	return str(content.makers.get(id, {}).get("name", id)).to_upper()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()   # a rift's ring turns and a horde marches


## Where a city stands: the capital at the centre, the others at the corners, in the run's order.
func place(id: String) -> Vector2:
	var c: Campaign.City = run.cities[id]
	var mid := Vector2(size.x * 0.5, HEIGHT * 0.5 - 14.0)
	if c.capital:
		return mid
	var around: Array = []
	for other in run.cities.values():
		if not other.capital:
			around.append(other.id)
	var i := around.find(id)
	var dx := size.x * 0.5 - 118.0
	var dy := HEIGHT * 0.5 - 76.0
	return mid + Vector2(-dx if i % 2 == 0 else dx, -dy if i < 2 else dy - 28.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for id in run.cities.keys():
			if (event.position as Vector2).distance_to(place(str(id))) <= TAP_R:
				city_tapped.emit(str(id))
				return


func _draw() -> void:
	if run == null:
		return
	var cap := run.capital()
	var centre := place(cap.id)
	for c in run.cities.values():
		if not c.capital:
			_spoke(place(c.id), centre, c)
	for c in run.cities.values():
		_city(c, place(c.id))


## A city's spoke to the capital: a quiet rule, or a fallen city's horde, dashes marching in.
func _spoke(from: Vector2, to: Vector2, c: Campaign.City) -> void:
	var dir := (to - from).normalized()
	var a := from + dir * (CITY_R + 8.0)
	var b := to - dir * (CAPITAL_R + 10.0)
	if not c.fallen:
		draw_line(a, b, Palette.RULE, 1.5)
		return
	var length := a.distance_to(b)
	var dash := 14.0
	var gap := 10.0
	var at := fmod(_t * 28.0, dash + gap) - (dash + gap)
	while at < length:
		var s := maxf(at, 0.0)
		var e := minf(at + dash, length)
		if e > s:
			draw_line(a + dir * s, a + dir * e, Palette.ENEMY, 4.0)
		at += dash + gap


func _hexagon(at: Vector2, r: float, turn: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(7):
		var ang := turn + PI / 6.0 + TAU * float(k % 6) / 6.0
		pts.append(at + Vector2(cos(ang), sin(ang)) * r)
	return pts


func _city(c: Campaign.City, at: Vector2) -> void:
	var r := CAPITAL_R if c.capital else CITY_R
	var rifted := not c.rift.is_empty() and not c.fallen
	var front := run.fronts().has(c.id)
	var ink := Palette.LOSS_DIM if c.fallen else Palette.HULL
	draw_colored_polygon(_hexagon(at, r), Palette.PANEL)
	draw_polyline(_hexagon(at, r), ink, 2.0)
	if c.capital:
		draw_polyline(_hexagon(at, r - 9.0), ink, 1.5)
	if c.fallen:
		draw_line(at + Vector2(-r, -r) * 0.6, at + Vector2(r, r) * 0.6, Palette.LOSS, 3.0)
		draw_line(at + Vector2(r, -r) * 0.6, at + Vector2(-r, r) * 0.6, Palette.LOSS, 3.0)
	elif rifted:
		# The rift's ring: every other side of a larger hexagon, turning.
		var ring := _hexagon(at, r + 11.0, _t * 0.5)
		for k in range(0, 6, 2):
			draw_line(ring[k], ring[k + 1], Palette.ENEMY, 4.0)
		var numeral := Hud.roman((run.tier() if c.capital else int(c.rift.get("tier", 0))) + 1)
		_centred(numeral, at + Vector2(0, 8), 22, Palette.ENEMY, Hud.display_bold())
	if c.id == chosen:
		Hud.brackets(self, Rect2(at - Vector2(r + 22.0, r + 22.0), Vector2(r + 22.0, r + 22.0) * 2.0), 16.0, Palette.SELECT, 2.5)
	var y := at.y + r + (38.0 if c.id == chosen else 30.0)
	_centred(city_name(db, run, c.id), Vector2(at.x, y), 13, Palette.MUTED if c.fallen else Palette.INK, Hud.mono())
	if c.capital:
		var bar := Rect2(at.x - 120.0, y + 8.0, 240.0, 16.0)
		Hud.gauge(self, bar, float(c.gate) / float(maxi(1, c.gate_max)), Palette.HULL)
		_centred("GATE %d/%d" % [c.gate, c.gate_max], Vector2(at.x, bar.end.y + 18.0), 13, Palette.HULL, Hud.mono())
		var drain := Campaign.DRAIN * run.fallen_count()
		if drain > 0:
			_centred("-%d A TURN" % drain, Vector2(at.x, bar.end.y + 36.0), 13, Palette.LOSS, Hud.mono())
	elif c.fallen:
		_centred("FALLEN", Vector2(at.x, y + 17.0), 13, Palette.LOSS, Hud.mono())
	elif rifted and front:
		var n := run.turns_to_fall(c.id)
		_centred("GATE %d  ·  FALLS IN %d" % [c.gate, n], Vector2(at.x, y + 17.0), 13, Palette.LOSS if n <= 1 else Palette.ENEMY, Hud.mono())
	else:
		_centred("GATE %d" % c.gate, Vector2(at.x, y + 17.0), 13, Palette.MUTED, Hud.mono())


func _centred(text: String, at: Vector2, size_px: int, colour: Color, font: Font) -> void:
	draw_string(font, Vector2(at.x - 150.0, at.y), text, HORIZONTAL_ALIGNMENT_CENTER, 300.0, size_px, colour)
