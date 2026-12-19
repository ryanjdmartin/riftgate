extends TestCase

## The showroom, procurement's place as a direction prototype: it stands whatever is in stock.


func test_the_room_stands_content_s_stock_at_any_count() -> void:
	var db := ContentDB.load_default()
	for count in [[2, 3], [8, 18]]:
		var room := Showroom.new()
		room.setup(db, Vector2(360.0, 780.0), 1.0, int(count[0]), int(count[1]))
		assert_eq(room._chassis.size(), int(count[0]), "a plinth for every chassis asked for")
		assert_eq(room._figures.size(), room._chassis.size(), "a figure of light on each")
		assert_eq(room._rings.size(), room._chassis.size(), "and a ring to light when it is the one shown")
		for id in room._chassis:
			assert_true(db.chassis.has(id) and str(db.chassis[id].get("status", "")) != "planned", "%s is content's, and one the game deals" % id)
		assert_true(room._feature != null, "one is thrown over the turntable as the room opens")
		var first := room._featured
		for i in range(int(Showroom.FEATURE_S * 30.0) + 2):
			room.tick(1.0 / 30.0)
		assert_true(room._featured != first, "and the next takes its place in turn")
		assert_eq(room._rings.filter(func(r) -> bool: return r.visible).size(), 1, "one plinth's ring alight")
		room.free()
