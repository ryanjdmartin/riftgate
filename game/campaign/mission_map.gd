class_name MissionMap
extends Control

## Mission select's map on the glass: the briefing room's table (HoloTable) filling it, and over
## the table each city's plate, hung off the city away from the table's middle. A plate
## names the city by its maker, since a city is its maker's and has no name of its own, and says
## what the table shows of it in figures: its gate, the domain and tier of the rift at it and how
## long it holds left alone, and, once a front is chosen or a stand-down asked, what that leaves
## of the others. A front's plate is rimmed and the one chosen stands in brackets; a fallen city's is
## struck through. A tap on a city or its plate is `city_tapped`.

signal city_tapped(id: String)

const PAD := Vector2(10.0, 6.0)
const TAP_MIN := 54.0        # a city answers a touch at least this far from its middle
const DRAG := 14.0           # a press that moves further is no tap
const EDGE := 8.0            # a plate keeps this far inside the glass
const SIDE_OF := 40.0        # a city this far off the glass's middle line hangs its plate to that side
const HANG := 34.0           # and the plate reaches this far back past the city's middle

var table: HoloTable

var _db: ContentDB
var _run: Campaign = null
var _chosen := ""
var _standing_down := false
var _plates: Dictionary = {}   # city id -> {"lines": [[words, font, size, colour]], "front", "fallen", "capital", "above"}
var _rects: Dictionary = {}    # city id -> its plate's rect as it was last drawn
var _over: Control
var _press := Vector2.INF


## Build the table for a glass of `view_size` design pixels at `density` device pixels each.
func setup(db: ContentDB, view_size: Vector2, density: float = 1.0) -> void:
	_db = db
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	table = HoloTable.new()
	add_child(table)
	table.setup(db, view_size, density)
	var tex := TextureRect.new()
	tex.texture = table.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_STOP
	_over.draw.connect(_draw_plates)
	_over.gui_input.connect(_on_input)
	add_child(_over)


## Show the run as it stands, `chosen` its front in brackets ("" for none); `standing_down`, with
## none chosen, every front's plate says what a stand-down leaves of it.
func show_run(run: Campaign, chosen: String, standing_down: bool = false) -> void:
	_run = run
	_chosen = chosen
	_standing_down = standing_down
	if table.debug:
		table.choose(chosen)
	else:
		table.sync(HoloTable.sites_of(run), HoloTable.dial_of(run), chosen)
	_read()


func _process(_delta: float) -> void:
	if _over != null:
		_over.queue_redraw()   # the eye sways, and eases to a new framing


## A city's name: its maker's, and the capital the capital.
static func city_name(db: ContentDB, c: Campaign.City) -> String:
	if c.capital:
		return "THE CAPITAL"
	return str(db.makers.get(c.id, {}).get("name", c.id)).to_upper()


## Every city's plate from the run.
func _read() -> void:
	_plates = {}
	if _run == null:
		return
	var fronts := _run.fronts()
	var after: Dictionary = _run.gates_after(_chosen) if (fronts.has(_chosen) or _standing_down) and not _run.finale_due() else {}   # the finale ends the run: nothing bleeds after it
	var mono := Hud.mono()
	var bold := Hud.display_bold()
	for c in _run.cities.values():
		var front := fronts.has(c.id)
		var lines: Array = [[city_name(_db, c), bold, 19, Palette.INK if front or c.capital else Palette.MUTED]]
		if c.fallen:
			lines.append(["FALLEN", mono, 14, Palette.LOSS])
		elif c.capital:
			if front:
				lines.append(["THE FINALE", bold, 16, Palette.ENEMY])
			lines.append(["GATE %d/%d" % [c.gate, c.gate_max], mono, 14, Palette.HULL])
			if c.id != _chosen and after.has(c.id):
				lines.append(["THEN GATE %d" % int(after[c.id]), mono, 14, Palette.LOSS])
		elif not c.rift.is_empty():
			var domain := str(_db.factions.get(str(c.rift.get("faction", "")), {}).get("name", "")).to_upper()
			lines.append(["%s  ·  TIER %s%s" % [domain, Hud.roman(int(c.rift.get("tier", 0)) + 1), "  ·  FINAL" if bool(c.rift.get("final", false)) else ""], bold, 16, Palette.ENEMY])
			var falls := _run.turns_to_fall(c.id)
			lines.append(["GATE %d/%d%s" % [c.gate, c.gate_max, "  ·  FALLS IN %d" % falls if falls > 0 else ""], mono, 13, Palette.LOSS if falls == 1 else Palette.HULL])
			if c.id != _chosen and after.has(c.id):
				lines.append(["THEN FALLS" if int(after[c.id]) <= 0 else "THEN GATE %d" % int(after[c.id]), mono, 13, Palette.LOSS])
		else:
			lines.append(["GATE %d/%d" % [c.gate, c.gate_max], mono, 13, Palette.MUTED])
		_plates[c.id] = {"lines": lines, "front": front, "fallen": c.fallen, "capital": c.capital, "above": c.capital or table.near_side(c.id)}


## Where every plate stands on the glass now, city id -> its rect: hung off its city away from the
## table's middle line, a far city's under it and a near city's and the capital's over it, so no
## plate covers a city, and a plate the capital's still touches moved out sideways.
func _layout() -> Dictionary:
	var out := {}
	var middle := _over.size.x * 0.5
	var capital := ""
	for id in _plates.keys():
		var at := table.screen_of(str(id))
		if at == Vector2.INF:
			continue
		var p: Dictionary = _plates[id]
		var w := 0.0
		var h := PAD.y * 2.0
		for l in p["lines"]:
			w = maxf(w, (l[1] as Font).get_string_size(str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l[2])).x)
			h += float(l[2]) + 4.0
		w += PAD.x * 2.0
		var gap := table.reach_of(str(id)) * (0.74 if str(id) == _chosen else 0.62) + 18.0
		var x := at.x - w * 0.5
		if bool(p["capital"]):
			capital = str(id)
		elif at.x < middle - SIDE_OF:
			x = at.x + HANG - w
		elif at.x > middle + SIDE_OF:
			x = at.x - HANG
		var y := at.y - gap - h if bool(p["above"]) else at.y + gap * 0.82
		out[id] = Rect2(clampf(x, EDGE, maxf(EDGE, _over.size.x - w - EDGE)), y, w, h)
	if out.has(capital):
		var keep: Rect2 = (out[capital] as Rect2).grow(6.0)
		for id in out.keys():
			var r: Rect2 = out[id]
			if str(id) == capital or not r.intersects(keep):
				continue
			r.position.x = keep.position.x - r.size.x if r.get_center().x < middle else keep.end.x
			out[id] = Rect2(clampf(r.position.x, EDGE, maxf(EDGE, _over.size.x - r.size.x - EDGE)), r.position.y, r.size.x, r.size.y)
	return out


func _draw_plates() -> void:
	_rects = _layout()
	for id in _rects.keys():
		var at := table.screen_of(str(id))
		var p: Dictionary = _plates[id]
		var lines: Array = p["lines"]
		var rect: Rect2 = _rects[id]
		var chosen := str(id) == _chosen
		var edge := Palette.INK if chosen else (Palette.HUD if bool(p["front"]) else Color(Palette.MUTED, 0.7))
		var foot := Vector2(clampf(at.x, rect.position.x + 8.0, rect.end.x - 8.0), rect.end.y if bool(p["above"]) else rect.position.y)
		_over.draw_line(foot, foot + Vector2(0.0, 9.0 if bool(p["above"]) else -9.0), edge, 1.5)
		Hud.box(_over, rect, 7.0, Color(Palette.BG, 0.86), edge, 2.0 if chosen or bool(p["front"]) else 1.0)
		if chosen:
			Hud.brackets(_over, rect.grow(6.0), 12.0, Palette.INK, 2.0)
		var ty := rect.position.y + PAD.y
		for i in range(lines.size()):
			var l: Array = lines[i]
			var size_px := int(l[2])
			_over.draw_string(l[1], Vector2(rect.position.x + PAD.x, ty + size_px * 0.86), str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, l[3])
			if i == 0 and bool(p["fallen"]):   # struck through: fallen by its shape as well as its colour
				_over.draw_line(Vector2(rect.position.x + 6.0, ty + size_px * 0.55), Vector2(rect.end.x - 6.0, ty + size_px * 0.55), Palette.LOSS, 2.0)
			ty += size_px + 4.0


func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var at: Vector2 = (event as InputEventMouseButton).position
	if (event as InputEventMouseButton).pressed:
		_press = at
		return
	if _press == Vector2.INF or _press.distance_to(at) > DRAG:
		_press = Vector2.INF
		return
	_press = Vector2.INF
	var hit := city_at(at)
	if not hit.is_empty():
		Sound.play("ui_tap")
		city_tapped.emit(hit)


## The city a touch at `at` lands on: the one whose plate holds it, else the nearest whose wall it
## is within reach of; "" for none.
func city_at(at: Vector2) -> String:
	for id in _rects.keys():
		if (_rects[id] as Rect2).grow(6.0).has_point(at):
			return str(id)
	var best := ""
	var best_d := INF
	for id in _plates.keys():
		var c := table.screen_of(str(id))
		var d := c.distance_to(at)
		if d <= maxf(TAP_MIN, table.reach_of(str(id)) + 16.0) and d < best_d:
			best = str(id)
			best_d = d
	return best
