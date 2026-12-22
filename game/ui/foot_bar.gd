class_name FootBar
extends HBoxContainer

## A page's foot, where the thumb is (Ryan, 22 December: "Biggest offender is the back button being
## in the top-right corner"): BACK at its left and the one thing to do next, filled, at its right,
## each in the same place on every page, and between them whatever else the page offers. A page with
## nothing to go back to leaves BACK out and the rest take its place.

const TALL := 84.0       # a thumb's target, Android's own 48 points: a 720-wide page on a phone is 411 of them
const BACK_W := 140.0
const GAP := 10

var back: HudButton
var primary: HudButton
var _others: Array[HudButton] = []


func _init(on_back: Callable, on_primary: Callable) -> void:
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	back = HudButton.new("BACK", on_back)
	back.glyph = "back"
	back.font_size = 22
	back.custom_minimum_size = Vector2(BACK_W, TALL)
	add_child(back)
	primary = HudButton.new("", on_primary)
	primary.filled = true
	primary.font_size = 26
	primary.custom_minimum_size = Vector2(0, TALL)
	primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary.size_flags_stretch_ratio = 1.35
	add_child(primary)
	clear()


## Empty but for BACK, until the page says what it offers.
func clear() -> void:
	for b in _others:
		remove_child(b)
		b.queue_free()
	_others.clear()
	back.visible = true
	primary.text = ""
	primary.under = ""
	primary.badge = ""
	primary.visible = false
	primary.set_enabled(true)


## The one thing to do next, `under` a line beneath its word (its price, how many are chosen).
func offer(word: String, under: String = "", enabled: bool = true) -> HudButton:
	primary.text = word
	primary.under = under
	primary.visible = true
	primary.set_enabled(enabled)
	primary.queue_redraw()
	return primary


## Another thing to do here, beside it.
func also(word: String, on_pressed: Callable, under: String = "", enabled: bool = true) -> HudButton:
	var b := HudButton.new(word, on_pressed)
	b.under = under
	b.font_size = 22
	b.custom_minimum_size = Vector2(0, TALL)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_enabled(enabled)
	add_child(b)
	move_child(b, primary.get_index())
	_others.append(b)
	return b


## What else it offers now, in order.
func others() -> Array[HudButton]:
	return _others
