class_name Showroom
extends SubViewport

## Procurement's place, the shop (Ryan, 14 December: "I want the procurement scene to look like a
## dealers showroom, with holographic displays of components and chassis for sale. It's the tongue
## in cheek moment"; 17 December: "if the 'accepted' way in our society to purchase weapons of war
## in the face of the apocalypse is to browse a clean, shiny showroom? ... That's kind of funny. So
## no, no sales pitches"; 20 December: "can you work on turning the showroom into a real shop?"). A
## dark, polished hall, glossy black under pools of lamplight, each maker's livery colour its
## stock's highlight (17 December: "dark hall, polished floors, lots of glossy black. Makers livery
## colours for highlights where they make sense"), open down one side between columns onto more of
## itself ("implying a much larger, more grand room").
##
## Its stock is the run's shelf (Campaign.shelf), given to `stock` as items. Every chassis for sale
## is a small hologram turning on a plinth near the turntable, with its name and price on a card;
## every component is its silhouette turning in a lit case on the right wall, one column per maker;
## every module is a hologram in the glass counter under its maker's column. The selected item
## (`feature`) is projected large over the turntable in the middle, behind a rope, and its display
## lights up; an item that has been bought leaves its display empty (`mark_sold`) until the next
## restock. A tap on a display returns its item (`pick`). The room is the joke: nothing in it
## speaks for a maker.
##
## RIFTGATE_SHOWROOM_DEBUG=1 shows each item over the turntable in turn, FEATURE_S apart, to judge
## it running; RIFTGATE_SHOWROOM_VIEW=aisle, hall or wall pins the camera at another view.

const HALF := 10.0           # the hall's half width,
const FRONT := 21.0          # its doors' end, where the eye stands,
const BACK := -23.0          # and its far wall
const TALL := 12.0           # tall enough that a Frame thrown large over the turntable stands under its projectors
const WING := 64.0           # how far the hall runs on past its columns, into the dark
const STAGE_Z := -7.0        # the turntable's middle
const STAGE_R := 4.4
const PLINTH_H := 1.0
const PLINTH_R := 0.8
const FIGURE_M := 1.7        # a figure of light's longest side on its plinth, in metres
const FEATURE_M := 7.5       # a Frame's tallest or longest side over the turntable
const FEATURE_PIECE_M := 4.6 # a component's or a module's over it
const FEATURE_S := 9.0       # seconds one is featured before the next, under RIFTGATE_SHOWROOM_DEBUG
const TURN := 0.5            # radians a second a figure turns
const CASE := Vector2(1.5, 1.2)   # a component's case on the wall, across and up
const CASE_PIECE_M := 0.7    # a component's longest side in its case
const CASE_ROWS := 3         # cases up a maker's column
const COLUMN_PITCH := 2.1    # metres between the wall's columns
const COUNTER_H := 1.05      # the glass counter's top, where the modules lie
const TOKEN_M := 0.42        # a module's token, its longest side in the counter
const FLOOR_LAYER := 2       # the floor's own render layer: the eye under it looks through it
const MIRROR_SCALE := 0.5    # the mirror's picture against the room's, a side
const FOV := 64.0            # degrees across the glass's width
const PITCH := 6.0           # degrees the eye looks down at the turntable
const YAW := -12.0           # degrees the eye stands to the left of the hall's middle, so the right wall's cases face it
const AIM_H := 4.0           # the height the eye looks at over the turntable
const NEAR := 0.3
const NEAREST := 17.0        # the eye stands no nearer the turntable than this, so the plinths and the wall stand in the picture
const FARTHEST := 34.0       # nor farther, which would take it out past the doors
const ROOM := 16.0           # design pixels kept between the featured figure and the head or the panel
const EYE_EASE := 3.5
const PICK_PX := 64.0        # design pixels a tap may land from a display and still name it

var _db: ContentDB
var _clock := 0.0
var _view := Vector2(720.0, 1280.0)   # the glass, in design pixels
var _camera: Camera3D
var _mirror: SubViewport = null   # the hall drawn from under its floor, for the floor's shine
var _mirror_eye: Camera3D = null
static var _light: ShaderMaterial = null   # the one material every figure of light wears
var _stage: Node3D
var _feature: Node3D = null
var _featured := ""          # the item thrown over the turntable, by its key
var _techs: Array = []
var _cycle := false          # RIFTGATE_SHOWROOM_DEBUG: the featured item changes by itself

# The stock, laid as `stock` was last given it.
var _stock_key := ""
var _stock_root: Node3D = null
var _items: Array = []        # each {"key", "kind", "id", "maker", "name", "price"}, in the order given
var _displays: Dictionary = {}   # item key -> {"item", "anchor": Vector3, "figure": Node3D, "burn": Node3D, "price": Label3D, "for_sale": bool}
var _figures: Array = []     # what turns: the plinths' figures and the cases' pieces

# The eye.
var _window := Vector2(-1.0, -1.0)   # what the head and the panel cover, in design pixels from the top and the foot
var _aim := Vector3.ZERO
var _eye := Vector3.ZERO
var _eye_goal := Vector3.ZERO
var _shift := 0.0
var _shift_goal := 0.0
var _pinned := ""            # a look RIFTGATE_SHOWROOM_VIEW pins


## Build the hall, empty of stock, for a glass of `view_size` design pixels; `stock` fills it.
func setup(db: ContentDB, view_size: Vector2, density: float = 1.0) -> void:
	_db = db
	_view = view_size
	_cycle = OS.get_environment("RIFTGATE_SHOWROOM_DEBUG") == "1"
	YardKit.stage(self, view_size, density)
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = load("res://game/campaign/showroom_holo.gdshader")
	_build_air()
	_build_hall()
	_build_stage()
	_build_furniture()
	_build_people()
	_build_camera()


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	for f in _figures:
		if is_instance_valid(f):
			(f as Node3D).rotation.y += TURN * delta
	_stage.rotation.y += TURN * 0.4 * delta
	if _cycle and not _items.is_empty():
		var now := int(_clock / FEATURE_S)
		var keys := _for_sale()
		if not keys.is_empty():
			feature(str(keys[now % keys.size()]))
	for t in _techs:
		(t as Tech).tick(delta)
	var ease := 1.0 - exp(-delta * EYE_EASE)
	_eye = _eye.lerp(_eye_goal, ease)
	_shift = lerpf(_shift, _shift_goal, ease)
	_place_eye()


# ---------------------------------------------------------------- the stock

## An item for the room: what `stock` lays. The shop builds them from the shelf; `sample` builds them
## from content for a room with no run.
static func item(db: ContentDB, key: String, kind: String, id: String, price: int) -> Dictionary:
	var maker := ""
	var name := id
	match kind:
		"chassis":
			maker = db.maker_of(id)
			name = str(db.chassis.get(id, {}).get("name", id))
		"component":
			maker = str(db.components.get(id, {}).get("maker", ""))
			name = db.component_name(id)
		"module":
			maker = str(db.modules.get(id, {}).get("maker", ""))
			name = db.module_name(id)
	return {"key": key, "kind": kind, "id": id, "maker": maker, "name": name, "price": price}


## Content's first `chassis_n` chassis, `component_n` components and `module_n` modules the game
## deals, as items at the shelf's prices: the room with no run, to be seen at any count.
static func sample(db: ContentDB, chassis_n: int, component_n: int, module_n: int) -> Array:
	var out: Array = []
	var n := 0
	for id in db.chassis.keys():
		if n >= chassis_n:
			break
		if db.chassis_runnable(str(id)) and MechView3D.has_model(MechView3D.model_for(str(id))):
			out.append(item(db, "sample|chassis|%s" % id, "chassis", str(id), int(Campaign.CHASSIS_PRICE[clampi(db.chassis_tier(str(id)), 1, 3) - 1])))
			n += 1
	n = 0
	for id in db.components.keys():
		if n >= component_n:
			break
		var t := db.component_tier(str(id))
		if db.component_dealt(str(id)) and t >= 1 and t <= 3:
			out.append(item(db, "sample|component|%s" % id, "component", str(id), int(Campaign.COMPONENT_PRICE[t - 1])))
			n += 1
	n = 0
	for id in db.modules.keys():
		if n >= module_n:
			break
		if db.module_dealt(str(id)):
			out.append(item(db, "sample|module|%s" % id, "module", str(id), Campaign.MODULE_PRICE))
			n += 1
	return out


## Lay `items` out in the room: a plinth for each chassis, a case for each component and a token
## for each module, every one for sale. The same items as last time lay nothing again, so the
## displays keep their places while a visit goes on.
func stock(items: Array) -> void:
	var key := ",".join(items.map(func(w) -> String: return str(w["key"])))
	if key == _stock_key and _stock_root != null:
		return
	_stock_key = key
	_items = items.duplicate(true)
	if _stock_root != null:
		remove_child(_stock_root)
		_stock_root.queue_free()
	_stock_root = Node3D.new()
	add_child(_stock_root)
	_displays = {}
	_figures = []
	_featured = ""
	if _feature != null:
		_stage.remove_child(_feature)
		_feature.queue_free()
		_feature = null
	_lay_aisle(items.filter(func(w) -> bool: return str(w["kind"]) == "chassis"))
	_lay_wall(items.filter(func(w) -> bool: return str(w["kind"]) != "chassis"))
	var keys := _for_sale()
	if not keys.is_empty():
		feature(str(keys[0]))


## Every item not in `left` is sold: its display stands empty, its price gone from its card; one that
## stands costs what it does there. An item sold is never featured; one featured as it sells leaves
## the turntable bare.
func mark_sold(left: Array) -> void:
	var prices := {}
	for w in left:
		prices[str(w["key"])] = int(w["price"])
	for key in _displays.keys():
		var d: Dictionary = _displays[key]
		var on := prices.has(key)
		d["for_sale"] = on
		if d["figure"] != null:
			(d["figure"] as Node3D).visible = on
		if d["price"] != null:
			(d["price"] as Label3D).visible = on
			(d["price"] as Label3D).text = str(prices.get(key, ""))
	if not _featured.is_empty() and not prices.has(_featured):
		feature("")


## The items still for sale, in the order given.
func _for_sale() -> Array:
	var out: Array = []
	for w in _items:
		var d: Dictionary = _displays.get(str(w["key"]), {})
		if not d.is_empty() and bool(d["for_sale"]):
			out.append(str(w["key"]))
	return out


## Throw the item `key` over the turntable, large, and burn its display; "" leaves it bare.
func feature(key: String) -> void:
	if key == _featured and (_feature != null or key.is_empty()):
		return
	_featured = key
	if _feature != null:
		_stage.remove_child(_feature)
		_feature.queue_free()
		_feature = null
	for k in _displays.keys():
		var burn = _displays[k]["burn"]
		if burn != null:
			(burn as Node3D).visible = k == key
	var d: Dictionary = _displays.get(key, {})
	if d.is_empty() or not bool(d["for_sale"]):
		return
	var w: Dictionary = d["item"]
	match str(w["kind"]):
		"chassis":
			_feature = _figure(str(w["id"]), FEATURE_M, 900)
			if _feature != null:
				_feature.position = Vector3(0.0, 0.75, 0.0)
		"component":
			_feature = _piece(str(w["id"]), FEATURE_PIECE_M)
			_feature.position = Vector3(0.0, 0.95 + FEATURE_PIECE_M * 0.5, 0.0)
		_:
			_feature = _token(FEATURE_PIECE_M)
			_feature.position = Vector3(0.0, 0.95 + FEATURE_PIECE_M * 0.5, 0.0)
	if _feature != null:
		_stage.add_child(_feature)


## The item the room features, by its key; "" for none.
func featured() -> String:
	return _featured


## The item whose display a tap at `at` (design pixels on the glass) lands on, the nearest within
## PICK_PX of one still for sale; "" for none.
func pick(at: Vector2) -> String:
	var best := ""
	var near := PICK_PX
	for key in _displays.keys():
		var d: Dictionary = _displays[key]
		if not bool(d["for_sale"]):
			continue
		var on := anchor_px(str(key))
		if on.x < 0.0:
			continue
		var dist := on.distance_to(at)
		if dist < near:
			near = dist
			best = str(key)
	return best


## Where an item's display stands on the glass, in design pixels, as the eye stands now; (-1, -1)
## behind the eye or with no such display. The lens's own arithmetic (`_project`), so it holds out
## of the tree as in it.
func anchor_px(key: String) -> Vector2:
	var d: Dictionary = _displays.get(key, {})
	if d.is_empty():
		return Vector2(-1.0, -1.0)
	var local := Basis.looking_at(_aim - _eye, Vector3.UP).inverse() * ((d["anchor"] as Vector3) - _eye)
	if local.z > -NEAR:
		return Vector2(-1.0, -1.0)
	return _project(_eye, _aim, _shift, d["anchor"])


## A chassis as a figure of light, `longest` metres on its longest side, or null with no model.
func _figure(chassis: String, longest: float, uid: int) -> Node3D:
	var unit := _db.make_mech(chassis, uid)
	var actor := FrameActor.make(_db, chassis, MechView3D.plan_for(unit, _db), {}, uid, "skirmish")
	if actor == null:
		return null
	for part in actor.find_children("*", "GeometryInstance3D", true, false):
		var g := part as GeometryInstance3D
		g.material_override = _light
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.put(Vector3.ZERO, 0.0)
	actor.tick(0.05)
	var seat := Node3D.new()
	actor.scale = Vector3.ONE * (longest / maxf(0.01, maxf(actor.extent.x, maxf(actor.extent.y, actor.extent.z))))
	seat.add_child(actor)
	return seat


## A component as a figure of light: its silhouette class (MechView3D.shape_model) in its maker's
## make, `longest` metres on its longest side and turning about its middle; a piece with no
## silhouette (equipment that shows none on a Frame) is a core of light in a tilted ring.
func _piece(cid: String, longest: float) -> Node3D:
	var shape := str(_db.components.get(cid, {}).get("shape", "none"))
	var maker := str(_db.components.get(cid, {}).get("maker", ""))
	var model := MechView3D.shape_model(shape, maker)
	var seat := Node3D.new()
	if shape == "none" or not MechView3D.has_model(model):
		var core := SphereMesh.new()   # a ball and a ring are edge from every side, so the light holds as it turns
		core.radius = longest * 0.24
		core.height = longest * 0.48
		YardKit.part(seat, core, _light, Vector3.ZERO, false)
		var ring := TorusMesh.new()
		ring.inner_radius = longest * 0.4
		ring.outer_radius = longest * 0.5
		ring.rings = 32
		YardKit.part(seat, ring, _light, Vector3.ZERO, false).rotation = Vector3(0.5, 0.0, 0.35)
		return seat
	var node: Node3D = (load("res://art/models/%s.glb" % model) as PackedScene).instantiate()
	for part in node.find_children("*", "GeometryInstance3D", true, false):
		var g := part as GeometryInstance3D
		g.material_override = _light
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := _bounds(node)
	var across := maxf(0.01, maxf(box.size.x, maxf(box.size.y, box.size.z)))
	node.scale = Vector3.ONE * (longest / across)
	node.position = -box.get_center() * node.scale
	seat.add_child(node)
	return seat


## A module as a token of light: a block `longest` metres tall with ribs standing off its faces,
## as a part slid into a Frame would be; thick enough to hold its light face on.
func _token(longest: float) -> Node3D:
	var seat := Node3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(longest * 0.66, longest, longest * 0.3)
	YardKit.part(seat, block, _light, Vector3.ZERO, false)
	for n in range(1, 5):
		var rib := BoxMesh.new()
		rib.size = Vector3(longest * 0.74, longest * 0.05, longest * 0.42)
		YardKit.part(seat, rib, _light, Vector3(0.0, (n / 5.0 - 0.5) * longest * 0.84, 0.0), false)
	var grip := BoxMesh.new()
	grip.size = Vector3(longest * 0.3, longest * 0.12, longest * 0.36)
	YardKit.part(seat, grip, _light, Vector3(0.0, longest * 0.56, 0.0), false)
	return seat


## The box a model's meshes fill, in its own frame.
static func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != root:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## A maker's highlight: its livery's brightest tone, as a light.
func _livery(maker: String) -> StandardMaterial3D:
	var tones: Array = MechView3D.LIVERY.get(maker, MechView3D.LIVERY.values()[0])
	return YardKit.glow(Color(str(tones[tones.size() - 1])).lightened(0.15), 2.6)


## Words on the stock: an item's name or price, laid in the stock so it goes with it.
func _words(text: String, at: Vector3, size_m: float, colour: Color, rot: Vector3 = Vector3.ZERO, font: Font = null) -> Label3D:
	return YardKit.words(_stock_root, text, at, size_m, colour, rot, font)


## Where the plinths stand, the first taken first: a pair either side of the turntable's front, a
## pair out beside its rope, a pair nearer the doors, then the hall's middle further back. Every
## one stands in the eye's picture.
const PLINTHS := [Vector2(-3.8, 0.2), Vector2(3.8, 0.2), Vector2(-7.4, -4.5), Vector2(7.0, -3.6),
	Vector2(-3.8, 4.4), Vector2(3.8, 4.4), Vector2(-7.2, 1.2), Vector2(6.6, 1.4)]


## The aisle: the chassis for sale, a plinth each about the turntable (PLINTHS). A plinth is a
## black drum with a ring about its top and a band at its foot in its maker's livery colour, the
## chassis turning over it as a figure of light, and its name and price on a card before it.
func _lay_aisle(chassis: Array) -> void:
	var b := YardKit.Batch.new()
	var drum := YardKit.flat(Color("0d0e12"), 0.06, 0.7)   # a plinth: black, polished
	var dark := YardKit.flat(Color("23262c"), 0.5, 0.3)
	var card := YardKit.flat(Color("fbfbf8"), 0.6)
	var hot := YardKit.glow(Color("ffffff"), 4.0)
	for i in chassis.size():
		var w: Dictionary = chassis[i]
		var spot: Vector2 = PLINTHS[i] if i < PLINTHS.size() else Vector2((-1.0 if i % 2 == 0 else 1.0) * 3.8, 8.6 + (i - PLINTHS.size()) / 2 * 4.2)
		var side := signf(spot.x)
		var at := Vector3(spot.x, 0.0, spot.y)
		var ring := _livery(str(w["maker"]))
		b.cyl(PLINTH_R + 0.12, PLINTH_R + 0.16, 0.1, 24, at + Vector3(0.0, 0.05, 0.0), dark)
		b.cyl(PLINTH_R, PLINTH_R, PLINTH_H, 24, at + Vector3(0.0, PLINTH_H * 0.5, 0.0), drum)
		b.cyl(PLINTH_R + 0.02, PLINTH_R + 0.02, 0.06, 24, at + Vector3(0.0, PLINTH_H - 0.08, 0.0), ring)
		b.cyl(PLINTH_R + 0.14, PLINTH_R + 0.14, 0.03, 24, at + Vector3(0.0, 0.115, 0.0), ring)
		# The card: a stand before the plinth, turned up to the buyer and toward the hall's middle.
		var stand := at + Vector3(-side * 0.55, 0.0, 1.15)
		b.box(Vector3(0.62, 0.025, 0.05), stand + Vector3(0.0, 0.875, 0.185), ring, Vector3(0.6, 0.0, 0.0))   # the card's foot, in the same colour
		b.cyl(0.03, 0.03, 0.95, 6, stand + Vector3(0.0, 0.475, 0.0), dark)
		b.cyl(0.16, 0.18, 0.03, 10, stand + Vector3(0.0, 0.015, 0.0), dark)
		b.box(Vector3(0.62, 0.02, 0.4), stand + Vector3(0.0, 0.98, 0.0), card, Vector3(0.6, 0.0, 0.0))
		var face := Vector3(-PI * 0.5 + 0.6, 0.0, 0.0)
		_words(str(w["name"]).to_upper(), stand + Vector3(0.0, 1.035, -0.058), 0.085, Color("23262c"), face)   # up the card, as it is tilted
		var price := _words(str(w["price"]), stand + Vector3(0.0, 0.942, 0.082), 0.11, Color("23262c"), face, Hud.mono())   # and down it
		var burn := YardKit.part(_stock_root, _ring_mesh(), hot, at + Vector3(0.0, PLINTH_H - 0.08, 0.0), false)
		burn.visible = false
		var fig := _figure(str(w["id"]), FIGURE_M, 100 + i)
		if fig != null:
			fig.position = at + Vector3(0.0, PLINTH_H + 0.12, 0.0)
			fig.rotation.y = i * 0.9
			_stock_root.add_child(fig)
			_figures.append(fig)
		_displays[str(w["key"])] = {"item": w, "anchor": at + Vector3(0.0, PLINTH_H + 0.6, 0.0), "figure": fig, "burn": burn, "price": price, "for_sale": true}
	b.build(_stock_root)


func _ring_mesh() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = PLINTH_R + 0.1
	m.bottom_radius = PLINTH_R + 0.1
	m.height = 0.09
	m.radial_segments = 24
	return m


## The wall and its counter: a column for each maker with anything but a chassis for sale, its
## components in lit cases up the right wall, each piece's silhouette turning in its case with its
## name and price under it, and its modules as tokens of light in the glass counter at the wall's
## foot under the column, their names and prices on the counter's face. The columns stand about
## the turntable's line, a little behind it, so the eye at the doors sees them all.
func _lay_wall(pieces: Array) -> void:
	var makers: Array = []
	for w in pieces:
		if not makers.has(str(w["maker"])):
			makers.append(str(w["maker"]))
	var columns: Array = []   # each [maker, its components (up to CASE_ROWS), its modules]
	for maker in makers:
		var comps: Array = pieces.filter(func(w) -> bool: return str(w["maker"]) == maker and str(w["kind"]) == "component")
		var mods: Array = pieces.filter(func(w) -> bool: return str(w["maker"]) == maker and str(w["kind"]) == "module")
		var count := maxi(1, int(ceil(comps.size() / float(CASE_ROWS))))
		for c in range(count):
			columns.append([maker, comps.slice(c * CASE_ROWS, (c + 1) * CASE_ROWS), mods if c == 0 else []])
	if columns.is_empty():
		return
	var b := YardKit.Batch.new()
	var recess := YardKit.flat(Color("1b1e24"), 0.6, 0.2)
	var cabinet := YardKit.flat(Color("0d0e12"), 0.06, 0.7)
	var glass := YardKit.glow(Color(0.55, 0.8, 1.0, 0.1), 0.4, true)
	var strip := YardKit.glow(Color("fff4e0"), 2.2)
	var hot := YardKit.glow(Color("ffffff"), 4.0)
	var pitch := minf(COLUMN_PITCH, (FRONT - 4.0 - (BACK + 3.0)) / maxf(1.0, columns.size()))
	var wide := minf(CASE.x, pitch - 0.35)
	var mid := clampf(STAGE_Z - 2.0, BACK + 3.0 + (columns.size() - 1) * pitch * 0.5, FRONT - 4.0 - (columns.size() - 1) * pitch * 0.5)   # a little behind the turntable, where the eye takes the wall most squarely
	for col in columns.size():
		var maker := str(columns[col][0])
		var edge := _livery(maker)   # a case's frame and the counter's lip in its maker's livery colour
		var z := mid + ((columns.size() - 1) * 0.5 - col) * pitch
		var comps: Array = columns[col][1]
		for row in comps.size():
			var w: Dictionary = comps[row]
			var at := Vector3(HALF - 0.02, 2.75 + row * (CASE.y + 0.75), z)   # the lowest clear of the counter, its words over the glass
			b.box(Vector3(0.3, CASE.y, wide), at, recess)
			for s in [-1.0, 1.0]:
				b.box(Vector3(0.06, 0.05, wide + 0.1), at + Vector3(-0.16, s * CASE.y * 0.5, 0.0), edge)
				b.box(Vector3(0.06, CASE.y + 0.1, 0.05), at + Vector3(-0.16, 0.0, s * wide * 0.5), edge)
			var burn := Node3D.new()   # the frame burning white while its piece is the one shown
			for s in [-1.0, 1.0]:
				YardKit.part(burn, YardKit.box_mesh(Vector3(0.08, 0.08, wide + 0.18)), hot, at + Vector3(-0.2, s * (CASE.y * 0.5 + 0.04), 0.0), false)
				YardKit.part(burn, YardKit.box_mesh(Vector3(0.08, CASE.y + 0.16, 0.08)), hot, at + Vector3(-0.2, 0.0, s * (wide * 0.5 + 0.04)), false)
			burn.visible = false
			_stock_root.add_child(burn)
			var fig := _piece(str(w["id"]), minf(CASE_PIECE_M, wide * 0.6))
			fig.position = at + Vector3(-0.42, 0.04, 0.0)
			_stock_root.add_child(fig)
			_figures.append(fig)
			var face := Vector3(0.0, -PI * 0.5, 0.0)
			_words(str(w["name"]).to_upper(), at + Vector3(-0.2, -CASE.y * 0.5 - 0.2, 0.0), 0.12, Color("f4f5f7"), face, Hud.mono())
			var price := _words(str(w["price"]), at + Vector3(-0.2, -CASE.y * 0.5 - 0.42, 0.0), 0.14, Color("c9a24a"), face, Hud.mono())
			_displays[str(w["key"])] = {"item": w, "anchor": at + Vector3(-0.3, 0.0, 0.0), "figure": fig, "burn": burn, "price": price, "for_sale": true}
		var mods: Array = columns[col][2]
		if mods.is_empty():
			continue
		# The counter: a black cabinet at the wall's foot under the column, a lit glass case on it,
		# its lip in the maker's colour, and its modules standing in it as tokens of light.
		var front := HALF - 1.25
		b.box(Vector3(1.1, COUNTER_H - 0.05, wide + 0.3), Vector3(front + 0.55, (COUNTER_H - 0.05) * 0.5, z), cabinet)
		b.box(Vector3(1.14, 0.05, wide + 0.34), Vector3(front + 0.55, COUNTER_H - 0.03, z), edge)
		b.box(Vector3(0.03, 0.05, wide + 0.2), Vector3(front - 0.02, 0.3, z), strip)
		b.box(Vector3(1.0, 0.55, wide + 0.2), Vector3(front + 0.55, COUNTER_H + 0.275, z), glass)
		for m in mods.size():
			var w: Dictionary = mods[m]
			var slot := z + ((mods.size() - 1) * 0.5 - m) * (wide / maxf(2.0, mods.size()))
			var at := Vector3(front + 0.5, COUNTER_H + 0.27, slot)
			var tok := _token(TOKEN_M)
			tok.position = at
			tok.rotation.y = PI * 0.5
			_stock_root.add_child(tok)
			_figures.append(tok)
			var burn := YardKit.part(_stock_root, YardKit.box_mesh(Vector3(0.9, 0.06, wide / maxf(2.0, mods.size()) - 0.08)), hot, Vector3(front + 0.55, COUNTER_H + 0.01, slot), false)
			burn.visible = false
			var face := Vector3(0.0, -PI * 0.5, 0.0)
			_words(str(w["name"]).to_upper(), Vector3(front - 0.04, COUNTER_H - 0.28, slot), 0.075, Color("f4f5f7"), face, Hud.mono())
			var price := _words(str(w["price"]), Vector3(front - 0.04, COUNTER_H - 0.46, slot), 0.11, Color("c9a24a"), face, Hud.mono())
			_displays[str(w["key"])] = {"item": w, "anchor": at, "figure": tok, "burn": burn, "price": price, "for_sale": true}
	b.build(_stock_root, false)



# ---------------------------------------------------------------- the room

func _build_air() -> void:
	YardKit.air(self, Color("8a94a8"), 0.5, null, Color("050608"), 0.012)
	var key := YardKit.sun(self, Vector2(-68.0, 18.0), Color("fff0dc"), 0.55, 70.0)
	key.shadow_normal_bias = 0.8
	for side in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(side * 6.0, TALL - 0.6, STAGE_Z + 7.0)
		spot.light_color = Color("fff3dc")
		spot.light_energy = 4.0
		spot.spot_range = 24.0
		spot.spot_angle = 30.0
		spot.transform = Transform3D(Basis.looking_at(Vector3(0.0, 0.5, STAGE_Z) - spot.position, Vector3.UP), spot.position)
		add_child(spot)


## The hall: a black polished floor with its inlaid guide lines, black walls with no window in
## them (Ryan, 17 December: "Maybe no windows, actually"), the lamps' tracks overhead, the doors
## at the far end, and the left side open between columns onto the rest of it.
func _build_hall() -> void:
	var b := YardKit.Batch.new()
	var inlay := YardKit.flat(Color("c9a24a"), 0.3, 0.9)
	var white := YardKit.flat(Color("101216"), 0.1, 0.6)   # the walls: black panels, polished
	var dark := YardKit.flat(Color("23262c"), 0.5, 0.3)
	var brass := YardKit.flat(Color("c9a24a"), 0.3, 0.9)
	var lamp := YardKit.glow(Color("fff4e0"), 2.4)
	var deep := FRONT - BACK
	var mid := (FRONT + BACK) * 0.5
	_build_floor(Vector2(2.0 * HALF + 20.0 + WING, deep + 20.0), Vector3(-WING * 0.5, 0.0, mid))
	for k in range(5):   # the floor's inlay: lines down the hall and a ring about the turntable
		b.box(Vector3(0.08, 0.012, deep), Vector3((k - 2) * 3.4, 0.006, mid), inlay)
	for k in range(64):
		var turn := TAU * k / 64.0
		b.add(BoxMesh.new(), Transform3D(Basis(Vector3.UP, -turn).scaled(Vector3(0.1, 0.012, TAU * (STAGE_R + 2.25) / 64.0 + 0.02)),
			Vector3(cos(turn), 0.0, sin(turn)) * (STAGE_R + 2.25) + Vector3(0.0, 0.006, STAGE_Z)), inlay)
	# The right wall, where the components' cases hang, and the far wall with its doors.
	b.box(Vector3(0.6, TALL, deep), Vector3(HALF + 0.3, TALL * 0.5, mid), white)
	b.box(Vector3(0.7, 0.5, deep), Vector3(HALF + 0.28, 0.25, mid), dark)
	b.box(Vector3(2.0 * HALF + 1.2, TALL, 0.6), Vector3(0.0, TALL * 0.5, BACK - 0.3), white)
	b.box(Vector3(2.0 * HALF, 0.5, 0.7), Vector3(0.0, 0.25, BACK - 0.28), dark)
	b.box(Vector3(5.2, 4.6, 0.2), Vector3(0.0, 2.3, BACK + 0.05), dark)
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.12, 4.6, 0.26), Vector3(side * 2.66, 2.3, BACK + 0.08), brass)
		b.box(Vector3(0.08, 1.2, 0.3), Vector3(side * 0.3, 2.2, BACK + 0.12), brass)
	b.box(Vector3(5.5, 0.12, 0.26), Vector3(0.0, 4.66, BACK + 0.08), brass)
	# The left side is open: a row of black columns, and past them the hall goes on, its own
	# plinths under their lights, a further turntable's ring, and its far wall lost in the dark.
	var cols := 6
	for k in range(cols + 1):
		var z := BACK + deep * k / cols
		b.box(Vector3(1.1, TALL, 1.1), Vector3(-HALF - 0.4, TALL * 0.5, z), white)
		b.box(Vector3(1.3, 0.3, 1.3), Vector3(-HALF - 0.4, 0.15, z), brass)
		b.box(Vector3(1.3, 0.2, 1.3), Vector3(-HALF - 0.4, TALL - 0.5, z), brass)
	b.box(Vector3(WING, TALL, 0.6), Vector3(-HALF - WING * 0.5, TALL * 0.5, BACK - 0.3), white)
	b.box(Vector3(0.6, TALL, deep), Vector3(-HALF - WING, TALL * 0.5, mid), white)
	b.box(Vector3(WING, 0.4, deep + 12.0), Vector3(-HALF - WING * 0.5, TALL + 0.2, mid), dark)
	var far_ring := YardKit.glow(Color("9fe6ff"), 3.0)
	var drum := YardKit.flat(Color("0d0e12"), 0.08, 0.6)
	for file in range(7):
		var x := -HALF - 5.0 - file * 8.0
		b.box(Vector3(0.14, 0.1, deep - 4.0), Vector3(x, TALL - 0.12, mid), dark)
		for n in range(6):
			var z := FRONT - 4.0 - n * 7.2
			b.cyl(0.24, 0.24, 0.04, 10, Vector3(x, TALL - 0.49, z + 2.0), lamp)
			if file == 3 and (n == 2 or n == 3):
				continue   # where the further turntable stands
			b.cyl(PLINTH_R, PLINTH_R, PLINTH_H, 16, Vector3(x, PLINTH_H * 0.5, z), drum)
			b.cyl(PLINTH_R + 0.02, PLINTH_R + 0.02, 0.05, 16, Vector3(x, PLINTH_H - 0.08, z), far_ring)
			b.cyl(0.05, 0.5, 1.3, 8, Vector3(x, PLINTH_H + 0.75, z), YardKit.glow(Color(0.5, 0.88, 1.0, 0.22), 1.6, true))   # what stands on it, from here a shape of light
	var far := Vector3(-HALF - 29.0, 0.0, FRONT - 4.0 - 2.5 * 7.2)
	b.cyl(STAGE_R + 0.5, STAGE_R + 0.7, 0.3, 32, far + Vector3(0.0, 0.15, 0.0), dark)
	b.cyl(STAGE_R + 0.52, STAGE_R + 0.52, 0.06, 32, far + Vector3(0.0, 0.33, 0.0), far_ring)
	b.cyl(STAGE_R, STAGE_R, 0.45, 32, far + Vector3(0.0, 0.5, 0.0), drum)
	b.cyl(STAGE_R + 1.2, STAGE_R + 1.2, 0.5, 32, far + Vector3(0.0, TALL - 0.6, 0.0), dark)
	b.cyl(STAGE_R + 0.9, STAGE_R + 0.9, 0.06, 32, far + Vector3(0.0, TALL - 0.88, 0.0), far_ring)
	b.cyl(0.6, STAGE_R * 0.8, 5.5, 12, far + Vector3(0.0, 3.5, 0.0), YardKit.glow(Color(0.5, 0.88, 1.0, 0.14), 1.6, true))
	# The roof and its tracks of lamps.
	b.box(Vector3(2.0 * HALF + 1.2, 0.4, deep + 12.0), Vector3(0.0, TALL + 0.2, mid), dark)
	for k in range(4):
		var x := (k - 1.5) * 4.6
		b.box(Vector3(0.14, 0.1, deep - 4.0), Vector3(x, TALL - 0.12, mid), dark)
		for n in range(9):
			b.cyl(0.22, 0.3, 0.3, 10, Vector3(x, TALL - 0.32, BACK + 4.0 + n * (deep - 8.0) / 8.0), dark)
			b.cyl(0.24, 0.24, 0.04, 10, Vector3(x, TALL - 0.49, BACK + 4.0 + n * (deep - 8.0) / 8.0), lamp)
	b.build(self)
	YardKit.words(self, "CARE", Vector3(0.0, 6.4, BACK + 0.06), 1.5, Color("f4f5f7"))


## The floor, polished black, and the room seen again in it: a second eye under the floor, the
## first one's reflection, draws the hall at a part of its size, and the floor wears that picture
## (showroom_floor.gdshader). The floor is on a layer of its own, which the eye under it skips.
## RIFTGATE_SHOWROOM_MIRROR=off leaves the floor bare.
func _build_floor(across: Vector2, at: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = across
	var floor := MeshInstance3D.new()
	floor.mesh = plane
	floor.position = at
	floor.layers = 1 << (FLOOR_LAYER - 1)
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor)
	if OS.get_environment("RIFTGATE_SHOWROOM_MIRROR") == "off":
		floor.material_override = YardKit.flat(Color("07080a"), 0.12, 0.15)
		return
	_mirror = SubViewport.new()
	_mirror.size = Vector2i((Vector2(size) * MIRROR_SCALE).round()).max(Vector2i(2, 2))
	_mirror.transparent_bg = false
	_mirror.msaa_3d = Hud.msaa_3d()
	add_child(_mirror)   # in this room's own world
	FramePace.follow(_mirror, self)
	_mirror_eye = Camera3D.new()
	_mirror_eye.cull_mask = 0xFFFFF & ~(1 << (FLOOR_LAYER - 1))
	_mirror.add_child(_mirror_eye)
	_mirror_eye.current = true
	var polish := ShaderMaterial.new()
	polish.shader = load("res://game/campaign/showroom_floor.gdshader")
	polish.set_shader_parameter("mirror", _mirror.get_texture())
	floor.material_override = polish


## The turntable: a low white dais turning under a ring of projectors, a cone of their light over
## it, and brass posts with a rope about it.
func _build_stage() -> void:
	var b := YardKit.Batch.new()
	var white := YardKit.flat(Color("0d0e12"), 0.06, 0.7)   # the dais: black, polished
	var dark := YardKit.flat(Color("23262c"), 0.5, 0.3)
	var brass := YardKit.flat(Color("c9a24a"), 0.3, 0.9)
	var rope := YardKit.flat(Color("8e1622"), 0.9)
	var ring := YardKit.glow(Color("9fe6ff"), 3.0)
	b.cyl(STAGE_R + 0.5, STAGE_R + 0.7, 0.3, 48, Vector3(0.0, 0.15, STAGE_Z), dark)
	b.cyl(STAGE_R + 0.52, STAGE_R + 0.52, 0.06, 48, Vector3(0.0, 0.33, STAGE_Z), ring)
	b.cyl(STAGE_R + 1.2, STAGE_R + 1.2, 0.5, 40, Vector3(0.0, TALL - 0.6, STAGE_Z), dark)   # the projectors' ring overhead
	var lenses := 32   # its projectors, a ring of lenses under it and not a lit disc, so the item below holds the eye
	for k in range(lenses):
		var a := TAU * k / lenses
		b.cyl(0.16, 0.16, 0.06, 8, Vector3(sin(a) * (STAGE_R + 0.8), TALL - 0.88, STAGE_Z + cos(a) * (STAGE_R + 0.8)), ring)
	var posts := 10
	for k in range(posts):
		var a := TAU * (k + 0.5) / posts
		var at := Vector3(sin(a) * (STAGE_R + 1.7), 0.0, STAGE_Z + cos(a) * (STAGE_R + 1.7))
		b.cyl(0.22, 0.26, 0.06, 12, at + Vector3(0.0, 0.03, 0.0), brass)
		b.cyl(0.045, 0.045, 1.0, 8, at + Vector3(0.0, 0.5, 0.0), brass)
		b.ball(0.09, at + Vector3(0.0, 1.03, 0.0), brass)
		if k == 0:
			continue   # the gap a buyer steps through
		var a0 := TAU * (k - 0.5) / posts
		var from := Vector3(sin(a0) * (STAGE_R + 1.7), 0.86, STAGE_Z + cos(a0) * (STAGE_R + 1.7))
		var to := at + Vector3(0.0, 0.86, 0.0)
		var span := to - from
		b.box(Vector3(0.07, 0.07, span.length()), (from + to) * 0.5 - Vector3(0.0, 0.07, 0.0), rope, Vector3(0.0, atan2(span.x, span.z), 0.0))
	b.build(self)
	_stage = Node3D.new()
	_stage.position = Vector3(0.0, 0.0, STAGE_Z)
	add_child(_stage)
	var top := YardKit.Batch.new()
	top.cyl(STAGE_R, STAGE_R, 0.45, 48, Vector3(0.0, 0.5, 0.0), white)
	for k in range(8):
		var a := TAU * k / 8.0
		top.box(Vector3(0.1, 0.02, 1.0), Vector3(sin(a) * (STAGE_R - 0.7), 0.735, cos(a) * (STAGE_R - 0.7)), YardKit.flat(Color("c9a24a"), 0.3, 0.9), Vector3(0.0, a, 0.0))
	top.build(_stage)
	var cone := YardKit.beam(self, Vector3(0.0, TALL - 0.9, STAGE_Z), STAGE_R, Color("9fe6ff"), 0.025)
	cone.rotation.x = PI   # wide at the roof's ring, down to the dais: thrown from all round

## What makes it a showroom: the desk by the doors, benches between the columns, and plants in tubs.
func _build_furniture() -> void:
	var b := YardKit.Batch.new()
	var white := YardKit.flat(Color("0d0e12"), 0.06, 0.7)
	var dark := YardKit.flat(Color("23262c"), 0.5, 0.3)
	var brass := YardKit.flat(Color("c9a24a"), 0.3, 0.9)
	var leather := YardKit.flat(Color("3a2a22"), 0.7)
	var leaf := YardKit.flat(Color("2f6b3c"), 0.9)
	var strip := YardKit.glow(Color("fff4e0"), 2.2)
	var desk := Vector3(HALF - 4.2, 0.0, FRONT - 5.2)
	b.box(Vector3(4.6, 1.1, 1.1), desk + Vector3(0.0, 0.55, 0.0), white)
	b.box(Vector3(4.8, 0.08, 1.3), desk + Vector3(0.0, 1.14, 0.0), dark)
	b.box(Vector3(4.4, 0.06, 0.04), desk + Vector3(0.0, 0.3, 0.57), strip)
	b.cyl(0.05, 0.07, 0.34, 8, desk + Vector3(1.7, 1.35, 0.0), brass)   # the desk's lamp
	b.cyl(0.2, 0.3, 0.22, 12, desk + Vector3(1.7, 1.6, 0.0), brass)
	for k in range(3):   # benches between the columns
		var at := Vector3(-HALF - 0.4, 0.0, FRONT - 3.7 - k * 14.7)
		b.box(Vector3(0.9, 0.16, 3.2), at + Vector3(0.0, 0.5, 0.0), leather)
		for s in [-1.0, 1.0]:
			b.box(Vector3(0.8, 0.42, 0.08), at + Vector3(0.0, 0.21, s * 1.4), brass)
	for spot in [Vector3(-HALF + 1.6, 0.0, FRONT - 3.5), Vector3(HALF - 1.4, 0.0, FRONT - 1.6), Vector3(-HALF + 1.6, 0.0, BACK + 2.0), Vector3(HALF - 1.6, 0.0, BACK + 2.0), Vector3(-HALF + 1.6, 0.0, FRONT - 14.5)]:
		b.cyl(0.55, 0.42, 0.8, 12, spot + Vector3(0.0, 0.4, 0.0), white)
		b.cyl(0.5, 0.5, 0.04, 12, spot + Vector3(0.0, 0.8, 0.0), dark)
		b.cyl(0.05, 0.07, 1.1, 6, spot + Vector3(0.0, 1.35, 0.0), leather)
		for n in range(5):
			var a := TAU * n / 5.0
			b.ball(0.55, spot + Vector3(sin(a) * 0.42, 1.75 + (n % 2) * 0.4, cos(a) * 0.42), leaf, Vector3(1.0, 0.75, 1.0))
		b.ball(0.6, spot + Vector3(0.0, 2.45, 0.0), leaf, Vector3(1.0, 0.8, 1.0))
	b.build(self)


## Who is in it: an officer at the desk, two reading a plinth's card, one walking the aisle.
func _build_people() -> void:
	var at_desk := _tech("officer", Vector3(HALF - 4.2, 0.0, FRONT - 6.3))
	at_desk.stand("stand", 0.0)
	var reader := _tech("officer", Vector3(-4.2, 0.0, FRONT - 5.3))
	reader.stand("slate", PI * 0.75)
	var second := _tech("mechanic", Vector3(-3.4, 0.0, FRONT - 5.9))
	second.stand("stand", PI * 0.9)
	var walker := _tech("officer", Vector3(2.2, 0.0, FRONT - 3.0))
	walker.walk([Vector3(2.2, 0.0, FRONT - 3.0), Vector3(2.4, 0.0, STAGE_Z + 8.0), Vector3(8.6, 0.0, STAGE_Z + 2.0), Vector3(9.4, 0.0, BACK + 5.0), Vector3(9.6, 0.0, FRONT - 8.0)], "stand", Tech.WALK_SPEED, true)


func _tech(role: String, at: Vector3) -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 2)
	t.position = at
	add_child(t)
	_techs.append(t)
	return t




const VIEWS := ["doors", "aisle", "hall", "wall"]


## The eye: just inside the doors and a little to the right, looking down the hall at the
## turntable, framed in what the head and the panel leave of the glass (`cover`). Its lens is
## shifted up or down the glass rather than turned, as the bay's is, so the turntable stands in
## the middle of that band whatever covers it. RIFTGATE_SHOWROOM_VIEW=<one of VIEWS> pins it at
## another look.
func _build_camera() -> void:
	_camera = Camera3D.new()
	_dress_lens(_camera)
	add_child(_camera)
	_camera.current = true
	if _mirror_eye != null:
		_dress_lens(_mirror_eye)
	_pinned = OS.get_environment("RIFTGATE_SHOWROOM_VIEW")
	_frame()
	_eye = _eye_goal
	_shift = _shift_goal
	_place_eye()


func _dress_lens(c: Camera3D) -> void:
	c.projection = Camera3D.PROJECTION_FRUSTUM
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.near = NEAR
	c.far = 260.0
	c.size = 2.0 * NEAR * tan(deg_to_rad(FOV * 0.5))   # the near plane's width


## What covers the glass, in design pixels from its top and from its foot.
func cover(top: float, bottom: float) -> void:
	if _window.is_equal_approx(Vector2(top, bottom)):
		return
	_window = Vector2(top, bottom)
	_frame()


## Stand the eye at one of VIEWS (the doors, among the plinths, looking across to the open side,
## or before the wall's cases); anything else is the doors, framed on the turntable.
func look(view: String) -> void:
	_pinned = view
	_frame()


## Where the eye stands: back from the turntable along its line until a Frame thrown over it, and
## the rope before it, fit between the head and the panel.
func _frame() -> void:
	var top := maxf(0.0, _window.x) + ROOM
	var foot := _view.y - maxf(0.0, _window.y) - ROOM
	_shift_goal = (top + foot) * 0.5 - _view.y * 0.5
	match _pinned:
		"aisle":
			_aim = Vector3(-3.9, 1.45, STAGE_Z + STAGE_R + 6.0)
			_eye_goal = Vector3(-0.6, 1.8, FRONT - 0.8)
			return
		"hall":
			_aim = Vector3(-HALF - 20.0, 1.6, STAGE_Z - 4.0)
			_eye_goal = Vector3(6.5, 3.0, FRONT - 2.0)
			return
		"wall":
			_aim = Vector3(HALF, 2.6, STAGE_Z + 1.0)
			_eye_goal = Vector3(1.0, 2.4, STAGE_Z + 12.0)
			return
	var p := deg_to_rad(PITCH)
	var y := deg_to_rad(YAW)
	var back := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	_aim = Vector3(0.0, AIM_H, STAGE_Z)
	var d := NEAREST
	while d < FARTHEST:
		var eye := _aim + back * d
		var head := _project(eye, _aim, _shift_goal, Vector3(0.0, 0.75 + FEATURE_M, STAGE_Z))
		var rope := _project(eye, _aim, _shift_goal, Vector3(0.0, 0.0, STAGE_Z + STAGE_R + 1.7))
		if head.y >= top and rope.y <= foot:
			break
		d += 0.5
	_eye_goal = _aim + back * d


func _place_eye() -> void:
	if _camera == null:
		return
	_camera.transform = Transform3D(Basis.looking_at(_aim - _eye, Vector3.UP), _eye)
	_camera.frustum_offset = Vector2(0.0, _shift / _view.x * _camera.size)
	if _mirror_eye != null:   # the same look from as far under the floor: its picture is the reflection, upside down
		var under := Vector3(1.0, -1.0, 1.0)
		_mirror_eye.transform = Transform3D(Basis.looking_at((_aim - _eye) * under, Vector3.UP), _eye * under)
		_mirror_eye.frustum_offset = Vector2(0.0, -_camera.frustum_offset.y)


## Where a point of the room lands on the glass, in design pixels, seen from `eye` looking at `to`
## through a lens shifted `shift` pixels down the glass.
func _project(eye: Vector3, to: Vector3, shift: float, point: Vector3) -> Vector2:
	var basis := Basis.looking_at(to - eye, Vector3.UP)
	var local := basis.inverse() * (point - eye)
	var k := maxf(1e-4, -local.z) * tan(deg_to_rad(FOV * 0.5))
	return Vector2((local.x / k * 0.5 + 0.5) * _view.x, _view.y * 0.5 - local.y / k * _view.x * 0.5 + shift)
