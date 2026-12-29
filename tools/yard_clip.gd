extends SceneTree

## The staging ground alone, with no screen over it, played for some seconds and every frame saved,
## to be put together as a clip (ffmpeg) and judged running (CLAUDE.md: a visual effect is judged
## running, never from a still); with no seconds, one still. The scene is the ground's own to name
## (RIFTGATE_YARD_SCENE, RIFTGATE_YARD_DEBUG). The tool alone steps the ground, a thirtieth of a
## second a saved frame, so a clip plays at the scene's own pace whatever the render costs, and the
## same seconds of the same seed are the same frames. Run a clip with --fixed-fps 30, as
## skirmish_clip.gd is, for what the engine steps (a welder's sparks): without it a cloud box,
## drawing a few frames a second, plays that several times its pace, so the tool stops.
##   RIFTGATE_YARD_SCENE=rail,night,busy,foot xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 30 --resolution 270x480 -s tools/yard_clip.gd -- <out.png or a clip's prefix> [<seconds> [<seconds played first> [<chassis>,<chassis>,... [<seed>]]]]
## A clip writes <out prefix>_0000.jpg onwards; then:
##   ffmpeg -framerate 30 -i <out prefix>_%04d.jpg -pix_fmt yuv420p clip.mp4
## The seconds played first pass unseen: a scene's own cadence leaves a minute and more between one
## Frame's errand and the next. The Frames are the chassis named, fitted and painted as a new run's
## are, or content's first that run and have a model. RIFTGATE_SHOT_H and RIFTGATE_SHOT_SCALE as
## the screenshot tool reads them.

const FPS := 30.0
const SETTLE := 6                      # frames drawn before the first saved one
const ENGINE_STEP := Vector2(0.02, 0.05)   # seconds: the engine's step a frame under --fixed-fps 30 stays within these

var _ground: StagingGround
var _out := ""
var _total := 0     # a clip's frames; none for a still
var _frame := 0
var _step := 1.0 / FPS   # the engine's step this frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("yard_clip: <out.png or a clip's prefix> [<seconds> [<seconds played first> [<chassis>,... [<seed>]]]]")
		quit(1)
		return
	_out = args[0]
	_total = roundi(float(args[1]) * FPS) if args.size() >= 2 else 0
	var db := ContentDB.load_default()
	var ids: Array = Array(args[3].split(",", false)) if args.size() >= 4 else []
	if ids.is_empty():
		for id in db.chassis.keys():
			if ids.size() < StagingGround.MAX_FRAMES and db.chassis_runnable(str(id)) and MechView3D.has_model(str(id)):
				ids.append(str(id))
	var frames: Array = []
	for id in ids:
		if not db.chassis.has(str(id)):
			push_error("yard_clip: content has no chassis %s" % id)
			quit(1)
			return
		var u := db.make_mech(str(id), frames.size() + 1)
		frames.append({"chassis": str(id), "plan": MechView3D.plan_for(u, db), "paint": u.paint, "uid": u.id, "shop": false})
	var shot_h := OS.get_environment("RIFTGATE_SHOT_H")
	var shot_scale := OS.get_environment("RIFTGATE_SHOT_SCALE")
	_ground = StagingGround.new()
	root.add_child(_ground)
	_ground.setup(db, frames, Vector2(720.0, float(shot_h) if not shot_h.is_empty() else 1280.0),
		float(shot_scale) if not shot_scale.is_empty() else 1.0, int(args[4]) if args.size() >= 5 else 1)
	for i in range(roundi(float(args[2]) * FPS) if args.size() >= 3 else 0):
		_ground._process(1.0 / FPS)
	print("yard_clip: %s, %s, %s, from the %s view; %d Frames" % [_ground.setting, _ground.hour, _ground.bustle, _ground.view, frames.size()])
	process_frame.connect(_on_frame)


func _process(delta: float) -> bool:
	_step = delta
	return false


func _on_frame() -> void:
	_ground.set_process(false)   # made ready, a node that steps itself is set stepping again whatever it was told before: here, every frame, ahead of its step
	_frame += 1
	if _total > 0 and (_step < ENGINE_STEP.x or _step > ENGINE_STEP.y):
		push_error("yard_clip: a clip is run with --fixed-fps 30 (the engine stepped this frame %.3f s)" % _step)
		quit(1)
		return
	if _frame <= SETTLE:
		return
	var image := _ground.get_texture().get_image()
	if _total <= 0:
		var err := image.save_png(_out)
		print("yard_clip: %s (%s)" % [_out, error_string(err)])
		quit(0 if err == OK else 1)
		return
	var k := _frame - SETTLE - 1
	image.save_jpg("%s_%04d.jpg" % [_out, k], 0.9)
	if k + 1 >= _total:
		print("yard_clip: %d frames, %.1f s of the scene" % [_total, _total / FPS])
		quit(0)
		return
	_ground._process(1.0 / FPS)   # as the game steps it, the dots under its crew laid again with them
