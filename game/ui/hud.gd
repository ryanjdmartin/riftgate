class_name Hud
extends RefCounted

## The tactical-overlay look: fonts, chamfered shapes, bracket corners, scanlines. Everything
## the HUD widgets draw goes through here so the style lives in one place.

const MONO_PATH := "res://art/fonts/ShareTechMono-Regular.ttf"
const DISPLAY_PATH := "res://art/fonts/Rajdhani-SemiBold.ttf"
const DISPLAY_BOLD_PATH := "res://art/fonts/Rajdhani-Bold.ttf"
const QUOTE_PATH := "res://art/fonts/BarlowCondensed-MediumItalic.ttf"

static var _mono: Font = null
static var _display: Font = null
static var _display_bold: Font = null
static var _quote: Font = null


## Monospace face for readouts, numbers and the log.
static func mono() -> Font:
	if _mono == null:
		_mono = _load(MONO_PATH)
	return _mono


## Narrow display face for names, titles and buttons.
static func display() -> Font:
	if _display == null:
		_display = _load(DISPLAY_PATH)
	return _display


static func display_bold() -> Font:
	if _display_bold == null:
		_display_bold = _load(DISPLAY_BOLD_PATH)
	return _display_bold


## The face for quotes: a true italic. Rajdhani ships none and a sheared Rajdhani renders
## badly, so quotes use Barlow Condensed Medium Italic, a condensed companion in the same
## register (OFL, bundled).
static func quote() -> Font:
	if _quote == null:
		_quote = _load(QUOTE_PATH)
	return _quote


static func _load(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path)
		if f is Font:
			return f
	return ThemeDB.fallback_font


## A label in one of the HUD faces. Labels clip glyphs at their left edge, and the mono face
## has glyphs that start left of their origin, so every label gets a few pixels of left
## padding rather than losing the first stem of an H.
## The height a screen should lay itself out to: the design's 1280 or, in the tree on a
## taller phone (the window keeps the width and expands the height), the real one less
## the safe insets at its top and bottom.
static func screen_height(screen: Control) -> float:
	if screen.is_inside_tree():
		var ins := safe_insets(screen)
		return maxf(1280.0, screen.get_viewport_rect().size.y - ins.x - ins.y)
	return 1280.0


## The band at the top and at the bottom of the glass a screen must keep clear, in design
## pixels: (top, bottom). Ryan, 25 September, first native Android run: the build is edge
## to edge and immersive, so the layout ran from the very top of the glass to the very
## bottom, MENU sat in the rounded corner under the cutout and was hard to press, and the
## bottom buttons were cut off by the corners and the gesture zone (the framebuffer showed
## them whole; the panel did not). The display reports its cutouts; the corners and the
## gesture zone it does not, so on a phone each band is at least SAFE_FLOOR. Desktop
## windows keep no band. RIFTGATE_SAFE=top,bottom forces one anywhere, to see the phone's
## layout on the Mac.
const SAFE_FLOOR := Vector2(40.0, 32.0)

static func safe_insets(screen: Control) -> Vector2:
	if not screen.is_inside_tree():
		return Vector2.ZERO
	var view_h := screen.get_viewport_rect().size.y
	var ins := Vector2.ZERO
	var env := OS.get_environment("RIFTGATE_SAFE")
	if not env.is_empty():
		var parts := env.split(",")
		ins = Vector2(float(parts[0]), float(parts[1]) if parts.size() > 1 else float(parts[0]))
	elif OS.has_feature("mobile"):
		var win := screen.get_window()
		var win_pos := Vector2(DisplayServer.window_get_position(win.get_window_id()))
		var win_h := float(win.size.y)
		var safe := DisplayServer.get_display_safe_area()
		var top := maxf(0.0, float(safe.position.y) - win_pos.y)
		var bottom := maxf(0.0, win_pos.y + win_h - float(safe.end.y))
		var scale := view_h / maxf(1.0, win_h)   # design pixels per device pixel
		ins = Vector2(maxf(top * scale, SAFE_FLOOR.x), maxf(bottom * scale, SAFE_FLOOR.y))
	# The layout is never shorter than the design: on glass too short to keep the whole
	# band clear as well, the band gives way, both ends in proportion.
	var spare := maxf(0.0, view_h - 1280.0)
	var total := ins.x + ins.y
	if total > spare and total > 0.0:
		ins *= spare / total
	return ins


## Text at the glass's density. The window stretches the 720-wide design over the phone
## (1.5 device pixels a design pixel on a 1080 phone), and its fonts were rasterised at the
## design's size and stretched nearest with everything else: jagged, uneven strokes, the
## small mono labels hard to read (Ryan, 26 September, the codex on the phone). Rendered
## into a SubViewport with size_2d_override the same screen oversamples and comes out
## clean, so the window's font oversampling is set here to its stretch scale outright,
## and follows the window when it changes. Called once per window; later calls return.
static func oversample(win: Window) -> void:
	if win == null or win.has_meta("riftgate_oversampled"):
		return
	win.set_meta("riftgate_oversampled", true)
	var apply := func() -> void:
		# The stretch the window really applies, read from its own transform: the same
		# number that put the scanlines on device pixels on the phone. Computed from the
		# window's size and content scale, the text stayed unsampled on the device (Ryan,
		# 29 September) while the Mac's window path was crisp; the log says which it took.
		var scale := win.get_final_transform().get_scale().y
		var fallback := float(win.size.x) / maxf(1.0, float(win.content_scale_size.x))
		if scale <= 0.0:
			scale = fallback
		win.oversampling_override = maxf(1.0, scale)
		print("riftgate: font oversampling %.2f (window %s, stretch %.2f, size ratio %.2f)" % [win.oversampling_override, str(win.size), scale, fallback])
	apply.call()
	win.size_changed.connect(apply)


## The 3D's anti-aliasing, the player's AA MODE in SETTINGS (Settings.AA_MODES; Ryan, 30
## October: "Can we add an AA mode setting, not just for debug?"): none, the map's FXAA, or MSAA
## at 2x or 4x, MSAA 4x by default. RIFTGATE_AA=<mode> forces one for a run, to compare.
static func aa_mode() -> String:
	var env := OS.get_environment("RIFTGATE_AA")
	if Settings.AA_MODES.has(env):
		return env
	var mode := str(Settings.display.get("aa_mode", Settings.DISPLAY_DEFAULTS["aa_mode"]))
	return mode if Settings.AA_MODES.has(mode) else str(Settings.DISPLAY_DEFAULTS["aa_mode"])


## The 3D viewports' MSAA, from the AA mode. A phone had none on Godot 4.7: its Compatibility
## renderer leaked native memory every frame a 3D viewport drew with MSAA on Android
## (godotengine/godot#97967). Measured on the Pixel 9 (29 September, MSAA 2x with the fine
## map), the native heap grew about 170 MB every twenty seconds until the GL driver aborted out
## of memory at 1.8 GB, three and a half minutes in: a phone's GPU resolves MSAA on the chip,
## so the renderer made no MSAA buffer, took the missing buffer for "not set up" and set the
## target up again, a framebuffer every frame. Godot 4.8 fixes it (godotengine/godot#124643),
## and the project runs it from 4.8-beta2 for that (Ryan, 30 October: "Let's update Godot so
## we can get the msaa fix"). Returns a SubViewport.MSAA value, typed int (a class-scoped
## enum type fails in a headless runner).
static func msaa_3d() -> int:
	match aa_mode():
		"msaa4":
			return SubViewport.MSAA_4X
		"msaa2":
			return SubViewport.MSAA_2X
	return SubViewport.MSAA_DISABLED


## Whether the map's compositor runs FXAA of its own (bleed.gdshader), the phone's renderer
## refusing Godot's: the FXAA mode, MSAA off (Ryan, 30 October: "a lot of aliasing on models
## and hex grid lines on the phone", before MSAA ran there).
static func fxaa() -> bool:
	return aa_mode() == "fxaa"


## The 2D's smoothing, a debug build's trial (Settings.SMOOTH_2D): "off", every line, box and
## polygon the screens draw hard-edged as built, or "msaa4", MSAA 4x on the window's 2D, which
## smooths their edges (the chip marks, text and textures are smooth either way). Read from
## RIFTGATE_SMOOTH_2D, else the TRIALS page's pick.
static func smooth_2d() -> String:
	return Settings.look("RIFTGATE_SMOOTH_2D", "smooth_2d", Settings.SMOOTH_2D)


## Put the 2D's smoothing on `vp` as smooth_2d says, the window when none is named (and nothing
## while there is no window, a headless runner's start).
static func apply_smooth_2d(vp: Viewport = null) -> void:
	if vp == null:
		var tree := Engine.get_main_loop() as SceneTree
		vp = tree.root if tree != null else null
	if vp != null:
		vp.msaa_2d = Viewport.MSAA_4X if smooth_2d() == "msaa4" else Viewport.MSAA_DISABLED


## Device pixels per design pixel a 3D render uses: the window's stretch, so the map and the
## machines render at the glass's density and the stretch lands one to one (the fine map,
## always: Ryan, 30 October, "set fine map on as the default and remove the option"). From
## the node's own viewport when it is in the tree, else the window's.
static func density(node: Node) -> float:
	var vp: Viewport = node.get_viewport() if node != null and node.is_inside_tree() else null
	if vp == null:
		var loop := Engine.get_main_loop()
		if loop is SceneTree:
			vp = (loop as SceneTree).root
	if vp == null:
		return 1.0
	return maxf(1.0, vp.get_final_transform().get_scale().y)


## Fit a screen's root to the glass less the safe bands: full rect, then the top and
## bottom offsets pulled in by whatever of the band its parent does not already keep
## clear (a skirmish opened inside the battle screen sits in a root that is inset already).
static func inset_screen(screen: Control) -> void:
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not screen.is_inside_tree():
		return
	var ins := safe_insets(screen)
	if ins == Vector2.ZERO:
		return
	var parent := screen.get_parent_control()
	var view_h := screen.get_viewport_rect().size.y
	var parent_top := parent.get_global_rect().position.y if parent != null else 0.0
	var parent_bottom := parent.get_global_rect().end.y if parent != null else view_h
	screen.offset_top = maxf(0.0, ins.x - parent_top)
	screen.offset_bottom = -maxf(0.0, ins.y - (view_h - parent_bottom))


static func label(text: String, size_px: int, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else display())
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 3.0
	pad.content_margin_right = 3.0
	l.add_theme_stylebox_override("normal", pad)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The ink a step toward the grey: a menu's second words (a note, a maker's line, a keyword's
## lines), which still read on a phone where the muted grey does not (Ryan, 22 December: "The ink
## text in the settings menu is impossible to read").
static func soft_ink() -> Color:
	return Palette.INK.lerp(Palette.MUTED, 0.35)


## A scrolled region: up and down, never sideways, a finger's tap on a thing in it no scroll, and
## its bar thin in the HUD's colour, so what is under the fold is known to be there.
static func scroller() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 16
	var bar := s.get_v_scroll_bar()
	for part in [["grabber", 0.55], ["grabber_highlight", 0.55], ["grabber_pressed", 0.8], ["scroll", 0.1]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Palette.HUD, float(part[1]))
		sb.border_color = Color(0, 0, 0, 0)
		sb.border_width_left = int(SCROLL_GAP)
		sb.content_margin_left = SCROLL_GAP
		sb.content_margin_right = SCROLL_BAR - SCROLL_GAP
		bar.add_theme_stylebox_override(str(part[0]), sb)
	return s


const SCROLL_GAP := 6.0      # between what is scrolled and its bar,
const SCROLL_BAR := 13.0     # the two together, which a line measured before it is laid out keeps clear of

## A scrolled list a finger drags from anywhere (Ryan, 2 November: the Gauntlet's draft was hard
## to scroll on the phone). On a touch screen a ScrollContainer scrolls on the touch itself, and
## a touch goes no further than the first control under the finger that stops it (a HudPanel's
## card, a HudButton), so only the gaps between the cards scrolled. Every control under `list`
## that would stop it passes it on to the scroller instead. A button still takes the touch first,
## so a tap presses it, and lets go of the press when the scroll begins, so a drag never does.
## Called again whenever the list is rebuilt.
static func pass_touches(list: Node) -> void:
	if list is Control and (list as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(list as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in list.get_children():
		pass_touches(c)


## Whether `e` is the press to act on where the act changes what stands under it: the mouse's, or a
## finger's touch. A finger's press comes twice, as the mouse Godot emulates from it and then as the
## touch, and a button answers the touch: acted on at the first, the second would land on whatever the
## act had left there.
static func pressed_through(e: InputEvent) -> bool:
	if not e.is_pressed():
		return false
	return e is InputEventScreenTouch or (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION)


## `shade`, behind a popup, shuts it: a press on it calls `shut`, and lands on nothing under it.
static func shuts(shade: Control, shut: Callable) -> void:
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if pressed_through(e):
			shut.call())


# ---------------------------------------------------------------- shapes

## A parallelogram: the top-left and bottom-right corners cut by `k` along x.
static func slant(rect: Rect2, k: float) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array([
		Vector2(p.x + k, p.y), Vector2(e.x, p.y), Vector2(e.x - k, e.y), Vector2(p.x, e.y),
	])


## A box with the top-left and bottom-right corners chamfered by `c`.
static func cut(rect: Rect2, c: float) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array([
		Vector2(p.x + c, p.y), Vector2(e.x, p.y), Vector2(e.x, e.y - c),
		Vector2(e.x - c, e.y), Vector2(p.x, e.y), Vector2(p.x, p.y + c),
	])


static func fill_poly(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	ci.draw_colored_polygon(pts, color)


static func stroke_poly(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float = 1.0) -> void:
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, color, width)


## Fill and stroke a chamfered box.
static func box(ci: CanvasItem, rect: Rect2, c: float, fill: Color, border: Color, width: float = 1.0) -> void:
	var pts := cut(rect, c)
	if fill.a > 0.0:
		fill_poly(ci, pts, fill)
	if border.a > 0.0 and width > 0.0:
		stroke_poly(ci, pts, border, width)


## A fight's badge (Ryan, 24 November: "The skirmish number label needs to change to a red icon that
## looks more engage-ey, like crossed swords or a target or something. The info panel should
## indicate that icon with the number"; then "The swords need to be centered in their chip. Put the
## number in the center of the chip too"; "the number needs to be in the middle of those swords"),
## hollow as a status's chip is (19 December: "Can you change the fight icon to hollow like
## everything else?"; Death's is the one chip filled, UnitView._draw_tile): a dark square tile edged
## in the engage red (Palette.ENGAGE), its edge a ring between two fills so its corners stay crisp,
## on a dark rim, the crossed swords in the red about its middle, and the fight's place in the queue
## over their crossing, its ink centred there (DIGIT_CAP), in the ink on a dark outline, `side`
## across, centred on `at` (or with its left edge there, `from_left`). Returns the tile's rect. Hot,
## for the phone.
const DIGIT_CAP := 0.633   # a digit's ink in the display face, top to baseline, as a share of its size (measured: 76 px of ink at 120)

static func engage_badge(ci: CanvasItem, at: Vector2, n: int, side: float, from_left: bool = false) -> Rect2:
	var rect := Rect2(Vector2(at.x if from_left else at.x - side * 0.5, at.y - side * 0.5), Vector2(side, side))
	if ci == null:
		return rect
	var cut_px := side * 0.2
	var edge := maxf(2.0, side * 0.08)
	var mid := rect.get_center()
	ci.draw_colored_polygon(cut(rect.grow(2.5), cut_px + 1.5), Color(Palette.BG, 0.95))
	ci.draw_colored_polygon(cut(rect, cut_px), Palette.ENGAGE)
	ci.draw_colored_polygon(cut(rect.grow(-edge), cut_px - edge * (2.0 - sqrt(2.0))), Palette.BG)   # the chamfer's inner line as far in as the sides'
	Glyphs.draw(ci, "engage", mid, side * 0.64, Palette.ENGAGE, maxf(2.0, side * 0.09))   # clear of the edge, so they read as swords inside it
	var font := display_bold()
	var t := str(n)
	var px := int(roundf(side * 0.56))
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := Vector2(mid.x - tw * 0.5, mid.y + DIGIT_CAP * px * 0.5)   # the digit's ink about the middle: its baseline half its height below it
	ci.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(3, int(side * 0.12)), Color(Palette.BG, 0.95))   # thin, so the swords show round it
	ci.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)
	return rect


## A pack's threat as pips (the long wall brief 7.3; Ryan, 2 December: "The chip should be pips ...
## something that better represents threat"; 4 December: "Threat chips still have a box around them.
## No box", then "Use the chevrons for threat pips, but inverted (Vs)"): `n` chevrons pointing down,
## stacked upward as a rank's are, one a machine the pack is intended for (1 to 4); an elite wears
## one large chevron of its own with a gem in its notch in place of the four (`elite`; "Elites should
## have their own like large, slightly different chevron, instead of 4 stacked"). Each is the enemy's
## violet on an edge of `edge`, so it reads on any ground with nothing under it; `r` a chevron's half
## width and `corner` the bottom right of the marks, the map's picture and the readout's title alike.
## Returns the marks' rect; a null `ci` measures it alone.
const PIP_STEP := 1.05      # a chevron's rise over the one under it, in its half widths
const ELITE_PIP_K := 1.6    # the elite's chevron's half width against a pack's
const CHEVRON := [Vector2(-1.0, -0.8), Vector2(0.0, 0.2), Vector2(1.0, -0.8), Vector2(1.0, -0.2), Vector2(0.0, 0.8), Vector2(-1.0, -0.2)]
const ELITE_CHEVRON := [Vector2(-1.0, -0.85), Vector2(0.0, 0.15), Vector2(1.0, -0.85), Vector2(1.0, -0.15), Vector2(0.0, 0.85), Vector2(-1.0, -0.15)]
const ELITE_GEM := [Vector2(0.0, -0.98), Vector2(0.3, -0.6), Vector2(0.0, -0.22), Vector2(-0.3, -0.6)]

static func threat_pips(ci: CanvasItem, corner: Vector2, n: int, r: float, edge: Color, elite: bool = false) -> Rect2:
	var big := r * ELITE_PIP_K
	var k := clampi(n, 1, 4)
	var size := Vector2(big, big) * 2.0 if elite else Vector2(r * 2.0, r * (2.0 + PIP_STEP * float(k - 1)))
	var rect := Rect2(corner - size, size)
	if ci == null:
		return rect
	var marks: Array = []   # [outline, fill] for each mark, its edge laid first so no edge covers a fill
	if elite:
		var c := rect.end - Vector2(big, big)
		marks = [[pip_outline(ELITE_CHEVRON, c, big), Palette.ENEMY], [pip_outline(ELITE_GEM, c, big), Palette.INK]]
	else:
		for i in range(k):
			marks.append([pip_outline(CHEVRON, rect.end - Vector2(r, r * (1.0 + PIP_STEP * float(i))), r), Palette.ENEMY])
	var e := maxf(1.5, r * 0.3)   # the edge's width
	for m in marks:
		for ring in Geometry2D.offset_polygon(m[0], e, Geometry2D.JOIN_MITER):
			ci.draw_colored_polygon(ring, edge)
	for m in marks:
		ci.draw_colored_polygon(m[0], m[1])
	return rect


## A mark's outline about `c` at `s` of its unit shape (CHEVRON, ELITE_CHEVRON, ELITE_GEM).
static func pip_outline(unit: Array, c: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in unit:
		out.append(c + (p as Vector2) * s)
	return out


## Four bracket corners just outside a rect, the targeting-reticle look.
static func brackets(ci: CanvasItem, rect: Rect2, len_px: float, color: Color, width: float = 1.0) -> void:
	var p := rect.position
	var e := rect.end
	ci.draw_polyline(PackedVector2Array([Vector2(p.x, p.y + len_px), p, Vector2(p.x + len_px, p.y)]), color, width)
	ci.draw_polyline(PackedVector2Array([Vector2(e.x - len_px, p.y), Vector2(e.x, p.y), Vector2(e.x, p.y + len_px)]), color, width)
	ci.draw_polyline(PackedVector2Array([Vector2(e.x, e.y - len_px), e, Vector2(e.x - len_px, e.y)]), color, width)
	ci.draw_polyline(PackedVector2Array([Vector2(p.x + len_px, e.y), Vector2(p.x, e.y), Vector2(p.x, e.y - len_px)]), color, width)


## A slanted gauge: outline in `color`, filled to `frac`.
static func gauge(ci: CanvasItem, rect: Rect2, frac: float, color: Color, k: float = 4.0) -> void:
	stroke_poly(ci, slant(rect, k), Color(color, 0.7), 1.0)
	var inner := rect.grow(-2.0)
	if frac > 0.0:
		var w := maxf(2.0, inner.size.x * clampf(frac, 0.0, 1.0))
		fill_poly(ci, slant(Rect2(inner.position, Vector2(w, inner.size.y)), k * 0.6), color)


## The closest two ticks may stand, in design pixels (six device pixels on the 1080 phone): the
## ones closer than this crowd, and the bar ticks its fives alone, then its tens.
const TICK_PITCH := 4.0


## Which whole points of a bar `span` wide holding `top` are ticked: every one (its fives the
## big ticks), every fifth when the ones would crowd, every tenth when the fives would; 0 when
## even those would, or the bar holds one point.
static func tick_step(span: float, top: int) -> int:
	if top <= 1 or span <= 0.0:
		return 0
	var pitch := span / float(top)
	for step in [1, 5, 10]:
		if pitch * step >= TICK_PITCH:
			return step
	return 0


## A gauge's scale (Ryan, 2 November: "with the number rescaling, HP/Shield/heat bars can have
## tick marks now. Tick on the ones, a bigger or more prominent tick on the 5s, reduce to ticking
## on 5s only if the 1s get crowded on a particular bar"): a tick at each whole point across
## `inner` (the fill's own span) for a bar holding `now` of `top`, every fifth one long and
## heavy, the rest short; the fives alone, all long, where the ones would crowd (tick_step).
## Inside the fill a tick is a cut in the ground's dark, past it a line in the bar's colour, so
## the room left counts as well as what is held, by structure on any bar colour. `lean` leans
## each tick as the fill's end leans (the slanted gauges'), its top `lean` right of its foot.
static func ticks(ci: CanvasItem, inner: Rect2, now: int, top: int, color: Color, lean: float = 0.0) -> void:
	var step := tick_step(inner.size.x, top)
	if step == 0:
		return
	var v := step
	while v < top:
		var big := v % 5 == 0
		var x := inner.position.x + inner.size.x * float(v) / float(top)   # the tick's top, where the fill ends at v
		var held := v < now
		var ink := Color(Palette.BG, 0.9 if big else 0.75) if held else Color(color, 0.85 if big else 0.45)
		var h := inner.size.y if big else ceilf(inner.size.y * 0.5)
		var foot := Vector2(x - lean, inner.end.y)
		var head := Vector2(x - lean + lean * h / maxf(1.0, inner.size.y), inner.end.y - h)
		if big:
			# A five stands past the fill's edges, a little proud of the bar, so it reads as the
			# scale's long tick and not a seam.
			var out := 1.5
			var dir := (head - foot) / maxf(0.01, h)
			foot -= dir * out
			head += dir * out
		ci.draw_line(foot, head, ink, 2.0 if big else 1.0)
		v += step


## Faint scanlines over a rect: the screen is a display, not paper.
## Drawn on the glass's pixels, not the design's: one device pixel every three. Drawn in
## design pixels they land unevenly on a phone (720 stretched to 1080: every line one and
## a half device pixels, every third line two) and the ground read as janky stripes (Ryan,
## 28 September). The scale is the item's, canvas and window stretch included.
static func scanlines(ci: CanvasItem, rect: Rect2, alpha: float = 0.03) -> void:
	var col := Color(1, 1, 1, alpha)
	var xf := ci.get_viewport().get_final_transform() * ci.get_global_transform_with_canvas()
	var s := maxf(0.01, xf.get_scale().y)   # device pixels per local pixel
	var top_dev := (xf * rect.position).y   # the rect's top on the glass
	var dy := ceilf(top_dev)                # the first device row inside it
	var h := 1.0 / s
	while (dy - top_dev) / s < rect.size.y:
		ci.draw_rect(Rect2(rect.position.x, rect.position.y + (dy - top_dev) / s, rect.size.x, h), col)
		dy += 3.0


## A readout's digits replaced by others, stable for a few frames at a time (`frame` is a
## coarse frame counter), so a number is seen to settle rather than flicker at random. The
## display's "still computing" look (Ryan, 23 September).
static func scramble(txt: String, frame: int, salt: int = 0) -> String:
	var out := ""
	for k in range(txt.length()):
		var c := txt[k]
		if c.is_valid_int():
			out += str(absi(hash(frame * 31 + k * 7 + salt * 131)) % 10)
		else:
			out += c
	return out


## A deterministic 0..1 from a float, for effects that must not change between frames
## unless their input does.
static func noise(x: float) -> float:
	return fmod(absf(sin(x * 12.9898) * 43758.5453), 1.0)


## Gibberish telemetry: `n` hex bytes for a coarse frame counter, as the display "reading" a
## unit shows while it works.
static func hex_bytes(n: int, frame: int, salt: int = 0) -> String:
	var parts: PackedStringArray = []
	for k in range(n):
		parts.append("%02X" % (absi(hash(frame * 17 + k * 13 + salt * 101)) % 256))
	return " ".join(parts)


## A die entry's place on its die as a Roman numeral (Ryan, 15 October), so the slot never
## reads as a stat: 1 is "I", 4 "IV", 9 "IX". Nothing for 0 or less.
static func roman(n: int) -> String:
	var out := ""
	for pair in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"],
			[50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= int(pair[0]):
			out += str(pair[1])
			n -= int(pair[0])
	return out


## A short diagonal tick, the mock's "leader" mark beside a unit.
static func tick(ci: CanvasItem, at: Vector2, color: Color) -> void:
	ci.draw_line(at, at + Vector2(7.0, -11.0), color, 1.0)
