extends SceneTree

## Renders every Frame's portrait, the still a menu's tile shows it by (HudTile, Sprites.portrait),
## through the game's own 3D view: its stock kit, the codex's front three-quarter, cut to the
## machine and saved as art/portraits/<chassis>.png. Run it after a model or a stock loadout
## changes, then --import. Needs a window (xvfb-run on a machine with none).
##   godot --path . --resolution 360x640 -s tools/portraits.gd [-- <chassis> ...]   # all of them, or the ones named
## Taken once and shipped rather than built on the glass: a machine's model takes a phone the best
## part of a second to put together (BattleMapView._build_portraits), and a menu shows a dozen.

const FRAME := Vector2i(640, 640)   # rendered at, well over what it is saved at, so its edges come out smooth
const FIT := Vector2i(288, 192)     # and saved to fit in: a tile's picture at a 1440-wide phone's density
const SETTLE := 6                   # frames before the picture is taken

var _ids: Array = []
var _view: MechView3D = null
var _frames := 0
var _db: ContentDB
var _failed := 0


func _init() -> void:
	_db = ContentDB.load_default()
	var named := OS.get_cmdline_user_args()
	for id in _db.chassis.keys():
		if str(_db.chassis[id].get("status", "")) != "planned" and MechView3D.has_model(str(id)) and (named.is_empty() or named.has(str(id))):
			_ids.append(str(id))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/portraits"))
	process_frame.connect(_tick)


func _tick() -> void:
	if _view == null:
		if _ids.is_empty():
			quit(1 if _failed > 0 else 0)
			return
		var u := _db.make_mech(str(_ids[0]))
		_view = MechView3D.make(u.chassis_id, _db.maker_of(u.chassis_id), "clean", "", MechView3D.YAW_FRONT, FRAME, false, u.paint, MechView3D.plan_for(u, _db))
		root.add_child(_view)
		_frames = 0
		return
	_frames += 1
	if _frames < SETTLE:
		return
	var id := str(_ids.pop_front())
	var img := _view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	var err := ERR_CANT_CREATE
	if used.size.x > 0 and used.size.y > 0:
		img = img.get_region(used)
		var k := minf(float(FIT.x) / used.size.x, float(FIT.y) / used.size.y)
		img.resize(maxi(1, roundi(used.size.x * k)), maxi(1, roundi(used.size.y * k)), Image.INTERPOLATE_LANCZOS)
		err = img.save_png("res://art/portraits/%s.png" % id)
	_failed += 0 if err == OK else 1
	print("%s %s (%s)" % [id, img.get_size(), error_string(err)])
	_view.queue_free()
	_view = null
