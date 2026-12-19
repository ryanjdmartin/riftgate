class_name Showroom
extends SubViewport

## Procurement's place, a direction prototype (Ryan, 14 December: "I want the procurement scene to
## look like a dealers showroom, with holographic displays of components and chassis for sale. It's
## the tongue in cheek moment"; 17 December: "if the 'accepted' way in our society to purchase
## weapons of war in the face of the apocalypse is to browse a clean, shiny showroom? ... That's
## kind of funny. So no, no sales pitches"). A dark, polished hall, glossy black under pools of
## lamplight, each maker's livery colour its stock's highlight (17 December: "dark hall, polished
## floors, lots of glossy black. Makers livery colours for highlights where they make sense"),
## open down one side between columns onto more of itself ("implying a much larger, more grand
## room"): every chassis for sale stands
## as a small figure of light on a plinth down its aisle, its name on a card; every component has a
## lit case on the wall; and the one being looked at is thrown full size over the turntable in the
## middle, behind a rope. The room is the joke: nothing in it speaks for a maker.
##
## The stock is content's first of each, as many as `setup` is told, so the room can be seen at
## any count before the economy says what is sold: the aisle grows a rank and the wall a column.

const HALF := 10.0           # the hall's half width,
const FRONT := 21.0          # its doors' end, where the eye stands,
const BACK := -23.0          # and its far wall
const TALL := 9.0
const WING := 64.0           # how far the hall runs on past its columns, into the dark
const STAGE_Z := -7.0        # the turntable's middle
const STAGE_R := 4.4
const PLINTH_H := 1.0
const PLINTH_R := 0.8
const FIGURE_M := 1.35       # a figure of light's longest side on its plinth, in metres
const FEATURE_M := 6.4       # the featured one's tallest or longest side over the turntable
const FEATURE_S := 9.0       # seconds one is featured before the next
const TURN := 0.5            # radians a second a figure turns
const CASE := Vector2(1.5, 1.2)   # a component's case on the wall, across and up
const FLOOR_LAYER := 2       # the floor's own render layer: the eye under it looks through it
const MIRROR_SCALE := 0.5    # the mirror's picture against the room's, a side

var _db: ContentDB
var _clock := 0.0
var _camera: Camera3D
var _mirror: SubViewport = null   # the hall drawn from under its floor, for the floor's shine
var _mirror_eye: Camera3D = null
static var _light: ShaderMaterial = null   # the one material every figure of light wears
var _figures: Array = []     # the small figures' seats, turning
var _chassis: Array = []     # the chassis in stock, in the aisle's order
var _stage: Node3D
var _feature: Node3D = null
var _featured := -1
var _rings: Array = []       # each plinth's ring of light: the featured one's burns
var _techs: Array = []


## Build the room with content's first `chassis_n` chassis and `component_n` components in stock.
func setup(db: ContentDB, view_size: Vector2, density: float = 1.0, chassis_n: int = 8, component_n: int = 18) -> void:
	_db = db
	var stock := OS.get_environment("RIFTGATE_SHOWROOM_STOCK").split(",", false)   # "12,30": another count, to see the room hold it
	if stock.size() == 2 and stock[0].is_valid_int() and stock[1].is_valid_int():
		chassis_n = int(stock[0])
		component_n = int(stock[1])
	YardKit.stage(self, view_size, density)
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = load("res://game/campaign/showroom_holo.gdshader")
	_build_air()
	_build_hall()
	_build_stage()
	_build_aisle(chassis_n)
	_build_wall(component_n)
	_build_furniture()
	_build_people()
	_build_camera(view_size)
	_show_feature(0)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	for f in _figures:
		(f as Node3D).rotation.y += TURN * delta
	_stage.rotation.y += TURN * 0.4 * delta
	if not _chassis.is_empty():
		var now := int(_clock / FEATURE_S) % _chassis.size()
		if now != _featured:
			_show_feature(now)
	for t in _techs:
		(t as Tech).tick(delta)


# ---------------------------------------------------------------- the stock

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


## Throw the stock's `index`th chassis over the turntable, full size, and light its plinth's ring.
func _show_feature(index: int) -> void:
	if _chassis.is_empty():
		return
	_featured = index % _chassis.size()
	if _feature != null:
		_stage.remove_child(_feature)
		_feature.queue_free()
	_feature = _figure(str(_chassis[_featured]), FEATURE_M, 900 + _featured)
	if _feature != null:
		_feature.position = Vector3(0.0, 0.75, 0.0)
		_stage.add_child(_feature)
	for i in _rings.size():
		(_rings[i] as MeshInstance3D).visible = i == _featured


## A maker's highlight: its livery's brightest tone, as a light.
func _livery(maker: String) -> StandardMaterial3D:
	var tones: Array = MechView3D.LIVERY.get(maker, MechView3D.LIVERY.values()[0])
	return YardKit.glow(Color(str(tones[tones.size() - 1])).lightened(0.15), 2.6)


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
	b.cyl(STAGE_R + 0.9, STAGE_R + 0.9, 0.06, 40, Vector3(0.0, TALL - 0.88, STAGE_Z), ring)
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


## The aisle: the chassis in stock, a plinth each in two ranks either side of the hall's middle,
## and further ranks behind them once two are full. A plinth is a black drum with a ring about its
## top and a band at its foot in its maker's livery colour, the chassis turning over it as a figure of light, and its name on a card before it.
func _build_aisle(count: int) -> void:
	for id in _db.chassis.keys():
		if _chassis.size() >= count:
			break
		if str(_db.chassis[id].get("status", "")) == "planned":
			continue
		if MechView3D.has_model(MechView3D.model_for(str(id))):
			_chassis.append(str(id))
	var b := YardKit.Batch.new()
	var white := YardKit.flat(Color("0d0e12"), 0.06, 0.7)   # a plinth: black, polished
	var dark := YardKit.flat(Color("23262c"), 0.5, 0.3)
	var card := YardKit.flat(Color("fbfbf8"), 0.6)
	var hot := YardKit.glow(Color("ffffff"), 4.0)
	var per_rank := int(ceil(_chassis.size() / 2.0))
	var per_file := maxi(1, mini(per_rank, 7))   # plinths down one file before another opens beside it
	for i in _chassis.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var n := i / 2
		var file := n / per_file
		var along := n % per_file
		var x := side * (3.6 + file * 3.0)
		var z := FRONT - 4.0 - along * minf(5.2, (FRONT - 4.0 - (BACK + 4.0)) / maxf(1.0, per_file - 1.0))
		if absf(z - STAGE_Z) < STAGE_R + 2.6 and absf(x) < STAGE_R + 3.4:
			x = side * (STAGE_R + 3.2 + file * 3.0)   # round the turntable's rope
		var at := Vector3(x, 0.0, z)
		b.cyl(PLINTH_R + 0.12, PLINTH_R + 0.16, 0.1, 24, at + Vector3(0.0, 0.05, 0.0), dark)
		b.cyl(PLINTH_R, PLINTH_R, PLINTH_H, 24, at + Vector3(0.0, PLINTH_H * 0.5, 0.0), white)
		var ring := _livery(_db.maker_of(str(_chassis[i])))
		b.cyl(PLINTH_R + 0.02, PLINTH_R + 0.02, 0.06, 24, at + Vector3(0.0, PLINTH_H - 0.08, 0.0), ring)
		b.cyl(PLINTH_R + 0.14, PLINTH_R + 0.14, 0.03, 24, at + Vector3(0.0, 0.115, 0.0), ring)
		b.box(Vector3(0.62, 0.025, 0.05), at + Vector3(-side * 0.55, 0.875, 1.335), ring, Vector3(0.6, 0.0, 0.0))   # the card's foot, in the same colour
		# The card: a stand before the plinth, turned up to the buyer and toward the hall's middle.
		var stand := at + Vector3(-side * 0.55, 0.0, 1.15)
		b.cyl(0.03, 0.03, 0.95, 6, stand + Vector3(0.0, 0.475, 0.0), dark)
		b.cyl(0.16, 0.18, 0.03, 10, stand + Vector3(0.0, 0.015, 0.0), dark)
		b.box(Vector3(0.62, 0.02, 0.4), stand + Vector3(0.0, 0.98, 0.0), card, Vector3(0.6, 0.0, 0.0))
		YardKit.words(self, str(_db.chassis[_chassis[i]].get("name", _chassis[i])).to_upper(), stand + Vector3(0.0, 1.0, 0.02), 0.085, Color("23262c"), Vector3(-PI * 0.5 + 0.6, 0.0, 0.0))
		var burn := YardKit.part(self, _ring_mesh(), hot, at + Vector3(0.0, PLINTH_H - 0.08, 0.0), false)
		burn.visible = false
		_rings.append(burn)
		var fig := _figure(str(_chassis[i]), FIGURE_M, 100 + i)
		if fig != null:
			fig.position = at + Vector3(0.0, PLINTH_H + 0.12, 0.0)
			fig.rotation.y = i * 0.9
			add_child(fig)
			_figures.append(fig)
	b.build(self)


func _ring_mesh() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = PLINTH_R + 0.1
	m.bottom_radius = PLINTH_R + 0.1
	m.height = 0.09
	m.radial_segments = 24
	return m


## The wall: a lit case for every component in stock, in rows up the right wall, as many columns
## as the count needs. A case is a dark recess with an edge of light, a pane of light in it and
## the piece's name under it.
func _build_wall(count: int) -> void:
	var ids: Array = []
	for id in _db.components.keys():
		if ids.size() >= count:
			break
		if str(_db.components[id].get("status", "")) != "planned":
			ids.append(str(id))
	if ids.is_empty():
		return
	var b := YardKit.Batch.new()
	var dark := YardKit.flat(Color("1b1e24"), 0.6, 0.2)
	var line := YardKit.glow(Color("9fe6ff"), 2.4)
	var pane := YardKit.glow(Color(0.45, 0.85, 1.0, 0.28), 1.4)
	var rows := 3
	var cols := int(ceil(ids.size() / float(rows)))
	var pitch := minf(CASE.x + 0.6, (FRONT - 6.0 - (BACK + 3.0)) / maxf(1.0, cols))
	var wide := minf(CASE.x, pitch - 0.35)
	var first := (FRONT - 6.0 + BACK + 3.0) * 0.5 + (cols - 1) * pitch * 0.5
	for i in ids.size():
		var col := i / rows
		var row := i % rows
		var at := Vector3(HALF - 0.02, 1.9 + row * (CASE.y + 0.75), first - col * pitch)
		b.box(Vector3(0.3, CASE.y, wide), at, dark)
		var edge := _livery(str(_db.components[ids[i]].get("maker", "")))   # a case's frame in its maker's livery colour
		for s in [-1.0, 1.0]:
			b.box(Vector3(0.06, 0.05, wide + 0.1), at + Vector3(-0.16, s * CASE.y * 0.5, 0.0), edge)
			b.box(Vector3(0.06, CASE.y + 0.1, 0.05), at + Vector3(-0.16, 0.0, s * wide * 0.5), edge)
		b.box(Vector3(0.02, CASE.y * 0.62, wide * 0.62), at + Vector3(-0.3, 0.06, 0.0), pane)
		for n in range(1, 5):
			b.box(Vector3(0.03, 0.02, wide * 0.62), at + Vector3(-0.31, 0.06 + (n / 5.0 - 0.5) * CASE.y * 0.62, 0.0), line)
		YardKit.words(self, _db.component_name(ids[i]).to_upper(), at + Vector3(-0.2, -CASE.y * 0.5 - 0.22, 0.0), 0.13, Color("f4f5f7"), Vector3(0.0, -PI * 0.5, 0.0), Hud.mono())
	b.build(self, false)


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


## The eye: just inside the doors at a tall buyer's height, looking down the hall at the turntable.
## RIFTGATE_SHOWROOM_VIEW=<one of VIEWS> stands it elsewhere as the room opens.
func _build_camera(_view_size: Vector2) -> void:
	_camera = Camera3D.new()
	_camera.fov = 74.0
	_camera.near = 0.3
	_camera.far = 260.0
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_camera.current = true
	look(OS.get_environment("RIFTGATE_SHOWROOM_VIEW"))


## Stand the eye at one of VIEWS: the doors, among the plinths, looking across to the open side,
## or before the components' cases; anything else is the doors.
func look(view: String) -> void:
	var eye := Vector3(3.2, 4.2, FRONT + 1.5)
	var aim := Vector3(-1.6, 2.0, STAGE_Z)
	match view:
		"aisle":
			eye = Vector3(-1.0, 1.8, FRONT - 0.8)
			aim = Vector3(-3.9, 1.45, FRONT - 9.0)
		"hall":
			eye = Vector3(6.5, 3.0, FRONT - 2.0)
			aim = Vector3(-HALF - 20.0, 1.6, STAGE_Z - 4.0)
		"wall":
			eye = Vector3(1.5, 2.4, 6.0)
			aim = Vector3(HALF, 3.0, -2.0)
	_camera.transform = Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)
	if _mirror_eye != null:   # the same look from as far under the floor: its picture is the reflection, upside down
		var under := Vector3(1.0, -1.0, 1.0)
		_mirror_eye.fov = _camera.fov
		_mirror_eye.near = _camera.near
		_mirror_eye.far = _camera.far
		_mirror_eye.keep_aspect = _camera.keep_aspect
		_mirror_eye.transform = Transform3D(Basis.looking_at((aim - eye) * under, Vector3.UP), eye * under)
