class_name HudCallout
extends PanelContainer

## What the chosen tile is, said in one place under the tiles, over the foot bar's button that acts
## on it (Ryan, 22 December: "highlighting selections in callouts, standard mobile first design
## elements"): so a tile can be small and a list needs no words in it. Edged and barred in the HUD
## colour, as the chosen tile is.

const PAD := 14.0

var body: VBoxContainer


func _init() -> void:
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(PAD - 2.0)
	sb.content_margin_left = PAD + 4.0
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_PASS
	body = VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 6)
	add_child(body)
	visible = false


## Emptied and off the glass, until something is said.
func clear() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	visible = false


func say(row: Control) -> void:
	body.add_child(row)
	visible = true


## The width a row has in one `across` wide.
static func room(across: float) -> float:
	return across - PAD * 2.0 - 2.0


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	Hud.box(self, rect.grow(-0.75), 10.0, Palette.PANEL_RAISED, Color(Palette.HUD, 0.85), 1.5)
	draw_rect(Rect2(0.0, 12.0, 5.0, size.y - 13.0), Palette.HUD)
