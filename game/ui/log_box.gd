class_name LogBox
extends ColorRect

## A log full screen, from a screen's LOG: every event so far, a line each, on a shade. While it is
## open it follows the log (`follow`). A tap on the shade or CLOSE puts it away.

var text: RichTextLabel
var _scroll: ScrollContainer
var _read: Callable   # () -> String: the log as it stands, as bbcode


## `read` gives the log, on a glass of `glass` design pixels, in a face of `size_px`.
func _init(read: Callable, glass: Vector2, size_px: int) -> void:
	_read = read
	color = Color(0, 0, 0, 0.82)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	Hud.shuts(self, toggle)
	var panel := HudPanel.new(18.0)
	panel.position = Vector2(16, 40)
	panel.size = glass - Vector2(32, 80)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HudButton.tag(Templates.say("hud.log_every"), 12)
	head.custom_minimum_size = Vector2(220, 26)
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(head)
	_scroll = Hud.scroller()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_override("normal_font", Hud.mono())
	text.add_theme_font_size_override("normal_font_size", size_px)
	text.add_theme_color_override("default_color", Palette.HUD)
	_scroll.add_child(text)
	var close := HudButton.new("CLOSE", toggle)
	close.sound = "ui_back"
	close.custom_minimum_size = Vector2(0, 52)
	col.add_child(close)


func toggle() -> void:
	visible = not visible
	if visible:
		text.text = _read.call()
		_to_end()


## The log read again while it is open: a line written since stands at its foot.
func follow() -> void:
	if not visible:
		return
	var now: String = _read.call()
	if text.text != now:
		text.text = now
		_to_end()


## To the last line once the text has been laid out: the label sizes itself on its next process and
## the scroller sorts a frame after, so it is pushed there for a few frames rather than guessing which.
func _to_end() -> void:
	if not is_inside_tree():
		return
	for k in range(3):
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
