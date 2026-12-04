class_name PerfLog
extends Node

## A debug build's frame log (the phone's frame-rate pass, 3 December). Every few seconds it
## prints one line to the log, which on the phone is logcat's `godot` tag, kept beside the CSV
## by tools/phone_watch.py. The line splits a frame's time: the process step (every script's
## _process and every 2D draw pass, the map's overlays among them); the rendering, every view
## drawn and handed to the driver; and the rest (input, and the wait for the next frame, which
## is long when the GPU or the display holds the game back). Then the frames by what the screen
## showed as each began (shown: the battle map alone, under a finger, a machine in hand, a fight
## open over it), so a run on the phone needs no marks; the map's draw pass and its 3D map's tick
## alone; each group of views rendered on the CPU; and the draw calls and objects in the frame.
## It is off unless RIFTGATE_PERF=1. The phone has no environment to set, so there it runs while
## the file user://perf_log exists (`phone_watch.py --perf` writes it over adb). A release build
## never runs it. tools/perf_probe.gd reads its window on the desk.

const EVERY := 5.0   # seconds a line
const SHOWN := ["map", "map touched", "in hand", "fight", "other"]   # what a screen shows (shown), in the line's order

static var on := false
static var _usec := {}   # a timed piece -> microseconds spent in it this window


## Starts the log under the tree's root if it is switched on, so it outlives every screen.
static func start(tree: SceneTree) -> void:
	if on or not OS.is_debug_build():
		return
	if OS.get_environment("RIFTGATE_PERF") != "1" and not FileAccess.file_exists("user://perf_log"):
		return
	var log := PerfLog.new()
	log.name = "PerfLog"
	log.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(log)


## Adds the time since `t0` (Time.get_ticks_usec) to a timed piece; nothing while the log is off.
static func took(piece: String, t0: int) -> void:
	if on:
		_usec[piece] = int(_usec.get(piece, 0)) + Time.get_ticks_usec() - t0


var every := EVERY      # seconds a line; none at 0 (the probe reads the window itself)
var _t := 0.0
var _frames: Array = [] # each frame's length this window, in microseconds
var _process_us := 0    # microseconds in the process step this window
var _render_us := 0     # and rendering
var _began := 0         # this frame's process step began, in microseconds
var _drawing := 0       # its rendering began
var _groups := {}       # a group of views -> milliseconds rendering on the CPU this window
var _views: Array = []  # [view, group, its last render's milliseconds] for every view measured
var _found_at := -1.0
var _battle: Node = null   # the battle screen, found with the views
var _shown := "other"      # what the screen showed as this frame began (shown)
var _by_shown := {}        # what the screen showed -> [frames, microseconds] this window


func _ready() -> void:
	on = true
	get_tree().process_frame.connect(_on_frame)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)


func _exit_tree() -> void:
	on = false
	RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	RenderingServer.frame_post_draw.disconnect(_on_post_draw)


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	if _began > 0:
		var f := now - _began
		_frames.append(f)
		var acc: Array = _by_shown.get(_shown, [0, 0])
		acc[0] = int(acc[0]) + 1
		acc[1] = int(acc[1]) + f
		_by_shown[_shown] = acc
		add_render(_views, _groups)
	_began = now
	# The frame's input is in by now: what this frame shows. A battle screen freed since it was
	# found (it is looked for once a second) reads as none: handed on as it is, the typed
	# parameter refuses it before `shown` can test it, an error every frame until the next look.
	_shown = shown(_battle if is_instance_valid(_battle) else null)


func _on_pre_draw() -> void:
	_drawing = Time.get_ticks_usec()
	if _began > 0:
		_process_us += _drawing - _began


func _on_post_draw() -> void:
	if _drawing > 0:
		_render_us += Time.get_ticks_usec() - _drawing


func _process(delta: float) -> void:
	_t += delta
	if _found_at < 0.0 or _t - _found_at >= 1.0:
		_views = views(get_tree().root)
		_battle = battle_screen(get_tree().root)
		_found_at = _t
	if every > 0.0 and _t >= every and not _frames.is_empty():
		print(_line(window()))
		restart()


## A fresh window.
func restart() -> void:
	_t = 0.0
	_found_at = -1.0
	_frames.clear()
	_process_us = 0
	_render_us = 0
	_groups.clear()
	_by_shown.clear()
	_usec.clear()


## This window's frames: their count, mean, worst and 95th percentile in milliseconds; the process
## step, the rendering and the rest a frame; the frames by what the screen showed, each as [frames,
## milliseconds a frame]; each timed piece's and each group of views' milliseconds a frame.
func window() -> Dictionary:
	var n := float(maxi(1, _frames.size()))
	var sorted := _frames.duplicate()
	sorted.sort()
	var total := 0
	for f in _frames:
		total += int(f)
	var frame_ms := total / n / 1000.0
	var out := {
		"frames": _frames.size(),
		"frame": frame_ms,
		"worst": (int(sorted[-1]) if not sorted.is_empty() else 0) / 1000.0,
		"p95": (int(sorted[int(sorted.size() * 0.95)]) if not sorted.is_empty() else 0) / 1000.0,
		"process": _process_us / n / 1000.0,
		"render": _render_us / n / 1000.0,
		"shown": {},
		"pieces": {},
		"views": {},
	}
	out["rest"] = maxf(0.0, frame_ms - float(out["process"]) - float(out["render"]))
	for s in _by_shown.keys():
		var acc: Array = _by_shown[s]
		out["shown"][s] = [int(acc[0]), float(acc[1]) / maxf(1.0, float(acc[0])) / 1000.0]
	for k in _usec.keys():
		out["pieces"][k] = float(_usec[k]) / n / 1000.0
	for g in _groups.keys():
		out["views"][g] = float(_groups[g]) / n
	return out


func _line(w: Dictionary) -> String:
	var parts: PackedStringArray = []
	parts.append("%.1f fps" % (1000.0 / maxf(0.001, float(w["frame"]))))
	parts.append("frame %.1f ms (95th %.1f, worst %.1f)" % [w["frame"], w["p95"], w["worst"]])
	parts.append("process %.1f, render %.1f, rest %.1f" % [w["process"], w["render"], w["rest"]])
	var by: Dictionary = w["shown"]
	var shown_parts: PackedStringArray = []
	for s in SHOWN:
		if by.has(s):
			shown_parts.append("%s %.1f ms (%d)" % [s, by[s][1], by[s][0]])
	parts.append("shown: " + ", ".join(shown_parts))
	var pieces: Dictionary = w["pieces"]
	var keys := pieces.keys()
	keys.sort()
	for k in keys:
		parts.append("%s %.1f" % [k, pieces[k]])
	var views_ms: Dictionary = w["views"]
	var groups := views_ms.keys()
	groups.sort()
	var render: PackedStringArray = []
	for g in groups:
		if float(views_ms[g]) >= 0.05:
			render.append("%s %.1f" % [g, views_ms[g]])
	parts.append("views: " + (", ".join(render) if not render.is_empty() else "none measured"))
	parts.append("draw calls %d, objects %d, primitives %d" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	parts.append("nodes %d, orphans %d, objects %d" % [
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	parts.append("memory %d MB, video %d MB" % [
		int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	return "perf: " + "; ".join(parts)


## The battle screen under `root`, or null.
static func battle_screen(root: Node) -> Node:
	var found := root.find_children("*", "BattleScreen", true, false)
	return found[0] if not found.is_empty() else null


## What a battle screen shows as a frame begins (one of SHOWN): a fight open over it, its map
## under a finger (a drag or a pinch), a machine in hand, the map alone; with no battle screen,
## another screen. Read by name, from fields the screen had before the phone's frame-rate pass,
## so a build from before it logs the same.
static func shown(battle: Node) -> String:
	if battle == null or not is_instance_valid(battle):
		return "other"
	var fight: Variant = battle.get("_skirmish")
	if fight != null and is_instance_valid(fight):
		return "fight"   # its handover too, the same in every build
	var m: Object = battle.get("_map")
	if m == null:
		return "other"
	if (bool(m.get("_pressed")) and bool(m.get("_dragged"))) or bool(m.get("_pinching")):
		return "map touched"
	if m.get("selected") != null:
		return "in hand"
	return "map"


## Every view under `root` and `root` itself, measured from now on, as [view, group, its last
## render's milliseconds], the group being what draws it: the screen itself, the battle map's 3D
## world, its machines' layer and its compositor, the machines' views (the skirmish's, and the
## battle map's portraits), and the rest together.
static func views(root: Viewport) -> Array:
	var out: Array = [[root, "screen", -1.0]]
	for n in root.find_children("*", "SubViewport", true, false):
		var vp := n as SubViewport
		var group := "other"
		if vp is Map3D:
			group = "map 3D"
		elif vp.get_parent() is Map3D:
			group = "map machines"
		elif vp.get_parent() is BattleMapView and not vp is MechView3D:
			group = "map mix"
		elif vp is MechView3D or vp.get_parent() is MechView3D:
			group = "machine views"
		out.append([vp, group, -1.0])
	for v in out:
		RenderingServer.viewport_set_measure_render_time((v[0] as Viewport).get_viewport_rid(), true)
	return out


## Each group's render time this frame added to `into`, group -> milliseconds. A view that did not
## render this frame keeps reporting its last render: one that renders once (the painted map) or
## no longer (the map under a fight, a portrait once its still is taken) is never counted, and one
## that renders while something draws it only when its time has changed, which a render to the
## microsecond like the last one misses now and then.
static func add_render(views: Array, into: Dictionary) -> void:
	for v in views:
		if not is_instance_valid(v[0]):
			continue   # freed since the views were found
		var vp: Viewport = v[0]
		var mode := SubViewport.UPDATE_ALWAYS
		if vp is SubViewport:
			mode = (vp as SubViewport).render_target_update_mode
		if mode != SubViewport.UPDATE_ALWAYS and mode != SubViewport.UPDATE_WHEN_VISIBLE:
			continue
		var ms := RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid())
		var fresh := mode == SubViewport.UPDATE_ALWAYS or ms != float(v[2])
		v[2] = ms
		if fresh:
			into[v[1]] = float(into.get(v[1], 0.0)) + ms
