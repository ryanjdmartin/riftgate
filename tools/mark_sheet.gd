extends SceneTree

## Every chip mark (art/glyphs/) on the game's own chip tile at the phone's density, drawn large
## beside it, with the terms that wear it: the sheet a round on the marks is judged from.
##   xvfb-run -a godot --rendering-method gl_compatibility --path . -s tools/mark_sheet.gd -- out.png [lines]
## With "lines", each mark's line drawing where it still has one, for a before and after.

const COLS := 6
const CELL := Vector2(226, 112)
const MARGIN := 20.0
const SCALE := 1.5

var _out := ""
var _lines := false
var _frames := 0
var _vp: SubViewport
var _sheet: Control
var _cells: Array = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_lines = args.size() > 1 and args[1] == "lines"
	var by := {}
	for id in Terms.TABLE.keys():
		var g := Terms.glyph(id)
		if g.is_empty() or g.begins_with("aim_"):
			continue
		if not by.has(g):
			by[g] = []
		by[g].append(id)
	for id in Terms.STACK_GLYPHS:
		for g in Terms.STACK_GLYPHS[id].slice(1):
			by[g] = ["%s (%s)" % [id, g]]
	for g in ["sword", "buckler", "heart", "aloft", "buff", "debuff", "rises", "splits", "ammo", "unseal", "syrinx_drone"]:
		if not by.has(g):
			by[g] = ["(an intent's mark)"]
	by["skull"] = ["(Death's chip)"]
	for g in ["offhand_rifle", "offhand_sword", "offhand_shield"]:
		by[g] = ["(an offhand's slot)"]
	var order: Array = by.keys()
	order.sort()
	for g in order:
		_cells.append([g, by[g]])
	var rows := ceili(_cells.size() / float(COLS))
	var size := Vector2(MARGIN * 2 + COLS * CELL.x, MARGIN * 2 + rows * CELL.y)
	_vp = SubViewport.new()
	_vp.size = Vector2i(roundi(size.x * SCALE), roundi(size.y * SCALE))
	_vp.size_2d_override = Vector2i(size)
	_vp.size_2d_override_stretch = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_sheet = Control.new()
	_sheet.size = size
	_sheet.draw.connect(_draw)
	_vp.add_child(_sheet)
	process_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames == 2:
		_sheet.queue_redraw()
	if _frames < 8:
		return
	_vp.get_texture().get_image().save_png(_out)
	print("sheet: ", _out)
	quit()


func _draw() -> void:
	_sheet.draw_rect(Rect2(Vector2.ZERO, _sheet.size), Palette.BG)
	var mono := Hud.mono()
	for i in range(_cells.size()):
		var g: String = _cells[i][0]
		var terms: Array = _cells[i][1]
		var at := Vector2(MARGIN + (i % COLS) * CELL.x, MARGIN + (i / COLS) * CELL.y)
		var term := str(terms[0]).split(" ")[0]
		var col := Terms.colour(term) if Terms.has(term) else Palette.INK
		var tile := Rect2(at + Vector2(0, 6), Vector2(UnitView.TILE, UnitView.TILE))
		Hud.box(_sheet, tile, 4.0, Color(Palette.BG, 0.94), col, 1.5)
		var c := tile.get_center()
		if _lines:
			Glyphs.draw_lines(_sheet, g, c, UnitView.TILE_GLYPH, col, 2.2)
			Glyphs.draw_lines(_sheet, g, at + Vector2(78, 30), 48.0, col, 4.4)
		else:
			Glyphs.draw(_sheet, g, c, UnitView.TILE_GLYPH, col)
			Glyphs.draw(_sheet, g, at + Vector2(78, 30), 48.0, col)
		_sheet.draw_string(mono, at + Vector2(110, 18), g, HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 112, 13, Palette.INK)
		var names := []
		for t in terms:
			names.append(str(Terms.entry(str(t)).get("name", t)) if Terms.has(str(t)) else str(t))
		var y := 36.0
		for n in names.slice(0, 4):
			_sheet.draw_string(mono, at + Vector2(110, y), n, HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 112, 11, Palette.MUTED)
			y += 14.0
