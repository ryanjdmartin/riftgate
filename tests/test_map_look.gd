extends TestCase

## MAP LOOK, a debug build's trial of what the battlefield is made of (Settings.map_look): the
## textured ground is the game's own, and under the projection what is lit is made of the table's
## light while the machines keep their outline.


func _with_look(look: String, body: Callable) -> void:
	var was := OS.get_environment("RIFTGATE_MAP_LOOK")
	OS.set_environment("RIFTGATE_MAP_LOOK", look)
	body.call()
	if was.is_empty():
		OS.unset_environment("RIFTGATE_MAP_LOOK")
	else:
		OS.set_environment("RIFTGATE_MAP_LOOK", was)


func test_the_textured_ground_is_the_games_own() -> void:
	assert_eq(str(Settings.DISPLAY_DEFAULTS["map_look"]), "terrain", "the game's own look by default")
	assert_true(Settings.MAP_LOOKS.has("projection"), "the projection is on trial")
	_with_look("no such look", func() -> void:
		assert_true(Settings.MAP_LOOKS.has(Settings.map_look()), "a look the game does not know reads as one it does"))


func test_the_projection_turns_what_is_lit_to_light() -> void:
	_with_look("projection", func() -> void:
		assert_eq(Settings.map_look(), "projection", "RIFTGATE_MAP_LOOK forces it for a run")
		var m := Map3D.new()
		assert_true(m._projected, "the map is built under it")
		var lit := m._lit(Color("34322f"))
		var light := m._of_light(lit) as ShaderMaterial
		assert_true(light != null and light.shader.resource_path == "res://game/battle/projected.gdshader", "a lit prop is made of the projection's light")
		assert_eq(m._of_light(lit), light, "one material of light a lit one, so the props still bake together")
		var rim := m._flat(Color.BLACK)
		assert_eq(m._of_light(rim), rim, "an unshaded dark stays as it is")
		assert_eq(float(m._terrain_material("dirt").get_shader_parameter("projected")), 1.0, "the ground reads it in its own shader")
		assert_eq(m._trace_material("prop").shader.resource_path, "res://game/battle/trace.gdshader", "the land's edges are light")
		m.hex_px = 44.0
		var on_it: Array = [MapOrient.to_pixel(Vector2i(3, 3), m.hex_px)]
		assert_eq(m.standing(Vector2i(3, 3), on_it), 0.0, "a machine on a hex presses its props flat under the game's own look")
		assert_eq(m._stands(Vector2i(3, 3), on_it), 1.0, "and walks through them where they are made of light")
		assert_eq(m._dressing(Vector2i(3, 3), on_it, {Vector2i(3, 3): "wreck"}), 1.0, "nothing lies flat, a wreck's hex among it")
		assert_eq(m._dressing(Vector2i(3, 3), [], {Vector2i(3, 3): "cache"}), 0.0, "and a cache's hex wears none while the cache is there")
		assert_true(float((m._trace_material("unit") as ShaderMaterial).get_shader_parameter("base")) == 0.0, "a machine keeps its ink, lit by the scan")
		var was := OS.get_environment("RIFTGATE_INK")
		OS.unset_environment("RIFTGATE_INK")
		assert_eq(Map3D.outline_px(), Map3D.OUTLINE, "and its outline")
		if not was.is_empty():
			OS.set_environment("RIFTGATE_INK", was)
		m.free())


func test_the_textured_ground_is_built_as_it_was() -> void:
	_with_look("terrain", func() -> void:
		var m := Map3D.new()
		assert_true(not m._projected, "no projection")
		assert_eq(float(m._terrain_material("dirt").get_shader_parameter("projected")), 0.0, "the ground lit as ever")
		m.hex_px = 44.0
		assert_eq(m._stands(Vector2i(3, 3), [MapOrient.to_pixel(Vector2i(3, 3), m.hex_px)]), 0.0, "a prop lies flat under a machine")
		assert_eq(m._dressing(Vector2i(3, 3), [], {Vector2i(3, 3): "wreck"}), 0.0, "and on a wreck's hex")
		m.free())
