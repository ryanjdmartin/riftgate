extends SceneTree

## Measures a screen's per-frame cost on this machine: frame time and draw calls, over a run of
## frames, printed as a table, after how long the screen took to open. The battle screen at zoom
## 1 and at full zoom (the default), or the skirmish screen alone (`-- skirmish`). After those
## two, the battle at full zoom while a finger drags it a few pixels a frame back and forth,
## through the map's own input (23 November: the map's frame rate fell as it panned), and while
## a cutscene glides it out to half the zoom and home again, over and over, through the map's own
## cutscene (4 December: every glide drew the map twice a frame). Then the first machine in hand,
## its reach drawn, at both zooms; let go again, its readout's picture gone; the rift's end in
## view with the squad past the edge, their off-screen tags up; then a
## fight open over the map, as the game has one. Each row gives the longest frame while its pose
## settled (a pose that builds something, a portrait or a fight, stalls there) and splits the
## frame by the debug frame log (PerfLog): the process step, the rendering and the rest, then
## the map's draw pass and its 3D map's tick, and each group of views rendered on the CPU. It
## also gives the 3D views' own draw calls: the map's world and its machines' layer, or each
## machine's view that renders (a portrait renders only to take its still). The machines are
## welded at load; RIFTGATE_WELD=off counts them as authored. Needs a window; run without vsync
## so the frame time is the work, not the refresh, and on the phone's renderer, silent, its output
## to a file (a pipe from Git Bash stalls the frames it prints in: the README's Running).
##   godot --path . --audio-driver Dummy --resolution 360x640 --rendering-method gl_compatibility --disable-vsync -s tools/perf_probe.gd [-- skirmish] > probe.log

const WARMUP := 1.0   # seconds a pose settles before it is measured
const RUN := 180
const PHASES := ["zoom 1.0", "zoom 2.6", "panning", "gliding", "in hand 1.0", "in hand 2.6", "let go", "tags up", "fight open"]

var _vp: SubViewport
var _screen: Node
var _skirmish := false
var _frames := 0
var _phase := 0
var _since := 0.0
var _t0 := 0
var _settle_worst := 0.0   # ms: the longest frame while the pose settled
var _opened := 0           # usec: when the screen went in, until its first frame (the opening, printed with the first row)
var _log: PerfLog
var _measuring := false
var _finger := Vector2.ZERO      # the drag's point on the map, in its own pixels
var _finger_was := Vector2.ZERO  # and where it was on the glass a frame before


func _init() -> void:
	_skirmish = OS.get_cmdline_user_args().has("skirmish")
	_log = PerfLog.new()
	_log.every = 0.0   # read here, a window a phase
	root.add_child(_log)
	_vp = SubViewport.new()
	_vp.size = Vector2i(720, 1280)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var scene: PackedScene = load("res://game/skirmish/skirmish_screen.tscn" if _skirmish else "res://game/battle/battle_screen.tscn")
	_opened = Time.get_ticks_usec()
	_screen = scene.instantiate()
	_vp.add_child(_screen)
	process_frame.connect(_tick)


func _tick() -> void:
	var now := Time.get_ticks_usec()
	if _opened > 0:
		print("opening      %.1f ms, the screen made and set up to its first frame" % ((now - _opened) / 1000.0))
		_opened = 0
	if not _measuring:
		if _t0 > 0:
			_since += (now - _t0) / 1e6
			_settle_worst = maxf(_settle_worst, (now - _t0) / 1000.0)
		_t0 = now
		if _since >= _settle():
			_measuring = true
			_frames = 0
			_log.restart()
	else:
		_frames += 1
		_t0 = now   # so the next pose's settling counts from its first frame
	if not _skirmish and PHASES[_phase] == "panning":
		# A finger's drag, through the map's own input as the glass sends it, before the frame's
		# process: a press on open ground, then a move every frame.
		var m: BattleMapView = (_screen as BattleScreen)._map
		var f := Engine.get_process_frames()
		_finger += Vector2(4.0 if (f / 60) % 2 == 0 else -4.0, 2.0 if (f / 45) % 2 == 0 else -2.0)
		var ev := InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.position = m.get_global_rect().position + _finger
		ev.relative = ev.position - _finger_was
		_finger_was = ev.position
		_vp.push_input(ev)
	if not _skirmish and PHASES[_phase] == "gliding" and not (_screen as BattleScreen)._map.cutscene_playing():
		_glide((_screen as BattleScreen)._map)
	if _measuring and _frames == RUN:
		_report("skirmish" if _skirmish else PHASES[_phase])
		if _skirmish or _phase == PHASES.size() - 1:
			quit(0)
			return
		_phase += 1
		_pose(PHASES[_phase])
		_measuring = false
		_since = 0.0
		_settle_worst = 0.0


## A fight's handover plays for a little over two seconds before the skirmish is up.
func _settle() -> float:
	return WARMUP + (3.0 if not _skirmish and PHASES[_phase] == "fight open" else 0.0)


## The battle set to a phase's pose: zoomed in, a machine taken in hand, or a pack set beside it
## and engaged (the screenshot tool's contact pose).
func _pose(phase: String) -> void:
	var s := _screen as BattleScreen
	var b := s.battle
	match phase:
		"zoom 2.6":
			s._map.zoom_at(s._map.size * 0.5, 2.6)
		"panning":
			_finger = _open_ground(s._map)
			_finger_was = s._map.get_global_rect().position + _finger
			_press(_finger_was, true)
		"gliding":
			_press(_finger_was, false)
			_glide(s._map)
		"in hand 1.0":
			s._map._finish_cutscene()
			s._map.zoom_at(s._map.size * 0.5, 1.0 / 2.6)
			s._on_hex_tapped(b.mechs()[0].pos)
			s._map.scroll_to_unit(b.mechs()[0])
		"in hand 2.6":
			s._map.zoom_at(s._map.size * 0.5, 2.6)
			s._map.scroll_to_unit(b.mechs()[0])
		"let go":
			s._on_hex_tapped(b.mechs()[0].pos)   # the machine let go: its readout and its portrait gone
		"tags up":
			s._map.scroll_to_top()   # the rift's end: the squad past the edge, each machine's tag up with its portrait
		"fight open":
			var m: Unit = b.mechs()[0]
			s._map.scroll_to_unit(m)
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.movespeed = 0
			sq.behaviour = "push"
			s._refresh()
			s._on_hex_tapped(m.pos)
			s._on_hex_tapped(sq.pos)
			s._engage()


## A cutscene's glide, as the round's strikes and the tears have them: out to half the zoom at a
## point a few hexes off, then home.
func _glide(m: BattleMapView) -> void:
	var tw := m._begin_cutscene(Callable())
	m._glide_to(tw, m.to_map(m.size * 0.5) + Vector2(150.0, -220.0), m.zoom * 0.5)
	m._glide_home(tw)


## A point on the map with no machine under it, so a press there scrolls rather than draws a route.
func _open_ground(m: BattleMapView) -> Vector2:
	for y in range(4):
		for x in range(4):
			var p := m.size * Vector2(0.2 + 0.2 * x, 0.2 + 0.2 * y)
			if m.unit_at_shown(m.hex_at(p)) == null:
				return p
	return m.size * 0.5


func _press(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = at
	_vp.push_input(ev)


func _report(label: String) -> void:
	var w := _log.window()
	print("%-12s  mean %.2f ms  p95 %.2f ms  settling's worst %.1f ms  process %.2f  render %.2f  rest %.2f  draw calls %d  primitives %d  objects %d  3D: %s" % [
		label, w["frame"], w["p95"], _settle_worst, w["process"], w["render"], w["rest"],
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		_calls()])
	var split: PackedStringArray = []
	var by: Dictionary = w["shown"]   # what the frame log took the screen to show, as the phone's run is split
	for st in PerfLog.SHOWN:
		if by.has(st):
			split.append("shown %s %.2f (%d)" % [st, by[st][1], by[st][0]])
	var pieces: Dictionary = w["pieces"]
	var keys := pieces.keys()
	keys.sort()
	for k in keys:
		split.append("%s %.2f" % [k, pieces[k]])
	var views_ms: Dictionary = w["views"]
	var groups := views_ms.keys()
	groups.sort()
	for g in groups:
		if float(views_ms[g]) >= 0.01:
			split.append("render %s %.2f" % [g, views_ms[g]])
	print("%-12s  ms a frame: %s" % ["", ", ".join(split)])


## The 3D views' draw calls this frame, each pass of every machine and prop counted: the
## map's world (field and machines) and its machines' layer, or each machine's view.
func _calls() -> String:
	var calls := func(v: Viewport) -> int:
		return RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var parts: PackedStringArray = []
	for m in _screen.find_children("*", "Map3D", true, false):
		var map: Map3D = m
		if map.render_target_update_mode == SubViewport.UPDATE_ALWAYS:   # a covered map's count is its last render's
			parts.append("map %d, its machines %d" % [calls.call(map), calls.call(map._units_vp)])
	var machines: PackedStringArray = []
	var total := 0
	for v in _screen.find_children("*", "MechView3D", true, false):
		if (v as MechView3D).render_target_update_mode == SubViewport.UPDATE_DISABLED:
			continue   # a portrait holding its still, or a covered map's: its count is its last render's
		var n: int = calls.call((v as MechView3D)._inner)
		machines.append(str(n))
		total += n
	if not machines.is_empty():
		parts.append("machines %s = %d" % [" + ".join(machines), total])
	return "; ".join(parts) if not parts.is_empty() else "none"
