class_name RoundCue
extends Control

## The round's turn on the skirmish's top bar (Ryan, 9 December: "We need a visual indication of
## round changes in skirmish. Nothing as extreme as an overlay, maybe something in the top bar?"):
## as the round tag's number turns, the tag flashes white and pops, two rings breathe out of it once,
## the bar flushes in the HUD's colour, and a bright head sweeps the bar's foot from the tag to the
## far edge, its trail fading behind it. Hot, as every mark judged on the phone has come back wanting
## more. Draws nothing at rest; laid over the whole bar, under no touch.

const SPAN := 1.25         # seconds from the turn to the sweep's trail gone
const SWEEP := 0.75        # seconds the sweep's head takes to cross the bar
const FLASH := 0.9         # seconds the tag's white takes to cool to its colour
const POP := 1.35          # the tag's size as the number turns, settling back to its own

var tag: HudButton = null  # the round tag: the flash, the pop and the rings start at it
var foot := 54.0           # the bar's foot, where the sweep runs
var _t := -1.0
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## The round has turned: play the cue from its start (a cue still playing starts again).
func fire() -> void:
	_t = 0.0
	set_process(true)
	queue_redraw()
	if tag == null or not is_inside_tree():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var b := tag
	b.pivot_offset = b.size * 0.5
	b.scale = Vector2.ONE * POP
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(k: float) -> void:
		b.color_override = Color.WHITE.lerp(Palette.HUD, k)
		b.queue_redraw(), 0.0, 1.0, FLASH).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		b.color_override = Color(0, 0, 0, 0)   # back to the HUD's colour, read live
		b.queue_redraw())


func playing() -> bool:
	return _t >= 0.0


func _process(delta: float) -> void:
	if _t < 0.0:
		set_process(false)
		return
	_t += delta
	if _t > SPAN:
		_t = -1.0
	queue_redraw()


func _draw() -> void:
	if _t < 0.0 or tag == null:
		return
	var r := Rect2(tag.position, tag.size)
	# The bar flushes, quickly, then drains.
	var flush := clampf(1.0 - _t / 0.5, 0.0, 1.0)
	if flush > 0.0:
		draw_rect(Rect2(0.0, 0.0, size.x, foot), Color(Palette.HUD, 0.16 * flush))
	# Two rings breathe out of the tag, a beat apart.
	for k in range(2):
		var ph := clampf((_t - k * 0.16) / 0.75, 0.0, 1.0)
		if ph <= 0.0 or ph >= 1.0:
			continue
		var grow := 3.0 + 24.0 * ph
		Hud.stroke_poly(self, Hud.slant(r.grow(grow), tag.slant_px + grow * 0.4), Color(Palette.HUD, 0.95 * (1.0 - ph)), 3.5 - 2.0 * ph)
	# The sweep along the bar's foot: a white head racing out from the tag, its trail in the HUD's
	# colour, the whole line fading once the head is home.
	var x0 := r.end.x + 4.0
	var u := clampf(_t / SWEEP, 0.0, 1.0)
	var head := lerpf(x0, size.x, 1.0 - pow(1.0 - u, 2.0))
	var fade := 1.0 - clampf((_t - SWEEP) / (SPAN - SWEEP), 0.0, 1.0)
	if head > x0:
		draw_line(Vector2(x0, foot), Vector2(head, foot), Color(Palette.HUD, 0.7 * fade), 2.0)
		var tail := minf(90.0, head - x0)
		for j in range(6):
			var w := tail * (1.0 - j / 6.0)
			draw_rect(Rect2(head - w, foot - 1.5, w, 3.0), Color(Color.WHITE, 0.16 * fade))
		draw_rect(Rect2(head - 10.0, foot - 2.5, 10.0, 5.0), Color(Color.WHITE, 0.95 * fade))
