extends TestCase

## The staging ground behind the campaign's menu (game/campaign/staging_ground.gd), built without
## a window: the scene a step of a run shows, each setting standing the run's Frames at stops of
## their own and running, a Frame in the shop keeping its stop, and the lamps a setting stands
## against what the phone's renderer lights a mesh by.


## `count` Frames as the campaign's screen hands them over, the first `wrecks` of them in the shop.
func _frames(db: ContentDB, count: int, wrecks: int = 0) -> Array:
	var out: Array = []
	for id in db.chassis_of_tier(1):
		if out.size() >= count:
			break
		if not db.chassis_runnable(str(id)) or not MechView3D.has_model(str(id)):
			continue
		var u := db.make_mech(str(id), out.size() + 1)
		out.append({"chassis": str(id), "plan": MechView3D.plan_for(u, db), "paint": u.paint, "uid": u.id, "shop": out.size() < wrecks})
	return out


func _ground(db: ContentDB, frames: Array, scene: Dictionary) -> StagingGround:
	var g := StagingGround.new()
	g.setup(db, frames, Vector2(360.0, 640.0), 1.0, 7, scene)
	return g


func _count(node: Node, kind: String) -> int:
	var n := 1 if node.is_class(kind) else 0
	for c in node.get_children():
		n += _count(c, kind)
	return n


func _lcm(a: int, b: int) -> int:
	var x := a
	var y := b
	while y != 0:
		var t := x % y
		x = y
		y = t
	return a * b / x


func test_a_run_shows_another_setting_and_hour_at_every_step() -> void:
	var round_of := _lcm(StagingGround.SETTINGS.size(), StagingGround.HOURS.size())
	for seed_value in [1, 7, 20261213]:
		var seen := {}
		var last := {}
		var bustles := {}
		for step in range(Campaign.FINALE_AT):
			var scene := StagingGround.scene_of(seed_value, step)
			assert_true(StagingGround.SETTINGS.has(scene["setting"]) and StagingGround.HOURS.has(scene["hour"]) and StagingGround.BUSTLES.has(scene["bustle"]), "a scene is a setting, an hour and a bustle")
			if not last.is_empty():
				assert_ne(scene["setting"], last["setting"], "the setting changes with the step")
				assert_ne(scene["hour"], last["hour"], "and the hour moves on")
			seen["%s,%s" % [scene["setting"], scene["hour"]]] = true
			bustles[scene["bustle"]] = true
			last = scene
			assert_eq(StagingGround.scene_of(seed_value, step), scene, "the same step of the same run is the same scene")
		assert_eq(seen.size(), mini(Campaign.FINALE_AT, round_of), "no setting is seen twice at one hour until every pair has been")
		assert_true(bustles.size() > 1, "and the bustle is not one thing all run")
	assert_ne(StagingGround.scene_of(1, 0), StagingGround.scene_of(2, 0), "another run starts elsewhere")


func test_a_scene_is_named_by_its_parts_in_any_order() -> void:
	var base := {"setting": "yard", "hour": "day", "bustle": "quiet"}
	assert_eq(StagingGround.named("night, RAIL ,busy", base), {"setting": "rail", "hour": "night", "bustle": "busy"}, "each part by its word")
	assert_eq(StagingGround.named("camp", base), {"setting": "camp", "hour": "day", "bustle": "quiet"}, "a part unnamed stays")
	assert_eq(StagingGround.named("", base), base, "no word, no change")
	assert_eq(StagingGround.named("moon,dusk", base), {"setting": "yard", "hour": "dusk", "bustle": "quiet"}, "a word that is no part is passed over")


func test_every_setting_stands_the_frames_and_runs_at_any_hour() -> void:
	var db := ContentDB.load_default()
	var frames := _frames(db, StagingGround.MAX_FRAMES)
	assert_eq(frames.size(), StagingGround.MAX_FRAMES, "content has the Frames to fill a ground")
	for setting in StagingGround.SETTINGS:
		for scene in [{"setting": setting, "hour": "day", "bustle": "quiet"}, {"setting": setting, "hour": "night", "bustle": "busy"}]:
			var g := _ground(db, frames, scene)
			assert_eq(g.setting, setting, "the setting asked for")
			assert_eq(g._frames.size(), frames.size(), "%s: every Frame stands in it" % setting)
			assert_eq(g._stations.size(), StagingGround.MAX_FRAMES + 2, "%s: with two stops free to move into" % setting)
			var held := {}
			for f in g._frames:
				held[int(f["station"]) if int(f["to"]) < 0 else int(f["to"])] = true
			assert_eq(held.size(), frames.size(), "%s: each at, or bound for, a stop of its own" % setting)
			for st in g._stations:
				assert_true(st["marshal"] != null, "%s: a marshal at every stop" % setting)
			for i in range(150):
				g.tick(1.0 / 15.0)
			g.free()


func test_a_frame_in_the_shop_keeps_its_stop_while_the_others_work_round() -> void:
	var db := ContentDB.load_default()
	var g := _ground(db, _frames(db, StagingGround.MAX_FRAMES, 2), {"setting": "yard", "hour": "dusk", "bustle": "busy"})
	assert_eq(g._repairs.size(), 2, "a stop made up for each wreck")
	var before: Array = []
	for f in g._frames:
		before.append(int(f["station"]))
		if bool(f["shop"]):
			assert_true((g._stations[int(f["station"])]["bench"] as Vector3) != Vector3.ZERO, "a wreck stands at a lay-by, where a mechanic can get at it")
	for i in range(900):
		g.tick(1.0 / 15.0)
	var moved := 0
	for i in range(g._frames.size()):
		var f: Dictionary = g._frames[i]
		if bool(f["shop"]):
			assert_eq(int(f["station"]), before[i], "the wreck has not moved")
			assert_false((f["actor"] as FrameActor).moving, "and is not under way")
		elif int(f["station"]) != before[i] or int(f["to"]) >= 0:
			moved += 1
	assert_true(moved > 0, "the rest work round it")
	g.show_frames(_frames(db, 3))
	assert_eq(g._frames.size(), 3, "the Frames are stood again as the roster changes")
	assert_eq(g._repairs.size(), 0, "and a stop made up for a wreck is cleared with it")
	g.free()


## The phone's renderer lights a mesh by so many lamps of a kind, and a setting's ground is one
## mesh: past the limit a lamp lights nothing, so every setting stays inside it with two wrecks'
## torches lit.
func test_a_setting_stands_no_more_lamps_than_the_renderer_lights() -> void:
	var limit := int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8))
	var db := ContentDB.load_default()
	var frames := _frames(db, StagingGround.MAX_FRAMES, 2)
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, frames, {"setting": setting, "hour": "night", "bustle": "busy"})
		assert_true(_count(g, "SpotLight3D") <= limit, "%s: %d lamps with a beam, %d the most a mesh is lit by" % [setting, _count(g, "SpotLight3D"), limit])
		assert_true(_count(g, "OmniLight3D") <= limit, "%s: %d lights without one, %d the most" % [setting, _count(g, "OmniLight3D"), limit])
		g.free()
