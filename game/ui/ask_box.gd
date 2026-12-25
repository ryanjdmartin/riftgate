class_name AskBox
extends Control

## The question the battle's screens ask before an act that cannot wait (END TURN with something still
## to act): a panel over a shade, NO and YES. A tap on the shade is NO.

var text: Label
var _panel: HudPanel
var _on_yes := Callable()


## `y` is the panel's top, in design pixels.
func _init(y: float) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Hud.shuts(shade, shut)
	add_child(shade)
	_panel = HudPanel.new(22.0)
	_panel.custom_minimum_size = Vector2(520, 0)
	_panel.position = Vector2(100, y)
	_panel.size = Vector2(520, 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	_panel.add_child(v)
	text = Hud.label("", 20, Palette.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.custom_minimum_size = Vector2(470, 0)
	v.add_child(text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_button(row, "NO", shut, "ui_back")
	_button(row, "YES", yes, "confirm").filled = true


func _button(row: Control, word: String, on_pressed: Callable, sound: String) -> HudButton:
	var b := HudButton.new(word, on_pressed)
	b.sound = sound
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b


func ask(question: String, on_yes: Callable) -> void:
	text.text = question
	_on_yes = on_yes
	visible = true
	_panel.reset_size()


## NO: the question put away and nothing done.
func shut() -> void:
	visible = false
	_on_yes = Callable()


func yes() -> void:
	var act := _on_yes
	shut()
	if act.is_valid():
		act.call()
