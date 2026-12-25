class_name BattleMapView
extends Control

## The battlefield as a scrolling, touchable map in the overlay style. Draws terrain, the gate
## and the rift, every pack's walk on the enemy's turn, every hunter's lock and its ring, the
## fights a hunter forced, the fight being set up, the hexes the selected machine can reach, and
## the units themselves (bible section 4, the round row).
##
## Gestures: drag to scroll; tap a hex (the screen decides what that means); hold a unit for
## its readout; drag from one of the player's machines to draw its route by hand (Ryan, 25
## September), the screen deciding what each hex the finger reaches does to the draft. The
## view owns no game logic.

signal hex_tapped(h: Vector2i)
signal hex_held(h: Vector2i)
signal route_drag_started(u: Unit)
signal route_drag_to(h: Vector2i)
signal route_drag_ended(commit: bool)

## A tap lands as the finger lets go, and a hold opens what is held's codex (Ryan, 5 December:
## "remove double tap codex on everything and replace it with hold, since the lag from the tap delay
## is so noticeable, which would let us remove that delay"): `hex_held` as the hold's time passes.

const HEX_SIZE := 48.0   # up from 44 (Ryan, 23 September: the map must not get smaller)
const FOCUS_VIEW_H := 898.0   # the map view's height on the 1280 design: the tilt-shift's focus band is laid out for it, whatever the glass adds
const FOCUS_BAND := 330.0     # the sharp zone's reach toward the rift from the view's middle, in map pixels, with the wall at the bottom: the far blur begins about 120 from the top
const FOCUS_BAND_LEFT := 240.0   # the same with the wall at the left, where the rift lies across the view's width: about 120 from the right edge
const DRAG_THRESHOLD := 12.0
const HOLD_SECONDS := 0.45
const SPRITE_SCALE := 2.0
const TOP_PAD := 8.0
const BOTTOM_PAD := 16.0
const TAG_SIZE := Vector2(60, 58)
const TAG_GAP := 6.0

## Terrain sits well behind the overlay: dim, low-saturation ground.
const TERRAIN := {
	BattleMap.Terrain.PLAIN: Color("2a3628"),
	BattleMap.Terrain.ROAD: Color("46422f"),
	BattleMap.Terrain.ROUGH: Color("3a3824"),
	BattleMap.Terrain.RUINS: Color("393c39"),
	BattleMap.Terrain.WATER: Color("1a2f4a"),
	BattleMap.Terrain.MOUNTAIN: Color("23212a"),
}

var field: Battlefield
var selected: Unit = null
var walks: Dictionary = {}           # pack id -> Battlefield.Walk: where each pack walks on the enemy's turn (the screen keeps it)
var forced: Array = []               # the fights hunters forced, first in line (Battle.forced)
var attack: Dictionary = {}          # the fight shown (Battle.roster) with "committed": the machines in it; empty for none
var orders: Dictionary = {}          # mech id -> the pack it is ordered onto (Battle.orders): drawn as a line to it
var fight_group: Array = []          # the fight being entered: the map freezes on it through the handover
var covered := false                 # a fight is open over the map (cover)
var queue: Array = []                # the fights waiting, in the order ENGAGE opens them (Battle.fights_waiting): numbered on the map
var fights_through := false          # the fights' marks (orders, catches, the next fight, the queue) stay drawn while what plays is ENGAGE's own moves
var flatten_at := Vector2.ZERO       # the handover into a skirmish: one more bleed source, growing
var flatten_r := 0.0                 # its radius in hexes; 0 is none (tweened by the screen)
var destinations: Dictionary = {}    # hexes the selected mech may end on
var threat: Dictionary = {}          # hexes past its move the selected mech may attack from there (Battle.threat_for), in the enemy's violet
var may_fight: Callable              # Battle.can_order(machine, pack): whether the machine may be ordered onto the pack now (never a sealed boss; a caught machine its catch's hunters alone); every pack may when unset
var plans: Array = []                # the moves planned and not yet played (Battle.plan_pieces), drawn as routes
var shown: Dictionary = {}           # machine id -> [hex, facing]: where a planned machine stands until its plan plays (Battle.shown_positions)
var scroll_y: float = 0.0            # the map's offset on screen, in pixels
var scroll_x: float = 0.0
var zoom: float = 1.0                # the reconstruction's zoom (Ryan, 21 September); 1 is a hex at HEX_SIZE
var seam_shown := -1.0               # the turn the seam is drawn at while a round's growth waits or plays (hold_peak, play_round), a turn and a part; under 0, the field's own
var tears_shown := -1                # how many of the field's tears are drawn, the rest waiting for their opening; under 0, all

const ZOOM_MAX := 2.6


## The zoom's floor: far enough out that the whole field stands in the view, both ways (Ryan, 23
## November: "Can we allow the zoom to zoom out to show the whole map?"), in either MAP VIEW and
## at any depth; never past 1, where a field smaller than the view already fits. The floor was 1,
## a hex at HEX_SIZE, from the narrow field that fitted the width there (21 September).
func zoom_min() -> float:
	if field == null or size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var r := _scroll_rect()
	return minf(1.0, minf(size.x / maxf(1.0, r.size.x), size.y / maxf(1.0, r.size.y)))

var _origin := Vector2.ZERO
var _map3d: Map3D = null             # the battlefield's geometry; null only when headless
var _painted: SubViewport = null     # the other world's flat bright map, rendered once
var _painted2: SubViewport = null    # its second frame
var sweep_on := true                 # the scan band; the tuner can stop it
var frame_alpha := 0.5               # the field's boundary lines, the table's frame (Ryan, 21 September)
var _mix: SubViewport = null         # the two worlds mixed by the bleed, screen-sized, drawn under the overlays
var _composite: TextureRect = null   # the rect inside _mix that carries the bleed shader
var _map_size := Vector2.ZERO        # the map in map pixels
var _tags: Array = []                # [[Rect2, Unit], ...] the off-screen portraits, as drawn
var _pressed := false
var _dragged := false
var _holding := false
var _press_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _press_at := 0.0
var _touches: Dictionary = {}       # finger index -> position, for the pinch
var _pinch_d := 0.0                 # the fingers' distance when the pinch last zoomed
var _pinching := false
var route_drawing := false          # the screen allows a route to be drawn from a machine (planning, nothing playing)
var draft: Array = []               # the route being drawn, hexes after the machine's own; the screen keeps it legal
var draft_land: Dictionary = {}     # a carrier's block at the draft's end (Battle.draft_landing): {"to": rider -> hex, "bad": [hexes]}; empty when it carries nobody
var _press_unit: Unit = null        # the player's machine under the finger at press: a drag from it draws
var _route_drag: Unit = null        # the machine whose route is being drawn, while it is
var _draft_hex := Battlefield.NO_HEX   # the last hex the finger reported, so a hex is announced once


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # zoom scales texels, never blurs them
	set_process(true)   # the scan sweeps every frame; the hold timer rides the same loop


func set_field(f: Battlefield) -> void:
	field = f
	_end_cutscene()
	_caches_held = null
	_layout()
	scroll_to_bottom()
	# The battlefield is geometry with the other world bleeding in (decided 19 September):
	# the painted map rendered once, the 3D scene whose ground wears it, and a compositor
	# that mixes the two by the bleed, drawn behind this control's own overlays. Headless
	# runs have no renderer and fall back to the painted map alone.
	if DisplayServer.get_name() != "headless":
		for old in [_painted, _painted2, _map3d, _mix] + _portraits.values():
			if old != null:
				old.queue_free()
		_portraits = {}
		_portrait_due = {}
		var map_size := _map_size
		_painted = _paint(map_size, 0)
		_painted2 = _paint(map_size, 1)
		# The 3D scene and the compositor are the size of this control, not the map: the
		# camera follows the scroll and zoom, so a frame costs the same at any zoom and the
		# scene runs every frame (sway, ripple, later the movement phase).
		# The scene and the compositor render at the glass's density, so the stretch lands
		# one to one (the fine map: Ryan, 29 September, and always since 30 October; the
		# painted world keeps its pixels, sampled from the design-size paintings). At the
		# design's size the window stretched them 1.5 times on a 1080 phone, nearest, and the
		# machines' edges stepped; the glass's costs 2.25 times the pixels there, at 60 fps.
		var density := _density()
		_map3d = Map3D.new()
		add_child(_map3d)
		_map3d.setup(field, size, _origin, HEX_SIZE, density)
		_mix = SubViewport.new()
		_mix.size = Vector2i((size * density).round())
		_mix.transparent_bg = true
		FramePace.pace(_mix, "map")
		_mix.canvas_item_default_texture_filter = SubViewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(_mix)
		_composite = TextureRect.new()
		_composite.texture = _map3d.get_texture()
		_composite.size = (size * density).round()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/battle/bleed.gdshader")
		mat.set_shader_parameter("painted", _painted.get_texture())
		mat.set_shader_parameter("painted2", _painted2.get_texture())
		mat.set_shader_parameter("units", _map3d.get_units_texture())
		mat.set_shader_parameter("scene_lin", _map3d.get_texture())   # the same two, read linear by the FXAA (Hud.fxaa)
		mat.set_shader_parameter("units_lin", _map3d.get_units_texture())
		mat.set_shader_parameter("fxaa", Hud.fxaa())
		mat.set_shader_parameter("outline_px", Map3D.outline_px() * density)   # the machines' outline, one width at every zoom
		mat.set_shader_parameter("map_size", map_size)
		mat.set_shader_parameter("view_size", size)
		mat.set_shader_parameter("play_x", _frame_x())   # sharp inside the frame's lines, soft outside
		# The tilt-shift lies from the wall toward the rift in either view: the far ground softens
		# past the focus band and the city softens past the wall's foot, at the screen's top and
		# foot with the wall at the bottom, at its right and left with the wall at the left.
		var far := MapOrient.toward_rift()
		mat.set_shader_parameter("far_axis", far)
		mat.set_shader_parameter("south_d", (_origin + MapOrient.to_pixel(field.map.gate, HEX_SIZE)).dot(far) - HEX_SIZE * 0.75)
		mat.set_shader_parameter("focus_band", FOCUS_BAND_LEFT if MapOrient.wall_left else FOCUS_BAND)
		mat.set_shader_parameter("grad_axis", Bleed.axis())
		_composite.material = mat
		_mix.add_child(_composite)
		_build_portraits()
		if covered:
			_render_views(false)
	queue_redraw()


## A fight open over the map (3 December). The skirmish covers the map edge to edge, yet the
## map went on drawing, ticking its machines and rendering its views every frame, and the fight
## paid for it all (tools/perf_probe.gd). Covered, the map is hidden, holds still and renders
## nothing; uncovered, it carries on from where it stood. Nothing on screen changes.
func cover(on: bool) -> void:
	covered = on
	visible = not on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	_render_views(not on)


## The map's views rendered (its 3D world, its machines' layer and the compositor every frame,
## and any portrait whose still is yet to be taken), or none of them.
func _render_views(on: bool) -> void:
	if _map3d != null:
		_map3d.render_views(on)
	if _mix != null:
		FramePace.pace(_mix, "map", on)
	for uid in _portrait_due.keys():
		_take_portrait(uid, on)


## Device pixels per design pixel for the scene and the compositor: the window's stretch.
func _density() -> float:
	return Hud.density(self)


## The other world's painted map, one frame of two, rendered once into a viewport the size
## of the whole map.
func _paint(map_size: Vector2, frame: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(map_size)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.canvas_item_default_texture_filter = SubViewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	var painted := PaintedMap.new()
	painted.size = map_size
	painted.setup(field, _origin, HEX_SIZE, frame)
	vp.add_child(painted)
	return vp


## A live knob from the map tuner: a compositor uniform by name.
func tune(name: String, value: Variant) -> void:
	if _composite != null:
		(_composite.material as ShaderMaterial).set_shader_parameter(name, value)
	queue_redraw()


## Map space holds the whole content, the field and its scenery (the margin past the field's
## sides and past the rift, the city past the wall), its top left at the map's (0, 0) less the
## pads; the painted world is drawn once at that size. Either orientation (MapOrient) lays the
## same hexes; only where they fall turns.
func _layout() -> void:
	var c := _content_rect()
	_origin = -c.position + Vector2(0.0, TOP_PAD)
	_map_size = (c.size + Vector2(0.0, TOP_PAD + BOTTOM_PAD)).ceil()


## Every hex of the field and of the scenery round it, in the view's pixels about hex (0, 0),
## each hex's own extent included.
func _content_rect() -> Rect2:
	var hexes: Array = field.map.all_hexes().duplicate()
	hexes.append_array(field.map.margin.keys())
	return _hex_bounds(hexes)


func _hex_bounds(hexes: Array) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for h in hexes:
		var p := MapOrient.to_pixel(h, HEX_SIZE)
		lo = lo.min(p)
		hi = hi.max(p)
	var ext := MapOrient.turn(Vector2(sqrt(3.0) * 0.5, 1.0) * HEX_SIZE).abs()   # a pointy-top hex's half width across, its radius up; turned with the view
	return Rect2(lo - ext, hi - lo + ext * 2.0)


## Where the scroll may run, in map space: the playable field, the vortex's height past the
## rift and a row of city past the wall (Ryan, 21 September: the rest of the scenery fills the
## edges and is never scrolled to), in either view.
func _scroll_rect() -> Rect2:
	var r := _hex_bounds(field.map.all_hexes())
	r.position += _origin
	var t := MapOrient.toward_rift()
	# Past the rift: the vortex's far edge, standing over its five hexes in either view, and no
	# more scenery than that behind it.
	r = r.expand(base(field.map.rift) + t * HEX_SIZE * (2.3 if MapOrient.wall_left else 2.9))
	r = r.expand(base(field.map.gate) - t * HEX_SIZE * 2.6)
	return r


## Keep the view on the scroll's range: no bare edge at any zoom. An axis the range is shorter
## than the view on sits centred.
func _clamp_scroll() -> void:
	var r := _scroll_rect()
	scroll_x = _clamp_axis(scroll_x, r.position.x, r.end.x, size.x)
	scroll_y = _clamp_axis(scroll_y, r.position.y, r.end.y, size.y)


func _clamp_axis(s: float, lo: float, hi: float, view: float) -> float:
	if (hi - lo) * zoom <= view:
		return (view - (lo + hi) * zoom) * 0.5
	return clampf(s, view - hi * zoom, -lo * zoom)


## Start at the gate's end, where the player's machines stand: the wall's end of the range
## across it, centred on the gate along it.
func scroll_to_bottom() -> void:
	_scroll_to_end(-MapOrient.toward_rift())


## The rift's end, centred on the rift along the wall.
func scroll_to_top() -> void:
	_scroll_to_end(MapOrient.toward_rift())


func _scroll_to_end(dir: Vector2) -> void:
	var on := base(field.map.gate if dir.dot(MapOrient.toward_rift()) < 0.0 else field.map.rift)
	scroll_x = size.x * 0.5 - on.x * zoom
	scroll_y = size.y * 0.5 - on.y * zoom
	if dir.y > 0.5:
		scroll_y = -1.0e9
	elif dir.y < -0.5:
		scroll_y = 1.0e9
	elif dir.x > 0.5:
		scroll_x = -1.0e9
	elif dir.x < -0.5:
		scroll_x = 1.0e9
	_clamp_scroll()


## Map space is the unzoomed, unscrolled map: the composite texture's pixels. The overlays
## are drawn in it under one transform; gestures and popups convert.
func to_screen(p: Vector2) -> Vector2:
	return p * zoom + Vector2(scroll_x, scroll_y)


func to_map(local: Vector2) -> Vector2:
	return (local - Vector2(scroll_x, scroll_y)) / zoom


## The overlay's marks hold their size on screen at every zoom (Ryan, 30 October: "all UI
## overlay type items should hold at one width. It will look better"): a line's width, a
## dash, an inset and a glyph are given in screen pixels and drawn in map space through
## `_px`; a plaque, a gauge and a tag are drawn in screen space at their place on the map.
## What a mark outlines or fills (a hex, a region, a route from hex to hex, a ring sized to
## its hex) stays where it is on the map.
func _px(screen_px: float) -> float:
	return screen_px / zoom


func _map_space() -> void:
	draw_set_transform(Vector2(scroll_x, scroll_y), 0.0, Vector2(zoom, zoom))


func _screen_space() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The base of a hex in map space: its grid cell before any height, where the depth of what
## stands on it is read and the bleed is measured.
func base(h: Vector2i) -> Vector2:
	return _origin + MapOrient.to_pixel(h, HEX_SIZE)


## Centre of a hex in map space: its grid cell, lifted by the height of its column so the
## overlays stand on the terrain, under the painting too, which stands at the same heights
## (DomainGround.draw_columns; Ryan, 16 November).
func center(h: Vector2i) -> Vector2:
	return _origin + MapOrient.to_pixel(h, HEX_SIZE) + Vector2(0, -_lift_at(h))


var _bleed_wall := Vector2.ZERO
var _bleed_seam := Vector4.ZERO
var _bleed_src := PackedVector3Array()


## The bleed's sources as the map shows them now: the rift, the tears shown (one bursting open
## grows its painting with its ring), every pack where it walks.
func _bleed_sources() -> PackedVector3Array:
	var at := _held_px.duplicate()
	at.merge(_anim_px, true)
	var src := Bleed.sources(field, _origin, HEX_SIZE, at, tears_shown, _spawn_hidden)
	for i in _tear_born.keys():
		var k := 1 + int(i)   # the rift first, then the tears in their order (Bleed.sources)
		var age: float = _ring_t - float(_tear_born[i])
		if k < src.size() and age < TEAR_OPEN_SECONDS:
			src[k] = Vector3(src[k].x, src[k].y, src[k].z * clampf(age / (TEAR_OPEN_SECONDS * 0.6), 0.0, 1.0))
	return src

## A hex's lift on screen: its column's height, the same in either world (the painting stands at
## the reconstruction's heights). Until 16 November it faded to nothing where the painting took
## the ground, so a pack on flattened ground stood by the geometry it had replaced (Ryan, 29
## September), and the marks rose and sank as the bleed passed.
func _lift_at(h: Vector2i) -> float:
	if _map3d == null:
		return 0.0
	return _map3d.lift(h)


## The hex under a screen point. A raised hex's top sits above its cell and covers part of
## the hex north of it, so the candidates' lifted outlines are tested, the southmost (nearest
## the camera) winning.
func hex_at(local: Vector2) -> Vector2i:
	var p := to_map(local)
	var flat := MapOrient.from_pixel(p - _origin, HEX_SIZE)
	if _map3d == null or field == null:
		return flat
	var best := flat
	var best_y := -INF
	var cands: Array[Vector2i] = [flat]
	cands.append_array(Hex.neighbors(flat))
	for cand in cands:
		if not field.map.has(cand):
			continue
		var cy := base(cand).y   # nearest the camera is lowest on screen, in either view
		if cy <= best_y:
			continue
		if Geometry2D.is_point_in_polygon(p, MapOrient.corners(center(cand), HEX_SIZE)):
			best = cand
			best_y = cy
	return best


## The unit a tap on `h` means: a machine standing there on the map (one whose plan has not
## played stands where its plan starts), else whatever the battle has there (a planned
## machine's route end among them).
func unit_at_shown(h: Vector2i) -> Unit:
	if field == null:
		return null
	for uid in shown.keys():
		if shown[uid][0] == h:
			var m := field.unit_by_id(int(uid))
			if m != null:
				return m
	return field.unit_at(h)


## Where a unit stands on the map: a planned machine at its plan's start.
func shown_hex(u: Unit) -> Vector2i:
	return shown[u.id][0] if shown.has(u.id) else u.pos


## Scroll so the unit sits in the middle of the view.
func scroll_to_unit(u: Unit) -> void:
	var p := center(shown_hex(u))
	scroll_x = size.x * 0.5 - p.x * zoom
	scroll_y = size.y * 0.5 - p.y * zoom
	_clamp_scroll()
	queue_redraw()


## Zoom about a screen point, so what is under the finger stays under it.
func zoom_at(local: Vector2, factor: float) -> void:
	var nz := clampf(zoom * factor, zoom_min(), ZOOM_MAX)
	var k := nz / zoom
	scroll_x = local.x - (local.x - scroll_x) * k
	scroll_y = local.y - (local.y - scroll_y) * k
	zoom = nz
	_clamp_scroll()
	_redraw()


## Asks for the map drawn again from a finger's move. While the 3D scene is up, _process draws
## the map every frame, after the frame's input. A redraw asked for by an input event lands
## sooner, at the frame's first flush of deferred calls, so a pan or a pinch drew the whole map
## twice a frame (3 December, tools/perf_probe.gd). It asks only when nothing else will draw it.
func _redraw() -> void:
	if _map3d == null:
		queue_redraw()


## Packs outside the visible strip, with the edge tag each gets: [[Rect2, Unit], ...]. Tags
## sit at the top or bottom edge at the pack's x, nudged right when two would overlap, so an
## intent line entering the view has a face at its source.
## The edge tags (the long wall brief 7.1: a wall longer than a screen wants them in both views):
## every pack and machine past the view's edge gets a tag at the edge it lies past, laid along
## that edge in the order they stand, never overlapping. [[Rect2, the Unit, "top" | "bottom" |
## "left" | "right"], ...]. A tear has none, as the rift has none (Ryan, 10 November: "Tear
## doesn't need an edge tag, same way the rift doesn't"): its opening is shown as it happens
## (play_turn).
func offscreen_tags() -> Array:
	var out: Array = []
	if field == null:
		return out
	var edges := {"top": [], "bottom": [], "left": [], "right": []}
	var things: Array = []
	things.append_array(field.packs())
	things.append_array(field.mechs())
	var m := HEX_SIZE * 0.3
	for thing in things:
		var c := to_screen(center((thing as Unit).pos))
		var edge := "top" if c.y < -m else ("bottom" if c.y > size.y + m else ("left" if c.x < -m else ("right" if c.x > size.x + m else "")))
		if not edge.is_empty():
			(edges[edge] as Array).append([c, thing])
	for edge in ["top", "bottom"]:
		var list: Array = edges[edge]
		list.sort_custom(func(a, b) -> bool: return a[0].x < b[0].x)
		var next_x := TAG_GAP
		# Under the frame's top readout, or over its bottom one (Ryan, 23 September: the
		# frame belongs to the viewport, so the tags make room for it).
		var y := FRAME_PAD + 24.0 if edge == "top" else size.y - TAG_SIZE.y - FRAME_PAD - 20.0
		for item in list:
			var x := maxf(clampf(item[0].x - TAG_SIZE.x * 0.5, TAG_GAP, size.x - TAG_SIZE.x - TAG_GAP), next_x)
			next_x = x + TAG_SIZE.x + TAG_GAP
			out.append([Rect2(Vector2(x, y), TAG_SIZE), item[1], edge])
	for edge in ["left", "right"]:
		var list: Array = edges[edge]
		list.sort_custom(func(a, b) -> bool: return a[0].y < b[0].y)
		var next_y := FRAME_PAD + 24.0 + TAG_SIZE.y + TAG_GAP
		var x := TAG_GAP if edge == "left" else size.x - TAG_SIZE.x - TAG_GAP
		for item in list:
			var y := maxf(clampf(item[0].y - TAG_SIZE.y * 0.5, next_y, size.y - TAG_SIZE.y * 2.0 - FRAME_PAD - 20.0 - TAG_GAP), next_y)
			next_y = y + TAG_SIZE.y + TAG_GAP
			out.append([Rect2(Vector2(x, y), TAG_SIZE), item[1], edge])
	return out


## The unit an edge tag under a screen point stands for, null for none.
func _tag_at(local: Vector2) -> Variant:
	for t in _tags:
		if t[0].has_point(local):
			return t[1]
	return null


## Map sprite id for an enemy: its foe type, or for a boss unit its first commander (a final's
## hero, the finale's line) or the faction's boss.
static func foe_sprite_id(u: Unit) -> String:
	if u.is_boss:
		if not u.lineup.is_empty():
			return str(u.lineup[0])
		var all := ContentDB.load_default().bosses_of(u.faction)
		return all[0] if not all.is_empty() else ""
	return u.foe_id


## An enemy's picture on the map: a pack's token, the boss's own larger picture.
static func foe_picture(u: Unit) -> Texture2D:
	var id := foe_sprite_id(u)
	return Sprites.map_boss(id) if u.is_boss else Sprites.map_foe(id)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_draw_map()
	PerfLog.took("map draw", t0)   # a debug build's frame log (PerfLog), when it is on


func _draw_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.BG)
	if field == null:
		return
	var hud := Palette.HUD
	var map := field.map
	if _map3d != null:
		# The ground, the structures and the mechs are geometry in the 3D viewport, mixed
		# with the painted map by the compositor, both screen-sized and drawn here in screen
		# space; the foes, being pictures from the other world, and every overlay are drawn
		# on top in map space.
		_map3d.look(Vector2(scroll_x, scroll_y), zoom)
		_map3d.held = shown
		_map3d.seam_shown = seam_shown
		_map3d.tears_shown = tears_shown
		_map3d.caches = caches_shown()
		_map3d.sync()
		var mat: ShaderMaterial = _composite.material
		var src := _bleed_sources()
		if flatten_r > 0.0 and src.size() < Bleed.MAX_SOURCES:
			src.append(Vector3(flatten_at.x, flatten_at.y, flatten_r * HEX_SIZE))
		_bleed_wall = Bleed.wall(field, _origin, HEX_SIZE)
		_bleed_seam = Bleed.seam(field, _origin, HEX_SIZE, seam_shown)
		_bleed_src = src.duplicate()   # what the overlays' lifts read this frame (_lift_at)
		mat.set_shader_parameter("grad", _bleed_wall)
		mat.set_shader_parameter("seam", _bleed_seam)
		# The far ground's softening is the close view's: it fades as the view pulls back and
		# is gone with the whole field in it, where there is no far (zoom_min).
		var floor_z := zoom_min()
		mat.set_shader_parameter("far_gain", clampf((zoom - floor_z) / maxf(0.001, 1.0 - floor_z), 0.0, 1.0) if floor_z < 1.0 else 1.0)
		mat.set_shader_parameter("source_count", src.size())
		src.resize(Bleed.MAX_SOURCES)
		mat.set_shader_parameter("sources", src)
		# The focus band is laid out for the design's map height. A taller phone gives its
		# extra height to the map, and measured from the taller view's middle the sharp
		# zone's north edge slid south and the far blur grew to more than twice its height,
		# at full strength (Ryan, 26 September: too tall on the phone, not so on the Mac).
		# Measured from the design's middle it sits where it does on the Mac.
		var focus_mid := Vector2(size.x * 0.5 - scroll_x, minf(size.y, FOCUS_VIEW_H) * 0.5 - scroll_y) / zoom
		mat.set_shader_parameter("focus_d", focus_mid.dot(MapOrient.toward_rift()))
		mat.set_shader_parameter("scroll", Vector2(scroll_x, scroll_y))
		mat.set_shader_parameter("zoom", zoom)
		var boxes := _map3d.outline_boxes()
		mat.set_shader_parameter("box_count", boxes.size())
		boxes.resize(Map3D.MAX_BOXES)
		mat.set_shader_parameter("boxes", boxes)
		mat.set_shader_parameter("outline_color", Palette.HUD)
		draw_texture_rect(_mix.get_texture(), Rect2(Vector2.ZERO, size), false)
		# Everything from here to the edge tags is drawn in map space under the zoom and
		# scroll. The grid itself is in the scene, lit, so raised ground hides it.
		_map_space()
	else:
		_map_space()
		# Headless: the painted map, so the view still lays out and the structures still show.
		for h in map.all_hexes():
			var pts := MapOrient.corners(center(h), HEX_SIZE - 1.5)
			draw_colored_polygon(pts, TERRAIN[map.terrain[h]])
			TerrainArt.draw(self, center(h), HEX_SIZE, map.terrain[h], h.x * 131 + h.y * 7919, 0.9)
			Hud.stroke_poly(self, pts, Color(hud, 0.10), _px(1.0))
		for wh in map.wall_hexes:
			draw_colored_polygon(MapOrient.corners(center(wh), HEX_SIZE - 3.0), Color(Palette.MUTED, 0.35))
		for g in map.gate_hexes:
			var pts := MapOrient.corners(center(g), HEX_SIZE - 3.0)
			draw_colored_polygon(pts, Color(hud, 0.10))
			Hud.stroke_poly(self, pts, Color(hud, 0.85), _px(2.0))
	_draw_shell_ground(map)
	_draw_rift(map)

	# Where the selected mech may end its move: every hex alike, lit under one solid edge (Ryan,
	# 28 October: a move is given in one go and the map draws reach and nothing else).
	# The border runs round the range's perimeter, the machine's own hex inside it, and not round
	# each cell (Ryan, 10 November: "its move hexes should have the border around the perimeter
	# of the range display").
	# The light lies on the ground, under whatever stands on the hex (Ryan, 21 December: "Can we
	# get the overlays under the props?"): in the scene where the hex is the reconstruction's, as
	# the other tints are (_fill), and flat over the painting, which has nothing standing.
	if not destinations.is_empty():
		var lit := PackedVector2Array()
		for h in destinations.keys():
			if _map3d != null and _solid_at(h) > 0.5:
				_fill(h, Color(hud, REACH_SCENE))
			else:
				lit.append_array(MapOrient.corners(center(h), HEX_SIZE - _px(2.0)))
		if not lit.is_empty():
			_hex_fill(lit, Color(hud, 0.26))
		var reach := destinations.duplicate()
		if selected != null:
			reach[selected.pos] = true   # the reach is drawn from its latest waypoint
		_region_outline(reach, hud, 3.0)

	# A pack the selected machine could be ordered onto, from where its move can take it or where
	# it stands, lit in the engage red (the long wall brief 7.2: the band past the move went with
	# the rings; the move's lit cells and these packs are what a selection shows).
	if not threat.is_empty() and not is_blocking():
		if selected != null:
			for sq in engage_candidates(field, selected, threat, may_fight):
				# Lit, not only bracketed (Ryan, 24 November: "when ordering a unit on the map, it
				# needs to highlight packs it could engage"), in the red ("should be in red, not
				# white or violet"; Palette.ENGAGE, the skirmish's approved red): its hexes washed and edged in it, the edge and the brackets
				# heavy on a dark edge, since a red bare on the field's bright grounds fails.
				var cells := {}
				for x in sq.hexes():
					cells[x] = true
					draw_colored_polygon(MapOrient.corners(center(x), HEX_SIZE - _px(2.0)), Color(Palette.ENGAGE, 0.35))   # over the ground, the painted world's too
				_region_outline(cells, Palette.ENGAGE, 5.0, Palette.ENGAGE)
				# The corners say which one it is ordered onto, alone (Ryan, 25 November: "The
				# available engage targets only needs the corner brackets when selected, not all
				# the time"): a selection's mark, as the machine in hand wears its own.
				if orders.get(selected.id, null) == sq:
					var bc := center(sq.pos)
					var box := Rect2(bc - Vector2(HEX_SIZE, HEX_SIZE), Vector2(HEX_SIZE, HEX_SIZE) * 2.0)
					Hud.brackets(self, box, _px(16.0), Color(Palette.BG, 0.85), _px(7.0))
					Hud.brackets(self, box, _px(16.0), Palette.ENGAGE, _px(4.0))

	# The moves planned and not yet played (Ryan, 25 October: "highlight and display the planned
	# move like we used to"): each machine's route in the display's light from where it stands,
	# its lock on the hex its plan ends on, and a carrier's riders' landings outlined. They play
	# on ENGAGE or END TURN. (Cut by mistake with the hunters' rings on 10 November, so a move
	# was planned and nothing showed it: Ryan, "I can, but the UI doesnt register it".)
	if not is_blocking() and fight_group.is_empty():
		var last_piece := {}
		var first_piece := {}
		for k in range(plans.size()):
			last_piece[int(plans[k]["unit"])] = k
			if not first_piece.has(int(plans[k]["unit"])):
				first_piece[int(plans[k]["unit"])] = k
		for k in range(plans.size()):
			var pc: Dictionary = plans[k]
			if (pc["path"] as Array).is_empty():
				continue
			# A leg after the first runs on from its waypoint, so the route reads as one line.
			_route(pc["from"], pc["path"], hud, last_piece[int(pc["unit"])] == k, first_piece[int(pc["unit"])] == k)
			if last_piece[int(pc["unit"])] != k:
				_waypoint_mark((pc["path"] as Array)[(pc["path"] as Array).size() - 1], hud)
			for rd in pc["riders"]:
				Hud.stroke_poly(self, MapOrient.corners(center(rd[3]), HEX_SIZE - _px(6.0)), Color(hud, 0.8), _px(2.5))

	# Where every pack walks on the enemy's turn (bible section 4), from where the machines
	# stand now, and who hunts whom, for the chips drawn over the units; nothing while a move
	# plays or a fight is entered. A fight a hunter forced comes first, so its marks have the map
	# until it is fought. No ring is drawn round a hunter (Ryan, 10 November: "Hunters don't need
	# their catch rings anymore", the catch being the reach everyone shares): its chip names its
	# prey and its landing hex says when it catches.
	var hunted := {}   # prey -> the packs hunting it, for the tags drawn over the units (Battlefield.hunting)
	var hunting := {}  # hunter -> its prey, for the hunter's own chip
	_warn_over.clear()
	if not is_blocking() and fight_group.is_empty() and forced.is_empty():
		var by_prey := field.hunting(walks)
		for pid in by_prey.keys():
			var prey := field.unit_by_id(int(pid))
			if prey == null:
				continue
			hunted[prey] = by_prey[pid]
			for sq in by_prey[pid]:
				hunting[sq] = prey
		for sq in field.packs():
			var w: Battlefield.Walk = walks.get(sq.id, null)
			if w == null:
				continue
			var whole := shows_whole_way(sq, w)
			if whole:
				# Its whole way as the field stands, past this turn's walk to its goal, with the
				# turns after it numbered, and the thing it comes for marked (Ryan, 9 November:
				# "Pushers should show their current complete path to their targeted wall segment
				# when tapped. Similarly, hunters").
				_way_on(sq, w)
			if not w.path.is_empty():
				# The same route mark as the player's (Ryan, 29 September), in steady violet; the
				# colour breathes only on the pack that was tapped.
				_route(sq.pos, w.path, Palette.ENEMY, false, false, whole, true)
			_walk_end(sq, w, whole)
			# No tag says a pack strikes the gate: the warning on its landing hex does (Ryan, 10
			# November: "Remove "strikes the gate""). A pusher with nowhere beside the wall to land
			# this turn stays where it is, and says so: BLOCKED, the rare case (his word the same
			# day, of the tag that read WAITS: "Leave it in for the rare case, and change it to
			# "blocked"").
			if w.waits:
				_plaque(center(w.end) + Vector2(0.0, HEX_SIZE * 1.15), Templates.say("hud.blocked"), Palette.MUTED, 1.5)

	# A selected machine wears its shield and hull over its hex. An inspected pack wears no
	# count: its formation says what it holds (the fights-picked row; the segments it wore, one a
	# foe, went on 2 December with the board's total, Ryan: "Both go").
	if selected != null and not is_blocking():
		_unit_gauges(selected)

	# The hex a tap asked about: bracketed in the display's light (Ryan, 29 September); a
	# pack there has its route breathing between the violets, drawn in the pack loop.
	if map.has(inspected) and not is_blocking():
		var ic := center(inspected)
		Hud.brackets(self, Rect2(ic - Vector2(HEX_SIZE, HEX_SIZE) * 0.95, Vector2(HEX_SIZE, HEX_SIZE) * 1.9).grow(_px(mark_breath())), _px(HEX_SIZE * 0.45), Color(hud, 0.95), _px(2.5))

	# The route being drawn by hand: the same line, heavier, ringed where it ends. It never
	# leaves the lit reach, so its end needs no gauge (Ryan, 28 October: a move in one go).
	if _route_drag != null and not draft.is_empty():
		var prev := center(_route_drag.pos)
		for step in draft:
			var p := center(step)
			draw_line(prev, p, hud, _px(5.0))
			prev = p
		Hud.stroke_poly(self, MapOrient.corners(prev, HEX_SIZE * 0.45), hud, _px(2.5))
		# A carrier's block where it would land (the Swallowtail's carry, Ryan, 21 October): each
		# rider's hex outlined; one it cannot land on dashed and struck through, and the stop
		# itself crossed and tagged, so the player changes it before letting go. By structure,
		# never by hue alone (Ryan is colourblind), and heavy, for the phone.
		var bad: Array = draft_land.get("bad", [])
		var lands: Dictionary = draft_land.get("to", {})
		for r in lands.keys():
			var lh: Vector2i = lands[r]
			var pts := MapOrient.corners(center(lh), HEX_SIZE - _px(6.0))
			if bad.has(lh):
				for i in range(6):
					_dashed_line(pts[i], pts[(i + 1) % 6], Palette.LOSS, HEX_SIZE * 0.16)
				_strike(center(lh), HEX_SIZE * 0.42, Palette.LOSS)
			else:
				Hud.stroke_poly(self, pts, hud, _px(3.0))
		if not bad.is_empty():
			# The stop is no move: struck through and tagged.
			_strike(prev, HEX_SIZE * 0.42, Palette.LOSS)
			_plaque(prev + Vector2(0.0, -HEX_SIZE * 1.0), Templates.say("hud.no_room"), Palette.LOSS, 2.5)

	# The fights hunters forced (bible section 5): the hunter and its prey lit, the prey
	# tagged; they come first on the player's turn, and the catch is drawn as the prey's order
	# onto its hunters, below.
	if (not is_blocking() or fights_through) and fight_group.is_empty():
		for f in forced:
			var prey: Unit = f["prey"]
			for h in f["hunters"]:
				_contact_effect((h as Unit).pos)
			Hud.brackets(self, Rect2(center(prey.pos) - Vector2(HEX_SIZE, HEX_SIZE) * 0.9, Vector2(HEX_SIZE, HEX_SIZE) * 1.8), _px(12.0), Palette.ENEMY, _px(3.0))
			_plaque(center(prey.pos) + Vector2(0.0, -HEX_SIZE * 1.05), Templates.say("hud.caught_plaque"), Palette.ENEMY, 2.0)
	# The orders (bible section 5): a line from each machine to the pack it is ordered onto, in
	# the display's light, dashes crawling toward the pack; a caught machine's to its hunters.
	if (not is_blocking() or fights_through) and fight_group.is_empty():
		for pair in order_pairs():
			_order_line(pair[0], pair[1])
	# The fight shown (bible section 5): the next one ENGAGE opens, the one a dragged machine
	# is over, or a pack looked at: its pack lit (but a pack only looked at, contact_hexes), the
	# machines in it bracketed. No band says where
	# a machine must stand (the long wall brief 7.2): beside the pack, which the lit move shows.
	# It stays through ENGAGE's own moves (Ryan, 24 November: the engage pulse "shouldn't disappear
	# during a move animation"), and wears no label (the same day: "Remove all the 'fight // '
	# popup labels everywhere"): the queue's crossed swords number it.
	if not attack.is_empty() and (not is_blocking() or fights_through):
		for h in contact_hexes():
			_contact_effect(h)
		for m in attack.get("committed", []):
			var c := center((m as Unit).pos)
			Hud.brackets(self, Rect2(c - Vector2(HEX_SIZE, HEX_SIZE) * 0.9, Vector2(HEX_SIZE, HEX_SIZE) * 1.8), _px(12.0), hud, _px(3.0))
	# The fight being entered: frozen on its units through the handover.
	if not fight_group.is_empty():
		for u in fight_group:
			_contact_effect((u as Unit).pos)
	_draw_field_units(map)
	for prey in hunted.keys():
		_hunted_tag(prey, hunted[prey])
	for sq in hunting.keys():
		_hunter_chip(sq, hunting[sq])
	# The queue (the long wall brief 7.4): each fight waiting numbered in the order ENGAGE opens
	# it, its badge at its pack's upper left (a catch's at the machine caught), drawn over the units
	# so no sprite or model covers it. No pip under a machine says whether
	# it can still act: the board under the map says it, each machine's row (Ryan, 9 November: "I
	# don't like the action-remaining marker, it causes clutter and confusion. Remove, the panel does
	# that job").
	if (not is_blocking() or fights_through) and fight_group.is_empty():
		for k in range(queue.size()):
			var q: Dictionary = queue[k]
			var on: Unit = q["target"] if q["target"] != null else q["prey"]
			if on != null:
				_queue_number(center(on.pos) + Vector2(-HEX_SIZE * 0.62, -HEX_SIZE * 0.55), k + 1)

	# The machine in hand wears corner marks that breathe in and out, so they are picked out on
	# the map (Ryan, 2 December: "the selector marks should continuously move in and out, to make
	# them easier to pick out"); the hex a tap asked about wears the same (below).
	if selected != null:
		var c := _unit_center(selected)
		Hud.brackets(self, Rect2(c - Vector2(HEX_SIZE, HEX_SIZE) * 0.85, Vector2(HEX_SIZE, HEX_SIZE) * 1.7).grow(_px(mark_breath())), _px(12.0), hud, _px(2.0))

	_screen_space()   # from here, screen space
	# The HUD's own marks (the frame, the bars, their text) are drawn in screen space at
	# their positions under the zoom, so they stay crisp and their lines stay thin however
	# far the reconstruction is zoomed (Ryan, 22 September).
	if _map3d != null and frame_alpha > 0.0:
		_draw_frame(hud)
	_draw_seam_front()
	_draw_tears()
	_draw_tags()
	_draw_strike_marks()
	_draw_flashes()
	if _map3d != null:
		_map3d.set_marks(_ground_marks)
		_ground_marks = []
	# The whole battlefield is a projection, the same one as the skirmish's backdrop: its
	# faint scanlines and its soft band drifting down, over everything, foes and overlays
	# too (Ryan, 21 September).
	Hud.scanlines(self, Rect2(Vector2.ZERO, size))


## A fight's place in the queue: its badge, the crossed swords in the red and its number on a hollow
## tile (Ryan, 24 November: "The skirmish number label needs to change to a red icon that looks more
## engage-ey"; 19 December, hollow; Hud.engage_badge), on the pack it opens on; drawn on screen at its place, so it holds
## its size at every zoom. The orders board wears the same badge on each machine in the fight.
const QUEUE_BADGE_H := 32.0

func _queue_number(at: Vector2, n: int) -> void:
	_screen_space()
	Hud.engage_badge(self, to_screen(at), n, QUEUE_BADGE_H)
	_map_space()


## The attack orders the map draws (bible section 5), [[machine, pack], ...]: each machine's
## order onto the pack it fights, then a caught machine's onto each hunter that caught it (Ryan,
## 2 November: "when caught, the unit should show the attack order on the enemy that caught it
## for clarity"), one line a pair however it came.
func order_pairs() -> Array:
	var out: Array = []
	if field == null:
		return out
	for uid in orders.keys():
		var m := field.unit_by_id(int(uid))
		var target: Unit = orders[uid]
		if m != null and target != null and field.units.has(target):
			out.append([m, target])
	for f in forced:
		var prey: Unit = f["prey"]
		if not field.units.has(prey):
			continue
		for h in f["hunters"]:
			if field.units.has(h) and orders.get(prey.id, null) != h:
				out.append([prey, h])
	return out


## An attack order on the map (bible section 5): a line from the machine, where its move ends,
## to the pack it fights, in the display's light under a wide faint band, dashes crawling toward
## the pack and an arrowhead short of it. Map space.
func _order_line(m: Unit, target: Unit) -> void:
	var hud := Palette.HUD
	var a := center(m.pos)
	var b := center(target.pos)
	var dir := (b - a).normalized()
	a += dir * HEX_SIZE * 0.55
	b -= dir * HEX_SIZE * 0.6
	draw_line(a, b, Color(hud, 0.35), _px(6.0))
	_dashed_line(a, b, hud, HEX_SIZE * 0.2, fmod(_ring_t * 2.0, 2.0))
	var side := Vector2(-dir.y, dir.x)
	draw_polyline(PackedVector2Array([b - dir * _px(10.0) + side * _px(8.0), b, b - dir * _px(10.0) - side * _px(8.0)]), hud, _px(3.0))


## The frame: two boundary lines in the display's light, a tick on every row's centre with
## the row's number, and a readout at each end, so the field has a viewfinder's edge and
## the blur runs into it. The frame belongs to the viewport, not the map (Ryan, 23
## September): its lines stand at the view's edges through every scroll and zoom, its
## readouts sit at the view's top and bottom, and only the ticks and numbers ride the map.
## The numbers sit inside the lines, the same distance in on both sides. A row's tick
## stands level with the top of the hex beside it (the row's edge hex on that side), since
## the 3D ground is the display's native and a raised row sits higher on screen (Ryan,
## 23 September). The readouts sit on plaques, so they read over the painted world too.
## Screen space.
const FRAME_PAD := 8.0
const FRAME_SIDE := 14.0   # the lines' distance in from the view's left and right
const FRAME_FONT := 14

func _draw_frame(hud: Color) -> void:
	var map := field.map
	var fc := Color(hud, frame_alpha)
	var font := Hud.mono()
	var top := FRAME_PAD
	var bottom := size.y - FRAME_PAD
	var label_w := font.get_string_size("00", HORIZONTAL_ALIGNMENT_LEFT, -1, FRAME_FONT).x
	if MapOrient.wall_left:
		# The rows run across: the ruler along the top and the foot, a tick a row counted from
		# the gate, clear of the corner readouts.
		for sy in [top, bottom]:
			var dir := 1.0 if sy < size.y * 0.5 else -1.0
			draw_line(Vector2(FRAME_SIDE, sy), Vector2(size.x - FRAME_SIDE, sy), fc, 2.0)
			for row in range(map.wall_row()):
				var x := to_screen(Vector2(center(Hex.offset_to_axial(0, row)).x, 0.0)).x
				if x < FRAME_SIDE + 30.0 or x > size.x - FRAME_SIDE - 30.0:
					continue
				draw_line(Vector2(x, sy), Vector2(x, sy + 10.0 * dir), fc, 2.0)
				var label := "%02d" % (map.wall_row() - row)
				var ly: float = (sy + 26.0) if dir > 0.0 else (sy - 14.0)
				draw_string(font, Vector2(x - label_w * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, FRAME_FONT, fc)
		_readout(font, Vector2(FRAME_SIDE + 8.0, top + 19.0 + 26.0), Templates.say("hud.frame_sector", {"sec": "%02d" % (map.map_seed % 100), "shape": BattleMap.shape_name(map.kind)}), fc)
		_readout(font, Vector2(FRAME_SIDE + 8.0, bottom - 8.0 - 26.0), Templates.say("hud.frame_care"), fc)
		return
	for sx in [FRAME_SIDE, size.x - FRAME_SIDE]:
		var dir := 1.0 if sx < size.x * 0.5 else -1.0
		draw_line(Vector2(sx, top), Vector2(sx, bottom), fc, 2.0)
		for row in range(map.wall_row()):
			var edge := Hex.offset_to_axial(0 if dir > 0.0 else map.width - 1, row)
			var y := to_screen(Vector2(0, center(edge).y)).y
			if y < top + 30.0 or y > bottom - 30.0:
				continue   # under the readouts
			draw_line(Vector2(sx, y), Vector2(sx + 10.0 * dir, y), fc, 2.0)
			var label := "%02d" % (map.wall_row() - row)   # counted up from the gate
			var lx: float = (sx + 14.0) if dir > 0.0 else (sx - 14.0 - label_w)
			draw_string(font, Vector2(lx, y + 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, FRAME_FONT, fc)
		for y in [top, bottom]:
			draw_line(Vector2(sx, y), Vector2(sx + 18.0 * dir, y), fc, 2.0)
	_readout(font, Vector2(FRAME_SIDE + 8.0, top + 19.0), Templates.say("hud.frame_sector", {"sec": "%02d" % (map.map_seed % 100), "shape": BattleMap.shape_name(map.kind)}), fc)
	_readout(font, Vector2(FRAME_SIDE + 8.0, bottom - 8.0), Templates.say("hud.frame_care"), fc)


## A readout on its own dark plaque.
func _readout(font: Font, at: Vector2, text: String, fc: Color) -> void:
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FRAME_FONT).x
	draw_rect(Rect2(at.x - 5.0, at.y - 15.0, tw + 10.0, 20.0), Color(Palette.BG, 0.5), true)   # faint: it is not real information (Ryan, 23 September)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FRAME_FONT, fc)


## The hex a tap asked about (a pack, the ground): lit while its readout is up. The gate and the
## rift carry no bar and no selection on the map (Ryan, 9 November: "The rift and wall no longer
## need to show their bars, nor be selectable"): their numbers are the top bar's (TopBar).
var inspected := Battlefield.NO_HEX


## The caches lying on the field (the bible's loot rows; built 7 November). A cache's picture is
## its model while its hex is the reconstruction's (Map3D's, Ryan, 9 November: "can we get models
## (and art, when flattened), for loot caches on map?") and its flat token once the painting has
## taken the hex (art/loot, tools/loot_tokens.py), crossing over with the ground as the
## compositor does. What says how good it is stands over the picture in both worlds: a chest on
## a plate, the plainer the poorer (_chest), and no name (Ryan, 10 November: "Caches on the map
## don't need their name. Instead, change their icon from the pips to something representing how
## rare of a "chest" it is. Use chest iconography since the player gets that instantly"); its
## name is the readout's, on a tap. A kind with no model, and every cache drawn headless, wears
## the chest alone, larger. Under the units: a machine standing on one draws over its dimmed
## mark, and claims it as the turn ends. First cuts, judged on the phone.
const CACHE_TOKEN := 3.0   # a cache's token, in screen pixels a texel at zoom 1: a little over a foe's (2.6), hot for the phone
var _caches_held = null    # the caches as they lay when the turn ended, drawn until the machines' moves have played (hold_caches); null, the field's


## The caches stand as they lie now until let_caches_go: the battle claims those the machines will
## end on as the turn ends, before their moves play, so a cache stays until its machine has reached it.
func hold_caches() -> void:
	if field != null:
		_caches_held = field.caches.duplicate()


## The caches drawn as the field has them again.
func let_caches_go() -> void:
	_caches_held = null
	queue_redraw()


## The caches the map draws: those held (hold_caches), or the field's.
func caches_shown() -> Array:
	if _caches_held != null:
		return _caches_held
	return field.caches if field != null else []
const CHEST := 26.0        # the chest's plate on screen, held at every zoom (36 at first; Ryan, 10 November: "Loot chest icons can be smaller")

## One cache on its hex, drawn in the field's order down the glass (_draw_field_units), so the
## rift's shell above it never covers its chest (Ryan, 23 November).
func _draw_cache(c: Dictionary) -> void:
	var db := ContentDB.load_default()
	_map_space()
	var h: Vector2i = c["pos"]
	var at := center(h)
	var t := int(c.get("tier", 1))
	var a := 0.45 if field.unit_at(h) != null or field.wreck_at(h) != null else 1.0
	var kind := Battlefield.cache_kind(c)
	if _map3d == null or not Map3D.has_cache_model(kind):
		_chest(at, t, a, CHEST * 1.3)
		_map_space()
		return
	# The token over the painting, by how much of the hex the painting has (the model's own
	# sinking is Map3D's, by the same threshold).
	var flat := 1.0 - _solid_at(h)
	var tex := Sprites.map_cache(kind)
	if flat > 0.02 and tex != null:
		var ts := tex.get_size() * CACHE_TOKEN
		draw_texture_rect(tex, Rect2((at - Vector2(ts.x * 0.5, ts.y - SPRITE_FEET)).floor(), ts), false, Color(1, 1, 1, flat * a))
	_chest(at + Vector2(0.0, -HEX_SIZE * 0.86), t, a, CHEST)
	_map_space()


## Hex `h` as the map shows it this moment, a still for the readout (Ryan, 5 December: "The hex
## previews are just solid colors, which are pretty useless ... if it's easier to just show that tile
## exactly as it is, that's fine too"): the composite's pixels round its top, painted or the
## reconstruction's as the hex is, its props, a wreck's model and a cache's (in the 3D world: "Caches
## on the map are only showing their painted versions, not their model versions"), read back once.
## "texture" holds them, "corners" the hex's top outline in its pixels; a cache adds its flat
## token's rect and strength where the painting has its hex ("token", "token_rect", "token_a"),
## and where its chest stands ("chest_at"). {} headless, or with the hex off the glass.
func tile_still(h: Vector2i) -> Dictionary:
	if _mix == null or field == null or not field.map.has(h):
		return {}
	var d := _density()
	var px := PackedVector2Array()
	for p in MapOrient.corners(center(h), HEX_SIZE):
		px.append(to_screen(p) * d)
	var box := Rect2(px[0], Vector2.ZERO)
	for p in px:
		box = box.expand(p)
	var img := _mix.get_texture().get_image()
	if img == null:
		return {}
	var region := Rect2i(Vector2i(box.position.floor()), Vector2i(box.size.ceil()) + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if region.size.x < 8 or region.size.y < 8:
		return {}
	var o := Vector2(region.position)
	var corners := PackedVector2Array()
	for p in px:
		corners.append(p - o)
	var out := {"texture": ImageTexture.create_from_image(img.get_region(region)), "corners": corners}
	var cache := field.cache_at(h)
	if not cache.is_empty():
		var kind := Battlefield.cache_kind(cache)
		var at := center(h)
		var flat := 1.0 - _solid_at(h) if Map3D.has_cache_model(kind) else 0.0
		var tex := Sprites.map_cache(kind)
		if flat > 0.02 and tex != null:
			var ts := tex.get_size() * CACHE_TOKEN
			var r := Rect2(at - Vector2(ts.x * 0.5, ts.y - SPRITE_FEET), ts)
			out["token"] = tex
			out["token_rect"] = Rect2(to_screen(r.position) * d - o, r.size * zoom * d)
			out["token_a"] = flat
		var chest := at + Vector2(0.0, -HEX_SIZE * 0.86) if Map3D.has_cache_model(kind) else at
		out["chest_at"] = to_screen(chest) * d - o
	return out


## The wrecks (Battlefield.wrecks; the model is Map3D's, seen in both worlds as a machine is):
## smoke rising off each where it lies and a burst of it as it comes down; with no 3D map, its flat
## mark, a dark plate with a heavy cross on it, so the hex reads as held by structure, never by a
## hue. A first cut, judged running (RIFTGATE_WRECK_DEBUG=1). The smoke carries nothing the model
## does not, so its grey is no colour of the tuner's.
const WRECK_SMOKE := Color(0.72, 0.72, 0.74)
const WRECK_PUFFS := 5
const WRECK_RISE_S := 2.8      # seconds a puff takes to rise and go

## One wreck's mark and its smoke, in the field's order down the glass (_draw_field_units).
func _draw_wreck(u: Unit) -> void:
	_map_space()
	if true:
		var at := center(u.pos)
		if _map3d == null:
			var pts := MapOrient.corners(at, HEX_SIZE * 0.62)
			draw_colored_polygon(pts, Color(Palette.BG, 0.9))
			Hud.stroke_poly(self, pts, Palette.MUTED, _px(2.0))
			var r := HEX_SIZE * 0.34
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(at - d * r, at + d * r, Palette.BG, _px(7.0))
				draw_line(at - d * r, at + d * r, Palette.INK, _px(4.0))
		var age: float = _map3d.wreck_age(u.id) if _map3d != null else 1.0e6
		var seed_t := float(u.id) * 0.61
		if age < 1.4:
			# The burst as it comes down: puffs thrown out round it, swelling and gone.
			var k := age / 1.4
			for i in range(8):
				var ang := float(i) * TAU / 8.0 + seed_t
				var p := at + Vector2(cos(ang), sin(ang) * 0.6) * HEX_SIZE * (0.25 + 0.9 * k) + Vector2(0.0, -HEX_SIZE * 0.25 * k)
				draw_circle(p, HEX_SIZE * (0.12 + 0.22 * k), Color(WRECK_SMOKE, 0.7 * (1.0 - k)))
		for i in range(WRECK_PUFFS):
			var t := fmod(_ring_t / WRECK_RISE_S + float(i) / float(WRECK_PUFFS) + seed_t, 1.0)
			var p := at + Vector2(sin(t * 3.0 + seed_t) * HEX_SIZE * 0.12 + t * HEX_SIZE * 0.35, -HEX_SIZE * (0.2 + 1.7 * t))
			var fade := (1.0 - t) * minf(1.0, t * 5.0)
			draw_circle(p, HEX_SIZE * (0.1 + 0.3 * t), Color(WRECK_SMOKE, 0.55 * fade))


## How good a cache is, as a chest on a dark plate (drawn in screen space at the map point `at`,
## so it holds its size at every zoom), told by what the chest is made of and never by a hue.
## Every tier is the same chest, a box under a domed lid, and each adds to the last: tier one
## bare, an outline with a latch; tier two strapped, two bands down it and a lock plate; tier
## three a treasure chest, solid, its straps and lock cut out of it, a glint over it, on a plate
## with a double border.
func _chest(at: Vector2, tier: int, a: float, plate: float) -> void:
	_screen_space()
	draw_chest(self, to_screen(at), tier, a, plate)
	_map_space()


## The chest on `ci` about the point `p` in the space it is drawn in, `plate` its plate's side and
## `a` its alpha (_chest; the readout's picture of a cache, EntryReadout.draw_hex).
static func draw_chest(ci: CanvasItem, p: Vector2, tier: int, a: float, plate: float) -> void:
	var ink := Color(Palette.INK, a)
	var dark := Color(Palette.BG, a)
	var rect := Rect2(p - Vector2(plate, plate) * 0.5, Vector2(plate, plate))
	ci.draw_rect(rect.grow(2.0), Color(Palette.BG, 0.92 * a), true)
	ci.draw_rect(rect.grow(2.0), ink, false, 1.5)
	if tier >= 3:
		ci.draw_rect(rect.grow(5.5), ink, false, 1.5)
	var w := plate * 0.74
	var seam := p.y - plate * 0.02            # where the lid meets the box
	var foot := p.y + plate * 0.32
	var crown := plate * 0.30                 # the dome's height
	var dome := PackedVector2Array()
	for i in range(13):
		var ang := PI + PI * float(i) / 12.0
		dome.append(Vector2(p.x + cos(ang) * w * 0.5, seam + sin(ang) * crown))
	var body := Rect2(p.x - w * 0.5, seam, w, foot - seam)
	if tier >= 3:
		ci.draw_colored_polygon(dome, ink)
		ci.draw_rect(body, ink, true)
		ci.draw_line(Vector2(body.position.x, seam), Vector2(body.end.x, seam), dark, 2.0)
	else:
		var closed := dome.duplicate()
		closed.append(dome[0])
		ci.draw_polyline(closed, ink, 2.0)
		ci.draw_rect(body, ink, false, 2.0)
	var mark := dark if tier >= 3 else ink
	if tier >= 2:
		for band in [-0.27, 0.27]:
			var bx: float = band
			var x: float = p.x + w * bx
			ci.draw_line(Vector2(x, seam - crown * sqrt(maxf(0.0, 1.0 - 4.0 * bx * bx))), Vector2(x, foot), mark, 2.0)
		ci.draw_rect(Rect2(p.x - 3.5, seam - 3.0, 7.0, 8.0), mark, true)   # the lock plate
		if tier >= 3:
			ci.draw_rect(Rect2(p.x - 1.5, seam - 1.0, 3.0, 4.0), ink, true)   # its keyhole, lit
	else:
		ci.draw_line(Vector2(p.x, seam - 2.0), Vector2(p.x, seam + 4.0), ink, 2.0)   # a latch
	if tier >= 3:
		var g := Vector2(rect.end.x - 5.0, rect.position.y + 5.0)   # the glint
		for d in [Vector2(4.5, 0), Vector2(0, 4.5)]:
			ci.draw_line(g - d, g + d, ink, 1.5)


## How much of a hex is still the reconstruction's, 1 solid to 0 under the painting (Bleed.solid,
## the compositor's threshold); 1 with no 3D map, which paints nothing.
func _solid_at(h: Vector2i) -> float:
	if _map3d == null:
		return 1.0
	if _bleed_src.is_empty():
		_bleed_wall = Bleed.wall(field, _origin, HEX_SIZE)
		_bleed_seam = Bleed.seam(field, _origin, HEX_SIZE, seam_shown)
		_bleed_src = _bleed_sources()
	return Bleed.solid(base(h), _bleed_wall, _bleed_seam, _bleed_src)


## The tears (30 October): each a small vortex ring in the rift's own light on the seam's
## ground, with its name, so where the next flood comes from is known an interval ahead. The
## ring is sized to its hex and stands on it in map space, its lines one width at every zoom;
## its name is a plaque on screen at that place. Called from screen space and left there (the
## ring was once drawn in it too, at its map position, so it hung at one place on the glass
## while the map scrolled under it: Ryan, 10 November, "it's just fixed in place as I pan
## around"). A tear that opened at the peak just played waits unseen for its opening
## (tears_shown) and then bursts open (_tear_opening). A first cut, judged running on the phone.
func _draw_tears() -> void:
	var n := field.tears.size() if tears_shown < 0 else mini(tears_shown, field.tears.size())
	for i in range(n):
		_map_space()
		var c := center(field.tears[i]["pos"])
		var age: float = _ring_t - float(_tear_born[i]) if _tear_born.has(i) else TEAR_OPEN_SECONDS
		var grow := 1.0
		if age < TEAR_OPEN_SECONDS:
			grow = _tear_opening(field.tears[i]["pos"], c, age)
		var r := HEX_SIZE * 0.55 * grow
		draw_arc(c, r, 0.0, TAU, 24, Color(Palette.ENEMY, 0.9), _px(3.0))
		draw_arc(c, r * 0.6, 0.0, TAU, 18, Color(Palette.ENEMY, 0.6), _px(2.0))
		for k in range(6):
			var a := float(k) * TAU / 6.0 + fmod(_ring_t, TAU)
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.6, c + Vector2(cos(a + 0.5), sin(a + 0.5)) * r, Color(Palette.ENEMY, 0.8), _px(2.0))
		if age > TEAR_OPEN_SECONDS * 0.3:
			_plaque(c + Vector2(0.0, -HEX_SIZE * 0.55 - 12.0), _term("tear"), Palette.ENEMY, 1.5)
	_screen_space()


## A battlefield term's name for a plaque, content's own (the vocabulary's entry).
static func _term(id: String) -> String:
	return ContentDB.load_default().term_name(id).to_upper()


## A tear opening, `age` seconds in (map space): a white burst on its hex that goes to the
## enemy's violet, the hex lit under it, and three heavy rings thrown out one after another past
## its neighbours, while the ring itself springs open from a point and overshoots. By motion and
## by weight, hot for the phone. Returns the ring's size, 0 to a little over 1.
const TEAR_OPEN_SECONDS := 1.3

func _tear_opening(h: Vector2i, c: Vector2, age: float) -> float:
	var u := clampf(age / TEAR_OPEN_SECONDS, 0.0, 1.0)
	_fill(h, Color(Palette.ENEMY, 0.75 * (1.0 - u)))
	var flash := clampf(age / 0.28, 0.0, 1.0)
	if flash < 1.0:
		draw_circle(c, HEX_SIZE * (0.3 + 1.1 * flash), Color(Color.WHITE.lerp(Palette.ENEMY, flash), 0.85 * (1.0 - flash)))
	for k in range(3):
		var ph := (age - float(k) * 0.16) / 0.85
		if ph <= 0.0 or ph >= 1.0:
			continue
		var eased := 1.0 - (1.0 - ph) * (1.0 - ph)
		draw_arc(c, HEX_SIZE * (0.4 + 2.4 * eased), 0.0, TAU, 48, Color(ENEMY_HOT if k == 0 else Palette.ENEMY, 1.0 - ph), _px(7.0 * (1.0 - ph) + 2.0))
	# The ring springs open: past its size and back (a back ease).
	var g := clampf(age / 0.55, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * g * g * g + 1.2 * g * g


# ---------------------------------------------------------------- the cutscenes

## The map shows a thing as it happens (Ryan, 10 November: a tear "needs ... an
## animation/cutscene when one opens. And an animation/cutscene when the seam moves, too"; "We
## should pan and zoom to hunters when they acquire as well"): it glides to the thing, zooming in
## on what stands on one hex (a tear, a hunter), shows it, and glides back to where the player
## was looking, at the zoom they had. One plays at a time and nothing is taken while it plays, on
## the map or off it, and nothing skips it; headless, or with nothing to show, it hands on at once. First cuts, judged running.
##
## The enemy's turn: the field has already taken it when the screen plays it, so the screen calls
## hold_peak before it (the map keeps the seam where it stood and the new tears unseen) and then
## play_turn: the whole field in view while the packs walk and the seam grows, then each thing the
## turn did in its turn, the map gliding to it and holding while it shows (Ryan, 20 December:
## "Tears, attacks, hunts, spawns, all highlighted in order, slow enough to not feel rushed"), then
## home (RIFTGATE_PEAK_DEBUG=1 peaks every enemy turn; RIFTGATE_ROUND_DEBUG=1 plays a turn staged
## from what stands over and over). A hunter that turns on a machine while the player plans is
## declared the same way, play_events on its lock alone.
signal peak_beat(what: String)   # "tear" as each opens, "spawn" as each of the tide's packs bursts in: the screen's sounds
signal wall_struck(n: int)       # a pack's strike on the wall shown, with its hit: the screen's sound and the gate's gauge
signal cutscene_changed(playing: bool)   # one began or ended: the screen takes no input while one plays

const CUT_GLIDE := 0.45          # the map's glide to a thing and back, outside the enemy's turn (a Fracture's elite)
const CUT_ZOOM := 1.6            # the zoom on what stands on one hex, a tear or a hunter; a player zoomed further in keeps their own
const SEAM_FADE := 0.5           # the ring on the seam's edge fading once it stands
const ROUND_HOLD := 1.2          # the least the whole field stands in view, whatever walks
const ROUND_AFTER := 0.3         # a beat after the last pack stops
## The enemy's turn's pace on the map (Ryan, 20 December: "slow enough to not feel rushed"; the
## sequencing proposal's numbers, placeholders until judged running): every glide of it, out to the
## field, from one thing to the next and home, and the least the view holds on each thing it shows.
## The ENEMY PACE setting divides both (enemy_pace), as it does the fight's replay; the walks keep
## MOVE PACE (pace), and a band's hold is its whole length however long that is (band_seconds).
const TURN_GLIDE := 0.8
const TURN_HOLD := 2.0
const SPAWN_STAGGER := 0.4       # between two packs bursting in at one mouth
const BAND_AFTER := 0.15         # the view holds on past a band's end before it moves
static var enemy_pace := 1.0     # the ENEMY PACE setting (BattleScreen._apply_display)
var band_seconds := 0.0          # the screen's band's whole length at ENEMY PACE 1 (BattleScreen.WARN_BAND_S)
var band_clear_y := -1.0         # how far down the view a declared hunter stands, clear under the screen's band; under 0, mid-view

var _cut_tween: Tween = null
var _cut_done := Callable()
var _cut_home := Vector3.ZERO    # the scroll (x, y) and the zoom (z) the cutscene started from
var _cut_cam := Vector3.ZERO     # the map point at mid-screen (x, y) and the zoom (z) the last glide ends on
var _tear_born: Dictionary = {}  # a tear's index -> the clock (_ring_t) its opening began at
var _seam_front := -1.0          # the clock the seam's growth began at; under 0, no ring is drawn on its edge
var _seam_grow := 0.0            # the seconds that growth takes
var _spawn_hidden: Dictionary = {}   # a pack's id -> true: unseen until its arrival is played (hold_spawn)
var _spawn_born: Dictionary = {}     # a pack's id -> the clock (_ring_t) its arrival began at


## Seconds of the enemy's turn at ENEMY PACE 1, at the setting's pace.
static func turn_s(seconds: float) -> float:
	return seconds / turn_speed()


## The ENEMY PACE setting as a speed: the enemy's turn's glides and holds are divided by it, and
## the screen's bands play at it.
static func turn_speed() -> float:
	return clampf(enemy_pace, 0.1, 10.0)


## Keep the seam and the tears as they stand now, through whatever the field does next.
func hold_peak() -> void:
	if field == null:
		return
	seam_shown = float(field.phase)
	tears_shown = field.tears.size()


## Whether a cutscene is playing.
func cutscene_playing() -> bool:
	return _cut_tween != null


## The wall's strikes (Ryan, 2 December: "it needs to be made very apparent when the wall is being
## attacked in battle. Focus the screen briefly on each pack that attacks, show the hit number on
## the wall segment with some kind of attack effect or animation, while the wall HP bar at the top
## flashes"): the map glides in on each pack that struck, between it and the wall hex it hit, and
## the hit bursts on that hex (_show_strike: a ring out of it, the hex washed, the number rising),
## wall_struck saying so for the gauge and the sound. A strike is
## {"id": the pack's, "hit": its damage, "at": the wall hex, "from": the pack's hex}
## (Battlefield.strikes_of). First cuts for his eye.
const STRIKE_MARK_S := 1.3
const STRIKE_ZOOM_K := 1.9       # the glide's zoom over the whole field's
var _strike_marks: Array = []    # {"at": Vector2i, "n": int, "born": the clock}

func _show_strike(st: Dictionary) -> void:
	_strike_marks.append({"at": st["at"], "n": int(st["hit"]), "born": _ring_t})
	wall_struck.emit(int(st["hit"]))
	queue_redraw()


func _draw_strike_marks() -> void:
	if _strike_marks.is_empty():
		return
	var keep: Array = []
	for mk in _strike_marks:
		var age: float = _ring_t - float(mk["born"])
		if age >= STRIKE_MARK_S:
			continue
		keep.append(mk)
		var p := age / STRIKE_MARK_S
		var c := to_screen(center(mk["at"]))
		var fade := 1.0 - p
		# The hex washed in the loss colour, a ring bursting out of it on a dark track, the number rising.
		draw_colored_polygon(MapOrient.corners(c, (HEX_SIZE - 3.0) * zoom), Color(Palette.LOSS, 0.55 * fade))
		var r := HEX_SIZE * zoom * (0.4 + 1.3 * p)
		draw_arc(c, r, 0.0, TAU, 48, Color(Palette.BG, 0.8 * fade), 7.0)
		draw_arc(c, r, 0.0, TAU, 48, Color(Palette.LOSS, fade), 4.0)
		var text := "-%d" % int(mk["n"])
		var font := Hud.display_bold()
		var px := 30
		var at := c + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, -HEX_SIZE * zoom * 0.3 - 44.0 * p)
		var a := 1.0 if p < 0.6 else (1.0 - p) / 0.4
		for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_string(font, at + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.BG, a))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.LOSS, a))
	_strike_marks = keep


## The enemy's turn, shown (Ryan, 23 November: "At End Turn, we center the camera on the
## battlefield, zoom out as far as we can go, show 'Round {N}' on the middle of the screen while
## the enemies move and the seam expands simultaneously"; of the seam, "every round, but not a big
## fuss about it"; 20 December: "Tears, attacks, hunts, spawns, all highlighted in order, slow
## enough to not feel rushed"): the map glides out to the whole field (zoom_min), calls `called`
## with the seconds the walks stand in view (the screen's round plate, gone as they end), and plays
## the packs' walks (`pack_moves`, play_phases' moves) while the seam grows to the field's own turn,
## a ring riding its edge; then shows what the turn did, each in its turn (`events`, the order the
## screen gives: play_events), and glides back to where the player was looking, and `done`. What
## the events show is unseen until then (the screen holds the tide's packs, hold_spawn, and the
## tears, hold_peak). `to_turn` is the turn the seam grows to, the field's own unless given (the
## debug loop's). With nothing to play on, every event is shown at once and `done` follows.
func play_turn(pack_moves: Array, events: Array, called: Callable, declare: Callable, done: Callable, to_turn: float = -1.0) -> void:
	if not _can_play():
		_show_events_now(events, declare)
		_end_cutscene()
		if done.is_valid():
			done.call()
		return
	var tw := _begin_cutscene(done)
	var walk_s := 0.0
	for mv in pack_moves:
		if (mv[1] as Array).size() >= 2:
			walk_s = maxf(walk_s, _curve_for(mv[0], mv[1]).duration / maxf(0.01, pace))
	var stand := maxf(ROUND_HOLD, walk_s + ROUND_AFTER)
	_glide_to(tw, _scroll_rect().get_center(), zoom_min(), turn_s(TURN_GLIDE))
	tw.tween_callback(func() -> void:
		if called.is_valid():
			called.call(stand)   # how long the walks and the seam's growth stand in view
		_seam_front = _ring_t
		_seam_grow = stand
		_held_px = {}   # the walks take them from here
		if not pack_moves.is_empty():
			play_phases([pack_moves], func() -> void: pass))
	if seam_shown >= 0.0:
		tw.tween_property(self, "seam_shown", to_turn if to_turn >= 0.0 else float(field.phase), stand).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_interval(stand)
	_tween_events(tw, events, declare)
	_glide_home(tw, turn_s(TURN_GLIDE))


## Show `events` one after another, then `done`: for each the map glides to it (_event_cam) and
## holds there while it shows (_event_hold), then home, at the enemy's turn's pace. An event is a
## Dictionary by its "kind":
##   "strike"  a pack's strike on the wall, the strike's own keys (Battlefield.strikes_of)
##   "spawn"   a mouth's sends: "mouth" (its hex) and "packs", each bursting in, one after another
##   "tear"    a tear opening: "index", its place in the field's tears
##   "hunt"    a hunter turning on a machine: "hunter" and "prey"; the screen declares it (`declare`)
##   "catch"   a hunter that has caught its prey: "hunter" and "prey"; the screen declares it
## A declared event's hold is the screen's band's whole length and a beat (band_seconds), so a band
## is over before the map moves. With nothing to play on, every event is shown at once.
func play_events(events: Array, declare: Callable, done: Callable) -> void:
	if not _can_play() or events.is_empty():
		_show_events_now(events, declare)
		if done.is_valid():
			done.call()
		return
	var tw := _begin_cutscene(done)
	_tween_events(tw, events, declare)
	_glide_home(tw, turn_s(TURN_GLIDE))


## Each event onto the cutscene's tween: the glide to it, what it shows as the map arrives, its hold.
func _tween_events(tw: Tween, events: Array, declare: Callable) -> void:
	for ev in events:
		var cam := _event_cam(ev)
		_glide_to(tw, Vector2(cam.x, cam.y), cam.z, turn_s(TURN_GLIDE))
		match str(ev["kind"]):
			"strike":
				tw.tween_callback(_show_strike.bind(ev))
			"spawn":
				var packs: Array = ev["packs"]
				for k in range(packs.size()):
					if k > 0:
						tw.tween_interval(turn_s(SPAWN_STAGGER))
					tw.tween_callback(_burst_in.bind([packs[k]]))
			"tear":
				tw.tween_callback(_open_tear.bind(int(ev["index"])))
			_:
				if declare.is_valid():
					tw.tween_callback(declare.bind(ev))
		tw.tween_interval(turn_s(_event_hold(ev)))


## Every event shown at once in its order, with nothing to watch it (headless): what each tells the
## screen is told all the same.
func _show_events_now(events: Array, declare: Callable) -> void:
	for ev in events:
		match str(ev["kind"]):
			"strike":
				_show_strike(ev)
			"spawn":
				_burst_in(ev["packs"])
			"tear":
				_open_tear(int(ev["index"]))
			_:
				if declare.is_valid():
					declare.call(ev)


## Where the map looks for an event, a map point at mid-screen (x, y) and a zoom (z): a strike
## between the pack and the wall hex it hit; a mouth's sends with the mouth and every pack it sent
## in view; a tear on its hex; a hunter on its hex, and a catch between the hunter and its prey,
## standing clear under the screen's band (band_clear_y). What stands on one hex is looked at
## zoomed in (CUT_ZOOM), a player zoomed further in keeping their own.
func _event_cam(ev: Dictionary) -> Vector3:
	var close := maxf(_cut_home.z, CUT_ZOOM)
	match str(ev["kind"]):
		"strike":
			var at := center(ev["at"]).lerp(center(ev["from"]), 0.5)
			return Vector3(at.x, at.y, clampf(zoom_min() * STRIKE_ZOOM_K, zoom_min(), ZOOM_MAX))
		"spawn":
			var points: Array = [center(ev["mouth"])]
			for u in ev["packs"]:
				points.append(center((u as Unit).pos))
			return _framing(points, close)
		"tear":
			var tear := center(field.tears[int(ev["index"])]["pos"])
			return Vector3(tear.x, tear.y, close)
	var at := center((ev["hunter"] as Unit).pos)
	if str(ev["kind"]) == "catch":
		at = at.lerp(center((ev["prey"] as Unit).pos), 0.5)
	var drop := (band_clear_y - size.y * 0.5) if band_clear_y >= 0.0 else 0.0
	return Vector3(at.x, at.y - drop / close, close)


## The view that holds every map point of `points` with a hex and a half's room round them: their
## middle at mid-screen, as close as holds them all, never closer than `most` nor farther out than
## the whole field.
func _framing(points: Array, most: float) -> Vector3:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	box = box.grow(HEX_SIZE * 1.5)
	var fit := minf(size.x / maxf(1.0, box.size.x), size.y / maxf(1.0, box.size.y))
	var c := box.get_center()
	return Vector3(c.x, c.y, clampf(fit, zoom_min(), maxf(zoom_min(), most)))


## How long the map holds on an event at ENEMY PACE 1: TURN_HOLD, a mouth's sends until its last
## pack's burst has played (TEAR_OPEN_SECONDS), a declared one until the band is over.
func _event_hold(ev: Dictionary) -> float:
	match str(ev["kind"]):
		"spawn":
			var after := SPAWN_STAGGER * float(maxi(0, (ev["packs"] as Array).size() - 1))
			return maxf(TURN_HOLD - after, TEAR_OPEN_SECONDS + 0.2)
		"hunt", "catch":
			return maxf(TURN_HOLD, band_seconds + BAND_AFTER)
	return TURN_HOLD


## The packs held unseen burst in where they stand, each out of a tear's own burst (_draw_unit),
## each heard (peak_beat).
func _burst_in(packs: Array) -> void:
	for u in packs:
		if u != null and _spawn_hidden.has((u as Unit).id):
			_spawn_hidden.erase((u as Unit).id)
			_spawn_born[(u as Unit).id] = _ring_t
			peak_beat.emit("spawn")
	queue_redraw()


## A tear the field opened since hold_peak bursts open: its painting grows round it with its ring.
func _open_tear(i: int) -> void:
	if tears_shown >= 0:
		tears_shown = maxi(tears_shown, i + 1)
	_tear_born[i] = _ring_t
	peak_beat.emit("tear")
	queue_redraw()


## A pack shown as it arrives (Ryan, 10 November: "After fracture, we should zoom and introduce
## the elite as it spawns"): hold_spawn keeps it unseen, then play_spawn glides in on its hex,
## zoomed, lets it burst in (the tear's burst, its picture coming up out of it), calls `shown` as
## it does (the screen's introduction) and holds there while that shows; then home, then `done`.
## With nothing to play it is simply shown, `shown` and `done` called at once.
func hold_spawn(u: Unit) -> void:
	if u != null:
		_spawn_hidden[u.id] = true


func play_spawn(u: Unit, shown_cb: Callable, done: Callable, at_y: float = -1.0) -> void:
	if not _can_play() or u == null:
		_spawn_hidden.clear()
		if shown_cb.is_valid():
			shown_cb.call()
		if done.is_valid():
			done.call()
		return
	var tw := _begin_cutscene(done)
	var z := maxf(zoom, CUT_ZOOM)
	var drop := (at_y - size.y * 0.5) if at_y >= 0.0 else 0.0
	_glide_to(tw, center(u.pos) - Vector2(0.0, drop / z), z)
	tw.tween_callback(func() -> void:
		_spawn_hidden.erase(u.id)
		_spawn_born[u.id] = _ring_t
		if shown_cb.is_valid():
			shown_cb.call())
	tw.tween_interval(maxf(TURN_HOLD, band_seconds + BAND_AFTER))   # the band that names it is over before the map moves
	_glide_home(tw)


## Whether a cutscene can play here: on a screen, in the tree.
func _can_play() -> bool:
	return DisplayServer.get_name() != "headless" and is_inside_tree() and field != null


## Start a cutscene: its tween, the view it began on to come home to, and what follows it.
func _begin_cutscene(done: Callable) -> Tween:
	if _cut_tween != null:
		_finish_cutscene()   # one at a time: the one playing ends where it would have
	_cut_done = done
	_cut_home = Vector3(scroll_x, scroll_y, zoom)
	var mid := to_map(size * 0.5)
	_cut_cam = Vector3(mid.x, mid.y, zoom)
	_cut_tween = create_tween()
	# A finger down as it starts is let go: its drag, hold or pinch never lands under the glide.
	_pressed = false
	_dragged = false
	_holding = false
	_pinching = false
	_touches.clear()
	_route_drag = null
	cutscene_changed.emit(true)
	return _cut_tween


## A glide of `seconds` from where the last one ended to the map point `at` at mid-screen, at zoom `z`.
func _glide_to(tw: Tween, at: Vector2, z: float, seconds: float = CUT_GLIDE) -> void:
	var to := Vector3(at.x, at.y, z)
	tw.tween_method(_glide.bind(_cut_cam, to), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cut_cam = to


## The last glide, back to the view the cutscene began on, and its end.
func _glide_home(tw: Tween, seconds: float = CUT_GLIDE) -> void:
	var mid := (size * 0.5 - Vector2(_cut_home.x, _cut_home.y)) / _cut_home.z
	_glide_to(tw, mid, _cut_home.z, seconds)
	tw.tween_callback(_finish_cutscene)


## The view `u` of the way from one camera to another (a map point at mid-screen and a zoom),
## kept on the painted content: a cutscene may look past the scroll's own range into the
## scenery, so a tear at the field's end stands mid-screen and not under the frame at the edge.
func _glide(u: float, from: Vector3, to: Vector3) -> void:
	var cam := from.lerp(to, u)
	zoom = cam.z
	scroll_x = _clamp_axis(size.x * 0.5 - cam.x * zoom, 0.0, _map_size.x, size.x)
	scroll_y = _clamp_axis(size.y * 0.5 - cam.y * zoom, 0.0, _map_size.y, size.y)
	# Drawn by _process's redraw while the 3D scene is up, the frame after the tween stepped: a
	# redraw asked for here landed after the one _process asks for, and every glide drew the whole
	# map twice a frame (4 December), as a pan once did (_redraw).
	_redraw()


## The cutscene over, played out or skipped: the field as it stands, the view where it was.
func _finish_cutscene() -> void:
	if _cut_tween == null:
		return
	scroll_x = _cut_home.x
	scroll_y = _cut_home.y
	zoom = _cut_home.z
	var done := _cut_done
	_end_cutscene()
	if done.is_valid():
		done.call()


## Let a cutscene go, and a peak's hold with it: the seam and the tears drawn as the field has
## them.
func _end_cutscene() -> void:
	if _cut_tween != null:
		_cut_tween.kill()
		_cut_tween = null
		cutscene_changed.emit(false)
	_cut_done = Callable()
	seam_shown = -1.0
	tears_shown = -1
	_held_px = {}
	_spawn_hidden = {}
	for born in [_tear_born, _spawn_born]:
		for id in born.keys():
			if _ring_t - float(born[id]) >= TEAR_OPEN_SECONDS:
				born.erase(id)   # an opening or a burst still playing plays out; one done is forgotten
	queue_redraw()


## The seam's edge while it grows and a moment after (map space, left in screen space): a ring
## riding the painting's moving edge, a wide violet band with a bright line in it and a white
## hairline in that, drawn only on the field's side of the wall, where the painting stops. No name
## and no view of its own (Ryan, 23 November: "not a big fuss about it"); a line and its motion,
## never a hue alone; hot for the phone.
func _draw_seam_front() -> void:
	if _seam_front < 0.0 or field == null:
		return
	var age := _ring_t - _seam_front
	if age > _seam_grow + SEAM_FADE:
		_seam_front = -1.0
		return
	var a := clampf(age / 0.2, 0.0, 1.0) * (1.0 - clampf((age - _seam_grow) / SEAM_FADE, 0.0, 1.0))
	var c := base(field.map.rift)
	var r := Bleed.seam_radius(field, HEX_SIZE, seam_shown)
	var axis := Bleed.axis()
	var stop := (_bleed_wall.x + _bleed_wall.y) * 0.5   # the wall's foot along the axis: no ring past it
	_map_space()
	var n := 120
	var prev := c + Vector2(r, 0.0)
	for i in range(1, n + 1):
		var ang := TAU * float(i) / float(n)
		var at := c + Vector2(cos(ang), sin(ang)) * r
		if prev.dot(axis) < stop and at.dot(axis) < stop:
			draw_line(prev, at, Color(Palette.ENEMY, 0.4 * a), _px(16.0))
			draw_line(prev, at, Color(ENEMY_HOT, 0.9 * a), _px(5.0))
			draw_line(prev, at, Color(Color.WHITE, 0.8 * a), _px(1.5))
		prev = at
	_screen_space()


## The one scan bar crosses the whole screen on the top layer (the battle screen draws it);
## it tells the map where it is, in this control's pixels, and the traces under it light.
func sweep_at(local_y: float) -> void:
	if _map3d != null:
		_map3d.set_sweep((local_y - scroll_y) / zoom if sweep_on else -1.0e6)


## The hex the vortex stands on: the rift's middle hex with the wall at the bottom, where its three
## hexes lie side by side under it; with the wall at the left they stack up the screen, so it stands
## on the lowest of them and rises over all three (Ryan, 9 November: "the rift sprite needs to be
## anchored on the lower hex in wall-left view").
func rift_foot(map: BattleMap) -> Vector2i:
	if not MapOrient.wall_left:
		return map.rift
	var foot: Vector2i = map.rift
	var row := Hex.axial_to_offset(map.rift).y   # its own row's three: the two in front of them are its floor, never its foot
	for r in map.rift_hexes:
		if Hex.axial_to_offset(r).y == row and base(r).y > base(foot).y:
			foot = r
	return foot


## How far below its foot hex's centre the vortex's picture ends, in hexes: so it stands over the
## rift's five hexes, its home, in either view. With the wall at the left its foot is the lowest of
## its row's three and the picture is shifted half a hex toward the field (rift_shift), its eye
## over the middle of the five and the boss beside it. With the wall at the bottom its foot is the
## middle one and the picture stands a row lower than it did, where it hung up in the scenery past
## its row until the five were the rift's (Ryan, 10 November: "On wall-bottom, we can move the gate
## sprite down now that there's a home for it"): it ends at the five's lower edge and its eye stays
## over the rift's own row, so the boss standing in front of it, whose picture rises toward it in
## this view, never covers the eye (with the eye over the middle of the five, it did).
static func rift_drop() -> float:
	return 0.62 if MapOrient.wall_left else 2.56


## How far the vortex's picture stands off its foot hex's middle, in map pixels: with the wall at
## the left, half a hex toward the field, over the rift's five hexes (its row's three and the two
## in front of them), so its far side ends within the one row of scenery behind it. It stood a
## third of a hex the other way for a day (Ryan, 10 November: "shift the rift to the right a
## bit"), which with the scroll's allowance past it showed two rows of scenery ("There's too much
## scenery behind the rift ... slide it back just enough so that it doesn't cause two rows
## behind").
static func rift_shift() -> float:
	return -HEX_SIZE * 0.5 if MapOrient.wall_left else 0.0


const RIFT_FRAME_SECONDS := 0.7    # a frame, on the vortex's own clock
const RIFT_TEAR_ROWS := 16         # the bands the vortex is drawn in, for its tear

## The rift (Ryan, 23 September): a vortex tearing a hole in reality, in the foes' own
## register, standing over its five hexes and reaching up into the scenery, its spiral
## turning a little and back. The hexes under it are the hole's floor. Without the art,
## the old outline.
func _draw_rift(map: BattleMap) -> void:
	for r in map.rift_hexes:
		draw_colored_polygon(MapOrient.corners(center(r), HEX_SIZE - 3.0), Color("140a1f"))
	var tex := Sprites.rift()
	if tex == null:
		for r in map.rift_hexes:
			Hud.stroke_poly(self, MapOrient.corners(center(r), HEX_SIZE - 3.0), Palette.ENEMY, _px(2.0))
		return
	var fh := tex.get_size().y
	var frames := maxi(1, int(round(tex.get_size().x / fh)))   # square frames side by side
	var fw := tex.get_size().x / frames
	# On its own slow clock (an option to run it on the music's bar, 23 September, went unused and
	# left 2 December).
	var k := int(_ring_t / RIFT_FRAME_SECONDS) % frames
	var c := center(rift_foot(map)) + Vector2(rift_shift(), 0.0)
	var dest := Rect2((c - Vector2(fw * SPRITE_SCALE * 0.5, fh * SPRITE_SCALE - HEX_SIZE * rift_drop())).floor(), Vector2(fw, fh) * SPRITE_SCALE)
	# The vortex is the worst input the display gets: it is drawn in bands, and now and
	# then one tears sideways and dims, the same tear the compositor gives the ground
	# around it (Ryan, 23 September; a band in five each tick was far too much). Off with
	# the glitch setting.
	if not bool(Settings.display.get("glitch", true)):
		draw_texture_rect_region(tex, dest, Rect2(k * fw, 0, fw, fh))
		return
	var tick := floorf(_ring_t * 5.0)   # a tear holds a fifth of a second
	var rows := RIFT_TEAR_ROWS
	var band_h := fh / rows
	# Never more than two bands torn at once, and most ticks none (Ryan, 23 September):
	# the tick draws how many, then which, from the mouth's bands (the tendrils over the
	# hexes never tear: it read too low).
	var roll: float = fmod(absf(sin(tick * 7.31 + 3.7) * 43758.5453), 1.0)
	var count := 0 if roll < 0.7 else (1 if roll < 0.92 else 2)
	var torn_bands := {}
	for i in range(count):
		var pick: float = fmod(absf(sin(tick * 5.19 + float(i) * 2.9 + 1.3) * 27183.1), 1.0)
		torn_bands[int(pick * rows * 0.7)] = true
	# The shear jitters every few frames while a tear holds, as the map's does.
	var sub := floorf(_ring_t * 16.0)
	for b in range(rows):
		var torn: bool = torn_bands.has(b)
		var jitter: float = fmod(absf(sin(float(b) * 4.13 + tick * 3.37 + sub * 1.7 + 5.5) * 15731.3), 1.0)
		var shear := (jitter - 0.5) * 6.0 * SPRITE_SCALE if torn else 0.0
		var src := Rect2(k * fw, b * band_h, fw, band_h)
		var dst := Rect2(dest.position + Vector2(shear, b * band_h * SPRITE_SCALE), Vector2(fw, band_h) * SPRITE_SCALE)
		draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, 1) if not torn else Color(0.55, 0.55, 0.68, 1.0))   # dimmed hard: at 0.82 only the shear showed (Ryan, 23 September)


## The rift's shell (the bible's pacing row; Ryan, 16 November: "The shell only needs to cover the 7
## hexes in front of the rift. Make it follow the hex border on those hexes, with a faux 'height' as
## per the pixel aesthetic, a little animation"; then: "I meant JUST the outer hex edges, so it looks
## like the boss is behind a wall"): a wall along the outer edges of the seven hexes beside the rift
## (BattleMap.shell_hexes, which no machine enters while it stands: Battlefield.shell), each edge a
## pixel wall raised by a faux height, pillars at its corners, a lit dash crawling along its top and
## a scan running up its face; it is drawn in the units' order down the glass (_draw_field_units), so
## what stands inside, the boss first, stands behind it. Each Fracture cracks one hex's stretch of it,
## the ends first and the boss's last (SHELL_CRACK_ORDER: seven to give, the tiers calling three to
## five), the crack run down from its top with a notch and a flash; the Rupture throws it up and out
## from the mouth, and the hexes open with it. A cracked stretch reads from a whole one by structure
## (the crack, the notch), never by a hue. A first cut, judged running (RIFTGATE_SHELL_DEBUG=1 cracks a
## stretch every SHELL_DEBUG_EVERY seconds through all seven and bursts the wall, over and over).
const SHELL_HEIGHT := 0.55      # the wall's faux height, in hexes: hot, for the phone, and tall enough to stand in front of the boss's feet
const SHELL_CRACK_ORDER := [0, 6, 1, 5, 2, 4, 3]   # which hex's stretch each Fracture cracks, by its place round the rift (BattleMap.shell_hexes): the ends first, the boss's last
const SHELL_CRACK_S := 0.6      # seconds a crack takes to run down its stretch
const SHELL_BURST_S := 1.4      # seconds the burst takes
const SHELL_CRAWL := 52.0       # map pixels a second the top's lit dash crawls
const SHELL_SCAN_S := 2.2       # seconds the scan takes up the face
const SHELL_DEBUG_EVERY := 1.2  # seconds between cracks under RIFTGATE_SHELL_DEBUG
const SHELL_FACE := Color("1a0d2b")
const SHELL_CAP := Color("3a1f5c")
static var SHELL_DEBUG := OS.get_environment("RIFTGATE_SHELL_DEBUG") == "1"
var _shell_cracked := 0         # the Fractures earned while the shell stands (set_shell)
var _shell_up := false          # the seal stands
var _shell_crack_at: Dictionary = {}   # crack number -> when it began (_ring_t)
var _shell_burst_at := -1.0
var _shell_seen := false        # whether the shell has been set once: what was cracked or broken before shows as it is, unplayed
var _shell_need := 0            # the Fractures the Rupture takes (set_shell): what a trial look counts its pieces by
var _shell_looks: ShellLooks = null   # the trial looks' painter (Settings.shell_look), made when one is first drawn


## The shell as the battle stands: `cracked` the Fractures earned, `up` the seal standing, `need`
## the Fractures the Rupture takes. A crack or the burst the map had not shown yet plays.
func set_shell(cracked: int, up: bool, need := 0) -> void:
	var was_cracked := _shell_cracked
	var was_up := _shell_up
	_shell_cracked = clampi(cracked, 0, SHELL_CRACK_ORDER.size())
	_shell_up = up
	_shell_need = need
	if not _shell_seen:
		_shell_seen = true
		return
	for k in range(was_cracked, _shell_cracked):
		_shell_crack_at[k] = _ring_t
	if was_up and not up:
		_shell_burst_at = _ring_t


## The shell's state this frame: {"cracked" (a hex's place round the rift -> the crack that took
## it), "crack_at", "burst" (0 to 1, or -1 standing), "count" (the Fractures earned), "need" (those
## the Rupture takes)}; {} when there is nothing to draw. The wall cracks a stretch a Fracture; a
## trial look (Settings.shell_look, ShellLooks) spends its share of the seven a Fracture, the last
## Fracture being the Rupture. RIFTGATE_SHELL_DEBUG, or a debug build's BARRIER DEMO, runs it
## through its cracks and its burst.
func _shell_now() -> Dictionary:
	var walled := Settings.shell_look() == "wall"
	var need := SHELL_CRACK_ORDER.size() if walled else (_shell_need if _shell_need > 0 else 3)
	var cracked := mini(_shell_cracked, need)
	var up := _shell_up
	var crack_at := _shell_crack_at
	var burst_at := _shell_burst_at
	if SHELL_DEBUG or (OS.is_debug_build() and bool(Settings.display.get("shell_demo", false))):
		var n := need if walled else need - 1   # a look stands through every Fracture but the last, the Rupture's own
		var every := SHELL_DEBUG_EVERY if walled else ShellLooks.DEBUG_EVERY
		var step := int(floorf(_ring_t / every)) % (n + 3)
		var since := fmod(_ring_t, every)
		cracked = mini(step, n)
		up = step <= n
		crack_at = {}
		for k in range(cracked):
			crack_at[k] = _ring_t - since - float(cracked - 1 - k) * every
		burst_at = _ring_t - since - float(step - n - 1) * every if not up else -1.0
	var burst := -1.0
	if not up:
		if burst_at < 0.0 or _ring_t - burst_at >= SHELL_BURST_S:
			return {}   # gone with the seal
		burst = (_ring_t - burst_at) / SHELL_BURST_S
	var plate_crack := {}   # hex's place round the rift -> its crack's number
	if walled:
		for k in range(cracked):
			plate_crack[int(SHELL_CRACK_ORDER[k])] = k
	else:
		plate_crack = ShellLooks.spent(cracked, need, SHELL_CRACK_ORDER)
	return {"cracked": plate_crack, "crack_at": crack_at, "burst": burst, "count": cracked, "need": need}


## The trial looks' painter, made when one is first drawn.
func _shell_painter() -> ShellLooks:
	if _shell_looks == null:
		_shell_looks = ShellLooks.new(self)
	return _shell_looks


var _shell_ground: Array = []   # what a trial look laid on the ground this frame, in map space (_draw_shell_ground)


## What a trial look lays on the ground, under the rift, the overlays and everything standing.
func _draw_shell_ground(map: BattleMap) -> void:
	_shell_ground = []
	var look := Settings.shell_look()
	if look == "wall":
		return
	var now := _shell_now()
	if not now.is_empty():
		_shell_ground = _shell_painter().draw_ground(map, now, look)


## The wall's stretches: every edge of the seven that faces a hex on the field neither theirs nor
## the rift's, as {"a", "b" (its ends on the ground, in map space), "plate" (its hex's place round the
## rift), "along" (map pixels along the wall to its start, for the crawl), "y" (its front on the
## glass, for the order it is drawn in)}, in order round the rift.
func _shell_walls(map: BattleMap) -> Array:
	var hexes := map.shell_hexes()
	var inside := {}
	for h in hexes:
		inside[h] = true
	for r in map.rift_hexes:
		inside[r] = true
	var out: Array = []
	var along := 0.0
	for i in range(hexes.size()):
		var c := center(hexes[i])
		var hb := base(hexes[i])
		var corners := MapOrient.corners(c, HEX_SIZE)
		var mine: Array = []
		for n in Hex.neighbors(hexes[i]):
			if not map.has(n) or inside.has(n):
				continue
			# Where the neighbour lies on the grid, never where its top is drawn: a chasm's is far down
			# the glass, and beside a gorge a stretch stood on another edge than its own and left its
			# own open (Ryan, 22 December: "I see this kind of broken shield too often").
			var nc := base(n) + c - hb
			var pair: Array = []   # the two corners nearest the neighbour: the edge between them
			var order := range(6)
			order.sort_custom(func(x: int, y: int) -> bool: return corners[x].distance_to(nc) < corners[y].distance_to(nc))
			pair = [corners[order[0]], corners[order[1]], nc]
			mine.append(pair)
		# Round the rift the way the hexes run: each hex's edges by their bearing from the mouth.
		mine.sort_custom(func(x: Array, y: Array) -> bool: return ((x[0] + x[1]) * 0.5 - c).angle() < ((y[0] + y[1]) * 0.5 - c).angle())
		for pair in mine:
			# Each end stands on the highest ground outside at its corner (Ryan, 25 November: "Raised
			# terrain looks weird next to the shell"): a raised hex outside is in front of the wall and
			# higher than its foot, so a wall standing at the shell's own level ran up over that hex's
			# top; on the ledge, the hex's top shows whole and the wall rises behind it, a stretch
			# sloping where one end stands higher than the other.
			var a: Vector2 = pair[0]
			var b: Vector2 = pair[1]
			a.y -= _ledge(hexes[i], a - c + hb, inside)
			b.y -= _ledge(hexes[i], b - c + hb, inside)
			# Its place down the glass halfway between its hex's middle and the neighbour's outside it
			# (23 November: keyed by its lower end, a slanting stretch drew over what stood in the
			# hex beside and below it): what is inside stands behind it, what is outside below it in
			# front.
			var e := {"a": a, "b": b, "plate": i, "along": along, "y": (c.y + (pair[2] as Vector2).y) * 0.5}
			along += (pair[0] as Vector2).distance_to(pair[1])
			out.append(e)
	return out


## How far above a shell hex's own top a wall's end at `corner` (its place on the grid, unlifted)
## stands: the most any hex outside the shell at that corner rises over the shell hex, its ground's
## lift and the top of a range standing on it (a cliff's or a crag's footing as the painting stands
## it, DomainGround.RANGE_LOOKS: the shell is round the rift, where the painting shows), or nothing.
func _ledge(h: Vector2i, corner: Vector2, inside: Dictionary) -> float:
	var most := 0.0
	var map := field.map
	for n in Hex.neighbors(h):
		if inside.has(n) or base(n).distance_to(corner) > HEX_SIZE * 1.05:
			continue
		var top := _lift_at(n)
		if map.terrain_of(n) == BattleMap.Terrain.MOUNTAIN:
			var look: Dictionary = DomainGround.RANGE_LOOKS.get(str(map.wall_look.get(n, "")), {})
			top += float(look.get("lift", 0)) * DomainGround.scale_of(HEX_SIZE)
		most = maxf(most, top - _lift_at(h))
	return most


## The units and the shell's wall in their order down the glass (a pack's feet, a stretch's front),
## so what stands behind the wall, the boss first, is behind it, and what stands in front of it in
## front.
func _draw_field_units(map: BattleMap) -> void:
	var items: Array = []
	# Caches and wrecks first at a row, the units standing over them; each in its hex's place.
	for c in caches_shown():
		items.append([center(c["pos"]).y - 0.02, c])
	for w in field.wrecks:
		items.append([center(w.pos).y - 0.01, w])
	for u in field.units:
		items.append([_unit_center(u).y, u])
	var now := _shell_now()
	var look := Settings.shell_look()
	var mouth := Vector2.ZERO
	var behind: Array = []   # what is drawn so far that a machine further down the glass stands in front of, as rects on the screen
	if not now.is_empty() and look == "wall":
		for r in map.rift_hexes:
			mouth += center(r)
		mouth /= float(maxi(1, map.rift_hexes.size()))
		for w in _shell_walls(map):
			items.append([float(w["y"]), w])
	elif not now.is_empty():
		# A trial look: what it stands on the field takes its place in the order as the wall's
		# stretches do, and what it laid on the ground (_draw_map) is behind every machine.
		for it in _shell_painter().items(map, now, look):
			items.append([float(it["y"]), it])
		for r in _shell_ground:
			behind.append(Rect2(to_screen((r as Rect2).position), (r as Rect2).size * zoom))
	items.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for it in items:
		if it[1] is Unit:
			var u: Unit = it[1]
			if field.wrecks.has(u):
				_draw_wreck(u)
			else:
				_draw_unit(u)
				if u.is_player() and not u.is_static():
					_machine_over(u, behind)
				elif u.is_enemy():
					behind.append(_pack_screen_rect(u))
		elif (it[1] as Dictionary).has("plate"):
			_draw_wall(it[1], now, mouth)
			var a: Vector2 = it[1]["a"]
			var b: Vector2 = it[1]["b"]
			var rise := Vector2(0.0, -HEX_SIZE * SHELL_HEIGHT * 1.12)
			var r := Rect2(a, Vector2.ZERO).expand(b).expand(a + rise).expand(b + rise).grow(_px(4.0))
			behind.append(Rect2(to_screen(r.position), r.size * zoom))
		elif (it[1] as Dictionary).has("draw"):
			(it[1]["draw"] as Callable).call()
			var covered: Rect2 = it[1]["rect"]
			behind.append(Rect2(to_screen(covered.position), covered.size * zoom))
		else:
			_draw_cache(it[1])
			var cc := center((it[1] as Dictionary)["pos"])
			behind.append(Rect2(to_screen(cc - Vector2(HEX_SIZE, HEX_SIZE * 1.4)), Vector2(HEX_SIZE * 2.0, HEX_SIZE * 2.0) * zoom))


## A machine in front of what the field drew before it, drawn again over it (Ryan, 24 November: "The
## rift shell is being drawn over things in front of it, still"; 25 November: "Enemy map sprites draw
## over machines"): the machines are the 3D scene's, under every flat mark, so a stretch of the wall,
## a pack's picture (its threat chip with it) or a cache's chest, drawn in its order down the glass,
## covered a machine standing below it. Where one drawn already (`behind`, rects on the screen)
## overlaps the machine's own box on the screen (Map3D.unit_box, the model's bounds as the camera
## sees them), that box is cut from the machines' layer of the scene (Map3D's units, transparent round
## them) and laid over it; what stands further down the glass is drawn after, over the machine.
func _machine_over(u: Unit, behind: Array) -> void:
	if behind.is_empty() or _map3d == null:
		return
	var density := _density()
	var box := _map3d.unit_box(u.id)
	var screen := Rect2(box.position / density, box.size / density).grow(2.0)
	if box.size.x <= 0.0:
		var c := _unit_center(u)
		var r := Rect2(c - Vector2(HEX_SIZE * 0.95, HEX_SIZE * 1.9), Vector2(HEX_SIZE * 1.9, HEX_SIZE * 2.4))
		screen = Rect2(to_screen(r.position), r.size * zoom)
	var hit := false
	for w in behind:
		hit = hit or (w as Rect2).intersects(screen)
	if not hit:
		return
	_screen_space()
	draw_texture_rect_region(_map3d.get_units_texture(), screen, Rect2(screen.position * density, screen.size * density))
	_map_space()


## What a pack's picture and its threat chip cover on the screen (_draw_unit).
func _pack_screen_rect(u: Unit) -> Rect2:
	var c := _unit_center(u)
	var tex := foe_picture(u)
	var ts := sprite_size(u, tex)
	var r := Rect2(to_screen(c - Vector2(ts.x * 0.5, ts.y - SPRITE_FEET)), ts * zoom)
	var pips := Hud.threat_pips(null, pips_corner(u, tex), u.squad, PIP_R, ENEMY_EDGE, u.is_elite())
	return r.merge(pips).grow(4.0)


## One stretch of the wall: its face from the ground to its faux height, a pale cap along its top
## edge, a heavy violet rim on it, darker pillars at its ends; the scan up its face, the lit dash
## along its top; its crack; its place in the burst.
func _draw_wall(w: Dictionary, now: Dictionary, mouth: Vector2) -> void:
	var a: Vector2 = w["a"]
	var b: Vector2 = w["b"]
	var rise := Vector2(0.0, -HEX_SIZE * SHELL_HEIGHT)
	var alpha := 1.0
	var burst := float(now["burst"])
	if burst >= 0.0:
		# Thrown out from the mouth and up, each stretch turning its own way, and gone.
		var e := 1.0 - pow(1.0 - burst, 2.0)
		var mid := (a + b) * 0.5
		var out := (mid - mouth).normalized() if mid.distance_to(mouth) > 0.1 else Vector2(0.0, 1.0)
		var shift := out * HEX_SIZE * 1.8 * e + Vector2(0.0, -HEX_SIZE * 1.4 * sin(e * PI * 0.8))
		var turn := (0.5 if int(w["plate"]) % 2 == 0 else -0.5) * e
		a = mid + (a - mid).rotated(turn) + shift
		b = mid + (b - mid).rotated(turn) + shift
		alpha = 1.0 - burst
	var face := PackedVector2Array([a, b, b + rise, a + rise])
	draw_colored_polygon(face, Color(SHELL_FACE, 0.92 * alpha))
	var cap := PackedVector2Array([a + rise * 0.82, b + rise * 0.82, b + rise, a + rise])
	draw_colored_polygon(cap, Color(SHELL_CAP, alpha))
	if burst < 0.0:
		# A scan running up the face, the stretches in turn round the rift.
		var f := fmod(_ring_t / SHELL_SCAN_S + float(int(w["plate"])) * 0.13, 1.0)
		var at := rise * (0.08 + 0.7 * f)
		draw_line(a + at, b + at, Color(Palette.ENEMY, 0.35 * (1.0 - f)), _px(2.0))
	draw_line(a, b, Color(Palette.ENEMY.darkened(0.4), alpha), _px(2.0))
	draw_line(a + rise, b + rise, Color(Palette.ENEMY, alpha), _px(3.5))
	for p in [a, b]:
		var post: Vector2 = p
		draw_line(post, post + rise * 1.12, Color(Palette.ENEMY.lightened(0.15), alpha), _px(3.0))
		draw_rect(Rect2(post + rise * 1.12 - Vector2(_px(2.5), _px(2.5)), Vector2(_px(5.0), _px(5.0))), Color(Palette.ENEMY.lightened(0.45), alpha))
	var cracks: Dictionary = now["cracked"]
	if cracks.has(int(w["plate"])) or burst >= 0.0:
		var age: float = _ring_t - float((now["crack_at"] as Dictionary).get(int(cracks.get(int(w["plate"]), 0)), -1.0e6)) if cracks.has(int(w["plate"])) else 1.0e6
		var run := clampf(age / SHELL_CRACK_S, 0.0, 1.0) if burst < 0.0 else 1.0
		var top_at := a.lerp(b, 0.45) + rise
		var pts := PackedVector2Array()
		for s in range(6):
			var t := float(s) / 5.0
			var side := (b - a).normalized() * HEX_SIZE * 0.07 * (1.0 if s % 2 == 0 else -1.0)
			pts.append(top_at - rise * t + (side if s > 0 and s < 5 else Vector2.ZERO))
		var part := pts.slice(0, maxi(2, int(ceil(run * float(pts.size())))))
		draw_polyline(part, Color(Palette.BG, alpha), _px(6.0))
		draw_polyline(part, Color(Palette.ENEMY.lightened(0.45), alpha), _px(3.0))
		var dir := (b - a).normalized()
		draw_colored_polygon(PackedVector2Array([top_at - dir * HEX_SIZE * 0.12, top_at + dir * HEX_SIZE * 0.12, top_at - rise * 0.3]), Color(Palette.BG, alpha))   # the notch out of its top
		if age < SHELL_CRACK_S * 1.6 and burst < 0.0:
			var flash := 1.0 - clampf(age / (SHELL_CRACK_S * 1.6), 0.0, 1.0)
			draw_circle(top_at - rise * 0.5, HEX_SIZE * (0.25 + 0.45 * (1.0 - flash)), Color(Palette.ENEMY.lightened(0.4), 0.5 * flash))
	if burst < 0.0:
		# The lit dash crawling along the wall's top, stretch to stretch round the rift.
		var length := a.distance_to(b)
		var at_d := fmod(_ring_t * SHELL_CRAWL - float(w["along"]), HEX_SIZE * 7.0)
		if at_d > 0.0 and at_d < length + HEX_SIZE * 0.4:
			var d1 := minf(length, at_d)
			var d0 := clampf(at_d - HEX_SIZE * 0.4, 0.0, length)
			var dir := (b - a) / maxf(0.001, length)
			draw_line(a + rise + dir * d0, a + rise + dir * d1, Palette.ENEMY.lightened(0.6), _px(4.0))


## Off-screen packs get a portrait at the edge nearest them: the source of the intent line.


## A number on a dark plaque with a coloured border: legible on any tile, and the colour
## carries the side without asking coloured text to survive the ground.
## A cross through a hex's middle, on its own dark ground so it reads on any terrain: a stop
## or a landing that cannot be taken.
func _strike(c: Vector2, r: float, col: Color) -> void:
	for d in [Vector2(1, 1), Vector2(1, -1)]:
		var v: Vector2 = d.normalized() * r
		draw_line(c - v, c + v, Color(Palette.BG, 0.9), _px(9.0))
		draw_line(c - v, c + v, col, _px(5.0))


## A plaque at a map point `at`, drawn in screen space there so it holds its size at every zoom.
func _plaque(at: Vector2, text: String, border: Color, thick: float = 1.5) -> void:
	_screen_space()
	var w := Hud.mono().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0
	var rect := _plaque_rect(to_screen(at), Vector2(w, 18.0))
	draw_rect(rect, Palette.BG, true)
	draw_rect(rect, border, false, thick)
	draw_string(Hud.mono(), rect.position + Vector2(5.0, 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	_map_space()


## A plaque's rect centred on the screen point `at`, kept inside the view's width so a plaque
## never runs off the screen.
func _plaque_rect(at: Vector2, sz: Vector2) -> Rect2:
	var x := clampf(at.x, 4.0 + sz.x * 0.5, size.x - 4.0 - sz.x * 0.5) if size.x - 8.0 > sz.x else at.x
	return Rect2(Vector2(x, at.y) - sz * 0.5, sz)


func _draw_tags() -> void:
	_tags = offscreen_tags()
	for t in _tags:
		var rect: Rect2 = t[0]
		var edge: String = t[2]
		var sq: Unit = t[1]
		if sq.is_player():
			_machine_tag(rect, sq, edge)
			continue
		var border := Palette.ENEMY
		Hud.box(self, rect, 6.0, Color(Palette.BG, 0.94), Color(border, 0.9), 1.5)
		if sq.is_boss:
			Hud.box(self, rect.grow(-4.0), 4.0, Color(0, 0, 0, 0), Color(border, 0.9), 1.5)   # a double border says boss
		var c := rect.position + Vector2(rect.size.x * 0.5, 24.0)
		var tex := Sprites.map_foe(foe_sprite_id(sq))
		if tex != null:
			var ts := tex.get_size()
			var s := minf(2.0, floorf(36.0 / maxf(ts.x, ts.y)))
			s = maxf(1.0, s)
			ts *= s
			draw_texture_rect(tex, Rect2((c - ts * 0.5).floor(), ts), false)
		else:
			var r := 12.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), border)
			draw_string(Hud.mono(), c + Vector2(-4.0, 5.0), sq.display_name.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.BG)
		if sq.is_boss:
			draw_string(Hud.mono(), rect.position + Vector2(0, rect.size.y - 6.0), Templates.say("map.boss").to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, Palette.INK)
		else:
			# Its threat rating, as the pack itself wears it (no count: 10 November; bare, 4 December).
			var tag_pips := Hud.threat_pips(null, Vector2.ZERO, sq.squad, TAG_PIP_R, ENEMY_EDGE, sq.is_elite())
			Hud.threat_pips(self, Vector2(rect.get_center().x + tag_pips.size.x * 0.5, rect.end.y - 4.0), sq.squad, TAG_PIP_R, ENEMY_EDGE, sq.is_elite())
		_tag_chevron(rect, edge, border)


## A chevron on a tag's outer edge, pointing the way to what it stands for.
func _tag_chevron(rect: Rect2, edge: String, col: Color) -> void:
	var out := {"top": Vector2(0, -1), "bottom": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[edge] as Vector2
	var side := Vector2(-out.y, out.x)
	var tip := rect.get_center() + out * (rect.size * 0.5).dot(out.abs())
	var at := tip + out * 1.0
	draw_colored_polygon(PackedVector2Array([at + side * 6.0, at - side * 6.0, at + out * 6.0]), col)


## A machine past the edge: its name in the display's light, so the squad's split reads off
## screen too.
## A machine off the screen: its portrait on the tag (Ryan, 25 November: "The off-screen chip for Frames
## should show a portrait, not a cut off name"), lit as the hunter's chip lights it, its name's first
## letter while it has no model.
func _machine_tag(rect: Rect2, m: Unit, edge: String) -> void:
	var col := Palette.HUD
	Hud.box(self, rect, 6.0, Color(Palette.BG, 0.94), Color(col, 0.9), 1.5)
	var face := rect.grow(-5.0)
	var tex := portrait_of(m)
	draw_rect(face, Color(col, 0.12), true)
	if tex != null:
		var side := minf(face.size.x, face.size.y) + 6.0
		draw_texture_rect(tex, Rect2(face.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(2.0, 2.0, 2.0, 1.0))
	else:
		draw_string(Hud.display_bold(), face.position + Vector2(0, face.size.y * 0.5 + 9.0), m.display_name.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, face.size.x, 26, col)
	_tag_chevron(rect, edge, col)


## The effects, told apart by motion (Ryan, 22 September: a red outline alone never reads
## against this ground, so tint the hex and move something). A pack's destination: a
## tinted hex with a target of concentric rings breathing inside it. A contact: a heavier
## tint that pulses, a thick outline, and rings bursting out past the hex's edge, again and
## again. Dimmed when another contact is the one being looked at.
var _ring_t := 0.0

var _ground_marks: Array = []   # {hex, fill, edges, line} this frame, handed to the scene after the draw

const REACH_SCENE := 0.54   # the reach's light as a scene mark: what lands on the ground as its flat 0.26 does on the painting (Map3D._scene_alpha takes a mark's alpha down)

## A hex's tint: on the ground in the scene, under the machines, when there is a scene;
## drawn flat when headless.
func _fill(h: Vector2i, col: Color) -> void:
	if _map3d != null:
		_mark(h)["fill"] = col
	else:
		draw_colored_polygon(MapOrient.corners(center(h), HEX_SIZE - 3.0), col)


func _mark(h: Vector2i) -> Dictionary:
	for m in _ground_marks:
		if m["hex"] == h:
			return m
	var m := {"hex": h, "fill": Color(0, 0, 0, 0)}
	_ground_marks.append(m)
	return m


const DEST_RING := HEX_SIZE * 0.58   # the target's outer ring
# A pack's intent in the rift's register (Ryan, 29 September: they are rift units, so
# violet, which nothing else on the field uses but the rift itself): the route, its target
# and the tapped pack's pulse. Since 30 October every mark of a foe's doing wears it (Ryan:
# "keep purple for enemy activities"): the contact, the gate's warning zones, the tags, the
# rift's bars and tears, so the warning parts from the plan by its structure, a ring of dashed
# hex edges against a line, its target and stripes. The register is four violets, the light
# one the palette's (Palette.ENEMY, the route's line and the field's bright) and three here:
# the deep (the field's dark and the line's crawling gaps), the edge under every violet line
# and border, and the bright the marks breathe toward. Picked by simulation, not by eye (Ryan
# is colourblind; docs/measurements.md, 29 September and 30 October).
static var ENEMY_DEEP := Color("6a30c0")   # the field's dark and the line's gaps (up again, Ryan, 30 September: it blended into the dark tiles)
static var ENEMY_EDGE := Color("2a0e4a")   # the edge under every violet line and border: deep violet, not black (Ryan, 29 September: black made candy canes)
static var ENEMY_HOT := Color("ecdcff")    # the bright the violet marks breathe toward, and the tapped intent's pulse top: a breath that shows in every vision (ΔE 12 to 17 from the violet, docs/measurements.md)

# The pair the field and the line draw with right now: the violet and its deep for a pack at
# rest, both lifted together on the tapped pack so the whole mark pulses (Ryan, 30 September:
# the pulse had been on the line alone).
var _field_hot: Color = Palette.ENEMY
var _field_deep: Color = ENEMY_DEEP

func _set_intent_pair(breathe: bool) -> void:
	var b := _intent_breath() if breathe else 0.0
	if not breathe:
		_field_hot = Palette.ENEMY
		_field_deep = ENEMY_DEEP
		return
	# The tapped pack swings the whole way: the light from under its resting value (halfway to
	# the deep) up to the bright, the dark from the edge up to halfway to the light.
	_field_hot = Palette.ENEMY.lerp(ENEMY_DEEP, 0.5).lerp(ENEMY_HOT, b)
	_field_deep = ENEMY_EDGE.lerp(ENEMY_DEEP.lerp(Palette.ENEMY, 0.5), b)
## The tapped pack's intent breathes between the violet and its bright, most of the way up
## and never quite down to the deep, so on any ground it passes through a colour that reads.
## The intent field (Ryan, 30 September): a hidden static map of diagonal stripes in the
## deep and the bright violet, which the rings, the target's border and the route's dashes
## sample as they pass over it. A striped mark is another kind of thing from the HUD's
## single-colour lines, so the whole range of violets can show at once. The stripes stand
## still for a pack at rest and crawl for the tapped one.
const STRIPE := HEX_SIZE * 0.9   # one stripe's width in map pixels: near a hex each (Ryan, 30 September: longer still)
const STRIPE_DIR := Vector2(0.8, 0.6)   # the stripes run across this direction

## The stripe coordinate of a map point: the stripes are the integer steps of this.
func _stripe_u(p: Vector2, phase: float) -> float:
	return p.dot(STRIPE_DIR) / STRIPE + phase


func _intent_at(p: Vector2, phase: float) -> Color:
	# Hard stripes (Ryan, 30 September: the hard boundary is what the line uses and it
	# looks good); what has to be exact is where the boundary falls, below.
	return _field_hot if floori(_stripe_u(p, phase)) % 2 == 0 else _field_deep


## A straight piece in the field's colours, split exactly where the stripes change rather
## than at fixed steps (Ryan, 30 September: a piece that could only be one colour snapped
## the boundary to its own length).
func _field_line(a: Vector2, b: Vector2, phase: float, width: float) -> void:
	var u0 := _stripe_u(a, phase)
	var u1 := _stripe_u(b, phase)
	var lo := minf(u0, u1)
	var hi := maxf(u0, u1)
	var cuts: Array[float] = [0.0]
	var k := floorf(lo) + 1.0
	while k < hi:
		cuts.append((k - u0) / (u1 - u0))
		k += 1.0
	cuts.append(1.0)
	cuts.sort()
	for i in range(cuts.size() - 1):
		var p0 := a.lerp(b, cuts[i])
		var p1 := a.lerp(b, cuts[i + 1])
		if p0.distance_squared_to(p1) > 0.01:
			draw_line(p0, p1, _intent_at((p0 + p1) * 0.5, phase), width)


## The target lock's three broken rings over a static field of spokes about the target
## (Ryan, 30 September: over the diagonal stripes a turning ring crossed a boundary at a
## pace that changed round the ring and reversed at the tangents, which read as the map
## moving underneath). Over spokes a ring turning at a steady rate crosses one every so
## many degrees, forward, always. Each arc is split exactly at the spokes. Sixteen, not
## twelve (Ryan, 30 September: with twelve the inner ring's three dashes, 120 degrees
## apart, crossed spokes in step and the whole ring blinked), and each ring's spokes turned
## a third of a spoke from the last, so no two dashes anywhere change colour together.
const SPOKES := 6   # sixty degrees a spoke (neither ring's dash spacing, 72 and 51 degrees, is a multiple of it, so no ring blinks in step)

func _field_rings(c: Vector2, r: float, dir: float, _phase: float, width: float = 3.0) -> void:
	var step := TAU / SPOKES
	# Two rings (Ryan, 30 September: the innermost of three was noise), the outer a little
	# farther out: [radius as a share of r, dashes, turning rate, direction].
	for k in range(2):
		var spec: Array = [[0.62, 5, 0.75, -1.0], [1.0, 7, 0.5, 1.0]][k]
		var rad: float = r * spec[0]
		var segs: int = spec[1]
		var a0: float = _ring_t * dir * spec[2] * spec[3]
		for sgm in range(segs):
			var a := a0 + TAU * float(sgm) / float(segs)
			var b := a + TAU / float(segs) * 0.6
			var turn := step * float(k) / 3.0   # this ring's spokes, turned from the last ring's
			var cuts: Array[float] = [a, b]
			var m := floorf((a - turn) / step) + 1.0
			while m * step + turn < b:
				cuts.append(m * step + turn)
				m += 1.0
			cuts.sort()   # without this the first pair was the dash's own ends and the rest were skipped as backwards: one colour a dash, flipping (the blink)
			for q in range(cuts.size() - 1):
				var b0: float = cuts[q]
				var b1: float = cuts[q + 1]
				if b1 - b0 < 0.002:
					continue
				var colour := _field_hot if posmod(floori(((b0 + b1) * 0.5 - turn) / step), 2) == 0 else _field_deep
				draw_arc(c, rad, b0, b1, maxi(2, int((b1 - b0) * rad * zoom / 3.0) + 1), colour, _px(width))


func _intent_breath() -> float:
	return 0.5 + 0.5 * sin(_ring_t * 2.0)   # a touch quicker than the contact's 1.6 (Ryan, 30 September: halfway back from 2.4)


## The hexes the engage pulse breathes on: the shown fight's packs, unless that fight is only a
## pack looked at with nothing in hand (Ryan, 5 December: "Don't apply the engage effect with a pack
## in hand"), whose machines' brackets still show.
func contact_hexes() -> Array:
	var out: Array = []
	if attack.is_empty() or bool(attack.get("looked", false)):
		return out
	for u in attack.get("targets", []):
		out.append((u as Unit).pos)
	return out


## In the red (Ryan, 24 November: "The engage confirmed pulse needs to be in red too"; Palette.ENGAGE,
## the skirmish's approved red): the hex
## washed, breathing, its edge and the rings going out from it each on a dark edge, so the red holds
## on the field's bright grounds; the breath in its strength alone, never toward another hue.
func _contact_effect(h: Vector2i) -> void:
	var c := center(h)
	var a := 1.0
	var breath := 0.5 + 0.5 * sin(_ring_t * 4.0)
	var red := Palette.ENGAGE
	_fill(h, Color(red, (0.5 + 0.3 * breath) * a))
	var rim := MapOrient.corners(c, HEX_SIZE - _px(3.0))
	Hud.stroke_poly(self, rim, Color(Palette.BG, 0.8 * a), _px(6.0))
	Hud.stroke_poly(self, rim, Color(red, a), _px(3.5))
	for k in range(2):
		var phase := fmod(_ring_t * 0.9 + k * 0.5, 1.0)
		var r := HEX_SIZE * (0.3 + 1.1 * phase)
		var w := _px(3.5 * (1.0 - phase * 0.5) + 1.0)
		draw_arc(c, r, 0.0, TAU, 40, Color(Palette.BG, 0.75 * (1.0 - phase) * a), w + _px(3.0))
		draw_arc(c, r, 0.0, TAU, 40, Color(red, (1.0 - phase) * a), w)


## A route, either side's (Ryan, 29 September): a quiet line with dashes crawling toward
## the destination and a chevron a step, no dark edge. It leaves from the edge of the unit's
## hex rather than its centre, so it never draws across the machine or the pack. `lock`
## puts the target on its end: the display's rings turning and a dashed border crawling
## round the hex.
## A waypoint before a route's end (Ryan, 22 November: "Waypoints stay lit"): the hex filled and
## edged heavy, with a ring at its middle, so it reads apart from the reach's cells by structure
## (the reach is a fill alone) and from the end's lock (rings that breathe). Hot, for the phone.
func _waypoint_mark(h: Vector2i, col: Color) -> void:
	var c := center(h)
	draw_colored_polygon(MapOrient.corners(c, HEX_SIZE - _px(2.0)), Color(col, 0.45))
	Hud.stroke_poly(self, MapOrient.corners(c, HEX_SIZE - _px(4.0)), col, _px(4.0))
	draw_arc(c, HEX_SIZE * 0.3, 0.0, TAU, 24, col, _px(4.0))
	draw_circle(c, HEX_SIZE * 0.1, col)


func _route(from: Vector2i, path: Array, col: Color, lock: bool, from_edge: bool = true, breathe: bool = true, edged: bool = false) -> void:
	# A machine's route leaves from its hex's edge, so it never crosses the machine; a
	# pack's comes out of the sprite (Ryan, 29 September). An edged route (the enemy's)
	# is a solid saturated line on a dark edge with the dashes bright over it: contrast
	# both ways on any ground; a machine's stays the quiet line with no edge.
	var pts: PackedVector2Array = [center(from).lerp(center(path[0]), 0.5) if from_edge else center(from)]
	for step in path:
		pts.append(center(step))
	if edged:
		# One violet line: the light violet, and the motion as deep-violet gaps crawling along
		# it, so nothing alternates between two bright colours.
		_set_intent_pair(breathe)   # the tapped pack's whole mark pulses: line, gaps, rings, border
		col = _field_hot
		draw_polyline(pts, col, _px(3.5))   # no dark edge since 30 September (Ryan, trying the marks without): the gaps are the motion
		# The moving dashes over the line stay one dark colour (Ryan, 30 September: the field
		# on them made the line itself look striped); the field is for the rings and border.
		for i in range(pts.size() - 1):
			_dashed_line(pts[i], pts[i + 1], _field_deep, HEX_SIZE * 0.22, fmod(_ring_t * 2.0, 2.0) + 1.0)
	else:
		draw_polyline(pts, Color(col, 0.5), _px(3.0))
		for i in range(pts.size() - 1):
			_dashed_line(pts[i], pts[i + 1], col, HEX_SIZE * 0.22, fmod(_ring_t * 2.0, 2.0))
	# A chevron a step, pointing the way (edged too, on the enemy's).
	for i in range(pts.size() - 1):
		var dir := (pts[i + 1] - pts[i]).normalized()
		var tip := pts[i].lerp(pts[i + 1], 0.55)
		var side := Vector2(-dir.y, dir.x)
		var k := _px(6.0)
		var chev := PackedVector2Array([tip - dir * k + side * k, tip, tip - dir * k - side * k])
		draw_polyline(chev, col, _px(2.5))
	if not lock:
		return
	var end := pts[pts.size() - 1]
	# An enemy route's rings pulse in the line's own register (the selected pack's whole
	# route breathes together, Ryan, 29 September); a machine's lift toward white.
	var bright := col if edged else (col.lerp(Color.WHITE, 0.25 + 0.25 * sin(_ring_t * 1.6)) if breathe else col)
	if edged:
		# The rings and the target's border in the field's stripes (crawling on the tapped pack).
		var phase := 0.0   # the field never moves (Ryan, 30 September: a crawl under turning rings read as the map sliding); the pulse is the selection
		_field_rings(end, DEST_RING, -1.0, phase)
		draw_circle(end, _px(3.5), col)
		_crawl_poly(MapOrient.corners(end, HEX_SIZE - _px(5.5)), Color(0, 0, 0, 0), HEX_SIZE * 0.2, fmod(_ring_t * 1.5, 2.0), Color(0, 0, 0, 0), phase)   # just inside the hex lines (Ryan, 30 September)
		return
	# A machine's target lock in the same construction (Ryan, 30 September), over the same
	# fields, in its line's two colours: the display's light, and the light at half.
	_field_hot = bright
	_field_deep = Color(bright, 0.5)
	_field_rings(end, DEST_RING, -1.0, 0.0)
	draw_circle(end, _px(3.5), bright)
	_crawl_poly(MapOrient.corners(end, HEX_SIZE - _px(5.5)), Color(0, 0, 0, 0), HEX_SIZE * 0.2, fmod(_ring_t * 1.5, 2.0))   # just inside the hex lines (Ryan, 30 September)


## Whether a pack's whole way shows: the pack tapped, and no other (Ryan, 10 November: "When a
## machine is selected, don't need to see the whole hunter path to them"; a hunter's chip and the
## machine's tag say who comes for whom).
func shows_whole_way(sq: Unit, _w: Battlefield.Walk) -> bool:
	return sq.pos == inspected


## Whether a pack's walk this turn ends with it attacking what it comes for: a pusher striking
## the wall from where it lands, a hunter catching its prey there. As the plan stands (the
## walks are read from where the planned machines will be), so it moves as the plans move.
static func attacks_on_landing(w: Battlefield.Walk) -> bool:
	return w != null and (w.strikes or w.catches != 0)


## Where a pack's walk ends this turn (Ryan, 9 November: "enemy unit path intents should have the
## end hex highlighted"; 10 November: "Enemy intended hexes should have the animated border, not
## a static one, even when unselected"): the hex tinted in the enemy's violet under a border of
## dashes crawling round it on a deep-violet track, brighter while the pack's whole way shows.
## Where it attacks from that hex this turn (attacks_on_landing), the warning stands on it,
## always, blinking ("If their landing hex this turn allows them to attack their target, that
## hex should have the warning triangle always visible, adjusted with previews and such"); a
## pack that attacks from where it stands wears the warning centred on its picture, at the
## landing hex's size (_warn_over, drawn with its picture; Ryan, 4 December: "I meant put the
## warning icon centered on the Sprite"). A pack that stays and attacks nothing gets no mark.
var _warn_over: Dictionary = {}   # the packs that attack from where they stand this turn, by id: each wears the warning on its picture

func _walk_end(sq: Unit, w: Battlefield.Walk, lit: bool) -> void:
	var attacks := attacks_on_landing(w)
	var stays := w.path.is_empty()
	if stays and not attacks:
		return
	if stays:
		_warn_over[sq.id] = true
		return
	var c := center(w.end)
	_fill(w.end, Color(Palette.ENEMY, 0.62 if lit else 0.45))
	_enemy_border(c, lit)
	if attacks:
		_warning(c, _px(HEX_SIZE * (0.40 + 0.06 * _blink())), _px(3.0))


## The warning's blink, 0.1 to 1, shared by every warning on the map.
func _blink() -> float:
	return 0.55 + 0.45 * sin(_ring_t * 3.0)


## The warning glyph at `at`, `r` its size, on its own dark ground so it reads on any tile; `w` is
## its stroke in the space it is drawn in. On a pack's picture (`on_picture`) it stands on a dark
## edge of its own in place of the ground, so the picture shows through it.
func _warning(at: Vector2, r: float, w: float, on_picture: bool = false) -> void:
	if on_picture:
		Glyphs.draw(self, "warning", at, r, Color(ENEMY_EDGE, 0.95), w * 2.8)
	else:
		draw_circle(at + Vector2(0.0, r * 0.12), r * 0.78, Color(ENEMY_EDGE, 0.85))
	Glyphs.draw(self, "warning", at, r, Color(ENEMY_HOT, 0.6 + 0.4 * _blink()), w)


## The enemy's border round a hex: the two-colour one (Ryan, 10 November: "The animated borders
## for enemies aren't the two-colour ones they used to be"), a deep-violet line all the way round
## with the light violet's dashes crawling along it, so the border is whole and two violets move
## on it; `lit` swings both with the tapped pack's pulse (the intent pair), as its route does.
func _enemy_border(c: Vector2, lit: bool) -> void:
	_set_intent_pair(lit)
	var pts := MapOrient.corners(c, HEX_SIZE - _px(4.5))
	Hud.stroke_poly(self, pts, Color(ENEMY_EDGE, 0.95), _px(6.0))
	Hud.stroke_poly(self, pts, _field_deep, _px(3.0))
	_crawl_poly(pts, _field_hot, HEX_SIZE * 0.2, fmod(_ring_t * 1.5, 2.0))
	_set_intent_pair(false)


## What a pack comes for, as a hex (Ryan, 10 November: "The "target" hexes for pushers and
## hunters should be the thing they're attacking. So an actual wall segment, and the actual
## machine"): a hunter's prey where the map shows it standing; a pusher's piece of the wall, the
## wall or gate hex beside where its way ends that lies nearest its own segment. NO_TARGET for
## a pack with nowhere to go, and for any pack but a pusher with no prey: the boss holds the rift
## and attacks nothing on the map (a tap on it marked a hex of the rift beside it, Ryan, 4 December:
## "Tapping the boss shows an attack hex"), and a hunter whose prey fell comes for nothing.
const NO_TARGET := Battlefield.NO_HEX   # the one sentinel for a hex that is none

func target_hex(sq: Unit, w: Battlefield.Walk) -> Vector2i:
	var prey := field.unit_by_id(w.prey) if w.prey != 0 else null
	if prey != null:
		return shown_hex(prey)
	if sq.is_boss or sq.behaviour != "push":
		return NO_TARGET
	var from: Vector2i = w.route[w.route.size() - 1] if not w.route.is_empty() else w.end
	var best := NO_TARGET
	var best_d := 1 << 20
	for n in Hex.neighbors(from):
		if not field.map.has(n) or not field.map.is_structure(n):
			continue
		var d := absi(Hex.axial_to_offset(n).x - sq.goal_col) if sq.goal_col >= 0 else 0
		if d < best_d:
			best = n
			best_d = d
	return best


## The attack mark, one for a pusher's target and a hunter's (Ryan, 10 November: "can we change
## the icon from the warning triangle to some kind of attack icon, like a sword? Can combine that
## with the hunter reticle somehow, both pushers and hunters can have the same icon"): the
## reticle's ring of three dashes turning round a sword, on a dark disc of its own so it reads
## on a wall, a machine or a plate. `px` is one screen pixel in the space it is drawn in.
func _attack_mark(c: Vector2, r: float, px: float = 1.0) -> void:
	draw_circle(c, r + 2.0 * px, Color(ENEMY_EDGE, 0.9))
	for k in range(3):
		var a := _ring_t * 1.6 + TAU * float(k) / 3.0
		draw_arc(c, r, a, a + TAU / 3.0 * 0.62, 10, ENEMY_HOT, 2.0 * px)
	Glyphs.draw(self, "sword", c, r * 1.15, Color.WHITE, 2.0 * px)


## A pack's way past this turn's walk (Walk.route), to its goal: a dashed violet line on a deep
## track, apart by structure from the walk's solid one, a chevron a step; each later turn's stop a
## numbered pip (2, 3, ...: when it gets there, as the field stands); and the thing it comes for
## (target_hex: the wall segment, the machine) under a crawling border with the attack mark on it.
func _way_on(sq: Unit, w: Battlefield.Walk) -> void:
	var from_i := w.path.size()
	var pts := PackedVector2Array([center(w.end) if from_i > 0 else center(sq.pos)])
	for i in range(from_i, w.route.size()):
		pts.append(center(w.route[i]))
	var col := Palette.ENEMY
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		if i == 0 and from_i == 0:
			a = a.lerp(b, 0.45)   # out of the sprite's edge, as the walk's leaves it
		draw_line(a, b, Color(ENEMY_EDGE, 0.85), _px(6.0))
		_dashed_line(a, b, col, HEX_SIZE * 0.16, 0.0, 0.0, 3.0)
		var dir := (b - a).normalized()
		var tip := a.lerp(b, 0.55)
		var side := Vector2(-dir.y, dir.x)
		var k := _px(5.0)
		draw_polyline(PackedVector2Array([tip - dir * k + side * k, tip, tip - dir * k - side * k]), col, _px(2.0))
	var tgt := target_hex(sq, w)
	if tgt != NO_TARGET:
		var tc := center(tgt)
		_enemy_border(tc, true)
		# On a machine the mark stands at its hex's corner, clear of the machine; on the wall, in
		# the hex's middle.
		var on_unit := field.unit_by_id(w.prey) != null if w.prey != 0 else false
		_attack_mark(tc + (MapOrient.turn(Vector2(0.5, -0.55)) * HEX_SIZE if on_unit else Vector2.ZERO), _px(15.0), _px(1.0))
	if w.route.is_empty():
		return
	# Each later turn's stop, numbered from the second (the first is this turn's, its end lit).
	var stops := field.turn_ends(sq, w)
	for n in range(stops.size()):
		_turn_pip(center(w.route[stops[n]]), n + 2)


## A later turn's stop on a pack's way: its turn's number on a dark disc ringed in the violet,
## held at its size on screen at every zoom.
func _turn_pip(at: Vector2, n: int) -> void:
	_screen_space()
	var p := to_screen(at)
	var r := 10.0
	draw_circle(p, r + 2.0, ENEMY_EDGE)
	draw_circle(p, r, Palette.BG)
	draw_arc(p, r, 0.0, TAU, 20, Palette.ENEMY, 2.0)
	var font := Hud.display_bold()
	var t := str(n)
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, p + Vector2(-tw * 0.5, 5.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.INK)
	_map_space()


## A closed outline drawn as dashes that crawl round it: `offset` in dashes, dash and gap
## both `dash` screen pixels long.
func _crawl_poly(pts: PackedVector2Array, col: Color, dash: float, offset: float, edge: Color = Color(0, 0, 0, 0), phase: float = 0.0) -> void:
	var per := 0.0
	for i in range(pts.size()):
		per += pts[i].distance_to(pts[(i + 1) % pts.size()])
	var n := maxi(2, int(per / _px(dash)) & ~1)
	var step := per / n
	for pass_i in range(2 if edge.a > 0.0 else 1):
		var k := -2.0 + offset
		while k < n:
			var d0 := maxf(0.0, k * step)
			var d1 := minf(per, (k + 1.0) * step)
			if d1 > d0:
				_poly_segment(pts, d0, d1, edge if pass_i == 0 and edge.a > 0.0 else col, 5.0 if pass_i == 0 and edge.a > 0.0 else 2.5, phase)
			k += 2.0


## The stretch of a closed outline between distances `d0` and `d1` along it, `width` screen
## pixels wide. `col` at zero alpha means the intent field's colours, at `phase`.
func _poly_segment(pts: PackedVector2Array, d0: float, d1: float, col: Color, width: float = 2.5, phase: float = 0.0) -> void:
	var walked := 0.0
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var len := a.distance_to(b)
		var s0 := clampf(d0 - walked, 0.0, len)
		var s1 := clampf(d1 - walked, 0.0, len)
		if s1 > s0:
			if col.a == 0.0:
				_field_line(a.lerp(b, s0 / len), a.lerp(b, s1 / len), phase, _px(width))
			else:
				draw_line(a.lerp(b, s0 / len), a.lerp(b, s1 / len), col, _px(width))
		walked += len


## A dashed line from `a` to `b`, dash and gap both `dash` screen pixels long and the line
## `width`, the pattern shifted along by `offset` dashes so it can crawl.
func _dashed_line(a: Vector2, b: Vector2, col: Color, dash: float, offset: float = 0.0, phase: float = 0.0, width: float = 3.0) -> void:
	var n := maxi(1, int(a.distance_to(b) / _px(dash)))
	var k := -2.0 + fmod(offset, 2.0)
	while k < n:
		var t0 := clampf(k / n, 0.0, 1.0)
		var t1 := clampf((k + 1.0) / n, 0.0, 1.0)
		if t1 > t0:
			if col.a == 0.0:   # the intent field's colours
				_field_line(a.lerp(b, t0), a.lerp(b, t1), phase, _px(width))
			else:
				draw_line(a.lerp(b, t0), a.lerp(b, t1), col, _px(width))
		k += 2.0


## A hunted machine wears a tag hovering by it (Ryan, 25 October: not the orange target under
## it, "a tag hovering by the unit with the hunter's portrait (probably cropped) and some kind
## of target symbol"): one plate a hunter, up and left of the machine, clear of its gauges,
## each the hunter's map picture trimmed to what is drawn and a target turning beside it, in
## the enemy's register.
const HUNT_TAG := Vector2(66.0, 40.0)   # the picture at twice its pixels, the target beside it

func _hunted_tag(prey: Unit, hunters: Array) -> void:
	_screen_space()
	var right := to_screen(_unit_center(prey) + Vector2(-HEX_SIZE * 0.72, -HEX_SIZE * 0.95))   # the first plate's right edge, clear of a selected machine's gauges
	for k in range(hunters.size()):
		var sq: Unit = hunters[k]
		var rect := Rect2(right + Vector2(-HUNT_TAG.x - k * (HUNT_TAG.x + 4.0), -HUNT_TAG.y * 0.5), HUNT_TAG)
		draw_rect(rect.grow(2.0), Color(ENEMY_EDGE, 0.9), true)
		draw_rect(rect, Color(Palette.BG, 0.95), true)
		draw_rect(rect, Palette.ENEMY, false, 2.5)
		var face := Rect2(rect.position + Vector2(4.0, 4.0), Vector2(HUNT_TAG.y - 8.0, HUNT_TAG.y - 8.0))
		var tex := Sprites.map_foe(foe_sprite_id(sq))
		if tex != null:
			var used := Sprites.used_rect(tex)
			var s := maxf(1.0, floorf(face.size.y / maxf(used.size.x, used.size.y)))
			var sz := used.size * s
			draw_texture_rect_region(tex, Rect2((face.get_center() - sz * 0.5).floor(), sz), used)
		else:
			draw_string(Hud.mono(), face.position + Vector2(6.0, 17.0), sq.display_name.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.ENEMY)
		_attack_mark(Vector2(rect.end.x - 15.0, rect.get_center().y), 10.0)
		# A tick from the first plate toward the machine, so the tag reads as its.
		if k == 0:
			var tip := Vector2(rect.end.x + 6.0, rect.end.y + 6.0)
			draw_colored_polygon(PackedVector2Array([Vector2(rect.end.x - 10.0, rect.end.y), Vector2(rect.end.x, rect.end.y - 8.0), tip]), Palette.ENEMY)
	_map_space()


## A hunter wears a chip of its own (Ryan, 10 November: hunters "should have a chip that shows a
## mini portrait of their target, same as the hunted gets"): one plate up and right of the pack,
## the mirror of the hunted machine's, the attack mark and then the machine it comes for, a
## small picture of its own model (the machine's name's first letter while it has none).
func _hunter_chip(sq: Unit, prey: Unit) -> void:
	_screen_space()
	var left := to_screen(_unit_center(sq) + Vector2(HEX_SIZE * 0.5, -HEX_SIZE * 0.78))
	var rect := Rect2(left + Vector2(0.0, -HUNT_TAG.y * 0.5), HUNT_TAG)
	draw_rect(rect.grow(2.0), Color(ENEMY_EDGE, 0.9), true)
	draw_rect(rect, Color(Palette.BG, 0.95), true)
	draw_rect(rect, Palette.ENEMY, false, 2.5)
	_attack_mark(Vector2(rect.position.x + 15.0, rect.get_center().y), 10.0)
	var face := Rect2(Vector2(rect.end.x - HUNT_TAG.y + 4.0, rect.position.y + 4.0), Vector2(HUNT_TAG.y - 8.0, HUNT_TAG.y - 8.0))
	var tex := portrait_of(prey)
	draw_rect(face, Color(Palette.HUD, 0.16), true)   # the machine's own light behind it, so its outline reads on the plate
	if tex != null:
		draw_texture_rect(tex, face.grow(3.0), false, Color(2.0, 2.0, 2.0, 1.0))   # lifted: the little render is lit for a floor, not a chip
	else:
		draw_string(Hud.mono(), face.position + Vector2(8.0, 22.0), prey.display_name.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Palette.HUD)
	# A tick from the plate toward the pack, so the chip reads as its.
	draw_colored_polygon(PackedVector2Array([Vector2(rect.position.x + 10.0, rect.end.y), Vector2(rect.position.x, rect.end.y - 8.0), Vector2(rect.position.x - 6.0, rect.end.y + 6.0)]), Palette.ENEMY)
	_map_space()


## A machine's small picture for a chip: its own model, fitted as it is, seen from the front and
## rendered into a little viewport of its own, which holds it as a still; null headless and for a
## machine with no model. Made as the battle opens (_build_portraits).
var _portraits: Dictionary = {}   # machine id -> its MechView3D, or null
var _portrait_due: Dictionary = {}   # machine id -> the frame its still is taken by, -1 while the map is covered; only the portraits whose stills are yet to be taken

## A portrait is a still picture (Ryan, 4 December: "the portrait can be a still picture, its so
## small there's no reason it needs to move"): its rig never ticks, and its views render its first
## two frames and never again, so drawing it costs what any picture does. Its first render is
## already the picture it holds at rest, to the pixel (docs/measurements.md, 4 December), the
## machine's idle acts beginning two seconds in and a spinner held where it starts. Rendered every
## frame while drawn, the three tags up with the squad past the edge cost the Pixel 4 to 5 ms a
## frame (3 December).
func portrait_of(u: Unit) -> Texture2D:
	if u == null or _map3d == null:
		return null
	if not _portraits.has(u.id):
		var view: MechView3D = null
		var db := ContentDB.load_default()
		if MechView3D.has_model(MechView3D.model_for(u.chassis_id)):
			view = MechView3D.make(u.chassis_id, db.maker_of(u.chassis_id), "clean", "", MechView3D.YAW_FRONT, Vector2i(128, 128), false, u.paint, MechView3D.plan_for(u, db))   # a wreck's readout hex draws it near its own size (EntryReadout.HEX_SWATCH), the off-screen tag's face smaller
			view.process_mode = Node.PROCESS_MODE_DISABLED   # a still: its rig never ticks
			add_child(view)
		_portraits[u.id] = view
		if view != null:
			_take_portrait(u.id, not covered)
	var v: MechView3D = _portraits[u.id]
	return v.texture if v != null else null


## A portrait's still taken: its views render its next two frames (_settle_portraits), or, with the
## map covered, nothing until it is uncovered (_render_views).
func _take_portrait(uid: int, now: bool) -> void:
	var v: MechView3D = _portraits.get(uid, null)
	if v == null:
		_portrait_due.erase(uid)
		return
	v.set_update(SubViewport.UPDATE_ALWAYS if now else SubViewport.UPDATE_DISABLED)
	_portrait_due[uid] = Engine.get_process_frames() + 2 if now else -1


## Every machine's portrait and every wreck's, made with the map as the battle opens, so a
## portrait's first showing (an off-screen tag, the readout's picture, a hunter's chip) never
## stalls play: one takes 125 to 520 ms to build on the desk (its model instanced, welded, rigged,
## kitted and framed), and the three made in one frame as the first pan put the squad past the
## edge held the Pixel's frame for 637 ms (3 December). Each takes its still in its first two
## frames, so a battle's frames cost what they did before it was made.
func _build_portraits() -> void:
	for u in field.mechs() + field.wrecks:
		portrait_of(u)


## The portraits whose stills were taken, rendering no more (portrait_of).
func _settle_portraits() -> void:
	var now := Engine.get_process_frames()
	for uid in _portrait_due.keys():
		var due := int(_portrait_due[uid])
		if due >= 0 and now >= due:
			var v: MechView3D = _portraits.get(uid, null)
			if v != null:
				v.set_update(SubViewport.UPDATE_DISABLED)
			_portrait_due.erase(uid)


## A selected machine's shield and hull as two gauges floating over its hex.
func _unit_gauges(u: Unit) -> void:
	_screen_space()
	var c := to_screen(_unit_center(u) + Vector2(0.0, -HEX_SIZE * 1.05))
	var w := HEX_SIZE * 1.3   # a hex's width at zoom 1, held at every zoom
	var r := Rect2(c.x - w * 0.5, c.y - 12.0, w, 6.0)
	for pair in [[u.hull, u.hull_max, Palette.HULL]]:   # the hull alone: the shield is the fight's (the long wall brief 7.5)
		draw_rect(r.grow(1.5), Color(Palette.BG, 0.9))
		draw_rect(r, Color(pair[2], 0.25))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(pair[0]) / maxf(1.0, float(pair[1])), 0.0, 1.0), r.size.y)), pair[2])
		Hud.ticks(self, r, int(pair[0]), int(pair[1]), pair[2])   # its scale, as every gauge wears it
		r.position.y += 9.0
	_map_space()


## The packs a selected machine could be ordered onto, lit in the engage red: one its reach or
## its range from where it stands touches, and one the engine lets it be ordered onto now
## (Battle.can_order as `may_fight`, called with the machine and the pack: never a sealed boss, and
## a caught machine its catch's hunters alone, while any other may be ordered onto any pack behind
## the catch; the audit of 1 December found the light ignoring the engine). Every pack the reach
## touches when `may_fight` is unset.
static func engage_candidates(f: Battlefield, m: Unit, reach: Dictionary, may_fight_now: Callable) -> Array:
	var out: Array = []
	for sq in f.packs():
		var hit := false
		for x in sq.hexes():
			hit = hit or reach.has(x) or Hex.distance(x, m.pos) <= m.attack_range
		if hit and (not may_fight_now.is_valid() or bool(may_fight_now.call(m, sq))):
			out.append(sq)
	return out


## The edge of a region of hexes over the map (a machine's reach): each edge whose far side is
## outside the region, on a dark track so it reads on any ground, drawn as the machine's own
## target lock is: dashes in the display's light and the light at half, crawling along it (Ryan,
## 10 November: "Unit moverange border should be the animated one, not static"). Corner i to i+1
## faces DIRECTIONS[(6 - i) % 6] in either view (the flat-top corners are the pointy ones turned).
func _region_outline(region: Dictionary, col: Color, width: float, toward: Color = Color.WHITE) -> void:
	var bright := col.lerp(toward, 0.25 + 0.25 * sin(_ring_t * 1.6))   # a red passes itself: lightened toward white it would take blue (CLAUDE.md, the colours)
	var crawl := fmod(_ring_t * 1.5, 2.0)
	# Every edge with none of the region past it, then three draws for them all, each over the
	# last as before: the dark under-stroke, the light line, the dashes crawling along it. It
	# was three or more draws an edge, and the move range cost the map more than any other
	# overlay (3 December, tools/perf_probe.gd). A dash is the light line's own colour at full
	# strength, so the dashes laid after every line rather than after each look the same.
	var edges := PackedVector2Array()
	for h in region.keys():
		var nb := Hex.neighbors(h)
		var pts := MapOrient.corners(center(h), HEX_SIZE - _px(2.0))
		for i in range(6):
			if not region.has(nb[(6 - i) % 6]):
				edges.append(pts[i])
				edges.append(pts[(i + 1) % 6])
	if edges.is_empty():
		return
	var dashes := PackedVector2Array()   # as _dashed_line lays them
	var dash := _px(HEX_SIZE * 0.2)
	for e in range(0, edges.size(), 2):
		var a := edges[e]
		var b := edges[e + 1]
		var n := maxi(1, int(a.distance_to(b) / dash))
		var k := -2.0 + crawl
		while k < n:
			var t0 := clampf(k / n, 0.0, 1.0)
			var t1 := clampf((k + 1.0) / n, 0.0, 1.0)
			if t1 > t0:
				dashes.append(a.lerp(b, t0))
				dashes.append(a.lerp(b, t1))
			k += 2.0
	draw_multiline(edges, Color(Palette.BG, 0.7), _px(width + 3.0))
	draw_multiline(edges, Color(bright, 0.5), _px(width))
	if not dashes.is_empty():
		draw_multiline(dashes, bright, _px(width))


## Hexes filled in one draw, their corners six at a time (MapOrient.corners), where each was a
## polygon of its own, triangulated and given its own buffer every frame. They never overlap
## (each is inset from its neighbours), so the fill is the same.
func _hex_fill(corners: PackedVector2Array, col: Color) -> void:
	var idx := PackedInt32Array()
	for k in range(0, corners.size(), 6):
		for i in range(1, 5):
			idx.append(k)
			idx.append(k + i)
			idx.append(k + i + 1)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, corners, PackedColorArray([col]))


## The contact being looked at in the contact panel: its hexes, so the others dim.
## Zoom to `z` and centre a map point, for the contact panel's look at a fight.
func focus_on(p: Vector2, z: float) -> void:
	zoom = clampf(z, zoom_min(), ZOOM_MAX)
	scroll_x = size.x * 0.5 - p.x * zoom
	scroll_y = size.y * 0.5 - p.y * zoom
	_clamp_scroll()
	_redraw()   # the dive into a fight calls this from a tween every frame (_glide's note)



## The frame's left and right lines in map pixels: the field plus a little, and the line
## the side blur begins at.
func _frame_x() -> Vector2:
	# Close on the play area, so the blur runs on outside it (Ryan, 23 September). With the wall
	# at the left the field's sides are the wall's ends, up and down the screen, and the
	# compositor's side blur reads across: none there (a first cut, judged on the phone).
	if MapOrient.wall_left:
		return Vector2(-1.0e7, 1.0e7)
	var r := _hex_bounds(field.map.all_hexes())
	return Vector2(_origin.x + r.position.x - HEX_SIZE * 0.22, _origin.x + r.end.x + HEX_SIZE * 0.22)


const MOVE_SECONDS_PER_HEX := 0.22   # the packs' step: the fastest anything moves (Ryan, 22 September); they are pictures with nothing to show
## A machine's step at full speed, seconds a hex, by its move in hexes (Ryan, 5 October: the
## walkers plod better at the third pass's pace, but the moves of 2 and 3 want to be slower and
## 4 and 5 faster, so the pace is a table rather than one step slowed in proportion; keyed by
## hexes since 28 October, every machine at the pace it had). Between the keys it runs
## straight; past the ends it holds.
const MECH_PACE := {1: 2.8, 2: 1.9, 3: 1.25, 4: 0.55, 5: 0.42, 6: 0.36}
static var pace := 1.0               # the player's setting: seconds per hex are divided by it
const MOVE_REF_SPEED := 5.0          # the packs' reference, in hexes: a pack this quick takes MOVE_SECONDS_PER_HEX a hex, slower ones slower


## Seconds a hex at full speed for a machine of move `move` (MECH_PACE).
static func mech_seconds_per_hex(move: float) -> float:
	var keys: Array = MECH_PACE.keys()
	keys.sort()
	if move <= float(keys[0]):
		return float(MECH_PACE[keys[0]])
	for i in range(1, keys.size()):
		if move <= float(keys[i]):
			var a := float(keys[i - 1])
			var b := float(keys[i])
			return lerpf(float(MECH_PACE[keys[i - 1]]), float(MECH_PACE[keys[i]]), (move - a) / (b - a))
	return float(MECH_PACE[keys[keys.size() - 1]])
var _anim: Dictionary = {}      # unit id -> {path, t, curve: MovePath, hex: the step reached}
var _anim_queue: Array = []     # [[moves], ...] phases still to play: mechs, then packs
var _anim_done: Callable = Callable()
var _blocking := true   # what plays holds the player's hands (is_blocking)


## The plan as phases to play (Ryan, 25 October: the planned moves animate on ENGAGE or END
## TURN, and the fight opens once they have): every piece in the first phase it may play in,
## after its own machine's earlier piece (a rider's included) and after any piece that left a
## hex it walks into or sets a rider down on, since it was planned into the room that move
## made. A machine's legs run on through their waypoints as one move (Ryan, 3 December:
## "waypoints shouldn't stop the movement. Should be continuous to the final destination"): a
## leg joins the move of its machine's leg before it when every other machine's piece it waits
## on plays in an earlier phase, so it is out of the way before the move sets off, and neither
## leg carries a rider. A leg that waits on a move playing beside its machine's, or follows a
## carry, still starts from its waypoint once that phase has played. Each move in play_phases'
## form, with where it leaves its machine and its riders.
static func plan_phases(pieces: Array) -> Array:
	var wave_of: Array[int] = []
	var phases: Array = []
	var open := {}   # unit id -> [phase, index in it, piece] of the rider-free move its latest leg is in
	for k in range(pieces.size()):
		var p: Dictionary = pieces[k]
		var mine := _piece_units(p)
		var enters := {}
		for h in p["path"]:
			enters[h] = true
		for r in p["riders"]:
			enters[r[3]] = true
		var w := 0
		var w_room := 0     # the phase the other machines' pieces alone would hold it to
		var latest := -1    # the last piece before it that moved one of its machines
		for j in range(k):
			var q: Dictionary = pieces[j]
			var room := enters.has(q["from"])
			for r in q["riders"]:
				room = room or enters.has(r[1])
			var shared := false
			for uid in _piece_units(q):
				shared = shared or mine.has(uid)
			if shared:
				latest = j
			if room or shared:
				w = maxi(w, wave_of[j] + 1)
			if room and not shared:
				w_room = maxi(w_room, wave_of[j] + 1)
		var me := int(p["unit"])
		var join: Array = open.get(me, [])
		if (p["riders"] as Array).is_empty() and not (p["path"] as Array).is_empty() and not join.is_empty() \
				and int(join[2]) == latest and w_room <= int(join[0]):
			var mv: Array = phases[int(join[0])][int(join[1])]
			(mv[1] as Array).append_array(p["path"])
			mv[3] = [(p["path"] as Array)[(p["path"] as Array).size() - 1], p["to_facing"]]
			wave_of.append(int(join[0]))
			open[me] = [join[0], join[1], k]
			continue
		wave_of.append(w)
		while phases.size() <= w:
			phases.append([])
		var path: Array = [p["from"]]
		path.append_array(p["path"])
		var riders: Array = []
		var rider_lands := {}
		for r in p["riders"]:
			riders.append([r[0], r[1]])
			rider_lands[r[0]] = [r[3], r[2]]
		phases[w].append([p["unit"], path, riders, [path[path.size() - 1], p["to_facing"]], rider_lands])
		if riders.is_empty():
			open[me] = [w, (phases[w] as Array).size() - 1, k]
		else:
			open.erase(me)
	return phases


## A move's hexes cut where it turns straight back (a hex followed by the one it came from: a
## waypoint that sends the machine back the way it came), each cut a run of its own: the machine
## comes to rest there and turns round before it sets off again (MovePath.hold_start), where it
## takes every other corner of its route at speed. One run for a move that never turns back.
static func runs_of(path: Array) -> Array:
	var out: Array = []
	var run: Array = []
	for i in range(path.size()):
		run.append(path[i])
		if i > 0 and i + 1 < path.size() and path[i + 1] == path[i - 1]:
			out.append(run)
			run = [path[i]]
	out.append(run)
	return out


static func _piece_units(p: Dictionary) -> Dictionary:
	var out := {int(p["unit"]): true}
	for r in p["riders"]:
		out[int(r[0])] = true
	return out


func is_playing() -> bool:
	return not _anim.is_empty() or not _anim_queue.is_empty() or _cut_tween != null


## Whether what plays holds the player's hands (a fight's moves, the enemy's turn); a machine's
## own executed move never does (Ryan, 24 November: "I should not have to wait for a movement
## animation on the map to complete before being able to interact with anything. Should just
## happen asynchronously").
func is_blocking() -> bool:
	return _cut_tween != null or (_blocking and (not _anim.is_empty() or not _anim_queue.is_empty()))


## Play phases of moves one after another, then `done`: each phase a list of moves played
## together, [unit id, Array of hexes from start to end, riders], a move's riders
## [[rider id, the hex it rode from, ...], ...]. A move may carry where it leaves its unit
## standing, [..., riders, [end hex, facing], {rider id: [hex, facing]}], so a planned machine
## with more of its plan still to play stands there between its pieces (`shown`).
## Called while moves still play, it joins them rather than cutting them short: its first phase
## sets off at once beside what is moving (a unit already moving waits a phase), the rest line up
## phase by phase with what is queued, and `done` runs once everything has played, after the
## earlier `done`. `blocking` false plays it under the player's hands (is_blocking).
func play_phases(phases: Array, done: Callable, blocking: bool = true) -> void:
	if is_playing() and _cut_tween == null:
		_blocking = _blocking or blocking
		var before := _anim_done
		_anim_done = func() -> void:
			if before.is_valid():
				before.call()
			if done.is_valid():
				done.call()
		var rest: Array = phases.duplicate()
		if not rest.is_empty() and not _anim.is_empty():
			var now: Array = []
			var later: Array = []
			for mv in rest[0]:
				(later if _anim.has(mv[0]) else now).append(mv)
			_start_moves(now)
			rest[0] = later
		for k in range(rest.size()):
			while _anim_queue.size() <= k:
				_anim_queue.append([])
			(_anim_queue[k] as Array).append_array(rest[k])
		queue_redraw()
		return
	_blocking = blocking
	_anim_queue = phases.duplicate()
	_anim_done = done
	# Everyone who will move starts where they were, this frame, so nobody blinks to the
	# end and rewinds (Ryan, 22 September); the packs wait there while the mechs play. A unit
	# that moves in more than one phase starts where its first move does, and a planned
	# machine stands where its plan starts already (`shown`).
	for moves in _anim_queue:
		for mv in moves:
			var path: Array = mv[1]
			if path.size() >= 2 and not _anim_px.has(mv[0]) and not shown.has(mv[0]):
				var px: Vector2 = MapOrient.to_pixel(path[0], HEX_SIZE)
				_anim_px[mv[0]] = px
				if _map3d != null:
					_map3d.set_anim(mv[0], px, Vector2.ZERO)
			for rd in (mv[2] if mv.size() >= 3 else []):
				if _anim_px.has(rd[0]) or shown.has(rd[0]):
					continue
				var rpx: Vector2 = MapOrient.to_pixel(rd[1], HEX_SIZE)
				_anim_px[rd[0]] = rpx
				if _map3d != null:
					_map3d.set_anim(rd[0], rpx, Vector2.ZERO)
	_next_anim_phase()


func _next_anim_phase() -> void:
	_anim.clear()
	while not _anim_queue.is_empty() and _anim.is_empty():
		_start_moves(_anim_queue.pop_front())
	if _anim.is_empty():
		for uid in _anim_px.keys():
			if _map3d != null:
				_map3d.clear_anim(uid)
		_anim_px.clear()
		shown.clear()   # every plan has played: each machine stands where the battle has it
		var cb := _anim_done
		_anim_done = Callable()
		if cb.is_valid():
			cb.call()
	queue_redraw()


## Stop a unit's move where it is, and any queued for it, so it stands where the battle has it
## (an UNDO taking back a move still playing); its riders' with it.
func stop_unit(uid: int) -> void:
	var ids: Array = [uid]
	if _anim.has(uid):
		for rd in _anim[uid]["riders"]:
			ids.append(rd[0])
		_anim.erase(uid)
	for k in range(_anim_queue.size()):
		_anim_queue[k] = (_anim_queue[k] as Array).filter(func(mv: Array) -> bool: return int(mv[0]) != uid)
	for id in ids:
		_anim_px.erase(id)
		shown.erase(id)
		if _map3d != null:
			_map3d.clear_anim(id)
	if _anim.is_empty():
		_next_anim_phase()
	queue_redraw()


## Set `moves` (play_phases' form) off now, each from where its path starts: its first run
## (runs_of), the rest following on as each ends.
func _start_moves(moves: Array) -> void:
	for mv in moves:
		if (mv[1] as Array).size() >= 2:
			var riders: Array = []
			for rd in (mv[2] if mv.size() >= 3 else []):
				riders.append([rd[0], MapOrient.to_pixel(rd[1], HEX_SIZE) - MapOrient.to_pixel(mv[1][0], HEX_SIZE)])
			var runs := runs_of(mv[1])
			_anim[mv[0]] = {"path": runs[0], "rest": runs.slice(1), "t": 0.0, "curve": _curve_for(mv[0], runs[0]), "hex": 0, "riders": riders,
				"lands": mv[3] if mv.size() >= 4 else [], "rider_lands": mv[4] if mv.size() >= 5 else {}}
			# On its way: the animation has it now, from where it stood.
			shown.erase(mv[0])
			var start_px: Vector2 = MapOrient.to_pixel(mv[1][0], HEX_SIZE)
			_anim_px[mv[0]] = start_px
			if _map3d != null:
				_map3d.set_anim(mv[0], start_px, Vector2.ZERO)
			for rd in riders:
				shown.erase(rd[0])
				_anim_px[rd[0]] = start_px + (rd[1] as Vector2)
				if _map3d != null:
					_map3d.set_anim(rd[0], start_px + (rd[1] as Vector2), Vector2.ZERO)


## A move as a curve with a speed along it (MovePath). A machine takes its own step, its
## acceleration and its cornering from its rig sidecar through the 3D map; the packs keep the old straight
## hex-to-hex lines at their fixed step. Slower units move slower either way.
func _curve_for(uid: int, path: Array) -> MovePath:
	var u := field.unit_by_id(uid)
	var centres: Array = path.map(func(h): return MapOrient.to_pixel(h, HEX_SIZE))
	var step_px := MapOrient.to_pixel(Vector2i(0, 0), HEX_SIZE).distance_to(MapOrient.to_pixel(Hex.DIRECTIONS[0], HEX_SIZE))
	var slow := maxf(1.0, MOVE_REF_SPEED / maxf(1.0, float(u.movespeed if u != null else MOVE_REF_SPEED)))
	if u != null and u.is_player():
		var mv: Dictionary = _map3d.motion_of(uid) if _map3d != null else {}
		var top := step_px / mech_seconds_per_hex(float(u.movespeed))
		var mp := MovePath.build(centres, top, float(mv.get("accel", MovePath.ACCEL_DEFAULT)), true, float(mv.get("decel", -1.0)), float(mv.get("turn", 0.0)))
		if _map3d != null and centres.size() >= 2:
			mp.hold_start(_map3d.setoff_seconds(uid, (centres[1] as Vector2) - (centres[0] as Vector2)))   # it turns onto its way first (the twentieth notes)
		return mp
	return MovePath.build(centres, step_px / (MOVE_SECONDS_PER_HEX * slow), 0.001, false)


func _advance_anim(delta: float) -> void:
	var finished: Array = []
	for uid in _anim.keys():
		var a: Dictionary = _anim[uid]
		var curve: MovePath = a["curve"]
		a["t"] += delta * pace
		if a["t"] >= curve.duration:
			var rest: Array = a.get("rest", [])
			if rest.is_empty():
				finished.append(uid)
				continue
			# Where its route turns straight back: at rest here, it turns round and sets off on the
			# next run as any move sets off (its hold_start), its last run's headings forgotten.
			a["path"] = rest.pop_front()
			a["t"] = 0.0
			a["hex"] = 0
			if _map3d != null:
				_map3d.clear_anim(uid)   # set again below, this frame
			curve = _curve_for(uid, a["path"])
			a["curve"] = curve
		var here: Array = curve.at(a["t"])
		var step_px := MapOrient.to_pixel(Vector2i(0, 0), HEX_SIZE).distance_to(MapOrient.to_pixel(Hex.DIRECTIONS[0], HEX_SIZE))
		var hex := int(floor(float(here[3]) / step_px + 0.5))
		if hex != int(a["hex"]):
			a["hex"] = hex
			if field.unit_by_id(uid) != null and field.unit_by_id(uid).is_player():
				Sound.play(Sound.step_for(field.unit_by_id(uid).traits), 0.0, 0.1)   # a footfall a hex by the way it moves (quiet by its file); the packs are pictures and make none
		var px: Vector2 = here[0]
		_anim_px[uid] = px
		var left_px := curve.length() - float(here[3])   # the travel still to go, which a machine's landing lands on (MechRig.drive)
		if _map3d != null:
			var t := float(a["t"])
			var over := float(_map3d.motion_of(uid).get("oversteer", 0.0))   # a drifter looks further ahead, over a longer stretch (Map3D.oversteer_ease)
			var w := Map3D.oversteer_window(over) * 0.5
			var ah := Map3D.oversteer_ahead(over)
			var tp := Map3D.oversteer_ease(over)   # its stretch tapered, the middle counting most (the fourteenth notes)
			_map3d.set_anim(uid, px, here[1], curve.chord_tapered(t + ah, w, tp), curve.chord_tapered(t, w, tp), left_px, [curve, t])
		# Its riders ride the same curve at their offsets, facing its way.
		for rd in a.get("riders", []):
			var rpx: Vector2 = px + (rd[1] as Vector2)
			_anim_px[rd[0]] = rpx
			if _map3d != null:
				_map3d.set_anim(rd[0], rpx, here[1], Vector2.ZERO, Vector2.ZERO, left_px)
	for uid in finished:
		# A planned machine stands where this piece left it while the rest of its plan waits.
		var lands: Array = (_anim[uid] as Dictionary).get("lands", [])
		if lands.size() >= 2:
			shown[uid] = lands
		var rider_lands: Dictionary = (_anim[uid] as Dictionary).get("rider_lands", {})
		for rd in (_anim[uid] as Dictionary).get("riders", []):
			_anim_px.erase(rd[0])
			if rider_lands.has(rd[0]):
				shown[rd[0]] = rider_lands[rd[0]]
			if _map3d != null:
				_map3d.clear_anim(rd[0])
		_anim.erase(uid)
		_anim_px.erase(uid)
		if _map3d != null:
			_map3d.clear_anim(uid)
	if _anim.is_empty() and not _anim_queue.is_empty() or (_anim.is_empty() and _anim_done.is_valid()):
		_next_anim_phase()


var _anim_px: Dictionary = {}   # unit id -> map pixel offset from hex (0,0) while moving
## The packs held where they stood as the enemy's turn was taken, unit id -> map pixel offset from
## hex (0,0), until the round's view plays their walks (hold_walks): the field has them at their
## walks' ends already, and they must not blink there and rewind while the machines' plan and the
## glide out play first.
var _held_px: Dictionary = {}


## Hold every pack that will walk where its walk starts (`pack_moves`, play_phases' moves), until
## play_round plays them.
func hold_walks(pack_moves: Array) -> void:
	_held_px = {}
	for mv in pack_moves:
		if (mv[1] as Array).size() >= 2:
			_held_px[mv[0]] = MapOrient.to_pixel(mv[1][0], HEX_SIZE)
	queue_redraw()


func _unit_center(u: Unit) -> Vector2:
	if _anim_px.has(u.id) or _held_px.has(u.id):
		var px: Vector2 = _anim_px[u.id] if _anim_px.has(u.id) else _held_px[u.id]
		var under := MapOrient.from_pixel(px, HEX_SIZE)
		return _origin + px + Vector2(0, -_lift_along(px, under))
	return center(shown_hex(u))


## A moving token's lift: its hex's, eased toward the nearest neighbour's across the middle of
## their shared edge, so it climbs onto a rise or down a bank rather than stepping (`px` from hex
## (0, 0), `under` its hex).
func _lift_along(px: Vector2, under: Vector2i) -> float:
	var here := MapOrient.to_pixel(under, HEX_SIZE)
	var near := under
	var best := INF
	for n in Hex.neighbors(under):
		var d := px.distance_to(MapOrient.to_pixel(n, HEX_SIZE))
		if d < best:
			best = d
			near = n
	var across := (best - px.distance_to(here)) / (HEX_SIZE * sqrt(3.0))   # 1 at the hex's middle, 0 at the edge
	return lerpf(_lift_at(near), _lift_at(under), smoothstep(-0.3, 0.3, across))


func _draw_unit(u: Unit) -> void:
	if _spawn_hidden.has(u.id):
		return   # its arrival waits to be played (hold_spawn)
	var born := 1.0   # how far a pack arriving has come up, 0 to 1
	if _spawn_born.has(u.id):
		var age: float = _ring_t - float(_spawn_born[u.id])
		if age < TEAR_OPEN_SECONDS:
			_tear_opening(MapOrient.from_pixel(_anim_px[u.id], HEX_SIZE) if _anim_px.has(u.id) else (MapOrient.from_pixel(_held_px[u.id], HEX_SIZE) if _held_px.has(u.id) else u.pos), _unit_center(u), age)   # the burst it comes out of, a tear's own, on the hex it is drawn on
			born = clampf(age / 0.5, 0.0, 1.0)
	var hud := Palette.HUD
	if u.is_multi_hex():
		for h in u.hexes():
			draw_colored_polygon(MapOrient.corners(center(h), HEX_SIZE - 6.0), Color("4a2e66"))
	var c := _unit_center(u)
	var tex: Texture2D = null if u.is_player() else foe_picture(u)
	if _map3d != null and u.is_player() and not u.is_static():
		pass   # a mech is geometry in the 3D viewport; the gauge below stays
	elif tex != null:
		# A foe is a flat picture on the screen, never an object in the scene: no shadow, no
		# base, no lighting. It is the other world showing through (decided 19 September).
		# A small foe draws a little larger than its pixels, so it holds its own beside a mech; the
		# boss far larger (sprite_size).
		var ts := sprite_size(u, tex)
		draw_texture_rect(tex, Rect2((c - Vector2(ts.x * 0.5, ts.y - SPRITE_FEET)).floor(), ts), false, Color(1, 1, 1, born))   # its feet SPRITE_FEET below the hex's centre: a little lower toward the centre (Ryan, 29 September)
	elif u.is_player():
		draw_circle(c, 17.0, Palette.BG)
		draw_circle(c, 14.0, Palette.INK)
		var d: Vector2 = MapOrient.to_pixel(Hex.DIRECTIONS[u.facing], 1.0).normalized()
		draw_line(c, c + d * 22.0, Palette.SELECT, 3.0)
	else:
		var r := 20.0 if u.is_multi_hex() else 14.0
		var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(diamond, Palette.ENEMY)
		if u.is_multi_hex():
			# A boss is the big diamond with a second, inset outline: shape and size, not a colour.
			var inner := PackedVector2Array([c + Vector2(0, -r + 6.0), c + Vector2(r - 6.0, 0), c + Vector2(0, r - 6.0), c + Vector2(-r + 6.0, 0)])
			Hud.stroke_poly(self, inner, Palette.BG, 2.0)
		draw_string(Hud.mono(), c + Vector2(-5.0, 5.0), u.display_name.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.BG)
	# No gauge over a mech: shield and hull read in the docked readout when it is tapped
	# (Ryan, 21 September), where the contrast is under control.
	# A pack wears its threat as bare chevrons over its picture's top right and no count (Ryan, 10
	# November: "Remove the unit count tag, its no longer needed"; 4 December: "No box. Put the chips
	# above the sprite, top-right"), and the warning centred on its picture when it attacks from
	# where it stands ("I meant put the warning icon centered on the Sprite"): drawn with the
	# picture, so what stands in front of the pack covers them all.
	if u.is_enemy() and u.strength > 0:
		if _warn_over.has(u.id):
			_warning(_drawing_rect(u, tex).get_center(), _px(HEX_SIZE * (0.40 + 0.06 * _blink())), _px(3.0), true)
		_screen_space()
		Hud.threat_pips(self, pips_corner(u, tex), u.squad, PIP_R, ENEMY_EDGE, u.is_elite())
		_map_space()


## How big a foe's picture draws on the map at zoom 1: a pack's a little larger than its pixels,
## so it holds its own beside a machine; the boss's far larger, its frame BOSS_SPRITE_H tall (Ryan,
## 9 November: "enemy bosses need bigger map sprites. They disappear right now, they should be very
## big and ominous"), so the thing the battle is about towers over its ground and the rift's. The
## boss's picture is drawn for that size (foe_picture: a 48-pixel frame, so a texel of it is about
## a pack's token's), never its token enlarged.
const SPRITE_FEET := 22.0      # a picture's feet below its hex's centre
const BOSS_SPRITE_H := 104.0   # the boss's picture's frame on the map: 2.17 pixels a texel of its 48, a pack's token at 2.6 (128 until 4 December: Ryan, 2 December, "Boss is a bit too large")

static func sprite_size(u: Unit, tex: Texture2D) -> Vector2:
	if tex == null:
		return Vector2(40, 40)
	var ts := tex.get_size()
	if u != null and u.is_boss:
		return ts * (BOSS_SPRITE_H / maxf(1.0, maxf(ts.x, ts.y)))
	return ts * SPRITE_SCALE * (1.3 if u != null and u.is_enemy() and not u.is_multi_hex() else 1.0)


## The pack's threat rating (the long wall brief 7.3; Ryan, 6 November: "The one thing we should do
## is show the threat rating of a formation on the map. For how many units it's intended for"):
## bare chevrons, one a machine the pack is intended for, an elite's one large chevron of its own,
## and no number (Hud.threat_pips; 4 December: "No box. Put the chips above the sprite, top-right"),
## their bottom right PIP_LIFT over the top right of the drawing itself, past its frame's empty
## margin, holding their size at every zoom. The one hint on the map: nothing says how to beat a
## pack (his word, 6 November). A first cut for his eye.
const PIP_R := 7.0          # a chevron's half width on the screen (the chip's pips were 4 with an edge of 1.5)
const PIP_LIFT := 3.0       # the chevrons' gap over the drawing
const TAG_PIP_R := 5.0      # the chevrons on an off-screen pack's tag

## Where a pack's chevrons hang from, on the screen (the lower right of their rect, Hud.threat_pips):
## centred on the top right of its drawing, PIP_LIFT over it, so they hold that corner at every zoom
## while the picture under them grows and shrinks (Ryan, 5 December: with their right edge on the
## corner they crept over the picture as the map zoomed out).
func pips_corner(u: Unit, tex: Texture2D) -> Vector2:
	var d := _drawing_rect(u, tex)
	var half := Hud.threat_pips(null, Vector2.ZERO, u.squad, PIP_R, ENEMY_EDGE, u.is_elite()).size.x * 0.5
	return to_screen(Vector2(d.end.x, d.position.y)) + Vector2(half, -PIP_LIFT)


## The part of a foe's picture that is drawn, in the map's space: its frame (sprite_size), its feet
## SPRITE_FEET below its hex's centre, less the frame's empty margin; with no picture, the diamond
## drawn in its place.
func _drawing_rect(u: Unit, tex: Texture2D) -> Rect2:
	var c := _unit_center(u)
	if tex == null:
		var r := 20.0 if u.is_multi_hex() else 14.0
		return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var ts := sprite_size(u, tex)
	var used := Sprites.used_rect(tex)
	var k := ts / tex.get_size()
	return Rect2(c - Vector2(ts.x * 0.5, ts.y - SPRITE_FEET) + used.position * k, used.size * k)


## How far the selector's corner marks stand out from their rect now, in unscaled pixels: they
## breathe in and out continuously (Ryan, 2 December), MARK_BREATH_PX at the widest.
const MARK_BREATH_PX := 4.0
const MARK_BREATH_HZ := 0.9

func mark_breath() -> float:
	return MARK_BREATH_PX * (0.5 + 0.5 * sin(_ring_t * TAU * MARK_BREATH_HZ))


## A refusal's flash (Ryan, 2 December: "Red text, with a red box around it but no background, so
## it's fairly subtle, that flashes briefly above the invalid selection"): red words in a red
## outline, no fill, over the hex `h` for FLASH_SECONDS, drifting up and fading out over its last
## part. The words are the screen's (templates). Several may show at once; each goes as it fades.
const FLASH_SECONDS := 1.4
const FLASH_HOLD := 0.55            # the share of its time it stands whole before fading
var _flashes: Array = []             # {"hex": Vector2i, "text": String, "born": the clock at the flash}

func flash(h: Vector2i, text: String) -> void:
	_flashes.append({"hex": h, "text": text, "born": _ring_t})
	queue_redraw()


func _draw_flashes() -> void:
	if _flashes.is_empty():
		return
	var keep: Array = []
	for f in _flashes:
		var age: float = _ring_t - float(f["born"])
		if age >= FLASH_SECONDS:
			continue
		keep.append(f)
		var a := 1.0 if age < FLASH_SECONDS * FLASH_HOLD else 1.0 - (age - FLASH_SECONDS * FLASH_HOLD) / (FLASH_SECONDS * (1.0 - FLASH_HOLD))
		var text: String = f["text"]
		var w := Hud.mono().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
		var at := to_screen(center(f["hex"]) + Vector2(0.0, -HEX_SIZE * 1.35)) + Vector2(0.0, -10.0 * age)
		var rect := _plaque_rect(at, Vector2(w, 20.0))
		var col := Color(Palette.ENGAGE, a)
		draw_rect(rect, col, false, 2.0)
		draw_string(Hud.mono(), rect.position + Vector2(6.0, 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
	_flashes = keep


# ---------------------------------------------------------------- gestures

func _gui_input(event: InputEvent) -> void:
	if _cut_tween != null:
		# Nothing is taken while a cutscene plays, and nothing skips it (Ryan, 10 November: "I
		# feel like I glitched one out by tapping, we should remove interactions while they run").
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragged = false
			_holding = false
			_press_pos = event.position
			_last_pos = event.position
			_press_at = Time.get_ticks_msec() / 1000.0
			# A press on one of the player's machines may become a route drawn from it.
			_press_unit = null
			if route_drawing and field != null and _tag_at(event.position) == null:
				var pu := unit_at_shown(hex_at(event.position))
				if pu != null and pu.is_player() and not pu.is_static():
					_press_unit = pu
		else:
			if _route_drag != null:
				_route_drag = null
				route_drag_ended.emit(true)
			elif _pressed and not _dragged and not _holding and field != null:
				if _tag_at(event.position) == null:   # the edge tags only inform; no jump (Ryan, 21 September)
					var h := hex_at(event.position)
					if field.map.has(h):
						hex_tapped.emit(h)
			_pressed = false
			_holding = false
			_press_unit = null
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(event.position, 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
		accept_event()
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, event.factor)   # a trackpad's pinch
		accept_event()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		# The pinch, from the fingers themselves: the same on Android and in a browser
		# (the web never sends a magnify gesture). The first finger also arrives as the
		# mouse; while two are down it neither scrolls nor taps.
		if event is InputEventScreenTouch and not event.pressed:
			_touches.erase(event.index)
		else:
			_touches[event.index] = event.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1])
			var mid: Vector2 = ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
			if not _pinching:
				_pinching = true
				_pressed = false
				_holding = false
				_press_unit = null
				if _route_drag != null:   # a second finger cancels the draft rather than zooming it
					_route_drag = null
					route_drag_ended.emit(false)
			elif _pinch_d > 1.0:
				zoom_at(mid, d / _pinch_d)
			_pinch_d = d
		elif _pinching and _touches.size() < 2:
			_pinching = false
			_pressed = false
		if _touches.size() >= 2 or _pinching:
			accept_event()
	elif event is InputEventMouseMotion and _pressed and not _pinching:
		if _holding:
			accept_event()   # a hold stays a hold: what it opened has the finger
			return
		if not _dragged and event.position.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragged = true
			if _press_unit != null:
				# Not a scroll: a route drawn from the machine under the finger.
				_route_drag = _press_unit
				_draft_hex = _route_drag.pos
				route_drag_started.emit(_route_drag)
		if _dragged and _route_drag != null:
			var h := hex_at(event.position)
			if h != _draft_hex and field.map.has(h):
				_draft_hex = h
				route_drag_to.emit(h)
			_redraw()
		elif _dragged:
			scroll_x += event.position.x - _last_pos.x
			scroll_y += event.position.y - _last_pos.y
			_clamp_scroll()
			_last_pos = event.position
			_redraw()
		accept_event()


func _process(delta: float) -> void:
	_ring_t += delta
	if not _anim.is_empty():
		_advance_anim(delta)
	if not _portrait_due.is_empty():
		_settle_portraits()
	if _map3d != null or not _flashes.is_empty() or not _strike_marks.is_empty() or selected != null or (field != null and field.map.has(inspected)):
		queue_redraw()   # the scene is alive under the overlays; a flash fades; the selector marks breathe
	if _pressed and not _dragged and not _holding and Time.get_ticks_msec() / 1000.0 - _press_at >= HOLD_SECONDS:
		_holding = true
		if field != null and _tag_at(_press_pos) == null and field.map.has(hex_at(_press_pos)):
			hex_held.emit(hex_at(_press_pos))
