class_name OutcomeBox
extends ColorRect

## How a battle or a fight ended, over its screen: the word for it, a line on it, whatever else the
## screen puts under them (`extra`) and the way back.

var title: Label
var text: Label


func _init(back: String, on_back: Callable, extra: Control = null) -> void:
	color = Color(0, 0, 0, 0.72)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := HudPanel.new(28.0)
	middle.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	title = Hud.label("", 44, Palette.HUD, Hud.display_bold())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	text = Hud.label("", 18, Palette.MUTED)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.custom_minimum_size = Vector2(420, 0)
	v.add_child(text)
	if extra != null:
		v.add_child(extra)
	var b := HudButton.new(back, on_back)
	b.sound = "ui_back"
	b.custom_minimum_size = Vector2(0, 54)
	v.add_child(b)


func show_end(head: String, line: String) -> void:
	title.text = head
	text.text = line
	visible = true
