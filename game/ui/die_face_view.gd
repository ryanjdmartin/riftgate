class_name DieFaceView
extends Control

## A die drawn as an object under the tactical overlay. The face is a chamfered square that
## bobs gently; its keywords sit as small annotation chips hugging its right edge, one per
## keyword, bright and flickering now and then. On the face, as Ryan sketched it: the main mark
## large at the top centre saying what it is (a weapon's sight, equipment's gear, a shield, a
## vent's steam, the shield and the steam together) holding what it delivers (its number, or the
## status or keyword equipment lays), whom it is aimed at under it (an arrow or three hexes), its
## costs along the foot as marks and numbers (its cooldown's clock among them), the lock
## top-right, the entry's place on its die top-left. A locked die gets bracket corners and a
## LOCKED readout. A rule of its own adds its own mark's chip (rule_mark).
##
## Gestures (the skirmish's, Ryan, 30 October):
##   tap         -> `tapped`          read the die: its readout opens, or closes
##   double-tap  -> `double_tapped`   lock or unlock (Ryan, 5 December: "the die lock will need to
##                                    change from hold to double-tap, so that will be the only place the
##                                    delay will still exist")
##   hold        -> `held` / `hold_released`   the whole die (the screen opens it), as a hold opens a codex
##   drag        -> `drag_started` / `drag_moved(pos)` / `drag_ended(pos)`   spend the face on a target
## With `confirm_taps` a tap lands only once the double-tap window has passed with no second tap,
## so a double-tap never shows a tap's work; the face lights from the touch until the tap lands.

signal tapped
signal double_tapped
signal held
signal hold_released
signal drag_started
signal drag_moved(global_pos: Vector2)
signal drag_ended(global_pos: Vector2)

const HOLD_SECONDS := 0.45
const DRAG_THRESHOLD := 14.0
## The double-tap window, from a tap's release to the next touch (Android's own measure, whose 0.3
## read as lag on a single tap): a tap lands this long after it lets go with no second touch.
## Ryan, 2 November: "Lower to 0.2 and I'll try again"; 9 November: "die face single press delay
## can be a bit faster, even". Counted to the second touch rather than its release, so the
## second press's own length no longer eats the window and a double-tap is no harder at 0.15.
const DOUBLE_TAP_SECONDS := 0.15

const FACE := 120.0        # the square face
const RAIL := 18.0         # how far the chips hang past the right edge
const CHIP := Vector2(26, 24)
const RAIL_HEX_EDGE := 2.0   # an Ability's hexagon on the rail: heavier than the rail box's 1.0, so its outline reads on the phone (the readout's own, EntryReadout.READOUT_HEX_EDGE)
const TAG_STEP := 28.0
const BOB_PX := 3.0
const CUT := 16.0
const FLICKER_PERIOD := 4.5   # seconds between dips, per chip
const SLOT_AT := Vector2(10, 28)   # the place's numeral, its baseline tucked under the cut corner, clear of the main mark
const SLOT_SIZE := 18
const CHEVRON_W := 16.0     # an upgrade's chevron under the place's numeral: its width,
const CHEVRON_H := 6.0      # its rise,
const CHEVRON_GAP := 7.0    # the step from one to the next, down,
const CHEVRON_DROP := 9.0   # and the first's apex below the numeral's baseline
const MAIN_Y := 45.0       # the main mark's centre, what the entry delivers inside it, clear of the place's numeral
const MAIN_W := 60.0       # the sight's width, its ring holding NUMBER_ROOM, as wide as the gear (a strike's count beside it, not inside)
const COMBO_W := 60.0      # the shield with the steam, seated COMBO_DY lower (its top clear of the place's numeral)
const COMBO_DY := 0.0
const COMBO_SIZE := 24     # its two numbers, a size down so the pair has room (Ryan, 3 November: "The shield-vent combo is squished")
const SHIELD_W := 54.0     # the shield alone, seated SHIELD_DY lower, its top corner clear of the numeral (VIII)
const SHIELD_DY := 2.0
const GEAR_W := 60.0       # the gear's, its teeth weighing more than the sight's ticks, clear of the numeral too
## Every number a main mark holds is one size, the size the widest of them fits (Ryan, 3 November:
## "you can measure max width just with the multi-strikes text"; 4 November, the strikes beside
## the sight as equipment's stacks are: "Would let the crosshair fit better, wouldn't it, if we
## don't need a X in there?"): a two-digit blow, 30 pixels in the mono face at 28, the room 32; a
## test measures it. Past it (the Storm Petrel's blow and zap over a foe, "4+2") a number steps
## down until it fits.
const NUMBER_SIZE := 28
const NUMBER_ROOM := 32.0
const AIM_Y := 86.0        # whom it reaches, under the main mark, clear of the costs below (Ryan, 3 November: "leaving space for the bottom costs row to breathe")
const AIM_W := 34.0        # every targeting mark one width, the lines of fire and the three hexes alike (Ryan, 2 November)
const VENT_W := 60.0       # the vent's plate and its steam, its number in the plate (Glyphs.VENT_NUMBER)
const LINING := 4.0        # the frame's lining, this far inside its border (Ryan, 3 November: "The actual chamfered outer box of the die can be adjusted too")
const ACCENT := 9.0        # the arms of the accents outside the frame's square corners
const ACCENT_OUT := 3.5    # how far outside the border the accents stand
const BESIDE := Vector2(28.0, 30.0)   # what else a spend does, from the main mark's centre: its strikes, a status's stacks
const BESIDE_SIZE := 18    # its text, a size up so it reads (Ryan, 4 November: equipment's "X2 ... a bit hard to see")
const BESIDE_STEP := 19.0  # one above another
const PASSIVE_SIZE := 17   # a number in the passive's box at the rail's foot (passive_marks)
const PASSIVE_OUT := 18.0  # how far past the rail the passive's box hangs, clear of the costs along the foot (Ryan, 4 November: "can we move the passive box to the right?"; the gap to the next die is 52, to the screen's edge from the last 42)
const COST_Y := 111.0      # the costs' baseline along the foot, clear of the frame's lining (Ryan, 4 November: "Make sure the costs row doesn't touch the bottom")
const COST_ICON := 14.0    # a cost's mark
const COST_SIZE := 16      # and its number

var face: Face = null
var shown_number: String = ""   # what the blow will deal now, one strike's, or what the spend takes off the Sprite it is held over
## The number is the spend's total on the Sprite the die is held over (Ryan, 10 December: "When
## hovered over a target, the die should drop the hits marker and show the total damage on the die.
## We can't put it on the tether because the thumb will cover it"): no strikes mark beside it.
var total_shown: bool = false
var corrupted: int = 0       # Corrupted stacks on the entry showing: a chip in the enemy's colour, with the count
var dark: int = 0            # a dark entry (a cooldown, a foe's jam): the rounds it has left, this one included, its clock along the foot
## A dark entry's own face (Ryan, 23 November: "Cooldown, rapid, and jam shouldn't replace the face
## with an X, they should have effects they apply on top of the face"): drawn dimmed under the
## dark's veil, which carries its clock; null draws the stand-in's cross.
var under: Face = null
var jammed: bool = false     # the dark is a foe's jam, not a cooldown or Rapid's own switch-off
var _veiled := false         # drawing `under` beneath the veil this frame
var cooldown: int = -1       # the rounds a spend darkens it, its machine's passives in (Skirmish.cooldown_of); -1 reads the entry's own
var next_face: Face = null   # a stepping die's next chamber (the Cassowary's), in the passive box at the rail's foot; null for a die that rolls
var next_number: String = "" # the blow that next entry will deal now, as the screen reads it (Skirmish.shown_number_text); "" reads its own
var next_random: bool = false # a stepping die's Rapid or Instant entry held over a target: the reroll's mark in its next chamber's place, the roll it acts again on a random one
var ricochet: int = 0        # the strikes of 1 its machine's Ricochet adds after each shot of a weapon (the Skua's), in the passive box
var offhand: Array = []      # the armament its machine's offhand holds, riding this weapon (the Macaque's), in the passive box: [its slot's mark, what it gives, its colour] (SkirmishScreen._offhand_box)
var parry: int = 0           # what its machine's Parry returns on this weapon's next strike (the Beam Buckler's), in the passive box: one blow's add, so never in the main number
var zap_cost: int = 0        # the shield its machine's zap will pay for this weapon's spend (the Buzzard's), in the passive box; its damage is in the main number
var passing: int = 0         # the heat its machine would pass now (the Puffin's dump), beside the stacks that heat makes
var slot: int = 0            # the entry's place on its die, from one; 0 draws none
var upgrades: int = 0        # the branch's steps its machine has taken on this piece (Effects.steps_on): a chevron each under its place
var locked: bool = false
var held_over: bool = false    # locked in by a commander's power (Lock In): locked this round, used or not, its entry kept for the next; doubled brackets and LOCKED IN
var aimed: bool = false        # a commander's power in hand may land on it: heavy corners round it, breathing
var glow: bool = false         # a condition that enhances or changes it is met (Skirmish.condition_met): a second frame outside the first, breathing
var met: Array[String] = []    # the conditions met here that change what it does, their marks in the gear while they hold (CONDITION_KINDS, gear: the Booster's act again while it buys a turn)
var form_mark: String = ""     # "seal" or "unseal": spending the entry shuts its machine's shell or opens it (the Polar Bear's Lockdown), a chip on the rail
var shut: Array[int] = []      # keywords whose gate is shut over the foe in hand (the gated stuns, 22 October): their chips struck through and dimmed
var spent: bool = false
var dead: bool = false
var can_tap: bool = true     # a tap reads the die
var confirm_taps: bool = false   # a tap waits out the double-tap window before it lands (the tray's dice, whose double-tap locks)
var can_drag: bool = true    # drag spends
var animate: bool = true

var _pressed := false
var _press_pos := Vector2.ZERO
var _press_at := 0.0
var _dragging := false
var _holding := false
var _last_tap_at := -10.0
var _tap_due := -1.0         # when a tap waiting out the double-tap window lands; negative, none
var _second := false         # this touch came inside the window after a tap: its release is the double-tap
var _t := 0.0
var _phase := 0.0


func _init() -> void:
	custom_minimum_size = view_size()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_phase = randf() * FLICKER_PERIOD
	set_process(true)


static func view_size() -> Vector2:
	return Vector2(FACE + RAIL, FACE)


func set_face(f: Face, shown: String = "", total: bool = false) -> void:
	face = f
	shown_number = shown
	total_shown = total
	queue_redraw()


## The number the blow will deal (Skirmish.shown_number_text), in place of the component's
## own; empty draws the component's own number.
func set_number(shown: String) -> void:
	if shown != shown_number:
		shown_number = shown
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragging = false
			_holding = false
			_press_pos = event.global_position
			_press_at = Time.get_ticks_msec() / 1000.0
			_second = _press_at - _last_tap_at <= DOUBLE_TAP_SECONDS   # the window runs from the last tap's release to this touch
		else:
			if _dragging:
				drag_ended.emit(event.global_position)
			elif _holding:
				hold_released.emit()
			elif _pressed:
				var now := Time.get_ticks_msec() / 1000.0
				if _second:
					_second = false
					_last_tap_at = -10.0
					_tap_due = -1.0   # the double-tap stands in for its first tap
					double_tapped.emit()
				else:
					_last_tap_at = now
					_land_tap()   # a tap still waiting (its window ran out under this press) lands first
					if confirm_taps:
						_tap_due = now + DOUBLE_TAP_SECONDS
					elif can_tap:
						tapped.emit()
			_pressed = false
			_dragging = false
			_holding = false
			queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _pressed and not _holding:
		if not _dragging and can_drag and event.global_position.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = true
			_tap_due = -1.0   # a tap and then a drag is the drag
			drag_started.emit()
		if _dragging:
			drag_moved.emit(event.global_position)
		accept_event()


var _recalc: float = -1.0        # seconds since the display began recomputing this face; negative when idle
const STATIC_RATE := 60.0        # new static positions a second (Ryan, 23 September: 20 was too slow, 48 still a little)
var _recalc_for := 0.7           # how long the recomputation shows


## The display recomputes this face for a moment (Ryan, 23 September: the feed being read):
## static runs across it and the frame flashes once. Nothing about the face changes and
## the number never does.
func recalc(seconds: float = 0.7) -> void:
	_recalc = 0.0
	_recalc_for = seconds
	queue_redraw()


var _wobble: float = -1.0        # seconds since the die's picture began to wobble; negative when idle
var _wobble_for := 0.6
var _shear: TearLayer = null     # reads the die back and redraws its slices displaced, while it wobbles
const WOBBLE_BANDS := 6


## The die's picture wobbles for a moment, as a foe's does when its signal drops (Ryan, 23
## September): the drawing is read back in horizontal slices and a few of them sit
## sideways, a new set every few frames, sideways only. Nothing about the face changes.
func wobble(seconds: float = 0.6) -> void:
	_wobble = 0.0
	_wobble_for = seconds
	if _shear == null:
		_shear = TearLayer.new()
		_shear.manual = true
		_shear.position = Vector2(-2.0, -BOB_PX - 2.0)
		_shear.size = Vector2(FACE + 4.0, FACE + 2.0 * BOB_PX + 4.0)
		add_child(_shear)
	queue_redraw()


## The wobble's slices for this instant, in the shear layer's pixels: the face's height in
## bands, a few of them thrown sideways.
func _wobble_slices(bob: float) -> Array:
	var tick := int(_wobble * 24.0)
	var out: Array = []
	var band_h := FACE / WOBBLE_BANDS
	for k in range(WOBBLE_BANDS):
		if Hud.noise(tick * 2.1 + k * 0.31 + _phase) < 0.55:
			continue
		var shift := (Hud.noise(tick * 1.3 + k * 0.77 + _phase) - 0.5) * 12.0
		out.append({"rect": Rect2(2.0, BOB_PX + 2.0 + bob + k * band_h, FACE, band_h), "shift": shift})
	return out


func _process(delta: float) -> void:
	if _pressed and not _dragging and not _holding:
		if Time.get_ticks_msec() / 1000.0 - _press_at >= HOLD_SECONDS:
			_holding = true
			_tap_due = -1.0   # a tap and then a hold is the hold
			held.emit()
	if _tap_due >= 0.0 and not _pressed and Time.get_ticks_msec() / 1000.0 >= _tap_due:
		_land_tap()
	if _recalc >= 0.0:
		_recalc += delta
		if _recalc > _recalc_for:
			_recalc = -1.0
		queue_redraw()
	if _wobble >= 0.0:
		_wobble += delta
		if _wobble > _wobble_for:
			_wobble = -1.0
			if _shear != null:
				_shear.set_slices([])
		queue_redraw()
	if animate and visible and not dead:
		_t += delta
		queue_redraw()


## RIFTGATE_GLOW_DEBUG=1: every die glows, to judge the glow running.
static var GLOW_DEBUG := OS.get_environment("RIFTGATE_GLOW_DEBUG") == "1"
const GLOW_PERIOD := 1.1

func _glows() -> bool:
	return glow or (GLOW_DEBUG and face != null and face.kind != Face.Kind.BLANK)


## The glow of a condition met (Ryan, 14 December: "it should pulse or glow"), on any canvas: a
## heavy second frame outside the entry's own and a halo past it, breathing together, so it reads
## by its structure and its motion as well as its light.
## `scale` sizes it for a smaller tile (the whole die's rows).
static func draw_glow(ci: CanvasItem, rect: Rect2, hud: Color, t: float, cut: float = CUT, scale: float = 1.0) -> void:
	var beat := 0.5 + 0.5 * sin(t * TAU / GLOW_PERIOD)
	var out := (3.0 + 2.0 * beat) * scale
	for i in 3:
		Hud.stroke_poly(ci, Hud.cut(rect.grow(out + (3.0 + i * 3.0) * scale), cut + 2.0), Color(hud, (0.34 - i * 0.1) * (0.4 + 0.6 * beat)), 3.0 * scale)
	Hud.stroke_poly(ci, Hud.cut(rect.grow(out), cut + 2.0), Color(hud, 0.6 + 0.4 * beat), 3.5 * scale)


## A tap waiting out the double-tap window lands now, if one is waiting.
func _land_tap() -> void:
	if _tap_due < 0.0:
		return
	_tap_due = -1.0
	queue_redraw()
	if can_tap:
		tapped.emit()


## The touch answered at once (Ryan, 30 October): lit while the finger is on the face, and while
## its tap waits out the double-tap window, so the beat before the readout never reads as lag.
func _lit() -> bool:
	return (_pressed and not _dragging) or _tap_due >= 0.0


## Chip i is steady, with a brief dip every few seconds.
func _flicker(i: int) -> float:
	var ph := fmod(_t + i * 1.37 + _phase, FLICKER_PERIOD)
	if ph < 0.06:
		return 0.25
	if ph < 0.13:
		return 0.7
	return 1.0


## `n` upgrade chevrons, each a rank's stripe pointing up, the first's apex at `top` (its left
## edge there), each the next a step below (the die's place and the codex's row both draw them).
static func draw_chevrons(ci: CanvasItem, top: Vector2, n: int, ink: Color, scale: float = 1.0) -> void:
	for i in range(maxi(0, n)):
		var apex := top + Vector2(CHEVRON_W * 0.5, float(i) * CHEVRON_GAP) * scale
		var half := CHEVRON_W * 0.5 * scale
		ci.draw_polyline(PackedVector2Array([apex + Vector2(-half, CHEVRON_H * scale), apex, apex + Vector2(half, CHEVRON_H * scale)]), ink, 3.0 * scale, true)


func _draw() -> void:
	var real := face
	var veil := real != null and real.disabled and under != null and not dead
	if veil:
		face = under
		_veiled = true
	_draw_face()
	face = real
	_veiled = false
	if veil:
		_draw_veil()
	if aimed and not dead:
		# A power in hand may land here (the commander's): heavy corners breathing round the face,
		# wider and heavier than a lock's, so the two never read alike.
		var bob := sin(_t * 1.6 + _phase) * BOB_PX if animate else 0.0
		Hud.brackets(self, Rect2(Vector2(0, bob), Vector2(FACE, FACE)).grow(9.0), 18.0, Color(Palette.TARGET, 0.65 + 0.35 * sin(_t * 6.0)), 3.5)


## The veil over a dark entry's own face: dark stripes across it, a foe's jam's in Jammed's colour
## (a debuff's, the term's on its chip and in text; the pure red is Death's) and heavier, and a
## plate at the middle with its mark and what ends it, its rounds left or the reboot's mark for a
## jam that waits on one. Hot, for the phone.
const VEIL_STRIPE := 14.0
func _draw_veil() -> void:
	var bob := sin(_t * 1.6 + _phase) * BOB_PX if animate else 0.0
	var rect := Rect2(Vector2(0, bob), Vector2(FACE, FACE)).grow(-3.0)
	var col := Terms.colour("jammed") if jammed else Palette.INK
	# Stripes at 45 degrees, clipped to the face's square by their ends.
	var k := -FACE
	while k < FACE:
		var a := Vector2(rect.position.x + maxf(0.0, k), rect.position.y + maxf(0.0, -k))
		var b := Vector2(rect.position.x + minf(rect.size.x, k + rect.size.y), rect.position.y + minf(rect.size.y, rect.size.x - k))
		if b.x > a.x:
			draw_line(a, b, Color(col, 0.24 if jammed else 0.14), 5.0 if jammed else 4.0)
		k += VEIL_STRIPE
	# The plate sits on the foot, over the costs a dark entry cannot pay anyway, so the face's
	# mark and number stay in view.
	var reboot := dark >= Effects.DARK_REBOOT
	var count := "" if reboot or dark <= 0 else str(dark)
	var font := Hud.display_bold()
	var w := 34.0 + (font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 4.0 if not count.is_empty() else 0.0)
	var plate := Rect2(Vector2(FACE * 0.5 - w * 0.5, rect.end.y - 38.0), Vector2(w, 32.0))
	Hud.box(self, plate, 5.0, Color(Palette.BG, 0.95), col, 2.5)
	Glyphs.draw(self, "shield_vent" if reboot else "cooldown", plate.position + Vector2(17.0, 16.0), 20, col, 2.4)
	if not count.is_empty():
		draw_string(font, Vector2(plate.position.x + 32.0, plate.end.y - 8.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)


func _draw_face() -> void:
	var bob := sin(_t * 1.6 + _phase) * BOB_PX if animate else 0.0
	var rect := Rect2(Vector2(0, bob), Vector2(FACE, FACE))
	if _wobble >= 0.0 and _shear != null:
		_shear.set_slices(_wobble_slices(bob))
	var hud := Palette.HUD
	var alpha := 0.35 if spent else (0.6 if _veiled else 1.0)
	var border := Color(hud, alpha)
	var fill := Palette.PANEL
	if dead:
		border = Palette.LOSS_DIM
		fill = Palette.PANEL
	# A soft shadow under the object, so the bob reads as height.
	Hud.fill_poly(self, Hud.cut(Rect2(Vector2(4, 8 + bob * 0.4), Vector2(FACE, FACE)), CUT), Color(0, 0, 0, 0.4))
	Hud.box(self, rect, CUT, fill, border, 3.0 if (locked and not spent) else 1.5)
	_dress(rect, border, not ((locked or _glows()) and not spent and not dead))
	if _lit() and not dead:
		Hud.fill_poly(self, Hud.cut(rect.grow(-1.5), CUT), Color(hud, 0.24))
		Hud.stroke_poly(self, Hud.cut(rect, CUT), hud, 3.0)
	if locked and not spent and not dead:
		Hud.brackets(self, rect.grow(6.0), 14.0, hud, 1.5)
		if held_over:
			Hud.brackets(self, rect.grow(12.0), 18.0, hud, 2.5)   # locked in (the commander's Lock In): a second, heavier set outside, the lock's own told apart by its structure
	if held_over and not dead:
		draw_string(Hud.mono(), Vector2(0, FACE + 12.0), "LOCKED IN", HORIZONTAL_ALIGNMENT_CENTER, FACE, 11, Color(hud, alpha))   # used or not: the entry it keeps into next round
	elif locked and not spent and not dead:
		draw_string(Hud.mono(), Vector2(0, FACE + 12.0), "LOCKED", HORIZONTAL_ALIGNMENT_CENTER, FACE, 10, hud)
	if _glows() and not spent and not dead:
		draw_glow(self, rect, hud, _t)
	if face != null and slot > 0:
		# Which entry of the die this is, as a grey Roman numeral in the quotes' condensed
		# italic: quiet by its colour and its face rather than its size, and never a stat
		# (Ryan, 15 October). A reroll onto a copy shows by it; so does a stepping die's order.
		draw_string(Hud.quote(), SLOT_AT + Vector2(0, bob), Hud.roman(slot), HORIZONTAL_ALIGNMENT_LEFT, -1, SLOT_SIZE, Color(Palette.MUTED, alpha))
		# An upgraded piece (Ryan, 19 November: "I agree on the chevron"): a chevron for each step its
		# machine has taken on it, stacked under its place as a rank's stripes, in ink, so a step reads
		# by its count and its shape whatever the colour.
		draw_chevrons(self, SLOT_AT + Vector2(1.0, CHEVRON_DROP + bob), upgrades, Color(Palette.INK, alpha))
	if face == null or dead:
		if dead:
			Glyphs.draw(self, "blank", Vector2(FACE * 0.5, FACE * 0.5 + bob), 44, Palette.LOSS_DIM, 4.0)
		return
	var ink := Color(hud, alpha)
	var mono := Hud.mono()
	# One standard face (Ryan, 2 November: "We need a standard format, using combined or layered
	# icons, that works for every component across the board and doesn't crowd the die"): one main
	# mark saying what it is, what it delivers inside it (3 November: "moving the number inside of
	# the icon and putting targeting underneath, since the targeting icons are narrower"), whom it
	# is aimed at under it, its costs along the foot as a mark and a number each, its keywords
	# down the rail.
	var mark := Glyphs.primary_for(face)
	var mc := Vector2(FACE * 0.5, MAIN_Y + bob)
	var dark_now := face.disabled and dark > 0
	var dip := 1.0
	if _recalc >= 0.0:
		# The display recomputes this face: its ink dips a little and the frame flashes once;
		# the static itself is drawn last, over the whole die (`_draw_static`). The number
		# stays what it is and stays readable (Ryan, 23 September: a scramble here was wrong).
		var rt := _recalc / _recalc_for
		dip = 0.75 + 0.25 * Hud.noise(int(_recalc * STATIC_RATE) * 0.7 + 0.3)
		ink.a *= dip
		Hud.stroke_poly(self, Hud.cut(rect.grow(-3.0), CUT), Color(Palette.INK, 0.5 * (1.0 - rt)), 1.0)
	var faded := func(c: Color) -> Color: return Color(c, c.a * alpha * dip)
	match mark:
		"vent":
			Glyphs.draw_lines(self, "vent", mc, VENT_W, ink, 2.4)
		"ammo":
			pass   # a reload cools nothing: its shells and its number are the whole mark
		"blank":
			Glyphs.draw_lines(self, "blank", mc + Vector2(0.0, 8.0), 40, ink, 3.0)
		"shield":
			Glyphs.draw_lines(self, mark, mc + Vector2(0.0, SHIELD_DY), SHIELD_W, ink, 2.4)
		"shield_vent":
			Glyphs.draw_lines(self, mark, mc + Vector2(0.0, COMBO_DY), COMBO_W, ink, 2.4)
		"equipment":
			Glyphs.draw_lines(self, mark, mc, GEAR_W, ink, 2.4)
		_:
			Glyphs.draw_lines(self, mark, mc, MAIN_W, ink, 2.4)
	# What it delivers, inside the mark: a weapon's blow (or what it will deal over the foe in
	# hand), a shield's shield, a vent's cooling under its steam, both for an entry that does both
	# (shield | cool, each under its own mark, in its own colour: Ryan, 3 November), a reload's
	# ammo by its shells; equipment what it grants or lays, its status's or its keyword's mark
	# (inside_effect), never a number (2 November: "Equipment don't generally need numbers").
	# What a weapon will deal now is the screen's to say (Skirmish.shown_number_text); every other
	# entry prints its own, a reload's ammo with no sign (Ryan, 2 November: no +/- on a die).
	var num := "" if dark_now else (shown_number if face.is_weapon() and not shown_number.is_empty() else die_number(face))
	var mono_px := func(t: String, room: float, top: int) -> int:
		var px := top
		while px > 12 and mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		return px
	var beside: Array = []   # [mark, text, colour]: what else a spend does, small beside the main mark
	match mark:
		"equipment":
			var held := gear()
			var inside := str(held[0])
			if not inside.is_empty() and not dark_now:
				var col: Color = held_ink(face, held)
				Glyphs.draw(self, chip_glyph(inside), mc, 22, faded.call(col), 2.2)
				if face.kind == Face.Kind.BUFF and face.buff_stacks > 1:
					beside.append(["", str(face.buff_stacks), faded.call(col)])   # its stacks a plain number, "×" only times (the text standard's rules 16 and 17)
			if face.passes_heat and passing > 0 and not dark_now:
				beside.append(["heat", str(passing), faded.call(Palette.HEAT)])   # the heat it would pass, by heat's mark
		"shield_vent":
			if not dark_now:
				var held := [str(face.power), str(face.vents)]   # a shield that cools: the shield | the cooling
				var half := COMBO_W * 0.5
				var px: int = mini(mono_px.call(held[0], half * 0.75, COMBO_SIZE), mono_px.call(held[1], half * 0.75, COMBO_SIZE))
				var at := mc + Vector2(0.0, COMBO_DY + 3.0)
				_number(mono, held[0], at + Vector2(-half * 0.46, 0.0), px, faded.call(Palette.SHIELD))
				draw_line(at + Vector2(0.0, -px * 0.36), at + Vector2(0.0, px * 0.4), faded.call(Palette.MUTED), 1.6)
				_number(mono, held[1], at + Vector2(half * 0.46, 0.0), px, faded.call(Palette.HEAT))
		"ammo":
			if not num.is_empty():
				var px: int = mono_px.call(num, NUMBER_ROOM, NUMBER_SIZE)   # its own room, beside its shells
				var w := mono.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var x0 := mc.x - (26.0 + w) * 0.5
				Glyphs.draw(self, "ammo", Vector2(x0 + 10.0, mc.y), 22, faded.call(Palette.SELECT), 2.2)
				_number(mono, num, Vector2(x0 + 26.0 + w * 0.5, mc.y), px, faded.call(Palette.SELECT))
		"weapon", "shield", "vent":
			if not num.is_empty():
				var text := num
				var at := mc + (Vector2(0.0, SHIELD_DY - 4.0) if mark == "shield" else (Vector2(0.0, VENT_W * 0.5 * Glyphs.VENT_NUMBER) if mark == "vent" else Vector2.ZERO))
				var col := Palette.SHIELD if mark == "shield" else (Palette.HEAT if mark == "vent" else Palette.HUD)
				_number(mono, text, at, mono_px.call(text, NUMBER_ROOM, NUMBER_SIZE), faded.call(col))
	# What else the spend does, small beside the main mark, each by its mark: a weapon's strikes by
	# the strikes mark, the number inside one strike's blow (Ryan, 9 December: "have hits be an icon";
	# 10 December: "go back to {modified base} x hits"), none beside a total the spend takes off the
	# Sprite in hand (total_shown); a status's stacks; the ammo a vent also loads. What a machine's
	# passive adds is its box's (passive_marks).
	if face.strikes > 1 and face.is_weapon() and not dark_now and not total_shown:
		beside.push_front(["strikes", str(face.strikes), ink])
	if face.reloads_ammo > 0 and face.power > 0 and not dark_now:
		beside.append(["ammo", str(face.reloads_ammo), faded.call(Palette.SELECT)])
	for i in range(beside.size()):
		var a: Array = beside[i]
		var at := mc + BESIDE + Vector2(0.0, -i * BESIDE_STEP)
		var tx := at.x
		if not str(a[0]).is_empty():
			Glyphs.draw(self, str(a[0]), Vector2(at.x + 6.0, at.y - 6.0), 14, a[2], 1.8)
			tx += 15.0
		draw_string(mono, Vector2(tx, at.y), str(a[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, BESIDE_SIZE, a[2])
	# Whom it is aimed at, under the main mark, one width (Ryan, 2 and 3 November): a line of fire
	# breaking into dashes, straight (Direct) or lobbed (Indirect); the three hexes for a piece
	# spent on machines.
	var aim := Glyphs.aim_for(face)
	if not aim.is_empty():
		Glyphs.draw(self, aim, Vector2(FACE * 0.5, AIM_Y + bob), AIM_W, ink, 2.4 if aim in ["aim_direct", "aim_indirect"] else 1.8)
	var costs := cost_marks()
	var cx := 10.0
	for cst in costs:
		var cc := Color(cst[2], alpha)
		Glyphs.draw(self, str(cst[0]), Vector2(cx + 7.0, COST_Y - 6.0 + bob), COST_ICON, cc, 1.8)
		var t := str(cst[1])
		draw_string(mono, Vector2(cx + COST_ICON + 2.0, COST_Y + bob), t, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE, cc)
		var tw := COST_ICON + 2.0 + mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE).x
		if bool(cst[3]):
			draw_line(Vector2(cx - 1.0, COST_Y - 6.0 + bob), Vector2(cx + tw + 1.0, COST_Y - 6.0 + bob), cc, 2.0)
		cx += tw + 8.0
	if (locked and not spent) or (held_over and not dead):
		Glyphs.draw(self, "lock", Vector2(FACE - 20.0, 20.0 + bob), 14, Color(hud, 1.0 if not spent else 0.6), 2.0)   # a die locked in keeps its mark used too
	var chips := rail_chips()
	for i in range(chips.size()):
		var chip: Dictionary = chips[i]
		var tag := str(chip["tag"])
		var col: Color = chip["colour"]
		col.a = (_flicker(i) if animate else 1.0) * (0.45 if spent else 1.0)
		var chip_rect := Rect2(Vector2(FACE - CHIP.x + RAIL - 2.0, 8.0 + i * TAG_STEP + bob * 0.5), CHIP)
		var struck := shut.has(Face.keyword_from_name(tag))
		if struck:
			col.a *= 0.45   # a shut gate: the keyword will not land on this foe
		if str(chip["frame"]) == "ability":
			UnitView._draw_hex(self, UnitView.ability_outline(chip_rect), col, RAIL_HEX_EDGE)   # what its machine's passive adds, in the Ability's hexagon
		else:
			Hud.box(self, chip_rect, 4.0, Color(Palette.BG, 0.94), col, 1.0)
		Glyphs.draw(self, str(chip["glyph"]), chip_rect.get_center(), 13, col, 1.8)
		if struck:
			# Struck through corner to corner, structure as well as the dimming (Ryan reads by
			# structure: never a mark parted by hue alone).
			draw_line(chip_rect.position + Vector2(2.0, CHIP.y - 2.0), chip_rect.position + Vector2(CHIP.x - 2.0, 2.0), Color(Palette.INK, 0.9), 2.5)
		if tag == "corrupt" and corrupted > 1:
			draw_string(mono, chip_rect.position + Vector2(CHIP.x + 2.0, CHIP.y - 7.0), str(corrupted), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	_draw_passive(bob, chips.size())
	if _recalc >= 0.0:
		_draw_static(rect)


## The frame dressed as the marks inside it are (Ryan, 3 November: "so the whole thing doesn't
## read cheap line drawing"): a lining inside its border, its chamfers kept, as every main mark
## wears one; accents standing outside its four corners (the accents inside "look a little like a
## mistake. Maybe they're accents on the outside"), an L off each square corner and a stroke off
## each cut one. A locked or a glowing die wears its own frame outside instead (`accents` false).
func _dress(rect: Rect2, border: Color, accents: bool) -> void:
	Hud.stroke_poly(self, Hud.cut(rect.grow(-LINING), CUT - LINING * 0.42), Color(border, border.a * 0.3), 1.0)
	if not accents:
		return
	var p := rect.position
	var e := rect.end
	var o := ACCENT_OUT
	draw_polyline(PackedVector2Array([Vector2(e.x - ACCENT, p.y - o), Vector2(e.x + o, p.y - o), Vector2(e.x + o, p.y + ACCENT)]), border, 2.0)
	draw_polyline(PackedVector2Array([Vector2(p.x - o, e.y - ACCENT), Vector2(p.x - o, e.y + o), Vector2(p.x + ACCENT, e.y + o)]), border, 2.0)
	var off := Vector2(-1.0, -1.0).normalized() * o * 1.2
	var a0 := Vector2(p.x, p.y + CUT)
	var a1 := Vector2(p.x + CUT, p.y)
	draw_line(a0.lerp(a1, 0.18) + off, a0.lerp(a1, 0.82) + off, border, 2.0)
	var b0 := Vector2(e.x, e.y - CUT)
	var b1 := Vector2(e.x - CUT, e.y)
	draw_line(b0.lerp(b1, 0.18) - off, b0.lerp(b1, 0.82) - off, border, 2.0)


## A number centred on `c`, its digits' middle there.
func _number(font: Font, t: String, c: Vector2, px: int, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2(c.x - w * 0.5, c.y + font.get_ascent(px) * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## How much a spend does, as the die prints it inside its main mark: a weapon's blow or range, a
## shield's or a vent's number, the ammo a reload adds; nothing for equipment (Ryan, 2 November:
## "Equipment don't generally need numbers": what it grants or lays sits inside its gear) or a
## blank. A shield and a vent in one entry print both (the main mark's two halves).
static func die_number(f: Face) -> String:
	if f == null or f.kind == Face.Kind.BUFF:
		return ""
	if f.kind == Face.Kind.VENT and f.power <= 0 and f.reloads_ammo > 0:
		return str(f.reloads_ammo)
	return f.number_text()


## The mark the number wears before it when it counts something other than its kind's own: a
## reload's ammo, its shells (the Musk Ox's Quick Reload, a vent that cools nothing, so its
## shells are its whole main mark); "" else.
static func number_mark(f: Face) -> String:
	if f != null and f.kind == Face.Kind.VENT and f.power <= 0 and f.reloads_ammo > 0:
		return "ammo"
	return ""


## What equipment holds inside its gear (Ryan, 3 November: the number inside the main mark, and
## equipment has none): the status a buff grants (its term's id); a debuff's own rule where the
## rule has a mark (the Combat Translocator's swap, the Web Bomb's web as the mark it leaves on a
## foe: rules written on their one piece since 15 November, their marks kept), else its first
## keyword that does something to a foe, in content's order (an area, Rapid or Instant stays on
## the rail: Terms.SHAPES); its first rule's mark when what it does is a rule of its own (the Reveille
## Horn's reroll, its charged turn; rule_mark); "" for any other entry. The rail never shows it twice.
static func inside_effect(f: Face) -> String:
	return str(_inside(f)[0])


## inside_effect's mark, and the kind of rule it is the mark of ("" for none): [id, rule kind].
static func _inside(f: Face) -> Array:
	if f == null or not f.is_equipment():
		return ["", ""]
	if f.kind == Face.Kind.BUFF:
		var granted := status_chip(f)
		if not granted.is_empty():
			return [granted, ""]
	else:
		if f.swaps:
			return ["swap", "swaps"]
		if f.webs:
			return ["webbed", ""]   # the mark it leaves on a foe, a debuff's
		for k in f.keywords:
			var name: String = Face.KEYWORD_NAMES[k]
			if Terms.has(name) and not Terms.SHAPES.has(name) and not Terms.glyph(name).is_empty():
				return [name, ""]
	for kind in f.rule_kinds():
		var m := rule_mark(f, kind)
		if not m.is_empty():
			return [m, kind]
	return ["", ""]


## The colour what equipment holds inside its gear wears (inside_effect): a rule's mark its rule's,
## as it wears on the rail (rule_colour), anything else its term's.
static func inside_ink(f: Face, inside: String) -> Color:
	var held := _inside(f)
	return held_ink(f, held) if str(held[0]) == inside else Glyphs.colour_for(inside)


## The colour a gear's [mark, rule kind] wears (_inside's, gear's): a rule's mark its rule's
## (rule_colour), anything else its term's.
static func held_ink(f: Face, held: Array) -> Color:
	return rule_colour(f, str(held[1])) if not str(held[1]).is_empty() else Glyphs.colour_for(str(held[0]))


## What this die's gear holds as it stands, [mark, rule kind] (_inside's): a condition met that
## changes what the piece does holds it in place of what the piece does otherwise (`met`: the
## Immelmann Booster's act again while it buys a turn, in the tray while one is for sale and over the
## ally it buys, and its reroll over itself; Ryan, 17 December: "The immelman should change its icon
## when hovered to the appropriate one. When empowered, the default should be to show the extra action
## one, and change back to reroll when hovered over self").
func gear() -> Array:
	if face != null and face.is_equipment():
		var kinds := face.rule_kinds()
		for kind in met:
			var m := rule_mark(face, kind) if kinds.has(kind) else ""
			if not m.is_empty():
				return [m, kind]
	return _inside(face)


## Each kind of rule's mark (Face.rule_kinds; Ryan, 9 December, of the one star every rule wore: "I
## think it's worth trying to replace all stars"): what the rule works on where a mark says it
## already (the shells it spends or gains, the reroll it grants, the Mine it works, the heat it
## sheds, the drone it sends, the Armoured it gains), else a mark of its own (the marks' sheet: the
## drafts are a session's, his to judge). A rule naming a status has rule_mark's; "" for a kind the
## die shows elsewhere: a count it spends, at its foot, and a merge's further line, in its keyword's
## own chip.
const RULE_MARKS := {
	"vents_all": "coolant", "self_vent": "coolant", "cools_all": "coolant",
	"spends_shield": "shieldbreak", "fills_shield": "shield",
	"power_per_missing": "per_missing", "finisher": "finisher",
	"ignores_armour": "ignores_armour", "ignores_ward": "ignores_ward", "ignores_barrier": "ignores_barrier",
	"swaps": "swap", "webs": "web", "lights": "lights", "suppress_enforced": "drone", "spills": "spill",
	"self_ablate": "self_ablate", "empties_hopper": "hopper", "braces": "armoured",
	"gathers_mines": "mine", "detonates": "blast",
	"spends_magazine": "ammo", "ammo_per_foe_hit": "ammo",
	"kill_rerolls": "reroll", "team_rerolls": "reroll", "action_price": "act_again", "rolls_target": "reroll",
	"disrupts_attackers": "disrupt", "passes_heat": "heat", "act_again": "act_again", "turns_die": "changeover",
	"charged": "muster", "levels": "levels", "gates": "gated", "holds": "hold", "holds_all": "hold",
	"reboots": "shield_vent", "spends": "", "extra_lines": "",
}
## The rules that are conditions, an if-then the die shows by its glow once it is true (Ryan, 14
## December: "we remove all the icons that are acting as condition reminders and put them only in
## the die readout text"): no chip on the rail, their marks the readout's alone. A rule that is
## always on (Ignores Armour) or is what the piece does (a vent, a spend) keeps its chip. One whose
## condition changes what the piece does shows its mark while it holds, in the gear in place of what
## the piece does otherwise (`met`, gear: the Immelmann Booster's act again where its reroll stood;
## Ryan, 17 December: "needs to show the 'act again' chip on hover - and glow - if its condition is
## met", then "The immelman should change its icon when hovered to the appropriate one"). What a piece gains during a status
## (`during`) is one too, and while it holds its machine's form marks it (the Knuckles of Fury's
## Instant in the Ability's hexagon during Rage), so it never glows.
const CONDITION_KINDS := ["finisher", "power_per_missing", "charged", "levels", "kill_rerolls", "gates", "consumes", "spills", "action_price", "during"]
## The rules' ink on the die, a printed rule's chip and its mark in a gear (Terms: "plain ink: a
## shape, a reach, a rule").
static func rule_ink() -> Color:
	return Terms.group_colour("plain")


## The status a rule lays, grants, holds or consumes, by the engine's own maps: the pin that holds
## what it holds (Effects.HOLDERS: Pinned on Brittle, Seared on Ablate), the buff its machine gains
## for a round's hold (Effects.ROUND_HOLDERS: Essence Flare on Empowered), what it lays in front of
## its target or on its own machine (Ablate on itself), the Armoured it braces with, the web it
## leaves, what it grants its own machine or consumes, the status during which it gains a keyword;
## "" for a rule that names none.
static func rule_status(f: Face, kind: String) -> String:
	match kind:
		"holds":
			return str(Effects.HOLDERS.get(f.holds, ""))
		"holds_all":
			return str(Effects.ROUND_HOLDERS.get(f.holds_all, ""))
		"consumes":
			return f.consumes
		"front_status":
			return f.front_status
		"self_statuses":
			return str((f.self_statuses[0] as Dictionary).get("status", "")) if not f.self_statuses.is_empty() else ""
		"self_ablate":
			return "ablating_mech"
		"braces":
			return "braced"
		"webs":
			return "webbed"
		"during":
			return f.during
	return ""


## The rules whose mark is the mark of the status they name (rule_status), the rule's own mark only
## where that status has none: what a rule holds, lays in front of its target, grants its own
## machine or consumes, and the status during which it gains a keyword (Rage's, on the Knuckles of
## Fury's line). Any other rule keeps its own mark (RULE_MARKS: Ablate on itself is the flame
## turned back, never the plain Ablate a keyword prints).
const STATUS_MARKED := ["holds", "holds_all", "consumes", "front_status", "self_statuses", "during"]


## A rule's mark (RULE_MARKS), or for one naming a status by that status's term's mark
## (STATUS_MARKED: Pinned's on the Hollow-Point Harpoon, Essence Flare's on the Quintessence Tap,
## Ryan, 17 December: "it gives itself a unique buff, which should have an icon that should be the
## same as on the chip").
static func rule_mark(f: Face, kind: String) -> String:
	var m := status_mark(rule_status(f, kind)) if STATUS_MARKED.has(kind) else ""
	return m if not m.is_empty() else str(RULE_MARKS.get(kind, ""))


## A printed rule's colour, on the rail, in a gear and at its readout line's head: a rule that lays,
## grants, holds or consumes a status in that status's colour, the buff's green or the debuff's red
## as its chip on a unit wears it (Ryan, 17 December: "The pinned on harpoon should be red,
## shouldn't it? It's a debuff that's getting applied? Same with the sapped on the Lance?"), any
## other the rules' ink.
static func rule_colour(f: Face, kind: String) -> Color:
	var status := rule_status(f, kind)
	return Terms.status_colour(status) if not Terms.of_status(status).is_empty() else rule_ink()


## Every rule's mark on the entry, once each, in its readout's order (rule_mark).
static func rule_marks(f: Face) -> Array[String]:
	var out: Array[String] = []
	if f == null:
		return out
	for kind in f.rule_kinds():
		var m := rule_mark(f, kind)
		if not m.is_empty() and not out.has(m):
			out.append(m)
	return out


## A status's mark, its term's ("" where its term names none).
static func status_mark(id: String) -> String:
	return Terms.glyph(Terms.of_status(id))


## The status a piece of equipment spent on a machine grants, as its mark inside the gear and
## beside its readout line (its term's id; "" for any other entry or a status the list does not
## define).
static func status_chip(f: Face) -> String:
	if f == null or f.kind != Face.Kind.BUFF or f.buff_status.is_empty():
		return ""
	var term := Terms.of_status(f.buff_status)
	return term if not term.is_empty() and not Terms.glyph(term).is_empty() else ""


## The annotation chips hugging the right edge, top down: one per keyword, one per rule of its own
## by its mark (rule_marks), the shell's seal or opening, a corruption last. Each is
## {tag, glyph, colour, frame}: its id (a keyword's name, a rule's mark, the seal's, "corrupt"), the
## mark it draws (chip_glyph), and the colour and frame of whence it came (source_look; Ryan, 9
## December: "So Primed would add a green ablate to a component, or colour an existing ablate green
## since its adding to it"). What equipment grants or lays sits inside its gear (inside_effect), never
## here too; whom it reaches is no chip (the targeting mark under the main mark, Glyphs.aim_for).
func rail_chips() -> Array:
	var out: Array = []
	if face == null:
		return out
	var inside := inside_effect(face)
	var shown := str(gear()[0])
	var held := [inside, chip_glyph(inside), shown, chip_glyph(shown)]   # the gear's mark, and the one a met condition took its place from: the piece does one or the other
	for k in face.keywords:
		var name: String = Face.KEYWORD_NAMES[k]
		if not held.has(name):
			out.append(_rail_chip(name, chip_glyph(name), str(face.keyword_from.get(k, "")), Glyphs.colour_for(name)))
	for kind in face.rule_kinds():
		if CONDITION_KINDS.has(kind) and not met.has(kind):
			continue   # a condition's reminder: the die glows when it is met, and the readout says it
		if kind == "self_vent" or (kind == "vents_all" and face.reboots):
			continue   # its cooling at its foot (cost_marks), or a vent its reboot says already (the Death Ray's)
		var m := rule_mark(face, kind)
		if m.is_empty() or held.has(m) or out.any(func(c: Dictionary) -> bool: return str(c["glyph"]) == chip_glyph(m)):
			continue   # a mark the gear holds or the rail shows already
		out.append(_rail_chip(m, chip_glyph(m), str(face.rule_from.get(kind, "")), rule_colour(face, kind)))   # a rule printed on the entry: the hold reads it out
	if not form_mark.is_empty():
		out.append(_rail_chip(form_mark, form_mark, "ability", Glyphs.colour_for(form_mark)))   # it seals its machine, or opens it (the Polar Bear's passive, 2 November)
	if corrupted > 0 and face.kind != Face.Kind.BLANK:
		out.append(_rail_chip("corrupt", "corrupt", "debuff", Glyphs.colour_for("corrupt")))   # what a foe did to the entry, last on the rail
	return out


static func _rail_chip(tag: String, glyph: String, source: String, own: Color) -> Dictionary:
	var look := source_look(source, own)
	return {"tag": tag, "glyph": glyph, "colour": look[0], "frame": look[1]}


## A chip's colour and frame by whence it came (Ryan, 9 December, of the die's chips, on the rule as
## proposed: "a chip on a die face takes the colour of whatever put it there"): a keyword the piece
## prints its own colour, a rule it prints the rules' ink, each in a box; what its machine's passive,
## form or module adds the Ability's white in the Ability's hexagon (UnitView.ability_outline), so a
## granted Rapid stands apart from a printed one by its outline as well as by its white; what a buff
## adds the buff's green; what a Sprite did the debuff's red. `source` "" (printed), "ability",
## "buff" or "debuff"; [colour, frame], the frame "ability" or "" (a box).
static func source_look(source: String, own: Color) -> Array:
	match source:
		"ability":
			return [Palette.ROLE_ABILITY, "ability"]
		"buff":
			return [Palette.ROLE_BUFF, ""]
		"debuff":
			return [Palette.ROLE_DEBUFF, ""]
	return [own, ""]


## The rail's chips by their ids (rail_chips).
func rail_tags() -> Array[String]:
	var tags: Array[String] = []
	for c in rail_chips():
		tags.append(str(c["tag"]))
	return tags


## The glyph a rail chip draws: a term's icon (a status's, Empowered's), else the id itself (a
## keyword's, a rule's mark, the seal, a corruption).
static func chip_glyph(tag: String) -> String:
	return Terms.glyph(tag) if Terms.has(tag) and not Terms.glyph(tag).is_empty() else tag


## Its costs along the foot, [mark, number, colour, struck] each, no word and no sign (Ryan, 2
## November: "For costs (heat, shield, hull), don't spell out the word. Use an icon + number. We
## don't need +/- symbols either"; "Cooldown should be a cost in the bottom section as well"): a
## forging gun's ammo, the heat that reaches the gauge, the hull, a shield cost, the rounds it goes
## dark; struck through in the red-red when its pool cannot pay (DRY, SHORT). A dark entry shows
## its clock there with the turns it has left. Only what must be paid stands here: the shield a
## passive pays a weapon's heat with is no cost, since the spend goes ahead without it, its number
## the passive box's (Ryan, 4 November: "Storm petrel having shield as a cost isn't entirely
## correct, since it uses up the shield it has but still let's the attack go, unlike a 'true'
## shield cost ... the passive shield cost can't go there").
func cost_marks() -> Array:
	var costs: Array = []
	if face == null or dead:
		return costs
	if face.disabled and dark > 0:
		if dark >= Effects.DARK_REBOOT:
			costs.append(["shield_vent", "", Palette.INK, false])   # a foe's jam: dark until the reboot, its mark and no count
		else:
			costs.append(["cooldown", dark, Palette.INK, false])
		return costs
	if face.ammo > 0:
		costs.append(["ammo", face.ammo, Palette.LOSS if face.dry else Palette.SELECT, face.dry])
	if face.heat > 0:
		costs.append(["heat", face.heat, Palette.HEAT, false])
	if face.cools_now >= 0:
		costs.append(["coolant", face.cools_now, Palette.COOL, false])   # the heat its use would take off its own machine now, beside the heat it would add, a nought included (the Knuckles of Fury's, the Heliographic Death Ray's; Ryan, 17 December: "dynamically show the cooling to zero as a number like the knuckles does")
	elif face.self_vent > 0:
		costs.append(["coolant", face.self_vent, Palette.COOL, false])   # off a fight, the count it prints
	if face.volatile > 0:
		costs.append(["hull", face.volatile, Palette.HULL, false])
	if face.shield_cost > 0:
		costs.append(["shield", face.shield_cost, Palette.LOSS if face.short else Palette.SHIELD, face.short])
	if not face.spends.is_empty():
		# A count its machine spends for its stacks (the Quintessence Tap's Essence, 12 November): the
		# count's own mark and what the spend would take now, struck when it holds none.
		var spent := Terms.of_status(face.spends)
		costs.append([Terms.glyph(spent), face.buff_stacks, Palette.LOSS if face.short else Terms.status_colour(face.spends), face.short])   # a count no term names: its number alone
	var cd := cooldown if cooldown >= 0 else face.cooldown_rounds()
	if cd > 0:
		costs.append(["cooldown", cd, Palette.INK, false])
	return costs


## What the machine's passive adds to the entry, a box each, [mark, text, colour] (Ryan, 4
## November: "Can't we just put the number in the cassowary-type box, call that the 'passive helper
## box' for all these types of effects?"): a stepping die's next chamber, its main mark (the
## Cassowary's); the blow the passive adds after the strikes, its number beside the shield's mark
## in the shield's colour, since the shield pays it, no sign (the Storm Petrel's: "that's not a
## mechanic term, it doesn't need an icon nor should it be using the shock icon", then "next to, a
## shield icon ... or at least colour the number shield colour"; "the tap popup will clarify");
## over a foe the blow's share with that foe's armour off, as the main number is; the offhand's form
## riding a weapon, its slot's mark and what it gives (the Macaque's, first: `offhand`). The readout
## heads its line for each with the same box (EntryReadout.passive_mark).
func passive_marks() -> Array:
	var out: Array = []
	if face == null or dead:
		return out
	var dark_now := face.disabled and dark > 0
	if not dark_now:
		if offhand.size() >= 3 and face.is_weapon():
			out.append(offhand)   # the offhand's form riding it, its slot's mark and what it gives (the Macaque's; Ryan, 9 December: "macaque offhand should go in the lower box like Ricochet")
		if ricochet > 0 and face.is_weapon():
			out.append(["ricochet", "+%d" % ricochet, Glyphs.colour_for("ricochet")])   # a strike of 1 more a stack after each shot (the Skua's)
		if parry > 0 and face.is_weapon():
			out.append(["spin", "+%d" % parry, Glyphs.colour_for("parry")])   # the Parry's return on its next strike alone (Ryan, 19 November: "next strike")
		if zap_cost > 0 and face.is_weapon():
			out.append(["shield", "-%d" % zap_cost, Palette.SHIELD])   # the shield its zap pays, by the shield's mark in its colour (the Buzzard's); the blow it buys is in the number
	if next_random:
		out.append(["reroll", "", Palette.HUD])   # its act again a random roll, never a step (the Cassowary's, Ryan, 18 December: "rapid or instant does a fully random roll")
	elif next_face != null:
		out.append(next_mark(next_face, next_number))
	return out


## A stepping die's next entry as its passive box shows it (Ryan, 4 November: "looks a little muddy
## for some icons and not all that useful ... Maybe icon+face number?"): its main mark drawn small
## and the number that entry will show (`shown`, the screen's live blow for a weapon; else its
## own), both in its kind's colour as the box's other marks wear their source's; a shield and a
## vent in one entry its two numbers alone in their colours, no mark ("since it will get wide
## otherwise"); for equipment, which shows no number, what it grants or lays, by its mark; a blank
## its cross. A reload is the Musk Ox's alone and never steps ("cassowary won't have reload"), so
## it has no form here of its own.
static func next_mark(nf: Face, shown: String = "") -> Array:
	if nf == null:
		return []
	var mark := Glyphs.primary_for(nf)
	match mark:
		"blank":
			return ["blank", "", Palette.HUD]
		"equipment":
			# Its gear and what it grants or lays where a number would stand (Ryan, 4 November: "Why
			# drop the equipment gear icon?": the effect's mark alone retired, every kind wearing its
			# own mark there).
			var inside := inside_effect(nf)
			if inside.is_empty():
				return ["equipment", "", Palette.HUD]
			var col: Color = inside_ink(nf, inside)
			return ["equipment", [["", col, chip_glyph(inside)]], Palette.HUD]
		"shield":
			return ["shield", die_number(nf), Palette.SHIELD]
		"shield_vent":
			var held := [str(nf.power), str(nf.vents)]
			return ["", [[held[0], Palette.SHIELD], ["|", Palette.MUTED], [held[1], Palette.HEAT]], Palette.HUD]
		"vent":
			return ["vent", die_number(nf), Palette.HEAT]
		"weapon":
			return ["weapon", shown if not shown.is_empty() else die_number(nf), Palette.HUD]
	return [mark, die_number(nf), Palette.HUD]


## A passive box's text as runs of [text, colour] or [text, colour, glyph]: a plain string in the
## mark's ink, or the runs it already is (a shield and a vent's two numbers; equipment's effect, a
## glyph standing where a number would).
static func passive_runs(text: Variant, ink: Color) -> Array:
	if text is Array:
		return text
	return [[str(text), ink]] if not str(text).is_empty() else []


## How wide one run of a passive box's text is, at `px` in `font`: a glyph run its mark's room.
static func run_width(run: Array, font: Font, px: int) -> float:
	if run.size() > 2 and not str(run[2]).is_empty():
		return float(px)
	return font.get_string_size(str(run[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## A run of a passive box's text drawn at `at`, its baseline's left: a glyph run its mark, centred
## on the text's middle, else its text.
static func draw_run(ci: CanvasItem, run: Array, at: Vector2, font: Font, px: int, ink: Color) -> void:
	if run.size() > 2 and not str(run[2]).is_empty():
		Glyphs.draw(ci, str(run[2]), at + Vector2(px * 0.5, -font.get_ascent(px) * 0.36), px * 0.9, ink, 1.7)
	else:
		ci.draw_string(font, at, str(run[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## A passive box's text as one string, its runs joined.
static func passive_plain(text: Variant) -> String:
	var out := ""
	for r in passive_runs(text, Palette.HUD):
		out += str(r[0])
	return out


## The passive's boxes at the rail's foot, the lowest first and the rest above it, below the keyword
## chips however many (21 October, the next chamber's first): a dashed frame, unlike every keyword
## chip, so it never reads as one of the entry's own, with an arrow into it; rectangular, as wide
## as what it holds ("It also doesn't have to be square, since it's not a true chip").
func _draw_passive(bob: float, above: int) -> void:
	var marks := passive_marks()
	if marks.is_empty():
		return
	var frame := Color(Palette.HUD, (0.45 if spent else 1.0))
	var mono := Hud.mono()
	var y := maxf(FACE - CHIP.y - 6.0, 8.0 + (above + marks.size() - 1) * TAG_STEP)
	for m in marks:
		var glyph := str(m[0])
		var ink := Color(m[2] as Color, frame.a)
		var runs := passive_runs(m[1], ink)
		var tw := 0.0
		for r in runs:
			tw += run_width(r, mono, PASSIVE_SIZE)
		var inner := (16.0 if not glyph.is_empty() else 0.0) + (3.0 if not glyph.is_empty() and tw > 0.0 else 0.0) + tw
		var w := maxf(CHIP.x, inner + 12.0)
		var box := Rect2(Vector2(FACE + RAIL - 2.0 + PASSIVE_OUT - w, y + bob * 0.5), Vector2(w, CHIP.y))
		Hud.fill_poly(self, Hud.cut(box, 4.0), Color(Palette.BG, 0.94))
		var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for k in range(4):
			var a: Vector2 = corners[k]
			var b: Vector2 = corners[(k + 1) % 4]
			var step := 7.0 / maxf(1.0, a.distance_to(b))   # dashes about as long whatever the side
			var t := 0.0
			while t < 1.0:
				draw_line(a.lerp(b, t), a.lerp(b, minf(1.0, t + step * 0.6)), frame, 1.2)
				t += step
		var tip := box.position + Vector2(-3.0, CHIP.y * 0.5)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-7.0, -5.0), tip, tip + Vector2(-7.0, 5.0)]), frame)
		var x := box.get_center().x - inner * 0.5
		if not glyph.is_empty():
			Glyphs.draw(self, glyph, Vector2(x + 8.0, box.get_center().y), 15, ink, 1.8)
			x += 19.0
		for r in runs:
			draw_run(self, r, Vector2(x, box.get_center().y + mono.get_ascent(PASSIVE_SIZE) * 0.36), mono, PASSIVE_SIZE, Color(r[1] as Color, frame.a))
			x += run_width(r, mono, PASSIVE_SIZE)
		y -= TAG_STEP


## Static over the die's face while it is recomputed: the signal-drop noise a foe gets,
## more subtle, in the display's colour, no tag (Ryan, 23 September). Kept to the face
## itself, edge to edge and inside its chamfers: a dash near the cut top-left or bottom-right
## corner starts or stops where the cut does.
func _draw_static(face_rect: Rect2) -> void:
	var tick := int(_recalc * STATIC_RATE)
	for j in range(22):
		var yy := face_rect.position.y + 1.0 + Hud.noise(tick * 0.9 + j * 0.61) * (face_rect.size.y - 2.0)
		var x_min := face_rect.position.x + 1.0
		var x_max := face_rect.end.x - 1.0
		var from_top := yy - face_rect.position.y
		if from_top < CUT:
			x_min += CUT - from_top
		var from_bottom := face_rect.end.y - yy
		if from_bottom < CUT:
			x_max -= CUT - from_bottom
		var span := x_max - x_min
		var w := span * (0.4 + 0.6 * Hud.noise(tick * 0.4 + j * 0.83))
		var x0 := x_min + Hud.noise(tick * 1.7 + j * 0.23) * (span - w)
		draw_rect(Rect2(x0, yy, w, 1.0), Color(Palette.HUD, 0.12 + 0.25 * Hud.noise(tick + j * 0.5)))
