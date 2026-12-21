class_name LoadingScreen
extends CanvasLayer

## The loading cover (Ryan, 19 December: "We need loading screens"). A screen that builds a world
## (a battle's map, a fight's field, the campaign's places) holds the thread while it builds and
## again while its first frame draws, the renderer compiling what it draws for the first time; on
## the glass that read as the screen left behind frozen under the finger that left it, for seconds.
## The cover comes up over the host first and is drawn, and only then is the screen built under it;
## it stands while the screen draws its first frames and lifts once they have run. Nothing moves
## while the thread is held, so the ring stands still through the build and turns on either side.
##
## A host never builds a heavy screen bare: `LoadingScreen.cover(host, words, build)`. A build asked
## for while a cover is up joins it, under its words (the campaign resuming into its battle as the
## menu opens it), so one cover holds the whole way in. Nothing under the cover takes a touch or a
## key until it starts to lift. Headless (the tests, the runners), out of the tree and with `at_once`
## the build runs at once and nothing is shown. RIFTGATE_LOADING_DEBUG=1 holds the cover up, ring
## turning, for LOADING_DEBUG_HOLD seconds past each build, to judge it running.

signal lifted

const LAYER := 100            # over every screen and their own layers (KeywordTip's)
const FADE_IN := 0.12         # seconds: the cover comes up
const DRAWN_FRAMES := 2       # frames it is drawn before the build, so the glass shows it first
const SETTLE_FRAMES := 3      # frames the new screen draws under it before it may lift, its first among them
const SETTLED_DELTA := 0.05   # and a frame quicker than this: what the screen draws first has compiled
const SETTLE_MAX := 2.0       # seconds past the first frame at most, however slow the frames stay
const MIN_SHOWN := 0.6        # seconds the cover stands at least, so a quick build never flashes it
const FADE_OUT := 0.3
const RING := 50.0            # the hex ring's radius and width, the title's mark
const RING_W := 6.0
const SWEEP := 0.34           # the bright run's share of the ring
const TURN_S := 1.1           # seconds the bright run takes round the ring
const LOADING_DEBUG_HOLD := 6.0
static var LOADING_DEBUG := OS.get_environment("RIFTGATE_LOADING_DEBUG") == "1"
static var at_once := false   # every build at once with no cover, as headless: the screenshot tool's poses build a screen and act on it in one frame

enum { IN, DRAWN, SETTLE, OUT }

static var _up: LoadingScreen = null   # the cover on the glass, while it can still take a build

var words: String = ""
var _builds: Array[Callable] = []   # the builds waiting for the cover to be drawn
var _phase := IN
var _frames := 0
var _t := 0.0          # seconds in the phase
var _shown := 0.0      # seconds since the cover came up
var _spin := 0.0
var _plate: Plate


## Cover `host`, then call `build` once the cover is on the glass; the cover lifts once what the
## build shows has drawn. With a cover already up the build joins it. Returns the cover, or null
## where none is shown (the build has then run).
static func cover(host: Node, what: String, build: Callable) -> LoadingScreen:
	if _up != null and is_instance_valid(_up) and _up._phase != OUT:
		_up._builds.append(build)   # run once the cover is drawn, at once past that point
		return _up
	if at_once or not host.is_inside_tree() or DisplayServer.get_name() == "headless":
		build.call()
		return null
	var ls := LoadingScreen.new()
	ls.words = what
	ls._builds.append(build)
	host.add_child(ls)
	_up = ls
	return ls


## Whether a cover stands and has not begun to lift.
static func is_up() -> bool:
	return _up != null and is_instance_valid(_up)


func _init() -> void:
	layer = LAYER
	_plate = Plate.new()
	_plate.owner_cover = self
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under it takes a touch while it stands
	_plate.modulate.a = 0.0
	add_child(_plate)


func _process(delta: float) -> void:
	step(delta)


## A key or a touch while the cover stands is nobody's: the screen under it is not yet the player's.
func _input(event: InputEvent) -> void:
	if _phase != OUT:
		get_viewport().set_input_as_handled()


## One frame of the cover's life: up, drawn, the builds, the new screen's first frames, down.
func step(delta: float) -> void:
	_t += delta
	_shown += delta
	_spin = fmod(_spin + delta / TURN_S, 1.0)
	match _phase:
		IN:
			_plate.modulate.a = clampf(_t / FADE_IN, 0.0, 1.0)
			if _t >= FADE_IN:
				_enter(DRAWN)
		DRAWN:
			_frames += 1
			if _frames >= DRAWN_FRAMES:
				_run_builds()
				_enter(SETTLE)
		SETTLE:
			_frames += 1
			if _frames == 1:
				_t = 0.0   # the build's own frame and its first draw: the time the cover is for, no measure of the pace after
			if not _builds.is_empty():   # a build asked for while the last one settled
				_run_builds()
				_enter(SETTLE)
			elif _settled(delta):
				_enter(OUT)
				_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the screen takes a touch as the cover lifts
				if _up == self:
					_up = null
		OUT:
			_plate.modulate.a = clampf(1.0 - _t / FADE_OUT, 0.0, 1.0)
			if _t >= FADE_OUT:
				lifted.emit()
				queue_free()
	_plate.queue_redraw()


func _run_builds() -> void:
	while not _builds.is_empty():
		var b: Callable = _builds.pop_front()
		if b.is_valid():
			b.call()


func _enter(phase: int) -> void:
	_phase = phase
	_frames = 0
	_t = 0.0


## Whether the screen under the cover has drawn its first frames: a few of them, and one quick,
## or long enough that the frames will be no quicker; never before MIN_SHOWN.
func _settled(delta: float) -> bool:
	if _shown < MIN_SHOWN:
		return false
	if LOADING_DEBUG and _t < LOADING_DEBUG_HOLD:
		return false
	if _frames < SETTLE_FRAMES:
		return false
	return delta <= SETTLED_DELTA or _t >= SETTLE_MAX


## The cover itself: the ground, the mark's hex ring with a bright run turning round it, LOADING
## and what is loading.
class Plate extends Control:
	var owner_cover: LoadingScreen

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.BG)
		Hud.scanlines(self, Rect2(Vector2.ZERO, size), 0.04)
		var c := size * 0.5 + Vector2(0.0, -40.0)
		var hud := Palette.HUD
		var ring := Hex.corners(c, LoadingScreen.RING)
		var closed := ring + PackedVector2Array([ring[0]])
		draw_polyline(closed, Color(hud, 0.3), LoadingScreen.RING_W, true)
		draw_polyline(LoadingScreen.run_of(ring, owner_cover._spin, LoadingScreen.SWEEP), hud, LoadingScreen.RING_W, true)
		draw_circle(c, LoadingScreen.RING * 0.2, hud)
		var y := c.y + LoadingScreen.RING + 56.0
		draw_string(Hud.mono(), Vector2(0.0, y), "LOADING", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, hud)
		if not owner_cover.words.is_empty():
			draw_string(Hud.display_bold(), Vector2(0.0, y + 44.0), owner_cover.words, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Palette.INK)


## The run of a closed ring from `from` round it for `share` of its length, both shares of the
## whole perimeter: the bright arc the cover turns.
static func run_of(ring: PackedVector2Array, from: float, share: float) -> PackedVector2Array:
	var n := ring.size()
	var lengths: Array[float] = []
	var total := 0.0
	for i in range(n):
		var l := ring[i].distance_to(ring[(i + 1) % n])
		lengths.append(l)
		total += l
	var out := PackedVector2Array()
	var start := fposmod(from, 1.0) * total
	var left := share * total
	var at := 0.0
	var i := 0
	for _k in range(n - 1):   # the side the run starts on
		if at + lengths[i] > start:
			break
		at += lengths[i]
		i += 1
	var into := start - at
	out.append(ring[i].lerp(ring[(i + 1) % n], into / lengths[i]))
	while left > 0.0:
		var rest := lengths[i] - into
		if left <= rest:
			out.append(ring[i].lerp(ring[(i + 1) % n], (into + left) / lengths[i]))
			break
		left -= rest
		i = (i + 1) % n
		into = 0.0
		out.append(ring[i])
	return out
