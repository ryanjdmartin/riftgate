class_name UnitView
extends Control

## A unit on the skirmish screen: the sprite, its gauges, its intent, and its statuses.
## Gauges hug the drawing (the opaque part of the sprite), not the frame. Mechs carry their
## gauges above the sprite; foes carry one small floating gauge at the top-right. Under every
## sprite runs one row of chips: a foe's intent (fantasy icon plus number) and its statuses;
## a mech's statuses and its warning signs. No names: tap or hold for those.
##
## A gauge entry is [value, max, Color] or [value, max, Color, pending]; a pending value
## draws a pulsing overlay over the part of the bar about to change.
##
## Gestures: tap -> `tapped` as the finger lets go, hold -> `held` as the hold's time passes (its
## codex: Ryan, 5 December, a hold in place of a double-tap, so a tap waits for nothing).

signal tapped
signal held

const HOLD_SECONDS := 0.45
const STATUS_H := 38.0
const CHIP_H := 30.0
const BAR_H := 11.0
const BAR_STEP := 14.0
const FLOAT_BAR_W := 60.0
const GAP := 10.0          # between the drawing and its gauges above or its chips below
const FLOAT_LIFT := 16.0   # a foe's floating gauge: how far its bottom row sits above the drawing (any higher and it crowds the rank above)
const LEADER := 16.0       # the floating gauge's leader, in x and in y; it runs onto the sprite, which is allowed
## A Sprite's stack (Ryan, 2 December, of the thumb over a foe while a die is aimed: "Maybe sprites
## need their chips at the top, and intents beneath? Intents can afford to be big, so they can take up
## a whole row ... health bar spans the full width like it does for the Frames, chips go on top"):
## its chips over a full-width gauge, the gauge over the drawing, its intent's plate under its feet.
const STACK_CHIP_GAP := 8.0   # a stacked view's first row of chips over its gauge: a chip's number and an Ability's hexagon stand past its edge, as between two rows
const STACK_GAP := 8.0        # its gauge over the drawing
const STACK_PLATE_GAP := 4.0  # its intent's plate under its feet line
const PENDING_RATE := 3.2  # the one clock every pending mark breathes on, radians a second: a gauge's change and a buff on its way (a preview chip) pulse in step
const CHIP_GAP := 6.0      # between two chips in a row
const ROW_GAP := 4.0       # between two rows of chips
const ACT_RATE := 9.0      # the acting foe's breath, radians a second: quick, it is happening now
## A status chip is a square tile, its number over the bottom-right corner on a dark outline (Ryan,
## 22 November: "In StS for instance, the number is overlayed on the bottom of the chip"; the
## corner form locked on 2 December, the tab and the classic forms and their setting gone).
const TILE := 36.0          # a square chip's side
const TILE_GLYPH := 24.0    # its glyph, larger than the classic chip's
const TILE_TEXT := 18       # its number over the corner
const TILE_ROW_GAP := 8.0   # between two rows of chips: the corner's number and an Ability's tips stand past the edge
## A foe's intent stands above it, apart from its chips (Ryan, 22 November: "move intents to above
## the enemy unit, be a bit larger, and be either shaped or styled differently than the chips, to
## stand out"), larger: a dark plate edged in the intent's colour, its glyph and number in it, each
## rider after a divider in its own colour, its bottom level with the floating gauge's (the same
## day: "I like the black background, no arrow. Move it up so the bottom is flush with the bottom
## of the HP bar").
const INTENT_H := 40.0
const INTENT_GLYPH := 26.0
const INTENT_TEXT := 26
const INTENT_PAD := 7.0
const INTENT_RIDER_GLYPH := 18.0
const INTENT_RIDER_TEXT := 18

var display_name: String = ""     # for the codex and readouts; never drawn here
var is_enemy: bool = false
var massive: bool = false
var bars: Array = []              # [[value, max, Color, (pending), (points a notch), (broken), (a break point), (the die in hand's spend's height)], ...]
var bars_above: bool = false      # true: full-width gauges above the sprite; false: floating
var stacked: bool = false         # a Sprite's stack (STACK_CHIP_GAP): its chips over its full-width gauge (bars_above), its intent's plate under its feet line, so a finger aiming from below leaves the chips and the gauge's preview in view
var stack_rows := 1               # the rows of chips a stacked view keeps room for over its gauge; a row past them stands higher, over what stands above it
var intent_pad := 1.0             # the share of its plate's padding the view keeps (draw_intent's `pad`): all of it, but where a skirmish plate would touch its neighbour's (SkirmishScreen._fit_plates)
var store: Array = []             # [count, cap, colour, glyph, glows]: a capped store's bar under the heat, a segment a stack up to its cap, lit to its count (the Honey Badger's hopper, the Nemesis's rage), the whole bar glowing and pulsing while full where it glows (the Cassowary's Spun Up); empty for none
var sprite_density := 1.0         # a machine's render is this much larger than the frame it stands for (MechView3D.density); pixel art is 1
var intent_kind: String = ""      # "attack", "defend", "heal", "buff", "debuff", "climb", or ""
var intent_value: int = 0
## The hits its blow lands (Ryan, 9 December: "show the total number, and have hits be an icon";
## "'total_damage {multi-hit} over_x_strikes'"): past one, the strikes mark and the count after the
## number, which is the total.
var intent_strikes: int = 1
## The blow's riders inside the intent chip, after its number (Ryan, 2 November: "Enemy intents with
## a rider need to show that rider as part of the intent chip"): [[glyph, text, Color], ...], a
## scorch with its stacks, a blow at every machine.
var intent_riders: Array = []
var chip_wrap := 0.0              # the widest a row of chips runs before the next row starts; 0, the view's width
var intent: String = ""           # quiet text under a foe, or a corpse's regrowth"
var intent_dim: bool = false
var intent_pending: bool = false  # the plate is the round preview's, changed by the die in hand (a Sap over it, a stun, a Disrupt): its marks pulse as a coming chip does
var intent_lost: bool = false     # the die in hand's stun takes its turn: the pending plate struck through corner to corner
## The chips the die in hand's blow reads as it lands here, by glyph (Effects.taken_reads: its
## Brittle, a Shocked double, its armour, its Barrier): they pulse while the die is held over the
## unit, their frames solid where a coming chip's are dashed (Ryan, 9 December: "when hovering a
## Sprite with buffs or debuffs that affect incoming damage, like armour, brittle, shock, etc, those
## should pulse").
var reading: Array = []
var statuses: Array = []          # [[glyph id, chip text, (Color), (kind), (what)], ...] under the sprite; kind "preview" a buff on its way (a rally's Empowered), pulsing, "ability" the unit's own mechanic, its glyph in an edged hexagon; what "buff" or "debuff" (Effects.status_kind), its chip's mark
var highlight: bool = false       # valid drop target while dragging a die
## The foe acting in the enemy's turn, lit from just before its move until the next acts (Ryan, 2
## November: "enemies need to highlight during their attacks, starting right before"): a glow in
## the enemy's violet behind its drawing and heavy corners breathing round it, so it reads by
## structure and motion as well as hue. A machine its turn's end acts on is lit the same way, in
## the colour of the status acting (`act_colour`; Ryan, 20 December: "end of turn effects ... should
## happen in order, breaking it down").
var acting: bool = false
var act_colour := Color(0, 0, 0, 0)   # the light's colour while `acting`; clear for the enemy's
## A machine in its sealed form (the Polar Bear's Lockdown; Ryan, 2 November: "a better indication
## of what form it's in"): a heavy hexagon shell round its drawing in the shield's blue, steady,
## and a burst as it seals or opens (form_shift), rings closing in or thrown off with the word.
var shell: bool = false
var _shift: float = -1.0          # seconds since its form shifted; negative when idle
var _shift_sealing := true
const SHIFT_SECONDS := 1.1
var dead: bool = false
var away: bool = false             # out of the fight, swallowed (30 October): drawn as a faint ghost under a dashed edge
var sprite: Texture2D = null      # pixel art drawn at an integer scale; null draws a placeholder
var pixel_snap := false           # a foe's pixel art: scaled by whole device pixels, not design pixels (below)
var used_override := Rect2()      # the drawing's extent inside the sprite, when the caller knows it (a 3D view's model bounds)
var breathe: bool = false         # a slow vertical bob from the feet: a painted foe alive
var flip_h: bool = false          # mirror the sprite, so an enemy painted facing right faces left
var breathe_phase: float = 0.0
## Standing on the skirmish's floor (29 October, the field). A foe's drawing stands with its
## feet on `feet_y` rather than centred, so sprites of every height share their rank's ground,
## and `hover` lifts what flies off it; a machine's view is drawn at `sprite_at`, the window of
## the floor's own camera it was rendered for. The shadow lies on the floor at `ground_at`
## (under the feet when unset), flattened by the floor's perspective there.
var ground_shadow: bool = false
var feet_y := -1.0                # the drawing's lowest pixel stands on this line; negative centres it as before
var hover := 0.0                  # how far above its feet line a flyer's drawing floats
var sprite_at := Rect2()          # the frame drawn here, unscaled, when set (a machine's view on the floor)
var ground_at := Vector2(-1.0, -1.0)   # the shadow's centre when set; otherwise under the drawing's feet
var shadow_rx := 0.0              # the shadow's half-width when set; otherwise from the drawing
var shadow_ratio := 0.22          # the shadow's height over its width: the floor's foreshortening where it lies
var empty_pad: bool = false       # an empty slot drawn as a place on the floor rather than a panel
var _shatter: float = -1.0        # seconds since the shield broke on this unit; negative when idle
var _ripple: float = -1.0         # seconds since a blow its shield took landed (ripple_shield); negative when idle
const SHATTER_SECONDS := 0.55
const RIPPLE_SECONDS := 0.5
var _acquire: float = -1.0        # seconds since the display locked onto this unit's intent; negative when idle
const ACQUIRE_SECONDS := 0.3
const SCRAMBLE_PART := 0.55       # the first part of the acquire, while the number is still settling
var _glitch: float = -1.0         # seconds since this unit's picture tore; negative when idle
var _glitch_kind := "tear"        # "tear": slices jump sideways; "drop": the signal goes, static and a tag
var _glitch_for := 0.5            # how long this tear lasts
var _spend: float = -1.0          # seconds since a store's stack went from a chip (the Nemesis's rage); negative when idle
var _spend_glyph := ""           # the chip it went from
var _spend_text := "-1"          # what rises off it: the count going, or what the status moved
const SPEND_SECONDS := 0.55
var _stall: float = -1.0          # seconds since a stun took its action (stall); negative when idle
var _stall_glyph := ""           # the stun's chip, flaring
var _stall_word := ""            # the word rising off it
const STALL_SECONDS := 1.2
const STALL_FLARES := [0.0, 0.3]   # when the stun's chip flares, seconds into the stall: twice, loud on a phone
var _word: float = -1.0           # seconds since a name began rising off the drawing (rise_word); negative when idle
var _word_text := ""              # the name rising
var _word_col := Color.WHITE      # its plate's edge and its letters
const WORD_SECONDS := 1.2
const WORD_PX := 16               # a name's size: smaller than a stun's, so a passive's long name sits over its machine (a placeholder, judged running)
var chips_apart := false          # its chips and intent plate drawn by a ChipLayer over the intent lines, not in its own _draw
var _chip_rects := {}             # glyph -> [rect, colour, an Ability's hexagon] as last drawn, so a chip's last stack bursts where the chip was, in its outline

var _pressed := false
var _press_at := 0.0
var _holding := false
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # the sprite is pixel art; the screen's text is linear
	set_process(false)


## What the view draws, to dress another as it (dress()): a foe the spend kills is stood in for by
## a copy of its view as it stood, its gauge ticking down a blow at a time, until its killing blow
## lands (Ryan, 2 November: "damage needs to be timed to the animation across the board").
const LOOK := ["display_name", "is_enemy", "massive", "bars", "bars_above", "stacked", "stack_rows", "intent_pad", "store", "sprite_density",
	"intent_kind", "intent_value", "intent_strikes", "intent_riders", "intent", "intent_dim", "intent_pending", "intent_lost", "statuses", "chip_wrap",
	"sprite", "pixel_snap", "used_override", "breathe", "flip_h", "breathe_phase", "ground_shadow", "feet_y",
	"hover", "sprite_at", "ground_at", "shadow_rx", "shadow_ratio", "empty_pad", "size", "texture_filter"]


func look() -> Dictionary:
	var out := {}
	for key in LOOK:
		var v = get(key)
		out[key] = v.duplicate(true) if v is Array else v
	return out


func dress(d: Dictionary) -> void:
	for key in d.keys():
		set(key, d[key])
	queue_redraw()


## Centre of the drawing, in global coordinates, for arrows.
func anchor_global() -> Vector2:
	return get_global_transform() * _visible().get_center()


## The body the view draws, on the screen (global): where on a Sprite a mark goes (a Sonic Needle).
func body_rect_global() -> Rect2:
	return get_global_transform() * _visible()


func _bars_height() -> float:
	return (bars.size() * BAR_STEP + _store_step() + GAP) if bars_above and not bars.is_empty() else 0.0



## The room a capped store's bar takes in the stack: a gauge's own step.
func _store_step() -> float:
	return BAR_STEP if store.size() >= 2 and int(store[1]) > 0 else 0.0


## Gauge `k`'s bar in this view's space, as drawn above the drawing (bars_above); empty where it
## draws none: where a number about the gauge rises from.
func bar_rect(k: int) -> Rect2:
	if not bars_above or k < 0 or k >= bars.size() or dead:
		return Rect2()
	return Rect2(size.x * 0.1, _bars_top() + k * BAR_STEP, size.x * 0.8, BAR_H)


## The top of the stack of gauges above the drawing.
func _bars_top() -> float:
	return _visible().position.y - _bar_gap() - bars.size() * BAR_STEP - _store_step()


## The gap between the drawing and the gauges over it.
func _bar_gap() -> float:
	return STACK_GAP if stacked else GAP


## A stacked view's height over its feet line: `rows` rows of chips, their gap, `bars_n` gauges,
## their gap and a drawing `draw_h` tall (the skirmish's rows are laid by it, SkirmishScreen._lay_rows).
static func stack_above(rows: int, draw_h: float, bars_n: int = 1) -> float:
	return rows * chip_h() + maxi(0, rows - 1) * row_gap() + STACK_CHIP_GAP + bars_n * BAR_STEP + STACK_GAP + draw_h


## And under it: its plate's gap and its plate.
static func stack_below() -> float:
	return STACK_PLATE_GAP + INTENT_H


## The band the drawing has in the view, (top, bottom): from under the gauges over it to over the
## chip row under it; a stacked view's from under its chips and its gauge to its feet line, its plate
## under that.
func _drawing_room() -> Vector2:
	if stacked:
		var top := stack_above(stack_rows, 0.0, maxi(1, bars.size())) + _store_step()
		return Vector2(top, feet_y if feet_y >= 0.0 else size.y - stack_below())
	return Vector2(_bars_height() + 2.0, size.y - STATUS_H)


func _scale() -> float:
	if sprite == null:
		return 1.0
	if sprite_at.size.x > 0.0:
		return sprite_at.size.x / maxf(1.0, _sprite_size().x)
	var room := _drawing_room()
	var avail := room.y - room.x
	var ts := _sprite_size()
	if pixel_snap:
		return snap_scale(ts, Vector2(size.x, avail), _device_scale())
	return maxf(1.0, floorf(minf(size.x / ts.x, avail / ts.y)))


## The scale pixel art `frame` big draws at in `room` (design pixels) on a glass of `d` device pixels a
## design pixel: a sprite pixel on a whole number of device pixels, the most that fit, never under one
## (decided 9 October, with the 72x96 frame): on the 1080 phone, two; a denser glass may take three
## and draw a little larger, the design's 720 one. Scaling by whole design pixels instead put a
## 72-wide sprite at 1.5 device pixels a pixel, which the nearest filter draws unevenly. The skirmish
## lays its ranks by it too (SkirmishScreen._lay_rows), so a hair under a whole number counts as it.
static func snap_scale(frame: Vector2, room: Vector2, d: float) -> float:
	var k := maxf(1.0, floorf(minf(room.x * d / frame.x, room.y * d / frame.y) + 0.001))
	return k / d


## Device pixels per local pixel: the canvas and the window's stretch together; 1 off the
## tree (headless tests), where the design is the glass.
func _device_scale() -> float:
	if not is_inside_tree():
		return 1.0
	var xf := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	return maxf(0.01, xf.get_scale().y)


## The sprite's size in design pixels: its texture's, over the density it was rendered at.
func _sprite_size() -> Vector2:
	return sprite.get_size() / sprite_density


## The opaque part of the sprite, in sprite pixels: told by the caller, or read from the
## image (pixel art only; a viewport texture would be read back from the GPU every frame, so
## until its view frames its model and tells this one, it is the whole frame).
func _used() -> Rect2:
	if used_override.size.x > 0.0 and used_override.size.y > 0.0:
		return Rect2(used_override.position / sprite_density, used_override.size / sprite_density)
	if sprite is ViewportTexture:
		return Rect2(Vector2.ZERO, sprite.get_size())
	return Sprites.used_rect(sprite)


## The drawn frame on screen (unflipped), for a ghost of the sprite when the unit dies.
func sprite_frame() -> Rect2:
	return _silhouette()


## The whole sprite frame, centred in the sprite area so units of different heights line up
## on their middles. Gauges and chips hug the drawing inside the frame, not the frame.
func _silhouette() -> Rect2:
	var room := _drawing_room()
	var top := room.x if sprite != null or stacked else size.y * 0.12 + _bars_height()
	var avail := room.y - top
	if sprite != null:
		if sprite_at.size.x > 0.0:
			return sprite_at
		var s := _scale()
		var ts := _sprite_size() * s
		var used := _used()
		if feet_y >= 0.0:
			# On the floor: the drawing's lowest pixel on the feet line (less a flyer's lift), so
			# a short sprite and a tall one stand on the same ground.
			return Rect2(Vector2(floorf((size.x - ts.x) * 0.5), floorf(feet_y - hover - used.end.y * s)), ts)
		# Centre the drawing, not the frame: shift by the frame's own transparent margins.
		var margin_top := used.position.y * s
		var margin_bottom := (_sprite_size().y - used.end.y) * s
		var y := top + (avail - ts.y) * 0.5 + (margin_bottom - margin_top) * 0.5
		return Rect2(Vector2(floorf((size.x - ts.x) * 0.5), floorf(y)), ts)
	var w := size.x * 0.46
	var h := minf(avail, size.y * (0.78 if massive else 0.62))
	return Rect2(Vector2((size.x - w) * 0.5, top + (avail - h) * 0.5), Vector2(w, h))


## The top of what the view draws over the drawing (its gauges, or the drawing itself), in its
## own space: where a readout over the unit rests.
func drawn_top() -> float:
	var vis := _visible()
	if bars.is_empty() or dead:
		return vis.position.y
	if stacked:
		var top := _bars_top()
		for c in chip_layout():
			top = minf(top, (c[0] as Rect2).position.y)
		return top
	if bars_above:
		return _bars_top()
	return vis.position.y - FLOAT_LIFT


## The opaque part of the drawing on screen: what gauges and chips hug.
func _visible() -> Rect2:
	var sil := _silhouette()
	if sprite == null:
		return sil
	var used := _used()
	var s := _scale()
	return Rect2(sil.position + used.position * s, used.size * s)


func _has_pending() -> bool:
	for b in bars:
		if b.size() >= 4 and int(b[3]) != int(b[0]):
			return true
	for st in statuses:
		if st.size() >= 4 and st[3] == "preview":
			return true   # a buff on its way pulses
	if intent_pending and not intent_kind.is_empty():
		return true   # and an intent the die in hand changes
	if not reading.is_empty():
		return true   # and the chips the die in hand reads
	return _store_glows()


## A full store whose bar glows while full (the Cassowary's Spun Up): it pulses, so the
## view keeps drawing.
func _store_glows() -> bool:
	return store.size() >= 5 and bool(store[4]) and int(store[1]) > 0 and int(store[0]) >= int(store[1])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_holding = false
			_press_at = Time.get_ticks_msec() / 1000.0
			set_process(true)
		else:
			if _pressed and not _holding:
				tapped.emit()
			_pressed = false
			_holding = false
			# The loop stops itself once nothing plays: stopped here, a tear or a dropped signal
			# under the finger froze where it stood (Ryan, 25 October: SIG LOST held for ages).
			set_process(true)
		accept_event()


func _process(delta: float) -> void:
	if _pressed and not _holding and Time.get_ticks_msec() / 1000.0 - _press_at >= HOLD_SECONDS:
		_holding = true
		held.emit()
	if _shatter >= 0.0:
		_shatter += delta
		if _shatter > SHATTER_SECONDS:
			_shatter = -1.0
		queue_redraw()
	if _ripple >= 0.0:
		_ripple += delta
		if _ripple > RIPPLE_SECONDS:
			_ripple = -1.0
		queue_redraw()
	if _acquire >= 0.0:
		_acquire += delta
		if _acquire > ACQUIRE_SECONDS:
			_acquire = -1.0
		queue_redraw()
	if _glitch >= 0.0:
		_glitch += delta
		if _glitch > _glitch_for:
			_glitch = -1.0
		queue_redraw()
	if _spend >= 0.0:
		_spend += delta
		if _spend > SPEND_SECONDS:
			_spend = -1.0
		queue_redraw()
	if _shift >= 0.0:
		_shift += delta
		if _shift > SHIFT_SECONDS:
			_shift = -1.0
		queue_redraw()
	if _stall >= 0.0:
		_stall += delta
		if _stall > STALL_SECONDS:
			_stall = -1.0
		queue_redraw()
	if _word >= 0.0:
		_word += delta
		if _word > WORD_SECONDS:
			_word = -1.0
		queue_redraw()
	if (_has_pending() or breathe or acting) and visible and not dead:
		_t += delta
		queue_redraw()
	elif not _pressed and _shatter < 0.0 and _ripple < 0.0 and _acquire < 0.0 and _glitch < 0.0 and _spend < 0.0 and _shift < 0.0 and _stall < 0.0 and _word < 0.0:
		set_process(false)


func queue_refresh() -> void:
	if _has_pending() or breathe:
		set_process(true)
	queue_redraw()


## The shield just broke on this unit: a hex ring bursts outward and shards fly, in the
## shield's colour, over the drawing. Called by the skirmish screen as the blow lands.
func shatter_shield() -> void:
	_shatter = 0.0
	set_process(true)
	queue_redraw()


## A blow its shield took whole (the to-do's hit reaction, on Ryan's go of 3 November: it shows on
## the shield instead of the hull): the shield's hex lit over the drawing and rippling outward twice in the
## shield's blue, the machine under it untouched. Called by the skirmish screen as the blow lands.
func ripple_shield() -> void:
	_ripple = 0.0
	set_process(true)
	queue_redraw()


## The display locks onto this unit's intent (Ryan, 23 September: a feed being read, not a
## print): bracket corners collapse onto the intent chip, its number settles from a
## scramble, and the gauge's leader draws itself. Called when a round's intents appear and
## when a foe arrives.
func acquire() -> void:
	_acquire = 0.0
	set_process(true)
	queue_redraw()


## This unit's picture is input the display cannot hold for a moment (Ryan, 23 September:
## the corrupted side's tear on one unit, not only across the whole side). "tear": the
## sprite's slices jump sideways; "drop": the signal goes, the sprite fades under static
## and a tag says so.
func glitch(kind: String = "tear", seconds: float = 0.5) -> void:
	_glitch = 0.0
	_glitch_kind = kind
	_glitch_for = seconds
	set_process(true)
	queue_redraw()


## A stack spent from one of this unit's chips (the Nemesis's rage rolling its die again,
## Ryan, 13 October): the chip flashes hot, a ring and sparks burst off it and a "-1" rises.
## Called by the skirmish screen as the stack goes, before the die rolls. A status acting as its
## carrier's turn ends flares its chip the same way (`text` what rises off it, empty for none).
func spend_chip(glyph: String, text: String = "-1") -> void:
	_spend = 0.0
	_spend_glyph = glyph
	_spend_text = text
	# A capped store's stack goes from its bar (the rage, 22 October): the burst is on the
	# segment that just emptied, the count having already dropped.
	if store.size() >= 4 and str(store[3]) == glyph and int(store[1]) > 0:
		var at := clampi(int(store[0]), 0, int(store[1]) - 1)
		_chip_rects[glyph] = [_store_cell(at).grow(3.0), store[2], false]
	set_process(true)
	queue_redraw()


## The machine's form shifts as a spend lands (the Polar Bear seals or opens): a burst of rings, closing
## in on it as it seals or thrown off as it opens, and the word, SEALED or OPEN, rising off it.
func form_shift(sealing: bool) -> void:
	_shift = 0.0
	_shift_sealing = sealing
	set_process(true)
	queue_redraw()


## Its action lost to a stun in the foes' turn (Ryan, 9 December: "There needs to be a suppressed
## animation or something to indicate it's skipping its action"): the stun's chip, `glyph`, floods
## and throws its ring twice as the stun is spent, and `word` rises off the drawing on a plate in the
## chip's colour. The skirmish screen moves the view itself (its lurch caught short).
func stall(glyph: String, word: String) -> void:
	_stall = 0.0
	_stall_glyph = glyph
	_stall_word = word
	set_process(true)
	queue_redraw()


## The shell's hexagon round the drawing, `grow` past its usual size.
func _shell_points(vis: Rect2, grow: float) -> PackedVector2Array:
	var r := maxf(vis.size.x, vis.size.y) * 0.5 + 12.0 + grow
	var c := vis.get_center()
	var pts := PackedVector2Array()
	for k in range(7):
		var a := PI / 6.0 + TAU * float(k % 6) / 6.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.78))   # a touch flattened, as the floor lies
	return pts


func _draw_shell(vis: Rect2) -> void:
	var col := Palette.SHIELD
	if shell:
		var pts := _shell_points(vis, 0.0)
		draw_colored_polygon(pts, Color(col, 0.08))
		draw_polyline(pts, Color(Palette.BG, 0.85), 7.0)
		draw_polyline(pts, col, 3.5)
	if _shift < 0.0:
		return
	var t := clampf(_shift / SHIFT_SECONDS, 0.0, 1.0)
	for k in range(3):
		# Three rings a beat apart: closing onto the shell as it seals, thrown off it as it opens.
		var u := clampf(t * 1.6 - k * 0.22, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var grow := (1.0 - u) * 70.0 if _shift_sealing else u * 70.0
		var a := (u if _shift_sealing else 1.0 - u) * 0.9
		draw_polyline(_shell_points(vis, grow), Color(Palette.BG, a * 0.7), 6.0)
		draw_polyline(_shell_points(vis, grow), Color(col, a), 3.0)
	_draw_rising_word(vis, "SEALED" if _shift_sealing else "OPEN", col, t, vis.position.y - 8.0)


## A word rising from `from_y` on a dark plate edged in `col`, centred on the drawing, `t` from 0 to 1
## over its life, fading in its last part: the form's SEALED or OPEN off a machine's top, a stun's
## name off a foe's middle (its chips stand over its top), a cause's name off its machine's (rise_word),
## `px` its letters' size.
func _draw_rising_word(vis: Rect2, word: String, col: Color, t: float, from_y: float, px: int = 22) -> void:
	var font := Hud.display_bold()
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var y := from_y - 26.0 * t
	var plate := Rect2(vis.get_center().x - w * 0.5 - 8.0, y - float(px), w + 16.0, float(px) + 8.0)
	var fade := 1.0 - maxf(0.0, t - 0.6) / 0.4
	Hud.box(self, plate, 4.0, Color(Palette.BG, 0.9 * fade), Color(col, fade), 2.0)
	draw_string(font, Vector2(plate.position.x, plate.end.y - roundf(float(px) * 0.36)), word, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, px, Color(col, fade))


## A name rising off the drawing on its plate, edged and lettered in `col`: what has no chip of its own
## naming itself as it acts (Ryan, 20 December, of a spend's steps in order): a passive, the Storm
## Petrel's Hardlight Generator standing up shield from the spend's heat; a printed Volatile's hull.
func rise_word(word: String, col: Color) -> void:
	_word = 0.0
	_word_text = word
	_word_col = col
	set_process(true)
	queue_redraw()


## The opaque part of the drawing, in this view's pixels, for anything drawn around the
## unit from outside (the feed's analysis boxes).
func drawing_rect() -> Rect2:
	return _visible()


## The sprite drawn torn: seven slices, most holding, a few thrown sideways and one tinted;
## a dropped signal draws them faint under static with a tag.
func _draw_glitched(frame: Rect2) -> void:
	var drop := _glitch_kind == "drop"
	var tick := int(_glitch * 24.0)   # the slices hold a new position for a few frames each
	var ts := sprite.get_size()
	var n := 7
	for k in range(n):
		var f0 := float(k) / float(n)
		var f1 := float(k + 1) / float(n)
		var src := Rect2(0.0, ts.y * f0, ts.x, ts.y * (f1 - f0))
		# A tear throws slices sideways; a dropped signal barely moves them (Ryan, 23 September:
		# the two read alike), it fades the picture and fills it with static.
		var off := (Hud.noise(tick * 1.3 + k * 0.77 + breathe_phase) - 0.5) * (6.0 if drop else 18.0)
		if Hud.noise(tick * 2.1 + k * 0.31 + breathe_phase) < (0.7 if drop else 0.4):
			off = 0.0
		var dst := Rect2(Vector2(frame.position.x + off, frame.position.y + frame.size.y * f0), Vector2(frame.size.x, frame.size.y * (f1 - f0)))
		var mod := Color.WHITE
		if drop:
			mod = Color(1, 1, 1, 0.12 + 0.18 * Hud.noise(tick + k * 0.5))
		elif Hud.noise(tick * 3.3 + k * 0.17) > 0.8:
			mod = Color(1.3, 0.6, 1.6)   # a slice in the enemy's violet (30 October; it was red)
		draw_texture_rect_region(sprite, dst, src, mod)
	if drop:
		var r := frame.abs()
		for j in range(22):
			var yy := r.position.y + Hud.noise(tick * 0.7 + j * 0.61) * r.size.y
			var x0 := r.position.x + Hud.noise(tick * 1.9 + j * 0.23) * r.size.x * 0.6
			var w := r.size.x * (0.15 + 0.4 * Hud.noise(tick * 0.4 + j * 0.83))
			draw_rect(Rect2(x0, yy, w, 1.0), Color(Palette.HUD, 0.3 + 0.3 * Hud.noise(tick * 1.1 + j)))
		# The tag on a dark plate, in the enemy's colour, blinking slowly.
		if int(_glitch * 3.0) % 2 == 0:
			var font := Hud.display_bold()
			var tw := font.get_string_size("SIG LOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var plate := Rect2(r.get_center().x - tw * 0.5 - 8.0, r.get_center().y - 13.0, tw + 16.0, 26.0)
			Hud.box(self, plate, 4.0, Color(Palette.BG, 0.9), Palette.ENEMY, 1.2)
			draw_string(font, Vector2(plate.position.x, plate.get_center().y + 6.0), "SIG LOST", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 16, Palette.ENEMY)


func _draw_shatter(vis: Rect2) -> void:
	var t := clampf(_shatter / SHATTER_SECONDS, 0.0, 1.0)
	var c := vis.get_center()
	var r0 := minf(vis.size.x, vis.size.y) * 0.42
	var ring := Color(Palette.SHIELD, (1.0 - t) * 0.9)
	draw_polyline(Hex.corners(c, r0 * (1.0 + t * 0.9)), ring, 2.5 * (1.0 - t * 0.6), true)
	if t < 0.5:
		draw_polyline(Hex.corners(c, r0 * (1.0 + t * 0.4)), Color(Color.WHITE, (0.5 - t) * 1.2), 1.5, true)
	for k in range(8):
		var ang := TAU * float(k) / 8.0 + 0.3
		var dir := Vector2(cos(ang), sin(ang))
		var a := c + dir * r0 * (0.6 + t * 1.6)
		var b := a + dir * (10.0 + 14.0 * (1.0 - t))
		draw_line(a, b, Color(Palette.SHIELD, (1.0 - t) * 0.8), 2.0)


func _draw_ripple(vis: Rect2) -> void:
	var t := clampf(_ripple / RIPPLE_SECONDS, 0.0, 1.0)
	var c := vis.get_center()
	var r0 := minf(vis.size.x, vis.size.y) * 0.46
	# The shield's face lit for a moment, then two rings running out over it, the second behind.
	if t < 0.45:
		draw_colored_polygon(Hex.corners(c, r0), Color(Palette.SHIELD, 0.32 * (1.0 - t / 0.45)))
	draw_polyline(_closed_hex(c, r0), Color(Palette.SHIELD, 0.9 * (1.0 - t)), 3.0, true)
	for lag in [0.0, 0.25]:
		var u := clampf((t - lag) / (1.0 - lag), 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		draw_polyline(_closed_hex(c, r0 * (1.0 + u * 0.35)), Color(Palette.SHIELD, 0.95 * (1.0 - u)), 3.5 * (1.0 - u * 0.5), true)


static func _closed_hex(c: Vector2, r: float) -> PackedVector2Array:
	var pts := Hex.corners(c, r)
	pts.append(pts[0])
	return pts


## A spent chip's outline at `rect`: an Ability's hexagon, else the square chip's, cut `cut` at its
## corners.
static func _spend_outline(rect: Rect2, cut: float, hexed: bool) -> PackedVector2Array:
	return ability_outline(rect) if hexed else Hud.cut(rect, cut)


## The stack going (spend_chip): hot and loud, since every effect judged on the phone has come
## back hotter. Drawn over the chip, or where the chip was when that was its last stack.
func _draw_spend(mono: Font) -> void:
	if _spend < 0.0 or not _chip_rects.has(_spend_glyph):
		return
	var t := clampf(_spend / SPEND_SECONDS, 0.0, 1.0)
	var rect: Rect2 = _chip_rects[_spend_glyph][0]
	var col: Color = _chip_rects[_spend_glyph][1]
	_draw_chip_flare(rect, col, _chip_rects[_spend_glyph][2], t)
	if _spend_text.is_empty():
		return
	# The count going: a -1 rising off the chip, on a dark edge so it holds over any ground.
	var y := rect.position.y - 8.0 - 30.0 * t
	draw_string_outline(mono, Vector2(rect.position.x - 20.0, y), _spend_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 40.0, 22, 4, Color(Palette.BG, (1.0 - t * t) * 0.9))
	draw_string(mono, Vector2(rect.position.x - 20.0, y), _spend_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 40.0, 22, Color(col, 1.0 - t * t))


## A chip flaring at `rect`, `t` from 0 to 1 over a spend's beat: it floods with its colour, white at
## the core for the first moment, in its own outline (an Ability's hexagon), and a ring bursts off it
## with sparks flying ahead (a stack spent, a stun spent with the action it took).
func _draw_chip_flare(rect: Rect2, col: Color, hexed: bool, t: float) -> void:
	var c := rect.get_center()
	Hud.fill_poly(self, _spend_outline(rect.grow(3.0 * (1.0 - t)), 4.0, hexed), Color(col, 0.9 * (1.0 - t)))
	if t < 0.35:
		Hud.fill_poly(self, _spend_outline(rect.grow(-5.0), 3.0, hexed), Color(Color.WHITE, (0.35 - t) * 2.6))
	Hud.stroke_poly(self, _spend_outline(rect.grow(4.0 + 34.0 * t), 6.0, hexed), Color(col, 1.0 - t), 3.5 * (1.0 - t * 0.5))
	for k in range(10):
		var ang := TAU * float(k) / 10.0 + 0.2
		var dir := Vector2(cos(ang), sin(ang) * 0.7)
		var a := c + dir * (rect.size.x * 0.5 + 40.0 * t)
		draw_line(a, a + dir * (9.0 + 13.0 * (1.0 - t)), Color(col, (1.0 - t) * 0.95), 2.5)


## The action lost (stall): the stun's chip flares at each of STALL_FLARES, and its word rises off
## the drawing in the chip's colour (the enemy's where the chip is not drawn).
func _draw_stall(vis: Rect2) -> void:
	if _stall < 0.0:
		return
	var col := Palette.ENEMY
	if _chip_rects.has(_stall_glyph):
		var rect: Rect2 = _chip_rects[_stall_glyph][0]
		col = _chip_rects[_stall_glyph][1]
		for at in STALL_FLARES:
			var ft := (_stall - float(at)) / SPEND_SECONDS
			if ft >= 0.0 and ft < 1.0:
				_draw_chip_flare(rect, col, _chip_rects[_stall_glyph][2], ft)
	_draw_rising_word(vis, _stall_word, col, clampf(_stall / STALL_SECONDS, 0.0, 1.0), vis.get_center().y + 20.0)


func _draw() -> void:
	var hud := Palette.HUD
	var mono := Hud.mono()
	var sil := _silhouette()
	var vis := _visible()
	var act := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * ACT_RATE) if acting and not dead else -1.0
	var act_col := act_colour if act_colour.a > 0.0 else Palette.ENEMY
	if act >= 0.0:
		# The acting foe's glow, behind everything it draws.
		Hud.fill_poly(self, Hud.cut(vis.grow(12.0), 12.0), Color(act_col, 0.18 + 0.17 * act))
		Hud.stroke_poly(self, Hud.cut(vis.grow(12.0), 12.0), Color(act_col, 0.35 + 0.3 * act), 2.0)
	if sprite != null and ground_shadow:
		var foot := ground_at if ground_at.x >= 0.0 else Vector2(vis.get_center().x, vis.end.y + hover - 1.0)
		var rx := shadow_rx if shadow_rx > 0.0 else vis.size.x * (0.4 if hover > 0.0 else 0.5)
		_draw_shadow(foot, rx, 0.2 if dead else (0.28 if hover > 0.0 else 0.42))
	if sprite != null:
		var breath := breath_frame()
		var frame: Rect2 = breath[0]
		if flip_h:
			frame = Rect2(Vector2(frame.end.x, frame.position.y), Vector2(-frame.size.x, frame.size.y))
		if _glitch >= 0.0 and not dead:
			_draw_glitched(frame)
		else:
			var lean: Transform2D = breath[1]
			if lean != Transform2D.IDENTITY:
				draw_set_transform_matrix(lean)
			draw_texture_rect(sprite, frame, false, Color(0.3, 0.3, 0.3) if dead else (Color(1, 1, 1, 0.22) if away else Color.WHITE))
			if lean != Transform2D.IDENTITY:
				draw_set_transform_matrix(Transform2D.IDENTITY)
		if away and not dead:
			_draw_dashed(vis.grow(6.0), Palette.ENEMY, 3.0)   # round the drawing itself: the field's views are wider than their machines
	elif empty_pad:
		# A place on the floor: a shadow with a dashed rim where a foe would stand.
		var foot := Vector2(size.x * 0.5, feet_y if feet_y >= 0.0 else sil.end.y - 6.0)
		var rx := size.x * 0.36
		_draw_shadow(foot, rx, 0.3)
		for k in range(16):
			if k % 2 == 0:
				var a0 := TAU * float(k) / 16.0
				var a1 := TAU * float(k + 1) / 16.0
				draw_line(foot + Vector2(cos(a0) * rx, sin(a0) * rx * shadow_ratio), foot + Vector2(cos(a1) * rx, sin(a1) * rx * shadow_ratio), Color(0, 0, 0, 0.5), 2.0)
	else:
		var edge := Color(Palette.LOSS_DIM if dead else hud, 0.4)
		Hud.box(self, sil, 10.0, Color(Palette.PANEL_RAISED, 0.9), edge, 1.0)
	if dead:
		draw_line(vis.position, vis.end, Palette.LOSS_DIM, 2.0)
		draw_line(Vector2(vis.position.x, vis.end.y), Vector2(vis.end.x, vis.position.y), Palette.LOSS_DIM, 2.0)
	if highlight:
		Hud.brackets(self, vis.grow(6.0), 14.0, Palette.TARGET, 2.0)
	if act >= 0.0:
		# Heavy corners breathing round the acting foe, on a dark edge so they hold on any ground.
		var r := vis.grow(14.0 + 4.0 * act)
		Hud.brackets(self, r, 22.0, Color(Palette.BG, 0.8), 7.0)
		Hud.brackets(self, r, 22.0, act_col, 4.0)
	if _shatter >= 0.0:
		_draw_shatter(vis)
	if (shell or _shift >= 0.0) and not dead:
		_draw_shell(vis)
	if _ripple >= 0.0:
		_draw_ripple(vis)

	# Every gauge has a dark ground of its own shape (Ryan, 23 September: the plate under the
	# stack was a box; the bars keep the chamfer and the ground keeps them readable on
	# terrain). Gauges and chips stand a little off the drawing, not against it.
	if not bars.is_empty() and not dead:
		if bars_above:
			# Full-width gauges stacked above the drawing: hull, shield, heat.
			var bx := size.x * 0.1
			var bw := size.x * 0.8
			var y := _bars_top()
			for b in bars:
				_gauge(Rect2(bx, y, bw, BAR_H), b)
				y += BAR_STEP
			# A capped store's bar nestles under them, the heat's last, in their shape.
			if _store_step() > 0.0:
				_draw_store(Rect2(bx, y, bw, BAR_H))
				y += _store_step()
		else:
			# One small gauge floating above the drawing's top-right, with a leader dropping
			# from a third of the way along its underside, diagonally down-left onto the sprite.
			# On acquire the leader draws itself.
			var bx := _float_x()
			var y := vis.position.y - FLOAT_LIFT
			var from := Vector2(bx + FLOAT_BAR_W / 3.0, y + BAR_H)
			var reach := 1.0 if _acquire < 0.0 else clampf(_acquire / (ACQUIRE_SECONDS * 0.6), 0.0, 1.0)
			if reach > 0.0:
				# Thicker, on a dark edge, so it holds on the phone and on the other world's
				# green when the HUD is green (Ryan, 28 September).
				var tip := from + Vector2(-LEADER, LEADER) * reach
				draw_line(from, tip, Color(Palette.BG, 0.7), 5.0)
				draw_line(from, tip, Color(hud, 1.0), 3.0)
			for b in bars:
				_gauge(Rect2(bx, y, FLOAT_BAR_W, BAR_H), b)
				y -= BAR_STEP

	# Quiet readout for an empty slot.
	if not intent.is_empty() and not dead and sprite == null and intent_kind.is_empty():
		draw_string(mono, Vector2(0, sil.get_center().y + 5.0), "[%s]" % intent, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(hud, 0.45 if intent_dim else 0.95))

	if dead:
		return
	if not chips_apart:
		draw_chips(self)
	_draw_spend(mono)
	_draw_stall(vis)
	if _word >= 0.0:
		_draw_rising_word(vis, _word_text, _word_col, clampf(_word / WORD_SECONDS, 0.0, 1.0), vis.get_center().y + 20.0, WORD_PX)


## The chips round the drawing, the statuses, centred in rows that wrap at the view's width
## (Ryan, 2 November: "chips can go off the sides of the screen if there are too many ... Need
## to wrap rows"), each row kept on the screen (chip_layout); the intent's plate apart from them
## (intent_rect), drawn at its scale. Drawn on `ci` in the view's own space: the view itself, or a
## ChipLayer's plate over the intent lines when `chips_apart` (Ryan, 24 November: the lines run
## "under the chips layer but over the sprite layer").
func draw_chips(ci: CanvasItem) -> void:
	if dead:
		return
	var mono := Hud.mono()
	var acq := clampf(_acquire / ACQUIRE_SECONDS, 0.0, 1.0) if _acquire >= 0.0 else 1.0
	for laid_chip in chip_layout():
		var rect: Rect2 = laid_chip[0]
		var ch: Array = laid_chip[1]
		_chip_rects[ch[0]] = [rect, role_colour(chip_role(ch), ch[2]), ch.size() > 3 and str(ch[3]) == "ability"]
		draw_chip(ci, rect, ch, mono, null, beat() if reading.has(str(ch[0])) else 1.0)
	var ir := intent_rect()
	if ir.size.x > 0.0:
		var ich := intent_chip()
		var locking := acq < 1.0
		var txt: String = ich[1]
		if locking and acq < SCRAMBLE_PART:
			txt = Hud.scramble(txt, int(Time.get_ticks_msec() / 45), get_instance_id() % 97)
		# A number the die in hand changes pulses on the coming chips' clock, its plate steady under
		# it, so it reads as the preview's by its motion, never by a hue.
		var pulse := beat() if intent_pending else 1.0
		draw_intent(ci, ir, ich, mono, txt, pulse, intent_pad)
		if locking:
			# The lock: bracket corners collapsing onto the plate, fading as they land.
			Hud.brackets(ci, ir.grow(3.0 + 18.0 * (1.0 - acq)), 10.0, Color(ich[2], 1.0 - acq * 0.7), 2.0)


## The chips as they lay out, in order: [[Rect2 in the view, the chip], ...]: rows that wrap at
## `chip_wrap` (the view's width when none), each centred on the view and held on the screen, the
## first row just under the drawing, or over a stacked view's gauge with each further row over the
## last, so a row that comes never moves the rows already shown. Empty for a dead unit or one with no
## chips. The intent stands apart (intent_rect).
func chip_layout() -> Array:
	var out: Array = []
	if dead:
		return out
	var hud := Palette.HUD
	var mono := Hud.mono()
	var chips: Array = []
	for s in statuses:
		chips.append([s[0], str(s[1]), s[2] if s.size() >= 3 else hud, s[3] if s.size() >= 4 else "status", [], s[4] if s.size() >= 5 else ""])
	if chips.is_empty():
		return out
	var widths: Array[float] = []
	for ch in chips:
		widths.append(chip_width(mono, ch))
	var rows := chip_rows(widths, chip_wrap if chip_wrap > 0.0 else size.x)
	var span := screen_span()
	var h := chip_h()
	var step := h + row_gap()
	var cy := minf(_visible().end.y + GAP, size.y - 2.0) + h * 0.5
	cy = minf(cy, size.y - h * 0.5 - 1.0)
	if stacked:
		cy = (_bars_top() if not bars.is_empty() else _visible().position.y) - STACK_CHIP_GAP - h * 0.5
		step = -step
	for row in rows:
		var total := 0.0
		for i in row:
			total += widths[i] + CHIP_GAP
		total -= CHIP_GAP
		var x := floorf((size.x - total) * 0.5)
		x = clampf(x, span.x, maxf(span.x, span.y - total))
		for i in row:
			out.append([Rect2(x, cy - h * 0.5, widths[i], h), chips[i]])
			x += widths[i] + CHIP_GAP
		cy += step
	return out


## The screen's span in the view's x, inset 2 px: [left, right] (unbounded without a parent), the
## view where it stands, or at `at` in its parent (where it rests: SkirmishScreen._fit_plates).
func screen_span(at := NAN) -> Vector2:
	var parent := get_parent() as Control
	if parent == null:
		return Vector2(-INF, INF)
	var x := position.x if is_nan(at) else at
	return Vector2(2.0 - x, parent.size.x - x - 2.0)


## The intent as its plate draws it ([glyph, text, Color, "intent", riders, strikes, lost]), or empty
## for none.
func intent_chip() -> Array:
	if intent_kind.is_empty():
		return []
	return [Glyphs.intent_for(intent_kind), str(intent_value) if intent_value > 0 else "", Palette.ROLE_INTENT if is_enemy else Palette.HUD, "intent", intent_riders,
		intent_strikes if intent_value > 0 else 1, intent_lost]


## The intent's plate in the view, as drawn, keeping `intent_pad` of its padding: over the drawing,
## left of the floating gauge, its bottom level with the gauge's lowest bar, held on the screen; a
## stacked view's under its feet line at its own size (Ryan, 12 December: "Go with normal size"),
## where plate_left puts it, so a rank's plates stand in one row whatever each drawing's height (2
## December: "Intents can afford to be big, so they can take up a whole row"). An empty rect for a
## dead unit or one showing no intent.
func intent_rect() -> Rect2:
	if dead or intent_kind.is_empty():
		return Rect2()
	var w := chip_width(Hud.mono(), intent_chip(), intent_pad)
	var vis := _visible()
	if stacked:
		var foot := feet_y if feet_y >= 0.0 else vis.end.y
		return Rect2(plate_left(vis.get_center().x, screen_span(), w), foot + STACK_PLATE_GAP, w, INTENT_H)
	var span := screen_span()
	var x := floorf(vis.get_center().x - w * 0.5)
	if not bars.is_empty() and not bars_above:
		x = minf(x, _float_x() - 6.0 - w)   # clear of the floating gauge at the drawing's top-right, its pointer still on the drawing
	x = clampf(x, span.x, maxf(span.x, span.y - w))
	var bottom := vis.position.y - FLOAT_LIFT + BAR_H   # the floating gauge's lowest bar's bottom (_draw)
	return Rect2(x, bottom - INTENT_H, w, INTENT_H)


## Where a stacked view's plate `w` wide stands in its x: centred under its drawing's `centre` and held
## inside the screen's `span` (intent_rect, and SkirmishScreen._fit_plates trying a padding).
static func plate_left(centre: float, span: Vector2, w: float) -> float:
	return clampf(floorf(centre - w * 0.5), span.x, maxf(span.x, span.y - w))


## The plate's width as (what its marks take, what all of its padding takes): keeping `pad` of its
## padding it is the first and `pad` times the second (draw_intent), so a fit tries a padding without
## measuring the plate again. Zero for no intent.
func plate_widths() -> Vector2:
	var ch := intent_chip()
	if ch.is_empty():
		return Vector2.ZERO
	var mono := Hud.mono()
	var bare := draw_intent(null, Rect2(), ch, mono, null, 1.0, 0.0)
	return Vector2(bare, draw_intent(null, Rect2(), ch, mono) - bare)


## The floating gauge's left edge (a foe's): at the drawing's top-right, held in the view.
func _float_x() -> float:
	var vis := _visible()
	return minf(vis.end.x - 10.0, size.x - FLOAT_BAR_W - 2.0)


## Where a foe's intent line leaves it: from under the centre of its intent plate (Ryan, 5 December:
## "Let's put the intent lines originating from under the center of the intent chip"), the plate drawn
## over the line by the chip layer (draw_chips); with no plate, the bottom centre of its drawing.
func intent_anchor_global() -> Vector2:
	var ir := intent_rect()
	if ir.size.x > 0.0:
		return get_global_transform() * ir.get_center()
	var vis := _visible()
	return get_global_transform() * Vector2(vis.get_center().x, vis.end.y)


## Where a foe's intent line lands on a machine: the top centre of its gauges, the hull's bar
## (Ryan, 24 November: "The intents should point to the top center of the machine's health bar"),
## or the top of its drawing with no gauges above it; several lines on one machine stand apart along
## that edge, each carrying what its blows take there (bar_anchor_at).
func bar_anchor_global() -> Vector2:
	return bar_anchor_at(0.5)


## A point on the top edge of the unit's gauges, `t` of the way across them (0 their left end, 1
## their right, 0.5 the middle bar_anchor_global gives), or across the drawing's top for a unit with
## none: where the intent lines landing on it end, spread in the order their blows land
## (SkirmishScreen._refresh_arrows), so the results they carry stand apart.
func bar_anchor_at(t: float) -> Vector2:
	if bars_above and not bars.is_empty() and not dead:
		return get_global_transform() * Vector2(size.x * (0.1 + 0.8 * t), _bars_top())
	var vis := _visible()
	return get_global_transform() * Vector2(lerpf(vis.position.x, vis.end.x, t), vis.position.y)


## The chips' rows: each as many chips, in order, as fit `wrap` with their gaps, a chip wider than
## the row on a row of its own. Index lists, the first row first.
static func chip_rows(widths: Array, wrap: float) -> Array:
	var rows: Array = [[]]
	var run := 0.0
	for i in range(widths.size()):
		var w := float(widths[i])
		var row: Array = rows.back()
		if not row.is_empty() and run + CHIP_GAP + w > wrap:
			rows.append([i])
			run = w
		else:
			run += (CHIP_GAP if not row.is_empty() else 0.0) + w
			row.append(i)
	return rows


## A status chip's height and the gap between two rows of them.
static func chip_h() -> float:
	return TILE


static func row_gap() -> float:
	return TILE_ROW_GAP


static func _is_intent(ch: Array) -> bool:
	return ch.size() > 3 and str(ch[3]) == "intent"


## A count as a square chip's corner shows it: the stacks alone, the multiplication sign and any
## sign of more or less gone ("×2", "+2" and "-2" are 2; Ryan, 24 November: "chips with stacks
## don't need + or -").
static func corner_text(t: String) -> String:
	return t.lstrip("+-×")


## A chip's width: an intent's plate keeping `pad` of its padding (draw_intent), else a square tile,
## an Ability's hexagon included (its tips stand past the tile up and down, never across). `ch` is
## [glyph, text, Color, kind, riders].
static func chip_width(mono: Font, ch: Array, pad := 1.0) -> float:
	if _is_intent(ch):
		return draw_intent(null, Rect2(), ch, mono, null, 1.0, pad)
	return TILE


## One chip in `rect` on `ci` (the field's views, a readout's mark), in its role's colour
## (chip_role): its frame by its kind (a coming status's dashed pulse, an Ability's hexagon, a
## status's box), its glyph, its text (`txt`, or its own), then each rider after a divider, its
## mark and its number in its own colour (`ch` [glyph, text, Color, kind, riders, what]); `pulse`
## the alpha of its frame, glyph and count (a chip the die in hand reads), its plate steady.
static func draw_chip(ci: CanvasItem, rect: Rect2, ch: Array, mono: Font, txt = null, pulse := 1.0) -> void:
	if _is_intent(ch):
		draw_intent(ci, rect, ch, mono, txt, pulse)
		return
	_draw_tile(ci, rect, ch, mono, txt, pulse)


## The coming chips' beat, every pending mark's alpha on one clock: from 0.3 to whole and back.
static func beat() -> float:
	return 0.3 + 0.7 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * PENDING_RATE))


## A status chip as a square tile in its role's colour (chip_role; Ryan, 4 December: "Whole, for
## sure"; before it each status wore its own colour and a buff or a debuff a wedge): its frame by
## its kind (a coming status's dashed pulse, an Ability's hexagon, a status's box), its glyph
## centred, and its number at the bottom-right corner on a dark outline. Death's chip is a solid darker
## red inside a black border (Ryan, 7 December: "[Death] solid is good actually. use that"); an Ability is an edged hexagon,
## pointy-top (ability_outline).
const DEATH_BORDER := 3.0   # the black border round Death's solid tile, inside the tile (Ryan, 4 December: "it wants a border, I guess in black")

static func _draw_tile(ci: CanvasItem, rect: Rect2, ch: Array, mono: Font, txt = null, pulse := 1.0) -> void:
	var role := chip_role(ch)
	var col := role_colour(role, ch[2])   # the glyph's and the number's
	col.a *= pulse
	var edge := col                       # the frame's
	var kind := str(ch[3]) if ch.size() > 3 else "status"
	var glyph_col := col
	if kind == "preview":
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * PENDING_RATE)
		if role == "death":
			# Death's solid tile (4 December: "maybe the only Filled one"; "if filled, it wants a border,
			# I guess in black. If filled it also probably wants to be a little darker, even"): a darker
			# red inside a black border, pulsing as a coming chip does but never so faint that the glyph
			# cut out of it is lost, the border steady.
			Hud.fill_poly(ci, Hud.cut(rect, 4.0), Palette.BG)
			col = Color(Palette.ROLE_DEATH_SOLID, 0.6 + 0.4 * beat)
			Hud.fill_poly(ci, Hud.cut(rect.grow(-DEATH_BORDER), 3.0), col)
			glyph_col = Palette.BG
		else:
			Hud.fill_poly(ci, Hud.cut(rect, 4.0), Color(Palette.BG, 0.94))
			col = Color(col, 0.3 + 0.7 * beat)
			edge = Color(edge, col.a)
			glyph_col = col
			dashed_rect(ci, rect, edge, 2.0)
	elif kind == "ability":
		_draw_hex(ci, ability_outline(rect), edge)
	else:
		Hud.box(ci, rect, 4.0, Color(Palette.BG, 0.94), edge, 1.5)
	var text := corner_text(str(ch[1]) if txt == null else str(txt))
	Glyphs.draw(ci, str(ch[0]), rect.get_center(), TILE_GLYPH, glyph_col, 2.2)   # centred whether or not a count holds its corner (Ryan, 24 November)
	if not text.is_empty():
		_draw_count(ci, rect, text, col)


## The Ability chip's hexagon, a dark plate edged in the Ability's colour with its glyph in it, apart
## from a buff's or a debuff's box by its outline (Ryan, 2 December: "if they should just be a
## different shape altogether to differentiate them"; 4 December: "Make Ability edged not solid",
## "Go hex for Ability icons"), pointy-top ("Go with Pointy top, it stands out more"). Its edge is
## heavier than a status box's so its outline reads at a glance on the phone, and its corner radius
## over the tile's half side: about the area of the boxes beside it, a little taller than the tile,
## its tips 2 px past it up and down, inside the rows' gap (TILE_ROW_GAP).
const ABILITY_EDGE := 2.5
const ABILITY_HEX := 20.0 / 18.0

## An Ability chip's outline in its slot `rect`, pointy-top, clockwise.
static func ability_outline(rect: Rect2) -> PackedVector2Array:
	return Hex.corners(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.5 * ABILITY_HEX)


## The hexagon on `ci`: a dark rim round it for any ground, then a dark plate edged in `edge`, its
## edge `width` wide (a readout's smaller chip a little lighter). Its edges antialiased, as its slants
## need where a square chip's do not; the outline starts mid-side, so no joint falls on a corner.
static func _draw_hex(ci: CanvasItem, pts: PackedVector2Array, edge: Color, width: float = ABILITY_EDGE) -> void:
	var mid := (pts[pts.size() - 1] + pts[0]) * 0.5
	var ring := PackedVector2Array([mid])
	ring.append_array(pts)
	ring.append(mid)
	ci.draw_polyline(ring, Color(Palette.BG, 0.95 * edge.a), width + 3.0, true)
	ci.draw_colored_polygon(pts, Color(Palette.BG, 0.94 * edge.a))
	ci.draw_polyline(ring, edge, width, true)


## What a chip is for, its colour's role: "intent" (a Sprite's plate), "death" (the skull: a Frame
## the round wrecks, a Sprite it defeats; Ryan, 4 December: "So that just leaves Death"), "heat" (the
## overheat, with the burn it forecasts, in heat's orange: Ryan, 5 December, "Debuffs to ff2000 heat
## ff6000"), "ability", "buff", "debuff", or "" (a store, the reboot, a Sprite's
## swallow: its own colour).
static func chip_role(ch: Array) -> String:
	if _is_intent(ch):
		return "intent"
	var what := str(ch[5]) if ch.size() > 5 else ""
	if what == "death":
		return "death"
	if str(ch[0]) == "heat":
		return "heat"
	if ch.size() > 3 and str(ch[3]) == "ability":
		return "ability"
	return what if what == "buff" or what == "debuff" else ""


## A chip row's colour as the field draws it, for a readout's line of it ([glyph, text, readout,
## Color, kind, what]): its role's, else its own.
static func row_colour(r: Array) -> Color:
	var own: Color = r[3]
	return role_colour(chip_role([r[0], r[1], own, r[4] if r.size() > 4 else "status", [], r[5] if r.size() > 5 else ""]), own)


## A chip row's frame as the field draws it (_draw_tile), for a readout's line of it: "death" (the
## solid tile), "preview" (a coming chip's dashed pulse), "ability" (the hexagon) or "" (a box).
static func row_frame(r: Array) -> String:
	var kind := str(r[4]) if r.size() > 4 else "status"
	if kind == "preview":
		return "death" if r.size() > 5 and str(r[5]) == "death" else "preview"
	return "ability" if kind == "ability" else ""


## A role's colour (Palette's ROLE_ colours; heat's own red for heat), else `own`.
static func role_colour(role: String, own: Color) -> Color:
	match role:
		"buff":
			return Palette.ROLE_BUFF
		"debuff":
			return Palette.ROLE_DEBUFF
		"ability":
			return Palette.ROLE_ABILITY
		"intent":
			return Palette.ROLE_INTENT
		"death":
			return Palette.ROLE_DEATH
		"heat":
			return Palette.HEAT
	return own


## A square chip's number at its bottom-right corner, standing a little past it.
static func _draw_count(ci: CanvasItem, rect: Rect2, text: String, col: Color) -> void:
	var font := Hud.display_bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TILE_TEXT).x
	var at := Vector2(rect.end.x + 3.0 - w, rect.end.y + 4.0)
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TILE_TEXT, 6, Color(Palette.BG, 0.95 * col.a))
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TILE_TEXT, Color(Palette.INK, col.a))


## A foe's intent plate in `rect` on `ci`, or with `ci` null only measured: returns its width. A
## dark plate edged in the intent's colour, its glyph and number in that colour (`txt`, or its own),
## past one hit the strikes mark and their count after the number (`ch[5]`), each rider after a
## divider, its mark and number in its own colour (its term's); `pulse` the alpha of everything on
## the plate (a pending number's beat), the plate itself steady; a turn the die in hand takes
## (`ch[6]`) strikes it through corner to corner, pulsing with its marks. `pad` is the share of its
## padding it keeps, every gap between its edges, its marks and its dividers (1 all of it; less where
## plates would touch, SkirmishScreen._fit_plates).
static func draw_intent(ci: CanvasItem, rect: Rect2, ch: Array, mono: Font, txt = null, pulse := 1.0, pad := 1.0) -> float:
	var col := Color(role_colour("intent", ch[2]), (ch[2] as Color).a)   # the plate in Intent's colour, whatever the chip's own (Ryan, 4 December: "Whole, for sure")
	var edge := col
	var font := Hud.display_bold()
	var text := str(ch[1]) if txt == null else str(txt)
	var riders: Array = ch[4] if ch.size() > 4 else []
	var strikes := int(ch[5]) if ch.size() > 5 else 1
	var lost := bool(ch[6]) if ch.size() > 6 else false
	var cy := rect.get_center().y
	if ci != null:
		Hud.fill_poly(ci, Hud.cut(rect.grow(2.0), 8.0), Color(Palette.BG, 0.9 * col.a))   # a dark edge outside the colour's, for any ground
		Hud.fill_poly(ci, Hud.cut(rect, 7.0), Color(Palette.BG, 0.94 * col.a))
	col.a *= pulse   # a pending number's pulse: its marks, never its plate
	if ci != null:
		Hud.stroke_poly(ci, Hud.cut(rect, 7.0), Color(edge, col.a), 3.0)
	var x := rect.position.x + INTENT_PAD * pad
	if ci != null:
		Glyphs.draw(ci, str(ch[0]), Vector2(x + INTENT_GLYPH * 0.5, cy), INTENT_GLYPH, col, 3.0)
	x += INTENT_GLYPH
	if not text.is_empty():
		x += 3.0 * pad
		if ci != null:
			ci.draw_string(font, Vector2(x, cy + INTENT_TEXT * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_TEXT, col)
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_TEXT).x
	if strikes > 1 and not text.is_empty():
		# A strike's blow, then its hits (Ryan, 10 December: "{modified base} x hits instead of total,
		# but still using your new hits icon since the X was ambiguous before"): the strikes mark, then
		# how many.
		x += 4.0 * pad
		if ci != null:
			Glyphs.draw(ci, "strikes", Vector2(x + INTENT_RIDER_GLYPH * 0.5, cy), INTENT_RIDER_GLYPH, col, 2.0)
		x += INTENT_RIDER_GLYPH + 2.0 * pad
		var hits := str(strikes)
		if ci != null:
			ci.draw_string(font, Vector2(x, cy + INTENT_RIDER_TEXT * 0.36), hits, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_RIDER_TEXT, col)
		x += font.get_string_size(hits, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_RIDER_TEXT).x
	x += INTENT_PAD * pad
	for r in riders:
		var rt := str(r[1])
		var rw := 5.0 * pad + INTENT_RIDER_GLYPH + (2.0 * pad + font.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_RIDER_TEXT).x if not rt.is_empty() else 0.0) + 5.0 * pad
		if ci != null:
			var rc: Color = r[2]   # its term's, by what it lays (Terms)
			rc.a *= col.a
			var at := x - 2.0 * pad
			ci.draw_line(Vector2(at - 2.0 * pad, rect.position.y + 7.0), Vector2(at - 2.0 * pad, rect.end.y - 7.0), Color(col, 0.6 * col.a), 2.0)
			Glyphs.draw(ci, str(r[0]), Vector2(at + 5.0 * pad + INTENT_RIDER_GLYPH * 0.5, cy), INTENT_RIDER_GLYPH, rc, 2.0)
			if not rt.is_empty():
				ci.draw_string(font, Vector2(at + 5.0 * pad + INTENT_RIDER_GLYPH + 2.0 * pad, cy + INTENT_RIDER_TEXT * 0.36), rt, HORIZONTAL_ALIGNMENT_LEFT, -1, INTENT_RIDER_TEXT, rc)
		x += rw + 4.0 * pad
	if lost and ci != null:
		# Struck through, the die's shut gates' way (structure as well as the beat: Ryan reads by
		# structure), on a dark edge so it holds over the plate's marks.
		var a := rect.position + Vector2(6.0, rect.size.y - 6.0)
		var b := Vector2(rect.end.x - 6.0, rect.position.y + 6.0)
		ci.draw_line(a, b, Color(Palette.BG, 0.9 * col.a), 7.0)
		ci.draw_line(a, b, Color(Palette.INK, col.a), 3.5)
	return x - rect.position.x


## A rect drawn in dashes on any canvas item (a chip's edge), its dark edge under each dash.
static func dashed_rect(ci: CanvasItem, rect: Rect2, color: Color, width: float) -> void:
	var dash := 9.0
	var gap := 6.0
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for k in range(4):
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(1.0, length)
		var t := 0.0
		while t < length:
			ci.draw_line(a + dir * t, a + dir * minf(t + dash, length), Color(Palette.BG, 0.8 * color.a), width + 2.0)
			ci.draw_line(a + dir * t, a + dir * minf(t + dash, length), color, width)
			t += dash + gap


## The drawing's frame this moment and its lean, a shear about the feet line (a Transform2D
## to draw it through): a 2% rise from
## the feet and a small lean, slow and out of phase between foes, enough to be seen as
## deliberate and not enough to animate a painted sprite. Planted (Ryan, 29 October): the rise
## scales from the drawing's feet and the lean shears about them, so the feet never slide or
## lift off the floor. Each foe at its own rate as well as its own phase, so neighbours drift
## apart instead of falling into step (Ryan, 23 September; and a touch less of it).
func breath_frame() -> Array:
	var sil := _silhouette()
	if not breathe or dead or sprite == null:
		return [sil, Transform2D.IDENTITY]
	var vis := _visible()
	var rate := 1.35 + 0.5 * Hud.noise(breathe_phase * 0.37 + 0.11)
	var k := 1.0 + 0.022 * sin(_t * rate + breathe_phase)
	var lean := 0.007 * sil.size.x * sin(_t * rate * 0.55 + breathe_phase * 0.7)
	var frame := Rect2(Vector2(sil.position.x, vis.end.y - (vis.end.y - sil.position.y) * k), Vector2(sil.size.x, sil.size.y * k))
	var shear := lean / maxf(1.0, vis.size.y)   # x moves by shear * (feet - y): the top by the lean, the feet not at all
	return [frame, Transform2D(Vector2(1.0, 0.0), Vector2(-shear, 1.0), Vector2(shear * vis.end.y, 0.0))]


## A shadow lying on the floor, centred on `foot`, flattened by the floor's perspective there.
func _draw_shadow(foot: Vector2, rx: float, alpha: float) -> void:
	var ry := maxf(2.5, rx * shadow_ratio)
	draw_set_transform(foot, 0.0, Vector2(1.0, ry / rx))
	draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, alpha * 0.55))
	draw_circle(Vector2.ZERO, rx * 0.72, Color(0, 0, 0, alpha * 0.6))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A rect drawn in dashes (a preview chip's edge): structure, so it never
## rests on its hue. The dark edge under each dash fades with the colour.
func _draw_dashed(rect: Rect2, color: Color, width: float) -> void:
	dashed_rect(self, rect, color, width)


## A gauge on its own dark ground, with, when a pending value is given, a pulsing overlay on
## the part about to change. The overlay is ink white with a dark edge, never a hue: it has
## to read against any bar colour and for any kind of colour vision. Where it sits says
## which way the bar moves: inside the fill, that much is about to go; past the fill, that
## much is coming.
## A capped store as one more bar under the heat, in the heat bar's own shape and place (Ryan, 10
## November: "Resource bars like the badgers should be the same shape as the other resource bars
## ... So the badger's should nestle under the Heat bar, same shape, divided into four clear
## segments"), and split into its units (the same day, of the first cut's thick ticks: "can we
## actually split them into different bars with borders and whitespace, in the same row? So a
## continuous bar but actually split into discrete segments"): one little bar a unit, each with
## its own border and dark ground and a gap of clear ground between, lit from the left to the
## count in the store's colour. So the count is how many are filled and the room left how many
## are outlines, by structure on any colour. Every resource that comes in whole units is drawn
## so (the hopper's loads, the rage, the Musk Ox's ammo); one that fills by degrees stays a
## meter (the Swallowtail's Muster: "that's a meter with non-discrete fills"). The last lit cell
## is where a stack's spend bursts (spend_chip).
const CELL_GAP := 1.0        # the ground between two cells: a hairline, the borders doing the parting (5, then 3; Ryan, 10 November: "still too spaced apart, need like 1 or two pixels only")
const CELL_GAP_MANY := 1.0   # the same in a row of more than six (the magazine's ten)

func _draw_store(rect: Rect2) -> void:
	var col: Color = store[2] if store.size() >= 3 else Palette.HUD
	_draw_cells(rect, int(store[0]), int(store[1]), col)
	if _store_glows():
		_draw_full_glow(rect, col)


## A store that glows whole while full (the Cassowary's Spun Up; Ryan, 26 November, of the store
## before it: "When all are filled, the whole bar should glow and pulse, indicating the next shot is
## the sixth"): a halo round the whole row and a heavy border over it, breathing together. Hot, for
## the phone (the rule: every glow judged on a device has come back hotter); judged running,
## RIFTGATE_FULL_GLOW_DEBUG=1 holds every such bar full.
const FULL_GLOW_RATE := 6.0   # radians a second: a quick breath, so the bar reads as live
func _draw_full_glow(rect: Rect2, col: Color) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * FULL_GLOW_RATE)
	for k in range(4):
		var grow := 3.0 + 3.0 * float(k)
		Hud.stroke_poly(self, Hud.slant(rect.grow(grow), 4.0 + grow * 0.5), Color(col, (0.55 - 0.12 * float(k)) * (0.45 + 0.55 * beat)), 3.0)
	Hud.stroke_poly(self, Hud.slant(rect.grow(1.5), 4.0), Color(col, 0.75 + 0.25 * beat), 3.0)
	Hud.fill_poly(self, Hud.slant(rect, 4.0), Color(Palette.INK, 0.18 * beat))


## A row of whole units as cells across `rect`: `count` of `cap` lit, and with `after` given the
## change on its way pulsing as a gauge's does (the cells about to go breathing in ink, the ones
## about to come hatched in the row's colour).
func _draw_cells(rect: Rect2, count: int, cap: int, col: Color, after: int = -1) -> void:
	cap = maxi(1, cap)
	count = clampi(count, 0, cap)
	after = count if after < 0 else clampi(after, 0, cap)
	var clock := Time.get_ticks_msec() / 1000.0
	var beat := 0.5 + 0.5 * sin(clock * PENDING_RATE)
	for k in range(cap):
		var cell := _cell_rect(k, cap, rect)
		var pts := Hud.slant(cell, 4.0)
		Hud.fill_poly(self, Hud.slant(cell.grow(1.0), 4.0), Color(Palette.BG, 0.9))
		# A cell too narrow for a fill set in from its border is filled whole (the magazine's ten).
		var inner := Hud.slant(cell.grow(-2.0), 2.4) if cell.size.x >= 18.0 else pts
		if k < count:
			Hud.fill_poly(self, inner, col)
			if k >= after:
				# About to go: it breathes between dimmed and lit in ink, as a gauge's loss does.
				Hud.fill_poly(self, inner, Color(Palette.BG, 0.65 * (1.0 - beat)))
				Hud.fill_poly(self, inner, Color(Palette.INK, 0.55 * beat))
		elif k < after:
			# About to come: hatched in the row's colour, "coming", not "there".
			var x := cell.position.x + 2.0
			while x < cell.end.x - 2.0:
				draw_line(Vector2(x, cell.end.y - 2.0), Vector2(minf(x + cell.size.y - 4.0, cell.end.x - 2.0), cell.position.y + 2.0), Color(col, 0.5 + 0.3 * beat), 1.0)
				x += 4.0
		Hud.stroke_poly(self, pts, Color(col, 0.95), 1.5)   # every cell its own border, lit or not


## Cell `k` of `cap` across `row`, the gaps between them clear ground.
func _cell_rect(k: int, cap: int, row: Rect2) -> Rect2:
	var gap := CELL_GAP_MANY if cap > 6 else CELL_GAP
	var w := (row.size.x - gap * float(cap - 1)) / float(cap)
	return Rect2(row.position.x + (w + gap) * float(k), row.position.y, w, row.size.y)


## Cell `k` of a capped store's row, in `row` or where the gauges put the row.
func _store_cell(k: int, row: Rect2 = Rect2()) -> Rect2:
	if row.size == Vector2.ZERO:
		row = Rect2(size.x * 0.1, _bars_top() + bars.size() * BAR_STEP, size.x * 0.8, BAR_H)
	return _cell_rect(k, maxi(1, int(store[1])), row)


## A break point on a bar (a swallow's release, a golden rage's break: 22 November): a thick
## notch through the bar, past both its edges, on a dark ground, and a caret over it pointing down,
## so it reads by structure on any bar colour. Hot to start: it comes down once judged on a phone.
func _break_notch(rect: Rect2, at: float) -> void:
	var x := rect.position.x + rect.size.x * at
	var top := Vector2(x + 2.4, rect.position.y - 4.0)
	var foot := Vector2(x - 2.4, rect.end.y + 4.0)
	draw_line(top, foot, Color(Palette.BG, 0.95), 6.0)
	draw_line(top, foot, Color(Palette.INK, 1.0), 3.0)
	var tip := Vector2(x + 2.4, rect.position.y - 4.0)
	var caret := PackedVector2Array([tip, tip + Vector2(-5.0, -7.0), tip + Vector2(5.0, -7.0)])
	draw_colored_polygon(caret, Color(Palette.BG, 0.95))
	var inner := PackedVector2Array([tip + Vector2(0, -1.5), tip + Vector2(-3.0, -5.5), tip + Vector2(3.0, -5.5)])
	draw_colored_polygon(inner, Palette.INK)


func _gauge(rect: Rect2, b: Array) -> void:
	if b.size() >= 5 and int(b[4]) == 1:
		# A bar whose every unit is its own notch holds whole units (the Musk Ox's ammo): cells,
		# as a store's are, its change on its way pulsing on them.
		_draw_cells(rect, int(b[0]), int(b[1]), b[2], int(b[3]))
		return
	var mx := float(maxi(1, int(b[1])))
	var frac: float = clampf(float(b[0]) / mx, 0.0, 1.0)
	var col: Color = b[2]
	Hud.fill_poly(self, Hud.slant(rect.grow(1.0), 4.0), Color(Palette.BG, 0.9))
	Hud.gauge(self, rect, frac, col)
	# A broken shield (the reboot, 13 November; a sixth element, set): the bar's edge
	# broken into dashes in place of its line, so a shield that is broken reads apart from one
	# that is only empty by structure, not hue.
	if b.size() >= 6 and int(b[5]) != 0:
		var edge := Hud.slant(rect, 4.0)
		for e in range(edge.size()):
			var from: Vector2 = edge[e]
			var to: Vector2 = edge[(e + 1) % edge.size()]
			var run := from.distance_to(to)
			var along := (to - from) / maxf(run, 0.001)
			var at := 0.0
			while at < run:
				draw_line(from + along * at, from + along * minf(run, at + 6.0), Color(col, 0.95), 2.0)
				at += 10.0
	else:
		Hud.stroke_poly(self, Hud.slant(rect, 4.0), Color(col, 0.95), 1.0)   # a full-strength edge, so an empty bar still shows
	# Where the round leaves the gauge (a fourth element) and the most the die in hand's spend raises
	# it before then (an eighth; Ryan, 20 December: "The Storm petrel doesn't preview the shield it
	# gains by heating"): a gain the round takes back shows as both, hatched up to that height and
	# pulsing down from it.
	var now := int(b[0])
	var after := int(b[3]) if b.size() >= 4 else now
	var top := maxi(now, int(b[7])) if b.size() >= 8 else now
	var still := after == now and top == now
	# A banked bar's charges (the Swallowtail's Muster, a fifth element the points a charge): a
	# notch at each charge across the bar, so its count reads by structure; every other bar
	# wears its scale, a tick a point (Hud.ticks), drawn over its pending change so it holds.
	if b.size() >= 5 and int(b[4]) > 0:
		var step := float(int(b[4])) / mx
		var at := step
		while at < 0.999:
			# The notch leans as the bar's ends lean, 4 across its height (Hud.slant; Ryan, 10
			# November: "Ticks on the swallowtail should be slanted").
			var x := rect.position.x + rect.size.x * at
			draw_line(Vector2(x + 2.4, rect.position.y - 1.0), Vector2(x - 2.4, rect.end.y + 1.0), Color(Palette.BG, 0.95), 3.0)
			at += step
	elif still:
		Hud.ticks(self, rect.grow(-2.0), int(b[0]), int(b[1]), col, 2.4)
	if b.size() >= 7 and int(b[6]) > 0:
		_break_notch(rect, clampf(float(b[6]) / mx, 0.0, 1.0))
	if still:
		return
	var inner := rect.grow(-2.0)
	# One clock for every gauge on screen (Ryan, 22 September: bars that breathe together
	# are easier to read), not this view's own, which starts when its first pending shows.
	var clock := Time.get_ticks_msec() / 1000.0
	var pulse := 0.72 + 0.22 * sin(clock * PENDING_RATE)
	# The bar's part between two counts, slanted as the bar is.
	var span := func(lo: int, hi: int) -> Rect2:
		var from := clampf(float(lo) / mx, 0.0, 1.0)
		var to := clampf(float(hi) / mx, 0.0, 1.0)
		return Rect2(inner.position + Vector2(inner.size.x * from, 0), Vector2(maxf(3.0, inner.size.x * (to - from)), inner.size.y))
	if after < top:
		# A loss: the part about to go breathes between dimmed and lit in ink, a full swing,
		# so it is seen to pulse on any bar colour (Ryan, 22 September: it had faded to a
		# faint dimming).
		var beat := 0.5 + 0.5 * sin(clock * PENDING_RATE)
		var pts := Hud.slant(span.call(after, top), 2.4)
		Hud.fill_poly(self, pts, Color(Palette.BG, 0.65 * (1.0 - beat)))
		Hud.fill_poly(self, pts, Color(Palette.INK, 0.55 * beat))
		Hud.stroke_poly(self, pts, Color(Palette.INK, 0.6 + 0.4 * beat), 1.0)
	if maxi(top, after) > now:
		# A gain: hatched in the bar's own colour, so it reads as "coming", not "there". Over the loss
		# that takes it back, each line at full strength and heavier, so it still reads as gained
		# while the loss's ink is lit between them.
		var taken := after < top
		var seg: Rect2 = span.call(now, maxi(top, after))
		Hud.stroke_poly(self, Hud.slant(seg, 2.4), Color(col, 1.0 if taken else pulse), 1.0)
		var x := seg.position.x + 3.0
		while x < seg.end.x:
			draw_line(Vector2(x, seg.end.y), Vector2(x + seg.size.y, seg.position.y), col if taken else Color(col, pulse * 0.8), 1.5 if taken else 1.0)
			x += 4.0
	if b.size() < 5 or int(b[4]) <= 0:
		Hud.ticks(self, rect.grow(-2.0), int(b[0]), int(b[1]), col, 2.4)
