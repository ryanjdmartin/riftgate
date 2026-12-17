extends TestCase

## The frame rate is the player's, one setting a kind of screen, and the screen on top rules.


func test_the_screen_on_top_sets_the_frame_rate_and_the_one_under_takes_it_back() -> void:
	var before := Settings.display.duplicate()
	Settings.display["fps_menu"] = "max"
	Settings.display["fps_map"] = "60"
	Settings.display["fps_skirmish"] = "30"
	FramePace.apply()
	assert_eq(Engine.max_fps, 0, "no screen up: the menus' setting, the glass's own rate")
	var map := FramePace.new("map")
	map._enter_tree()   # as the tree would call it: the runner's tests run before there is one
	assert_eq(Engine.max_fps, 60, "the battle map's setting as it comes up")
	var fight := FramePace.new("skirmish")
	fight._enter_tree()
	assert_eq(Engine.max_fps, 30, "the skirmish over it")
	fight._exit_tree()
	fight.free()
	assert_eq(Engine.max_fps, 60, "the map's again as the skirmish leaves")
	Settings.display["fps_map"] = "30"
	FramePace.apply()
	assert_eq(Engine.max_fps, 30, "a new pick lands at once")
	map._exit_tree()
	map.free()
	assert_eq(Engine.max_fps, 0, "and the menus' as the map leaves")
	Settings.display = before
	FramePace.apply()


func test_every_kind_of_screen_has_a_frame_rate_setting() -> void:
	for kind in Settings.PACE_KINDS:
		assert_true(Settings.DISPLAY_DEFAULTS.has("fps_" + str(kind)), "%s has a setting" % kind)
		assert_true(Settings.FRAME_RATES.has(str(Settings.DISPLAY_DEFAULTS["fps_" + str(kind)])), "%s's default is one of the rates" % kind)
