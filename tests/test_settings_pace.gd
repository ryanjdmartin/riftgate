extends TestCase

## The 3D's frame rate is the player's, one setting a kind of screen; the panels keep the glass's.


func _view() -> SubViewport:
	var v := SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return v


func test_a_capped_kind_draws_its_views_on_its_turn_and_holds_them_between() -> void:
	var before := Settings.display.duplicate()
	Settings.display["fps_menu"] = "max"
	Settings.display["fps_map"] = "30"
	Settings.display["fps_skirmish"] = "60"
	var menu := _view()
	var map := _view()
	var held := _view()
	FramePace.pace(menu, "menu")
	FramePace.pace(map, "map")
	FramePace.pace(held, "map", false)
	assert_eq(map.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "a view handed over draws until the first tick")
	assert_eq(held.render_target_update_mode, SubViewport.UPDATE_DISABLED, "but one held still")
	var drawn := 0
	for i in 120:
		FramePace.tick(1.0 / 60.0)
		if map.render_target_update_mode == SubViewport.UPDATE_ONCE:
			drawn += 1
		else:
			assert_eq(map.render_target_update_mode, SubViewport.UPDATE_DISABLED, "between its turns the map's view holds its picture")
		assert_eq(menu.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "a kind with no cap draws every frame")
		assert_eq(held.render_target_update_mode, SubViewport.UPDATE_DISABLED, "a held view never draws")
	assert_true(drawn >= 59 and drawn <= 61, "at 30 on a glass of 60, every second frame: %d of 120" % drawn)
	Settings.display["fps_map"] = "max"
	FramePace.tick(1.0 / 60.0)
	assert_eq(map.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "a new pick lands on the next frame")
	Settings.display["fps_map"] = "30"
	FramePace.tick(1.0 / 60.0)
	FramePace.tick(1.0 / 60.0)
	FramePace.tick(0.0, true)
	assert_eq(map.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "the last screen gone, every view draws")
	FramePace.release(map)
	map.render_target_update_mode = SubViewport.UPDATE_DISABLED
	FramePace.tick(1.0 / 60.0)
	assert_eq(map.render_target_update_mode, SubViewport.UPDATE_DISABLED, "a view taken back is its owner's")
	for v in [menu, map, held]:
		FramePace.release(v)
		v.free()
	Settings.display = before


func test_the_screen_on_top_is_the_one_that_ticks() -> void:
	var map := FramePace.new("map")
	var fight := FramePace.new("skirmish")
	map._enter_tree()   # as the tree would call it: the runner's tests run before there is one
	assert_eq(FramePace.ruling(), "map", "the battle map as it comes up")
	fight._enter_tree()
	assert_eq(FramePace.ruling(), "skirmish", "the skirmish over it")
	fight._exit_tree()
	assert_eq(FramePace.ruling(), "map", "the map again as the skirmish leaves")
	map._exit_tree()
	assert_eq(FramePace.ruling(), str(Settings.PACE_KINDS[0]), "and the menus with no screen up")
	fight.free()
	map.free()


func test_every_kind_of_screen_has_a_frame_rate_setting() -> void:
	for kind in Settings.PACE_KINDS:
		assert_true(Settings.DISPLAY_DEFAULTS.has("fps_" + str(kind)), "%s has a setting" % kind)
		assert_true(Settings.FRAME_RATES.has(str(Settings.DISPLAY_DEFAULTS["fps_" + str(kind)])), "%s's default is one of the rates" % kind)
