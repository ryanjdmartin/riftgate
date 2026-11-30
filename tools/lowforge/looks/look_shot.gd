extends SceneTree

## A look test through the game's own 3D view, as tools/hero_shot.gd, with the camera's
## pitch settable so a machine can be seen from above as the map sees it.
##   godot --path . -s tools/lowforge/looks/look_shot.gd -- <model> <maker> out.png <yaw> <pitch> <width> <height> [<joint> <degrees>]
## Yaw 45 and pitch 30 are the codex angle; yaw 180 and pitch 75 show it from above, nose up.
## A joint and a turn in degrees, given, aim that joint to its left as the game aims a turret
## before a spend (MechRig.aim) and shoot it held there: a look with its turret traversed.

var _frames := 0
var _view: MechView3D
var _out := "look.png"
var _joint := ""
var _deg := 0.0
var _aimed_at := -1


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[2]
	_view = MechView3D.make(a[0], a[1], "clean", "badger", float(a[3]), Vector2i(int(a[5]), int(a[6])), false, {}, [])
	_view.pitch = float(a[4])
	if a.size() >= 9:
		_joint = a[7]
		_deg = float(a[8])
	root.add_child(_view)
	process_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames < 8:
		return
	if _joint != "":
		if _aimed_at < 0:
			if not _view.rig.joints.has(_joint):
				push_error("look_shot: %s has no joint %s" % [_out, _joint])
				quit(1)
				return
			_view.rig.aim(_joint, _deg, 600.0)
			_view.set_process(true)
			_aimed_at = Time.get_ticks_msec()
			return
		if Time.get_ticks_msec() - _aimed_at < 1200:
			return
	var err := _view.get_texture().get_image().save_png(_out)
	print("saved %s (%s)" % [_out, "OK" if err == OK else str(err)])
	quit(0)
