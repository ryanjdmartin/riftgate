class_name HudCard
extends BaseButton

## One choice that is read to be made, the whole of it the button: its mark, its name, a word at
## its right (a price, a state) and what it says under them, as tall as that takes. For a choice of a
## few, each a sentence or two (an upgrade's pick, a commander's power, a row of a menu's popup); a
## choice of many is tiles (HudTile). Chosen, it wears the chosen tile's edge, brackets and light.

const PAD := 16.0
const NAME := 22
const LEAD := 26.0
const WORDS := 19
const MARK := 40.0        # its mark at its left,
const PICTURE := 72.0     # or its picture: a die entry, a Sprite
const LEAST := 84.0       # a thumb's target

var title: String = ""
var note: String = ""
var note_ink: Color = Color(0, 0, 0, 0)   # zero alpha: the HUD colour
var glyph: String = ""
var chosen: bool = false
var dim: bool = false
var sound: String = "ui_tap"
var tag: Variant = null   # what it stands for, for whoever made it (and the tests)

var _across := 0.0
var _said: EntryReadout = null
var _die: DieFaceView = null
var _pic: TextureRect = null
var _lines: PackedStringArray = []


func _init(across: float, name_text: String, on_pressed: Callable = Callable()) -> void:
	_across = across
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
	_fit()


## What it says under its name, its terms lit and open to a tap as they are everywhere.
func say(text: String) -> HudCard:
	if _said == null:
		_said = EntryReadout.new()
		add_child(_said)
	_said.set_lines(EntryReadout.titled_lines("", text, WORDS, Palette.INK if not dim else Hud.soft_ink()), _words_room())
	_fit()
	return self


## The same, of lines already made (EntryReadout's own).
func say_lines(list: Array) -> HudCard:
	if _said == null:
		_said = EntryReadout.new()
		add_child(_said)
	_said.set_lines(list, _words_room())
	_fit()
	return self


## The word at its right.
func state(text: String, ink: Color = Color(0, 0, 0, 0)) -> HudCard:
	note = text
	note_ink = ink
	_fit()
	return self


## Its mark, by a Glyphs id.
func marked(id: String) -> HudCard:
	glyph = id
	_fit()
	return self


## Its picture a die entry's; set before what it says, which it makes room for.
func show_face(f: Face) -> HudCard:
	if _die == null:
		_die = HudTile.still_die()
		add_child(_die)
	_die.set_face(f)
	_fit()
	return self


## Or a sprite's.
func show_picture(tex: Texture2D) -> HudCard:
	if tex == null:
		return self
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.texture = HudTile.cut_out(tex)
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_pic.size = Vector2(PICTURE, PICTURE)
	add_child(_pic)
	_fit()
	return self


func words() -> String:
	return _said.text() if _said != null else ""


func face() -> Face:
	return _die.face if _die != null else null


func set_enabled(on: bool) -> void:
	disabled = not on
	queue_redraw()


func _left() -> float:
	if _die != null or _pic != null:
		return PAD + PICTURE + PAD
	return PAD + (MARK + PAD * 0.75 if not glyph.is_empty() else 0.0)


func _words_room() -> float:
	return maxf(40.0, _across - _left() - PAD)


func _note_w() -> float:
	return Hud.display_bold().get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 10.0 if not note.is_empty() else 0.0


func _fit() -> void:
	_lines = FaceListView._wrapped(Hud.display_bold(), title, _words_room() - _note_w(), NAME, 3) if not title.is_empty() else PackedStringArray()
	var head := LEAD * _lines.size()
	var high := head
	if _said != null and not _said.lines.is_empty():
		high += (4.0 if head > 0.0 else 0.0) + _said.size.y
	custom_minimum_size = Vector2(0.0, maxf(LEAST if _die == null and _pic == null else PICTURE + PAD * 1.5, ceilf(high + PAD * 2.0)))
	var top := maxf(PAD, (custom_minimum_size.y - high) * 0.5)
	if _said != null:
		_said.position = Vector2(_left(), top + head + (4.0 if head > 0.0 else 0.0))
	if _die != null:
		var k := PICTURE / DieFaceView.FACE
		_die.scale = Vector2(k, k)
		_die.position = Vector2(PAD - 2.0, custom_minimum_size.y * 0.5 - PICTURE * 0.5)
	if _pic != null:
		_pic.position = Vector2(PAD, custom_minimum_size.y * 0.5 - PICTURE * 0.5)
	queue_redraw()


func _draw() -> void:
	var hud := Palette.HUD
	var rect := Rect2(Vector2.ZERO, size)
	var held := is_pressed()
	var pts := Hud.cut(rect.grow(-1.5), 10.0)
	Hud.fill_poly(self, pts, Color(Palette.PANEL_RAISED, 0.95))
	if chosen or held:
		Hud.fill_poly(self, pts, Color(hud, 0.26 if held else 0.16))
	Hud.stroke_poly(self, pts, hud if chosen else Color(hud, 0.25 if disabled else 0.5), 3.0 if chosen else 1.5)
	if chosen:
		Hud.brackets(self, rect.grow(-1.5), 16.0, hud, 5.0)
	var ink := Color(Palette.INK, 0.5 if dim or disabled else 1.0)
	var said := _said.size.y + (4.0 if not _lines.is_empty() else 0.0) if _said != null and not _said.lines.is_empty() else 0.0
	var top := maxf(PAD, (size.y - LEAD * _lines.size() - said) * 0.5)
	if not glyph.is_empty() and _die == null and _pic == null:
		Glyphs.draw(self, glyph, Vector2(PAD + MARK * 0.5, size.y * 0.5 if said <= 0.0 else minf(size.y * 0.5, PAD + MARK * 0.5)), MARK * 0.85, Color(hud, 0.45 if dim or disabled else 1.0), 2.4)
	for i in range(_lines.size()):
		draw_string(Hud.display_bold(), Vector2(_left(), top + LEAD * i + 20.0), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME, ink)
	if not note.is_empty():
		draw_string(Hud.display_bold(), Vector2(0.0, top + 19.0), note, HORIZONTAL_ALIGNMENT_RIGHT, size.x - PAD, 19, note_ink if note_ink.a > 0.0 else hud)
