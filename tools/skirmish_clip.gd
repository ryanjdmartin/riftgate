extends SceneTree

## The skirmish screen played for some seconds, every frame saved, to be put together as a clip
## (ffmpeg) and judged running: the White Rhino's Enforcer under RIFTGATE_DRONE_DEBUG, say (CLAUDE.md:
## a visual effect is judged running, never from a still). Run with --fixed-fps so each frame is one
## step of the clip's pace whatever the render costs (a cloud box draws a few a second). That step is
## the scene's clock alone: what breathes on the wall clock (Time.get_ticks_msec: the gauges' pulse, a
## lit foe's glow) runs as many times too fast as the box is slow, three and a half to four times on a
## cloud box (21 December). A clip that shows one is played in real time instead, without --fixed-fps
## and with Engine.max_physics_steps_per_frame raised so no slow frame drops time from its delta, each
## frame stamped with the wall clock and the clip put together from the stamps.
##   RIFTGATE_TEAM=white_rhino,badger RIFTGATE_DRONE_DEBUG=1 xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 30 --resolution 360x640 -s tools/skirmish_clip.gd -- <out prefix> <seconds> [<x>,<y>,<w>,<h>]
## The optional rect crops each frame (design px). Writes <out prefix>_0000.jpg onwards; then:
##   ffmpeg -framerate 30 -i <out prefix>_%04d.jpg -pix_fmt yuv420p clip.mp4
## RIFTGATE_SHOT_H and RIFTGATE_SHOT_SCALE as the screenshot tool reads them.

const SCENE := "res://game/skirmish/skirmish_screen.tscn"
const SETTLE := 20   # frames before the first saved one: the screen laid out, its models framed

var _vp: SubViewport
var _prefix := "clip"
var _total := 0
var _frame := 0
var _crop := Rect2i()
var _scale := 1.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("skirmish_clip: <out prefix> <seconds> [x,y,w,h]")
		quit(1)
		return
	_prefix = args[0]
	_total = int(float(args[1]) * 30.0)   # frames at --fixed-fps 30
	if args.size() >= 3:
		var p := args[2].split(",")
		if p.size() == 4:
			_crop = Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	var shot_h := OS.get_environment("RIFTGATE_SHOT_H")
	var design := Vector2i(720, int(shot_h) if not shot_h.is_empty() else 1280)
	_vp = SubViewport.new()
	var scale_env := OS.get_environment("RIFTGATE_SHOT_SCALE")
	if not scale_env.is_empty():
		_scale = float(scale_env)
		_vp.size = Vector2i(int(design.x * _scale), int(design.y * _scale))
		_vp.size_2d_override = design
		_vp.size_2d_override_stretch = true
	else:
		_vp.size = design
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var scene: PackedScene = load(SCENE)
	_vp.add_child(scene.instantiate())
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	if _frame <= SETTLE:
		return
	var k := _frame - SETTLE - 1
	if k >= _total:
		quit(0)
		return
	var img := _vp.get_texture().get_image()
	if _crop.size.x > 0:
		var r := Rect2i(Vector2i((Vector2(_crop.position) * _scale).round()), Vector2i((Vector2(_crop.size) * _scale).round()))
		img = img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	img.save_jpg("%s_%04d.jpg" % [_prefix, k], 0.9)
