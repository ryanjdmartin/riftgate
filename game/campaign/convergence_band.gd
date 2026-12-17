class_name ConvergenceBand
extends BaseButton

## The Convergence, the campaign's clock, as the player reads it (Ryan, 12 December: "it should be
## extremely obvious, integral to mission select, even, a primary UI element that you can interact
## with to get info, where the tiers change"; "Convergence should probably count DOWN for the
## player, even if we track it upwards in the engine. Things converge by reducing"). The count
## left stands large at its left. Beside it the run is a track of cells, one for each battle or
## stand-down, between two lines that close on the finale's mark: the cells spent stand empty, the
## one the run is in is rimmed and breathes, the ones left are lit, and a cell a fallen city took
## is crossed out past the mark, which has come that much nearer. The cells stand in their tiers,
## each numbered under its own, the tier the rifts open at now picked out; the line under them
## says how many more until the next. A press asks for what it means (`pressed`: the screen's
## sheet).

const HEIGHT := 118.0
const COUNT_W := 178.0       # the count's block, at the left
const WIDE := 25.0           # the track's half height where a run starts,
const NARROW := 6.0          # and where its lines meet the finale's mark
const GAP := 3.0             # between two cells, and between two tiers
const TIER_GAP := 11.0
const MARK := 22.0           # the finale's mark, across

var left := 12               # the count the player reads (Campaign.convergence_left)
var of := 12                 # a run's cells (Campaign.FINALE_AT)
var struck := 0              # cells its fallen cities took off the end
var every := 4               # cells a tier
var next_tier := -1          # how many more until the rifts open a tier up; -1 for none before the finale
var first := false           # the run's first battle is still to be fought
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	button_down.connect(func() -> void: Sound.play("ui_tap"))
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## Read the run.
func show_run(run: Campaign) -> void:
	left = run.convergence_left()
	of = Campaign.FINALE_AT
	struck = mini(run.fallen_count(), of)
	every = Campaign.TIER_EVERY
	next_tier = run.next_tier_in()
	first = run.first_battle_pending()
	queue_redraw()


## The tier the rifts open at now, from 0.
func tier() -> int:
	return _spent() / maxi(1, every)


func _spent() -> int:
	return clampi(of - struck - left, 0, of)


## The line under the track: what the count is counting to next.
func status() -> String:
	if left <= 0:
		return "THE FINALE IS DUE"
	if next_tier > 0:
		return "TIER %s RIFTS OPEN IN %d" % [Hud.roman(tier() + 2), next_tier]
	return "THE FINALE IN %d" % left


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()   # the cell the run is in breathes


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var held := get_draw_mode() == BaseButton.DRAW_PRESSED or get_draw_mode() == BaseButton.DRAW_HOVER_PRESSED
	Hud.box(self, rect, 12.0, Color(Palette.PANEL, 0.9), Palette.HUD if not held else Palette.INK, 1.5)
	Hud.scanlines(self, rect, 0.03)
	var mono := Hud.mono()
	var bold := Hud.display_bold()
	# The count.
	draw_string(mono, Vector2(16.0, 24.0), "CONVERGENCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.HUD)
	var count := str(left)
	var count_w := bold.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 86).x
	draw_string(bold, Vector2(16.0 + (COUNT_W - 32.0 - count_w) * 0.5, 98.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 86, Palette.INK)
	draw_line(Vector2(COUNT_W, 14.0), Vector2(COUNT_W, size.y - 14.0), Color(Palette.HUD, 0.4), 1.0)
	# The track.
	var x0 := COUNT_W + 18.0
	var x1 := size.x - 18.0
	var cy := 42.0
	var live := of - struck
	var tiers := int(ceil(float(of) / float(maxi(1, every))))
	var cell := (x1 - x0 - MARK - GAP * 2.0 - TIER_GAP * float(tiers - 1) - GAP * float(of - tiers)) / float(of)
	var x := x0
	var spent := _spent()
	var breath := 0.62 + 0.38 * (0.5 + 0.5 * sin(_t * 3.4))
	var tier_x: Array = []   # each tier's span under the track, [from, to]
	for k in range(of):
		if k == live:
			_mark(Vector2(x + MARK * 0.5, cy), left <= 0)
			x += MARK + GAP * 2.0
		if k % every == 0:
			tier_x.append([x, x])
		var a := x
		var b := x + cell
		var ha := _half(a, x0, x1)
		var hb := _half(b, x0, x1)
		var pts := PackedVector2Array([Vector2(a, cy - ha), Vector2(b, cy - hb), Vector2(b, cy + hb), Vector2(a, cy + ha)])
		if k >= live:
			Hud.stroke_poly(self, pts, Color(Palette.ENEMY, 0.8), 1.0)
			draw_line(pts[0], pts[2], Palette.ENEMY, 1.5)
			draw_line(pts[1], pts[3], Palette.ENEMY, 1.5)
		elif k < spent:
			Hud.stroke_poly(self, pts, Color(Palette.HUD, 0.4), 1.0)
		elif k == spent:
			Hud.fill_poly(self, pts, Color(Palette.HUD, breath))
			Hud.stroke_poly(self, PackedVector2Array([pts[0] + Vector2(-2, -2), pts[1] + Vector2(2, -2), pts[2] + Vector2(2, 2), pts[3] + Vector2(-2, 2)]), Palette.INK, 2.0)
		else:
			Hud.fill_poly(self, pts, Palette.HUD)
		(tier_x[tier_x.size() - 1] as Array)[1] = b
		x = b + (TIER_GAP if (k + 1) % every == 0 else GAP)
	if live >= of:
		_mark(Vector2(x1 - MARK * 0.5, cy), left <= 0)
	# The two lines the cells stand between, closing on the mark.
	for side in [-1.0, 1.0]:
		var s: float = side
		draw_line(Vector2(x0 - 6.0, cy + s * (WIDE + 5.0)), Vector2(x1, cy + s * (NARROW + 5.0)), Color(Palette.HUD, 0.55), 1.0)
	# The tiers, numbered under their cells; the one the rifts open at now picked out.
	var now := tier()
	for i in range(tier_x.size()):
		var from := float(tier_x[i][0])
		var to := float(tier_x[i][1])
		var on := i == now and left > 0
		var word := "TIER %s" % Hud.roman(i + 1)
		var w := mono.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var ink := Palette.INK if on else Palette.MUTED
		draw_line(Vector2(from, 78.0), Vector2(to, 78.0), ink, 2.0 if on else 1.0)
		draw_line(Vector2(from, 78.0), Vector2(from, 73.0), ink, 2.0 if on else 1.0)
		draw_line(Vector2(to, 78.0), Vector2(to, 73.0), ink, 2.0 if on else 1.0)
		draw_string(mono, Vector2((from + to - w) * 0.5, 93.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	draw_string(mono, Vector2(x0 - 6.0, size.y - 8.0), "THE FIRST BATTLE" if first else status(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.HUD)
	# What a press brings.
	var tag := Rect2(size.x - 60.0, size.y - 24.0, 48.0, 17.0)
	Hud.box(self, tag, 4.0, Color(0, 0, 0, 0), Color(Palette.HUD, 0.8), 1.0)
	draw_string(mono, Vector2(tag.position.x + 8.0, tag.end.y - 4.0), "INFO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.HUD)


## The track's half height at `x`: wide where a run starts, closing on the finale's mark.
func _half(x: float, x0: float, x1: float) -> float:
	return lerpf(WIDE, NARROW, clampf((x - x0) / maxf(1.0, x1 - x0), 0.0, 1.0))


## The finale's mark: a diamond in the rift's violet, rimmed in the ink; lit whole once it is due.
func _mark(at: Vector2, due: bool) -> void:
	var r := MARK * 0.5
	var pts := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	Hud.fill_poly(self, pts, Palette.ENEMY if due else Color(Palette.ENEMY, 0.35))
	Hud.stroke_poly(self, pts, Palette.INK, 2.0)
