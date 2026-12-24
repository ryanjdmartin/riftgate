extends TestCase

## The showroom, procurement's shop: it stands whatever is on the shelf, throws the item chosen
## over its turntable, leaves an item bought standing sold, and names the item a tap lands on.


func _room(db: ContentDB, items: Array) -> Showroom:
	var room := Showroom.new()
	room.setup(db, Vector2(720.0, 1280.0), 0.5)
	room.cover(120.0, 560.0)
	room.stock(items)
	for i in range(240):   # the eye settles where the cover puts it
		room.tick(1.0 / 30.0)
	return room


func test_the_room_stands_whatever_is_on_the_shelf() -> void:
	var db := ContentDB.load_default()
	for count in [[1, 2, 1], [5, 15, 10]]:
		var items := Showroom.sample(db, int(count[0]), int(count[1]), int(count[2]))
		var room := _room(db, items)
		assert_eq(room._displays.size(), items.size(), "a display for every item")
		for w in items:
			var d: Dictionary = room._displays[str(w["key"])]
			assert_true(bool(d["for_sale"]), "%s for sale" % w["key"])
			assert_true(d["figure"] != null, "%s shown as a figure of light" % w["key"])
			assert_true(d["price"] != null and (d["price"] as Label3D).text == str(w["price"]), "%s priced on its card" % w["key"])
		assert_eq(room.featured(), str(items[0]["key"]), "the first is thrown over the turntable as the room opens")
		assert_true(room._feature != null, "as a figure of light")
		room.free()


func test_the_item_chosen_is_featured_and_a_item_sold_stands_empty() -> void:
	var db := ContentDB.load_default()
	var items := Showroom.sample(db, 2, 3, 2)
	var room := _room(db, items)
	for w in items:
		room.feature(str(w["key"]))
		assert_eq(room.featured(), str(w["key"]), "%s over the turntable" % w["key"])
		assert_true(room._feature != null, "%s thrown as a figure of light" % w["key"])
		var lit: Array = room._displays.values().filter(func(d) -> bool: return (d["burn"] as Node3D).visible)
		assert_eq(lit.size(), 1, "its display alone burns")
	var sold := str(items[items.size() - 1]["key"])
	var left: Array = items.map(func(w) -> String: return str(w["key"])).filter(func(k) -> bool: return k != sold)
	room.mark_sold(left)
	var d: Dictionary = room._displays[sold]
	assert_false(bool(d["for_sale"]), "the item bought is sold")
	assert_false((d["figure"] as Node3D).visible, "its display stands empty")
	assert_false((d["price"] as Label3D).visible, "its price gone")
	assert_eq(room.featured(), "", "and the turntable bare, it being the one shown")
	room.stock(items)
	assert_false(bool(room._displays[sold]["for_sale"]), "the same stock lays nothing again: it stays sold")
	room.free()


func test_a_tap_names_the_item_it_lands_on() -> void:
	var db := ContentDB.load_default()
	var items := Showroom.sample(db, 3, 6, 4)
	var room := _room(db, items)
	var seen := 0
	for w in items:
		var at := room.anchor_px(str(w["key"]))
		if at.x < 0.0 or at.x > 720.0 or at.y < 120.0 or at.y > 1280.0 - 560.0:
			continue   # out of the band the head and the panel leave
		seen += 1
		var got := room.pick(at + Vector2(4.0, -3.0))
		var near := room.anchor_px(got)
		assert_true(got == str(w["key"]) or near.distance_to(at) < Showroom.PICK_PX, "a tap on %s names it, or one standing as near" % w["key"])
	assert_true(seen >= items.size() / 2, "most of the stock stands in the band, %d of %d" % [seen, items.size()])
	assert_eq(room.pick(Vector2(-500.0, -500.0)), "", "a tap on nothing names nothing")
	room.mark_sold([])
	assert_eq(room.pick(room.anchor_px(str(items[0]["key"]))), "", "an item sold is no longer named")
	room.free()


func test_the_eye_frames_the_turntable_between_the_head_and_the_panel() -> void:
	var db := ContentDB.load_default()
	var room := _room(db, Showroom.sample(db, 1, 0, 0))
	var mid := room._project(room._eye, room._aim, room._shift, room._aim)
	assert_true(mid.y > 120.0 and mid.y < 1280.0 - 560.0, "the turntable stands in the band (%.0f)" % mid.y)
	var top := room._project(room._eye, room._aim, room._shift, Vector3(0.0, 0.75 + Showroom.FEATURE_M, Showroom.STAGE_Z))
	assert_true(top.y >= 120.0, "a Frame thrown over it clears the head (%.0f)" % top.y)
	room.free()
