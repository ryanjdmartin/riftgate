class_name RoundRift
extends Control

## The rift's gauge on the round's overlay, centred under ROUND N (Ryan, 9 December: "Rift should
## appear as a centered meter on the map round overlay, growing as the ring grows"): the boxes of
## the beat as the top bar draws them (TopBar.draw_boxes), the turn's box filling as the seam grows
## and its ring rides out, on the seam's own clock (BattleMapView.play_round: `grow` seconds, eased
## in and out as the seam is), lit white while it grows. A tick that fills the beat floods the
## meter white and rings go out from it, the rift sending. It reads nothing of the battle: the
## screen hands it where the turn began and where its tick took the pressure.

const FONT_PX := 18
const BOX_H := 22.0
const GAP := 8.0          # between the words and the boxes
const LIT_S := 1.4        # the box just filled stays lit, fading, once the growth ends (TopBar.RISE_S)
const FLOOD_S := 1.2      # a peak's flood and rings
const HEIGHT := 50.0      # the words, the gap and the boxes

var from := 0.0           # the pressure as the turn opened
var to := 1.0             # where the turn's tick took it; the beat's boxes when it peaked
var boxes := 1            # the beat's boxes, as the turn opened
var grow := 1.2           # seconds the seam grows, the meter with it
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## The pressure drawn now: from `from` toward `to` on the seam's clock, eased in and out.
func shown() -> float:
	var p := clampf(_t / maxf(0.01, grow), 0.0, 1.0)
	return lerpf(from, minf(to, float(boxes)), 0.5 - 0.5 * cos(PI * p))


## Whether the turn's tick filled the beat: the rift sends.
func peaked() -> bool:
	return to >= float(boxes)


func _draw() -> void:
	var font := Hud.mono()
	var now := shown()
	var col := Palette.ENEMY
	var y := font.get_ascent(FONT_PX)
	var left := maxi(0, boxes - floori(now + 0.001))
	draw_string_outline(font, Vector2(0, y), Templates.say("hud.rift"), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, 4, Palette.BG)
	draw_string(font, Vector2(0, y), Templates.say("hud.rift"), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX, col)
	var count := Templates.say("hud.spawn_in", {"n": left})
	draw_string_outline(font, Vector2(0, y), count, HORIZONTAL_ALIGNMENT_RIGHT, size.x, FONT_PX, 4, Palette.BG)
	draw_string(font, Vector2(0, y), count, HORIZONTAL_ALIGNMENT_RIGHT, size.x, FONT_PX, Palette.INK)
	var bar := Rect2(0.0, size.y - BOX_H, size.x, BOX_H)
	var lit := 1.0 if _t < grow else 1.0 - clampf((_t - grow) / LIT_S, 0.0, 1.0)
	TopBar.draw_boxes(self, bar, boxes, now, from, lit, 2.0)
	if peaked() and _t >= grow:
		# The rift sends: the boxes flood white and three rings go out from them, twice, fading.
		var p := clampf((_t - grow) / FLOOD_S, 0.0, 1.0)
		var hot := (0.5 + 0.5 * cos(p * TAU * 2.0)) * (1.0 - p)
		draw_rect(bar.grow(2.0), Color(Color.WHITE, 0.85 * hot))
		for k in range(3):
			var ph := fmod(p * 2.0 + k / 3.0, 1.0)
			var g := 3.0 + 20.0 * ph
			Hud.box(self, bar.grow(g), 4.0 + g * 0.3, Color(0, 0, 0, 0), Color(col.lerp(Color.WHITE, 0.4), 0.95 * (1.0 - ph) * (1.0 - p)), 3.0 - 1.5 * ph)
