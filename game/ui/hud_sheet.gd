class_name HudSheet
extends Control

## A popup that comes up from the foot of the glass, under the thumb: a title, rows that scroll
## when they are taller than their share of it, and its buttons along the bottom (Ryan, 22
## December: "Taps are cheap on mobile, opening popups"). A tap outside it shuts it, so it carries
## no button for that (23 November: "We don't need close buttons. Waste of space on a mobile
## format"), and the phone's own back does as its screen says. Shut, it takes itself down.

signal closed

const SIDE := 12.0        # the glass left either side of it and under it
const PAD := 20.0         # its margin
const SHARE := 0.78       # the most of the glass it takes before its rows scroll
const ACT := 76.0         # its buttons' height
const RISE := 0.13        # seconds it takes to come up
const LIFT := 70.0        # and from how far under

var rows: VBoxContainer
var acts: HBoxContainer
var _shade: ColorRect
var _panel: HudPanel
var _scroll: ScrollContainer
var _t := 1.0             # how far up it is, 0 to 1
var _shut := false


static func open(host: Control, title: String, note: String = "") -> HudSheet:
	var s := HudSheet.new()
	host.add_child(s)
	s._build(title, note)
	s._t = 0.0 if s.is_inside_tree() else 1.0
	s._fit()
	s._fit.call_deferred()   # a wrapping label knows its height only once it has been laid out
	Sound.play("codex_open")
	return s


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build(title: String, note: String) -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.62)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(_shade)
	_panel = HudPanel.new(PAD)
	_panel.fill_alpha = 1.0   # over a page of words
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_panel.add_child(col)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	col.add_child(head)
	var t := Hud.label(title, 30, Palette.INK, Hud.display_bold())
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.custom_minimum_size.x = room()
	head.add_child(t)
	if not note.is_empty():
		var n := Hud.label(note, 18, Hud.soft_ink())
		n.autowrap_mode = TextServer.AUTOWRAP_WORD
		n.custom_minimum_size.x = room()
		head.add_child(n)
	_scroll = Hud.scroller()
	col.add_child(_scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 12)
	rows.minimum_size_changed.connect(_fit)
	_scroll.add_child(rows)
	acts = HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	acts.visible = false
	col.add_child(acts)


## The width a row of it has, clear of the bar.
func room() -> float:
	return _across() - PAD * 2.0 - Hud.SCROLL_BAR


func _across() -> float:
	return (size.x if size.x > 0.0 else 720.0) - SIDE * 2.0


func add(row: Control) -> void:
	rows.add_child(row)
	Hud.pass_touches(row)


## A button at its foot, `filled` the one it is there to offer.
func act(word: String, on_pressed: Callable, filled: bool = false, enabled: bool = true) -> HudButton:
	var b := HudButton.new(word, on_pressed)
	b.filled = filled
	b.font_size = 24
	b.custom_minimum_size = Vector2(0, ACT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_enabled(enabled)
	acts.add_child(b)
	acts.visible = true
	return b


func _process(delta: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(1.0, _t + delta / RISE)
	_place()


## As tall as its rows, up to its share of the glass, and standing on the foot of it.
func _fit() -> void:
	if _shut or _panel == null:
		return
	var glass := size.y if size.y > 0.0 else 1280.0
	var held := _panel.get_combined_minimum_size().y - _scroll.custom_minimum_size.y   # its title, its buttons and its margins
	var want := rows.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(0, clampf(want, 0.0, maxf(120.0, glass * SHARE - held)))
	_scroll.visible = want > 0.0
	_panel.custom_minimum_size.x = _across()
	_panel.reset_size()
	_panel.size = Vector2(_across(), _panel.get_combined_minimum_size().y)
	_place()


func _place() -> void:
	var glass := size.y if size.y > 0.0 else 1280.0
	var up := 1.0 - (1.0 - _t) * (1.0 - _t)
	_panel.position = Vector2(SIDE, glass - Hud.safe_insets(self).y - SIDE - _panel.size.y + LIFT * (1.0 - up))
	_panel.modulate.a = up
	_shade.modulate.a = up


func close() -> void:
	if _shut:
		return
	_shut = true
	visible = false   # off the glass now: it takes no touch while it waits to be freed
	Sound.play("codex_close")
	closed.emit()
	queue_free()


func is_open() -> bool:
	return not _shut
