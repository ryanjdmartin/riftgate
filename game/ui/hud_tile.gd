class_name HudTile
extends BaseButton

## One thing to tap in a menu: its picture over its name, the size of every other tile beside it
## (Ryan, 22 December: "they aren't laid out with mobile in mind"; of rows of words with a button at
## their end, "trying to cram lots of information into scrollable rows. Taps are cheap on mobile").
## The picture is a die entry as the fight draws it, a Frame's portrait, a Sprite or a mark; the
## words are its name, two lines at most and never cut, and one line of what counts here (a price, a
## state). What else there is to say waits for the tap: a callout under the tiles (HudCallout) or a
## popup (HudSheet).
##
## `chosen` is the one the callout speaks of: a heavy edge, brackets and a lit ground. `tick` a tab
## on its corner, filled, for one taken or in the squad: "check" the mark, anything else its words.
## `socket` a dashed edge, an empty slot. `dim` one that cannot be had now. `wide` lays the picture
## beside the words, for a slot whose name is all there is to show. `bare` leaves its own edge out,
## for a die entry, framed already, with its place under it. Each reads by its structure as well as
## its light.

const GAP := 8.0          # between two tiles
const PAD := 8.0
const SIDE_MARKS := 22.0  # the left edge a die entry's place and its lock take
const NAME := 18          # the name's size, down to NAME_MIN where a word is wider than the tile
const NAME_MIN := 13
const LEAD := 19.0        # a line of the name
const FOOT := 16          # the line under it
const FOOT_H := 22.0
const TALL := 146.0       # a tile with a name and a picture
const TALL_FOOT := 168.0  # and with a line under them
const WIDE := 76.0        # one laid sideways
const BARE := 24.0        # a bare one's place, under its picture
const TAB := Vector2(34.0, 28.0)

var title: String = ""
var foot: String = ""
var foot_ink: Color = Color(0, 0, 0, 0)   # zero alpha: the HUD colour
var mark: String = ""       # the top left corner's: an entry's place on its die
var count: String = ""      # the top right corner's: how many are held
var tick: String = ""       # the corner's filled tab: "check", or its words (a squad's place)
var glyph: String = ""      # a mark for its picture, with no face and no texture
var glyph_ink: Color = Color(0, 0, 0, 0)
var locked: bool = false    # built in: the lock on its corner
var chosen: bool = false
var dim: bool = false
var socket: bool = false
var wide: bool = false
var bare: bool = false
var name_size: int = NAME   # its name's size, for a tile that is more than a thing in a list (a room of the menu)
var sound: String = "ui_tap"
var tag: Variant = null     # what it stands for, for whoever made it (and the tests)

var _die: DieFaceView = null
var _pic: TextureRect = null


func _init(name_text: String = "", on_pressed: Callable = Callable()) -> void:
	title = name_text
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	if on_pressed.is_valid():
		pressed.connect(on_pressed)
	button_down.connect(func() -> void:
		if not sound.is_empty():
			Sound.play(sound))
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## Its picture a die entry, drawn as the fight draws it, held still.
func show_face(f: Face, number: String = "") -> void:
	if _die == null:
		_die = still_die()
		add_child(_die)
	_die.set_face(f, number)
	_place()


## A die entry's view as a picture: it takes no touch and never moves.
static func still_die() -> DieFaceView:
	var d := DieFaceView.new()
	d.animate = false
	d.can_tap = false
	d.can_drag = false
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_process(false)
	d.ready.connect(d.set_process.bind(false))   # a script with _process processes from the start
	return d


func face() -> Face:
	return _die.face if _die != null else null


## Its picture a texture, cut to what is drawn on it (`cut` false for one saved cut already).
func show_picture(tex: Texture2D, cut := true) -> void:
	if tex == null:
		return
	if _pic == null:
		_pic = TextureRect.new()
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(_pic)
	_pic.texture = cut_out(tex) if cut else tex
	_place()


## A sprite cut to what is drawn on it.
static func cut_out(tex: Texture2D) -> Texture2D:
	var part := AtlasTexture.new()
	part.atlas = tex
	part.region = Sprites.used_rect(tex)
	return part


func set_enabled(on: bool) -> void:
	disabled = not on
	queue_redraw()


## `tiles` in rows of `cols`, each `height` tall, sharing the width there is: one size, however many
## there are, a row short of them left open at its end.
static func grid(tiles: Array, cols: int, height: float) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("h_separation", int(GAP))
	g.add_theme_constant_override("v_separation", int(GAP))
	var cells := tiles.duplicate()
	while cells.size() < cols:
		var open := Control.new()
		open.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cells.append(open)
	for t in cells:
		(t as Control).custom_minimum_size = Vector2(0.0, height)
		(t as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(t)
	return g


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


## Where the picture goes: over the words, or beside them.
func _room() -> Rect2:
	if bare:
		return Rect2(0.0, 0.0, size.x, maxf(0.0, size.y - BARE))
	if wide:
		return Rect2(PAD, PAD, size.y - PAD * 2.0, size.y - PAD * 2.0) if _pictured() else Rect2(PAD, PAD, 0.0, size.y - PAD * 2.0)
	var words := (LEAD * float(maxi(1, _lines().size())) + PAD * 0.5 if not title.is_empty() else 0.0) + (FOOT_H if not foot.is_empty() else 0.0)
	return Rect2(PAD, PAD, size.x - PAD * 2.0, maxf(0.0, size.y - PAD * 2.0 - words))


func _pictured() -> bool:
	return _die != null or _pic != null or not glyph.is_empty()


func _place() -> void:
	var r := _room()
	if _die != null and r.size.x > 0.0 and r.size.y > 0.0:
		var own := DieFaceView.view_size()
		# Clear of the corner its place and its lock stand in, where it has them and is not bare.
		var clear := SIDE_MARKS if not bare and not wide and (not mark.is_empty() or locked) else 0.0
		var k := minf(1.0, minf((r.size.x - clear - 4.0) / own.x, (r.size.y - 6.0) / own.y))
		_die.scale = Vector2(k, k)
		_die.position = Vector2(r.position.x + clear + (r.size.x - clear) * 0.5, r.get_center().y) - own * k * 0.5
		_die.modulate.a = 0.4 if dim else 1.0
	if _pic != null:
		_pic.position = r.position
		_pic.size = r.size
		_pic.modulate.a = 0.4 if dim else 1.0
		# Pixel art drawn at its own size or over keeps its pixels; anything drawn under it, and a
		# portrait, is smoothed.
		var tex := _pic.texture.get_size()
		var up := _pic.texture is AtlasTexture and minf(r.size.x / maxf(1.0, tex.x), r.size.y / maxf(1.0, tex.y)) >= 1.0
		_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if up else CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()


## The name's size here: NAME, or less where its longest word is wider than the tile.
func _name_px() -> int:
	var px := name_size
	var room := _words_room()
	for word in title.split(" "):
		while px > NAME_MIN and Hud.display_bold().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
	return px


func _words_room() -> float:
	var held := (size.y - PAD) if _pictured() else 0.0
	return maxf(20.0, size.x - PAD * 2.0 - (held + (TAB.x if not tick.is_empty() or locked else 0.0) if wide else 0.0))


func _lines() -> PackedStringArray:
	return FaceListView._wrapped(Hud.display_bold(), title, _words_room(), _name_px(), 2) if not title.is_empty() else PackedStringArray()


func _draw() -> void:
	if size.x < 32.0 or size.y < 32.0:
		return   # not laid out yet
	var hud := Palette.HUD
	var rect := Rect2(Vector2.ZERO, size)
	var held := is_pressed()
	if bare:
		_draw_bare(held)
		return
	var pts := Hud.cut(rect.grow(-1.5), 10.0)
	Hud.fill_poly(self, pts, Color(Palette.PANEL_RAISED, 0.95))
	if chosen or held:
		Hud.fill_poly(self, pts, Color(hud, 0.26 if held else 0.16))
	if socket and not chosen:
		_dashed(pts, Color(hud, 0.75), 2.0)
	else:
		Hud.stroke_poly(self, pts, hud if chosen else Color(hud, 0.25 if disabled else 0.5), 3.0 if chosen else 1.5)
	if chosen:
		Hud.brackets(self, rect.grow(-1.5), 16.0, hud, 5.0)
		if foot_ink.a > 0.0 and not wide:
			draw_rect(Rect2(3.0, size.y - PAD - FOOT_H + 1.0, size.x - 6.0, FOOT_H), Color(Palette.PANEL, 0.92))   # a red or a violet line reads on the ground's black, never on the lit one's green
	var ink := Color(Palette.INK, 0.45 if dim or disabled else 1.0)
	var room := _room()
	if not glyph.is_empty() and _die == null and _pic == null:
		var gi := glyph_ink if glyph_ink.a > 0.0 else hud
		Glyphs.draw(self, glyph, room.get_center(), minf(room.size.x, room.size.y) * (0.62 if not wide else 0.7), Color(gi, gi.a * (0.45 if dim or disabled else 1.0)), 2.6)
	# The words: its name, then the line under it.
	var lines := _lines()
	var px := _name_px()
	var bold := Hud.display_bold()
	var foots := not foot.is_empty()
	var fi := foot_ink if foot_ink.a > 0.0 else hud
	if wide:
		var x := room.end.x + PAD if _pictured() else PAD * 1.5
		var lead := LEAD + float(name_size - NAME)
		var high := lead * lines.size() + (FOOT_H if foots else 0.0)
		var y := (size.y - high) * 0.5
		for i in range(lines.size()):
			draw_string(bold, Vector2(x, y + lead * (i + 1) - 4.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, _words_room(), px, ink)
		if foots:
			draw_string(Hud.display(), Vector2(x, y + high - 5.0), foot, HORIZONTAL_ALIGNMENT_LEFT, _words_room(), FOOT, fi)
	else:
		var y := size.y - PAD - (FOOT_H if foots else 0.0) - LEAD * lines.size()
		for i in range(lines.size()):
			draw_string(bold, Vector2(PAD, y + LEAD * (i + 1) - 4.0), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x - PAD * 2.0, px, ink)
		if foots:
			draw_string(Hud.display_bold(), Vector2(PAD, size.y - PAD - 5.0), foot, HORIZONTAL_ALIGNMENT_CENTER, size.x - PAD * 2.0, FOOT, fi)
	# The corners: a die entry's place with its lock under it, and how many are held.
	if not mark.is_empty():
		draw_string(bold, Vector2(PAD + 2.0, PAD + 15.0), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Hud.soft_ink())
	if locked:
		Glyphs.draw(self, "lock", Vector2(PAD + 10.0, PAD + (32.0 if not mark.is_empty() else 10.0)), 17.0, Hud.soft_ink(), 2.0)
	if not count.is_empty():
		draw_string(bold, Vector2(0.0, PAD + 17.0), count, HORIZONTAL_ALIGNMENT_RIGHT, size.x - PAD - 2.0, 19, Palette.INK)
	if not tick.is_empty():
		var tab := Rect2(Vector2(1.5 if _die != null and mark.is_empty() else size.x - TAB.x - 1.5, 1.5), TAB)   # a piece's own keywords have its right corner
		draw_rect(tab, hud)
		if tick == "check":
			Glyphs.draw_lines(self, "check", tab.get_center(), 18.0, Palette.BG, 3.5)
		else:
			draw_string(bold, Vector2(tab.position.x, tab.position.y + 21.0), tick, HORIZONTAL_ALIGNMENT_CENTER, TAB.x, 19, Palette.BG)


## One with no edge of its own: its picture, its place under it and its lock beside that.
func _draw_bare(held: bool) -> void:
	var room := _room()
	if held or chosen:
		Hud.fill_poly(self, Hud.cut(Rect2(Vector2.ZERO, size).grow(-1.0), 8.0), Color(Palette.HUD, 0.26 if held else 0.16))
	if socket:
		var side := minf(room.size.x, room.size.y) - 8.0
		_dashed(Hud.cut(Rect2(room.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), 10.0), Color(Palette.HUD, 0.75), 2.0)
		Glyphs.draw(self, "plus", room.get_center(), side * 0.4, Color(Palette.HUD, 0.9), 2.6)
	if mark.is_empty():
		return
	var w := Hud.display_bold().get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var x := (size.x - w - (22.0 if locked else 0.0)) * 0.5
	draw_string(Hud.display_bold(), Vector2(x, size.y - 6.0), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Hud.soft_ink())
	if locked:
		Glyphs.draw(self, "lock", Vector2(x + w + 13.0, size.y - 12.0), 16.0, Hud.soft_ink(), 2.0)


## A closed outline in dashes: an empty slot's edge.
func _dashed(pts: PackedVector2Array, col: Color, width: float) -> void:
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(1.0, length)
		var t := 0.0
		while t < length:
			draw_line(a + dir * t, a + dir * minf(t + 9.0, length), col, width)
			t += 16.0
