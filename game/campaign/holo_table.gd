class_name HoloTable
extends SubViewport

## The briefing room's table, where a mission is chosen (Ryan, 12 December: "mission select should
## be a map with cities on it, not an abstract...list...thing"; "Mission select can appear as 3D
## holo projections on an almost-full-screen table"). A dark room, a table that fills the glass,
## and over its bed the country in light, as the battlefield is CARE's reconstruction of a field:
## hexes in relief wearing the battle's own ground as their grain, with no outline, the capital
## walled at its middle and a city at each corner, a road from each to the capital. What the run
## stands at is read off it. A city's gate is the ring about its wall; a rift stands beside the city
## it besieges, taller a tier, a final's crowned, and its domain's ground bleeds out from it over
## the hexes, flat as the rift's world is in a battle, further as the gate falls; a fallen city lies
## broken under that ground and its horde marches its road on the capital; the Convergence is the
## dial about the capital, a cell for each battle or stand-down left. The eye stands close (Ryan, 13
## December: "mission select table looks great, but zoom into it, the humans can be moving about it
## not fully in frame"): the bed's glass fills what the band and the sheet leave of the screen, side
## to side, and CARE's officers work round it, lit by it and cut by the frame: leaning on its far
## rim, pointing a thing out, reading a slate, walking its aisle to another place at it.
##
## The table shows and is never asked: `sync` gives it the run's state (sites_of, dial_of) and
## `screen_of` says where a city stands on the glass, for the words and taps drawn over it
## (MissionMap). RIFTGATE_TABLE_DEBUG=1 shows every state at once (demo), to judge it running.

const HOLO := preload("res://game/campaign/holo.gdshader")

const BED := Vector2(3.0, 3.6)        # the bed's glass, across and along, in metres
const TOP := 0.92                     # its height off the floor
const HEX_R := 0.068                  # a hex of the relief, middle to corner
const CITY_AT := Vector2(0.9, 1.1)    # a city's corner of the bed, from its middle
const CITY_R := 0.19                  # a city's wall, and the capital's
const CAPITAL_R := 0.27
const RIFT_OUT := 0.31                # a rift stands this far outside its city, away from the capital
const BLEED_MIN := 0.2                # the ground a rift has taken about itself at a full gate,
const BLEED_GROW := 0.5               # and how much further by the time the gate is down
const BLEED_FALLEN := 0.72            # the ground about a fallen city
const BLEED_LIT := 0.5        # a bleed's ground is shown at least this bright, its brightest channel
const VEIN_FROM := 0.28      # the land past this of the ragged edge's noise shows the domain's liquid
const GAUGE_CELLS := 20               # cells of a city's gate ring, and of the capital's
const CAPITAL_CELLS := 30
const FOV := 34.0                     # degrees across the glass's width
const PITCH := 66.0                   # degrees the eye looks down where the window is tall enough for it,
const PITCH_MIN := 42.0               # and the least it stoops to where a tall sheet leaves less
const HEADROOM := 78.0                # design pixels kept over the table's far edge: whoever stands there shows to the chest
const FOOTROOM := 14.0                # and under its near edge
const SIDE := 4.0                     # and either side of the bed's glass: the bezel leaves the screen
const EYE_EASE := 3.4                 # per second, the eye to a new framing
const RIM := 0.2                      # the bezel about the bed
const SPOT_OUT := 0.3                 # metres off the bezel a place at the table is,
const AISLE_OUT := 0.85               # and the aisle round it
const AMBLE := 0.95                   # metres a second, an officer going round to another place

const LAND := 0
const WATER := 1
const ROAD := 2
const PAD := 3

## The grounds whose tiles the land's tops wear as grain, a layer each (grain): the battle's own
## tiles for them (Map3D.TILE), so the country in light is the reconstruction's ground.
const GRAINS := [BattleMap.Terrain.PLAIN, BattleMap.Terrain.ROUGH, BattleMap.Terrain.WATER, BattleMap.Terrain.ROAD, BattleMap.Terrain.RUINS]
const GRAIN_M := 0.3                  # metres of the bed one tile covers: a few hexes, its texels a pixel or two on the glass
const GRAIN_GAIN := 1.0               # 1: each tile's own lightness over its mean

static var _grain: Texture2DArray = null

var debug := false                    # RIFTGATE_TABLE_DEBUG

var _db: ContentDB
var _clock := 0.0
var _view := Vector2(720.0, 1280.0)   # the glass, in design pixels
var _window := Vector2.ZERO           # what covers it: the band's depth from the top, the sheet's from the foot
var _camera: Camera3D
var _eye := Vector3.ZERO              # the eye and what it looks at, eased to their goals
var _aim := Vector3.ZERO
var _eye_goal := Vector3.ZERO
var _aim_goal := Vector3.ZERO
var _places: Dictionary = {}          # city id -> where it stands on the bed, (x, z) from its middle
var _capital := ""
var _sites: Array = []
var _dial: Dictionary = {}
var _chosen := ""
var _holo: ShaderMaterial
var _marks: ShaderMaterial
var _ground: ShaderMaterial           # the land's: no rim, the grain on its tops
var _hex_at := PackedVector2Array()
var _hex_h := PackedFloat32Array()
var _hex_kind := PackedByteArray()
var _hex_edge := PackedFloat32Array() # each hex's share of a bleed's ragged edge
var _land: MeshInstance3D
var _land_v := PackedVector3Array()
var _land_uv := PackedVector2Array()
var _land_ix := PackedInt32Array()
var _stage: Node3D                    # the projection: everything on it hangs here, at the bed's height
var _live: Node3D = null              # what a sync builds: the cities, the marks, the rifts, the hordes
var _spins: Array = []                # [node, turns a second, its axis]
var _pulses: Array = []               # [node, its period, its phase]: a ring swelling out and fading
var _hordes: Array = []               # [pips (Array of Node3D), from, to]
var _bracket: Node3D = null
var _techs: Array = []
var _spots: Array = []                # a place at the table: [where, the yaw that faces the bed, whose it is (a Tech) or null]
var _crew: Array = []                 # who moves about it: [tech, its place, seconds until it does something else]
var _rng := RandomNumberGenerator.new()
var _glows: Array = []                # [material, its energy, its period, its phase]: the room's own lights that breathe
var _live_glows: Array = []           # and the projection's, built each sync


## Build the room and the table for a glass of `view_size` design pixels.
func setup(db: ContentDB, view_size: Vector2, density: float = 1.0) -> void:
	_db = db
	_view = view_size
	debug = OS.get_environment("RIFTGATE_TABLE_DEBUG") == "1"
	YardKit.stage(self, view_size, density)
	_holo = ShaderMaterial.new()
	_holo.shader = HOLO
	_marks = ShaderMaterial.new()
	_marks.shader = HOLO
	_marks.set_shader_parameter("gain", 1.25)
	_ground = ShaderMaterial.new()
	_ground.shader = HOLO
	_ground.set_shader_parameter("rim_gain", 0.0)
	_ground.set_shader_parameter("grain_gain", GRAIN_GAIN)
	_ground.set_shader_parameter("grain_metres", GRAIN_M)
	_ground.set_shader_parameter("grain", grain())
	_place_cities()
	_build_room()
	_build_table()
	_stage = Node3D.new()
	_stage.position = Vector3(0.0, TOP, 0.0)
	add_child(_stage)
	_build_land()
	_build_crew()
	_build_camera()
	if debug:
		var shown := demo(db)
		sync(shown[0], shown[1], "")


func _process(delta: float) -> void:
	tick(delta)


## Where the cities stand: the capital at the bed's middle and the others at its corners, in
## content's order (the far pair first); past four, round it.
func _place_cities() -> void:
	var ids: Array = _db.city_makers()
	for i in range(ids.size()):
		var at := Vector2(-CITY_AT.x if i % 2 == 0 else CITY_AT.x, -CITY_AT.y if i < 2 else CITY_AT.y)
		if ids.size() > 4:
			var a := TAU * float(i) / float(ids.size())
			at = Vector2(sin(a) * CITY_AT.x, -cos(a) * CITY_AT.y)
		_places[str(ids[i])] = at
	_capital = _db.capital_maker()
	_places[_capital] = Vector2.ZERO


# ---------------------------------------------------------------- the run, as the table shows it

## A run's cities as `sync` takes them: each {"id", "capital", "gate" (its share left, 0 to 1),
## "fallen", "front" (a battle can be fought there now), "rift" ({} for none, or {"bleed" (its
## domain's ground), "tier", "final"})}.
static func sites_of(run: Campaign) -> Array:
	var fronts := run.fronts()
	var out: Array = []
	for c in run.cities.values():
		var rift := {}
		if not c.rift.is_empty():
			rift = {"bleed": "" if c.capital else str(run.db.factions.get(str(c.rift.get("faction", "")), {}).get("bleed", "")),
				"tier": run.tier() if c.capital else int(c.rift.get("tier", 0)), "final": bool(c.rift.get("final", false)) and not c.capital}
		out.append({"id": c.id, "capital": c.capital, "gate": float(c.gate) / float(maxi(1, c.gate_max)), "fallen": c.fallen,
			"front": fronts.has(c.id), "rift": rift})
	return out


## A run's Convergence as `sync` takes it: {"left" (the count the player reads), "of" (a run's
## whole count), "struck" (the cells its fallen cities took off the end), "every" (cells a tier)}.
static func dial_of(run: Campaign) -> Dictionary:
	return {"left": run.convergence_left(), "of": Campaign.FINALE_AT, "struck": run.fallen_count(), "every": Campaign.TIER_EVERY}


## Every state at once, for the debug switch: a rift of each tier, one of them a final, a gate
## half down, a city fallen and its horde on the road.
static func demo(db: ContentDB) -> Array:
	var bleeds: Array = []
	for f in db.factions.values():
		bleeds.append(str(f.get("bleed", "")))
	var sites: Array = []
	var ids: Array = db.city_makers()
	for i in range(ids.size()):
		var bleed := str(bleeds[i % maxi(1, bleeds.size())]) if not bleeds.is_empty() else ""
		sites.append({"id": str(ids[i]), "capital": false, "gate": [1.0, 0.45, 0.0, 0.75][i % 4], "fallen": i % 4 == 2, "front": i % 4 != 2,
			"rift": {"bleed": bleed, "tier": i % 3, "final": i % 4 == 3}})
	sites.append({"id": db.capital_maker(), "capital": true, "gate": 0.8, "fallen": false, "front": false, "rift": {}})
	return [sites, {"left": 7, "of": Campaign.FINALE_AT, "struck": 1, "every": Campaign.TIER_EVERY}]


## Show the run as it stands: `sites` and `dial` as sites_of and dial_of give them, `chosen` the
## city in brackets ("" for none).
func sync(sites: Array, dial: Dictionary, chosen: String) -> void:
	_sites = sites
	_dial = dial
	_chosen = chosen
	_colour_land()
	if _live != null:
		_stage.remove_child(_live)
		_live.queue_free()
	_live = Node3D.new()
	_stage.add_child(_live)
	_spins = []
	_pulses = []
	_hordes = []
	_live_glows = []
	_bracket = null
	var marks := Holo.new()
	var blocks := Holo.new()
	for s in _sites:
		var id := str(s["id"])
		if not _places.has(id):
			continue
		_city(blocks, marks, s)
		_road(marks, s)
		if not (s["rift"] as Dictionary).is_empty() and not bool(s["fallen"]):
			_rift(s)
		if bool(s["fallen"]) and not bool(s["capital"]):
			_horde(s)
		if bool(s["front"]):
			_beacon(s)
	_dial_marks(marks)
	_hang(blocks.mesh(), _holo)
	_hang(marks.mesh(), _marks)
	_brackets()
	_frame()


## The city in brackets: `chosen` alone changed.
func choose(chosen: String) -> void:
	if chosen == _chosen:
		return
	_chosen = chosen
	_brackets()
	_frame()


## What covers the glass, in design pixels: `top` the band's depth and `bottom` the sheet's. The
## eye moves to stand the bed in what is left.
func cover(top: float, bottom: float) -> void:
	if _window.is_equal_approx(Vector2(top, bottom)):
		return
	_window = Vector2(top, bottom)
	_frame()


## Where a city stands on the glass, in design pixels; Vector2.INF for one the table lacks.
func screen_of(id: String) -> Vector2:
	if not _places.has(id):
		return Vector2.INF
	var at: Vector2 = _places[id]
	return _project(_eye, _aim, Vector3(at.x, TOP + 0.05, at.y))


## Whether a city stands on the bed's near half: its plate stands over it, toward the capital.
func near_side(id: String) -> bool:
	return _places.has(id) and (_places[id] as Vector2).y > 0.0


## How far its wall reaches on the glass, in design pixels: a tap's and a bracket's size.
func reach_of(id: String) -> float:
	if not _places.has(id):
		return 0.0
	var at: Vector2 = _places[id]
	var r := CAPITAL_R if id == _capital else CITY_R
	return absf(_project(_eye, _aim, Vector3(at.x + r, TOP, at.y)).x - _project(_eye, _aim, Vector3(at.x - r, TOP, at.y)).x) * 0.5


# ---------------------------------------------------------------- the room

func _build_room() -> void:
	YardKit.air(self, Color("5a7a8c"), 0.5, null, Color("05070a"), 0.0)
	var b := YardKit.Batch.new()
	var floor_m := YardKit.skin("gate_dark", Color(0.55, 0.58, 0.62), 2.4)
	var wall := YardKit.skin("gate_panel", Color(0.5, 0.54, 0.6))
	var trim := YardKit.skin("gate_plate", Color(0.7, 0.72, 0.78))
	var screen := YardKit.glow(Color("1d6a66"), 0.7)   # dim beside the table: the projection is the room's light
	b.box(Vector3(16.0, 0.2, 16.0), Vector3(0.0, -0.1, 0.0), floor_m)
	b.box(Vector3(16.0, 6.0, 0.4), Vector3(0.0, 3.0, -5.0), wall)                        # the far wall
	for side in [-1.0, 1.0]:
		var x: float = side * 4.4
		b.box(Vector3(0.4, 6.0, 16.0), Vector3(x, 3.0, 0.0), wall)
		b.box(Vector3(0.5, 0.9, 5.0), Vector3(x - side * 0.45, 0.45, -1.0), trim)          # a console down each side,
		b.box(Vector3(0.06, 0.5, 4.4), Vector3(x - side * 0.3, 1.25, -1.0), screen)        # its screens lit
	b.box(Vector3(7.0, 0.9, 0.7), Vector3(0.0, 0.45, -4.4), trim)                        # the far console
	b.box(Vector3(6.4, 1.5, 0.08), Vector3(0.0, 2.3, -4.76), YardKit.glow(Color("0f2e36"), 0.6))   # the wall's board
	for k in range(5):
		b.box(Vector3(0.9, 0.5, 0.05), Vector3(-2.4 + k * 1.2, 1.2, -4.2), screen, Vector3(-0.35, 0.0, 0.0))
	for k in range(7):   # the board's columns of figures
		b.box(Vector3(0.5, 0.2 + 0.16 * float((k * 5) % 4), 0.04), Vector3(-2.4 + k * 0.8, 1.9 + 0.08 * float((k * 5) % 4), -4.7), YardKit.glow(Color("2f9a78"), 0.9))
	b.build(self, false)
	YardKit.words(self, "CARE", Vector3(0.0, 2.72, -4.7), 0.34, Color("60ffb0"))
	YardKit.words(self, "THEATRE COMMAND", Vector3(0.0, 2.36, -4.7), 0.16, Color("9fe8ff"), Vector3.ZERO, Hud.mono())
	# The projection lights the room: from the bed up onto whoever stands at it.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, TOP + 0.7, -0.4)
	lamp.light_color = Color("7ff0d8")
	lamp.light_energy = 2.6
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 0.8
	add_child(lamp)
	var key := SpotLight3D.new()   # and one lamp over the far end, so the officers stand out of the dark
	key.position = Vector3(0.0, 4.6, -1.6)
	key.light_color = Color("cfe4ff")
	key.light_energy = 5.0
	key.spot_range = 9.0
	key.spot_angle = 38.0
	key.transform = Transform3D(Basis.looking_at(Vector3(0.0, 1.2, -2.6) - key.position, Vector3.FORWARD), key.position)
	add_child(key)


## The table: a plinth, a bezel of plate about the bed with its emitters lit along the inside, and
## the bed's dark glass.
func _build_table() -> void:
	var b := YardKit.Batch.new()
	var plate := YardKit.skin("gate_plate", Color(0.8, 0.84, 0.9), 1.2, 0.5, 0.4)
	var dark := YardKit.skin("gate_dark", Color(0.8, 0.8, 0.86), 1.2)
	var strip := YardKit.glow(Color("60ffb0"), 2.6)
	var rim := RIM
	b.box(Vector3(BED.x + 0.5, TOP - 0.14, BED.y + 0.5), Vector3(0.0, (TOP - 0.14) * 0.5, 0.0), dark)
	for side in [-1.0, 1.0]:
		var x: float = side * (BED.x + rim) * 0.5
		var z: float = side * (BED.y + rim) * 0.5
		b.box(Vector3(rim, 0.16, BED.y + 2.0 * rim), Vector3(x, TOP - 0.06, 0.0), plate)
		b.box(Vector3(BED.x + 2.0 * rim, 0.16, rim), Vector3(0.0, TOP - 0.06, z), plate)
		b.box(Vector3(0.025, 0.02, BED.y), Vector3(side * (BED.x * 0.5 + 0.02), TOP + 0.022, 0.0), strip)
		b.box(Vector3(BED.x, 0.02, 0.025), Vector3(0.0, TOP + 0.022, side * (BED.y * 0.5 + 0.02)), strip)
		for end in [-1.0, 1.0]:   # an emitter's post at each corner
			b.box(Vector3(0.16, 0.2, 0.16), Vector3(x, TOP + 0.04, end * (BED.y + rim) * 0.5), dark)
			b.box(Vector3(0.09, 0.03, 0.09), Vector3(x, TOP + 0.15, end * (BED.y + rim) * 0.5), strip)
		for k in range(9):   # the bezel's vents
			b.box(Vector3(0.1, 0.02, 0.16), Vector3(x, TOP + 0.022, -1.4 + k * 0.35), dark)
	b.box(Vector3(BED.x, 0.02, BED.y), Vector3(0.0, TOP - 0.01, 0.0), YardKit.flat(Color("030608"), 0.12, 0.6))
	b.build(self, false)
	YardKit.words(self, "CARE // PROJECTOR TABLE 01", Vector3(0.0, TOP + 0.023, BED.y * 0.5 + rim * 0.5), 0.07, Color("60ffb0"), Vector3(-PI * 0.5, 0.0, 0.0), Hud.mono())
	# The light the bed throws up: a curtain off each edge, fading as it rises.
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.set_color(1, Color(1, 1, 1, 1))
	var fade := GradientTexture2D.new()
	fade.gradient = grad
	fade.fill_from = Vector2(0.0, 0.0)
	fade.fill_to = Vector2(0.0, 1.0)
	fade.width = 4
	fade.height = 32
	var curtain := YardKit.own(YardKit.glow(Color(0.38, 1.0, 0.75, 0.2), 1.0, true))
	curtain.albedo_texture = fade
	for side in [-1.0, 1.0]:
		var along := QuadMesh.new()
		along.size = Vector2(BED.y, 0.5)
		var a := YardKit.part(self, along, curtain, Vector3(side * BED.x * 0.5, TOP + 0.25, 0.0), false)
		a.rotation.y = PI * 0.5
		var across := QuadMesh.new()
		across.size = Vector2(BED.x, 0.5)
		YardKit.part(self, across, curtain, Vector3(0.0, TOP + 0.25, side * BED.y * 0.5), false)
	_glows.append([curtain, 1.0, 5.3, 0.0])


## Who works the room: officers at places round the table who lean on its rim, point a thing out,
## read a slate, talk, and now and then walk the aisle round to another place; one at the far
## console and a runner along it.
func _build_crew() -> void:
	_rng.seed = 97
	var hx := BED.x * 0.5 + RIM + SPOT_OUT
	var hz := BED.y * 0.5 + RIM + SPOT_OUT
	for x in [-1.0, 0.0, 1.0]:
		_spots.append([Vector3(x, 0.0, -hz), PI, null])              # along the far rim
	for z in [-1.2, -0.1, 1.0]:
		_spots.append([Vector3(-hx, 0.0, z), -PI * 0.5, null])       # down each side
		_spots.append([Vector3(hx, 0.0, z), PI * 0.5, null])
	var first := [[0, "lean"], [2, "point"], [3, "slate"], [4, "lean"], [6, "talk"]]
	for k in range(first.size()):
		var spot := int(first[k][0])
		var t := Tech.make("officer", 11 + k * 5)
		t.position = _spots[spot][0]
		add_child(t)
		t.stand(str(first[k][1]), float(_spots[spot][1]))
		t.rotation.y = float(_spots[spot][1])
		_spots[spot][2] = t
		_techs.append(t)
		_crew.append([t, spot, 4.0 + k * 2.7])
	var desk := Tech.make("officer", 41)
	desk.position = Vector3(2.5, 0.0, -3.7)
	add_child(desk)
	desk.stand("work", 0.0)
	_techs.append(desk)
	var runner := Tech.make("officer", 23)
	runner.position = Vector3(-3.4, 0.0, -3.6)
	add_child(runner)
	runner.walk([Vector3(3.4, 0.0, -3.6), Vector3(-3.4, 0.0, -3.6)], "stand", Tech.WALK_SPEED, true)
	_techs.append(runner)
	for t in _techs:
		(t as Tech).tick(0.5)


## What an officer at a place does there, by what the place is: a far place looks down the bed, so
## it may point; a side place is seen by its edge alone.
func _job_at(spot: int) -> String:
	var jobs := ["lean", "lean", "point", "slate", "talk"] if spot < 3 else ["lean", "slate", "stand", "lean"]
	return jobs[_rng.randi() % jobs.size()]


## The aisle's corners, round the table as a clock seen from above from its far left, and its length.
func _aisle() -> Array:
	var x := BED.x * 0.5 + RIM + AISLE_OUT
	var z := BED.y * 0.5 + RIM + AISLE_OUT
	return [Vector3(-x, 0.0, -z), Vector3(x, 0.0, -z), Vector3(x, 0.0, z), Vector3(-x, 0.0, z)]


## How far round the aisle a place stands, from its far left corner.
func _aisle_of(at: Vector3) -> float:
	var c := _aisle()
	var x: float = (c[1] as Vector3).x
	var z: float = (c[2] as Vector3).z
	if at.z <= -z + AISLE_OUT + 1e-3 and absf(at.x) < x:
		return at.x + x                                   # the far side
	if at.x > 0.0:
		return 2.0 * x + (at.z + z)                       # the right
	return 4.0 * x + 2.0 * z + (z - at.z)                 # the left, coming back up it


## The aisle's point that far round it.
func _aisle_at(along: float) -> Vector3:
	var c := _aisle()
	var x: float = (c[1] as Vector3).x
	var z: float = (c[2] as Vector3).z
	var sides := [2.0 * x, 2.0 * z, 2.0 * x, 2.0 * z]
	var left := fposmod(along, 4.0 * (x + z))
	for k in range(4):
		if left <= float(sides[k]):
			return (c[k] as Vector3).lerp(c[(k + 1) % 4], left / float(sides[k]))
		left -= float(sides[k])
	return c[0]


## The way from one place at the table to another: out to the aisle, the shorter way round it by
## its corners, and in.
func _way(from: int, to: int) -> Array:
	var c := _aisle()
	var x: float = (c[1] as Vector3).x
	var z: float = (c[2] as Vector3).z
	var round := 4.0 * (x + z)
	var a := _aisle_of(_spots[from][0])
	var b := _aisle_of(_spots[to][0])
	var ahead := fposmod(b - a, round)
	var turn := 1.0 if ahead <= round * 0.5 else -1.0
	var span := ahead if turn > 0.0 else round - ahead
	var marks := [0.0, 2.0 * x, 2.0 * x + 2.0 * z, 4.0 * x + 2.0 * z]
	var passed: Array = []
	for m in marks:
		var off := fposmod((float(m) - a) * turn, round)
		if off > 1e-3 and off < span:
			passed.append(off)
	passed.sort()
	var out: Array = [_aisle_at(a)]
	for off in passed:
		out.append(_aisle_at(a + float(off) * turn))
	out.append(_aisle_at(b))
	out.append(_spots[to][0])
	return out


## The officers about the table: each stays at its work a while, then takes up another or goes
## round to a place nobody has.
func _tick_crew(delta: float) -> void:
	for m in _crew:
		var t: Tech = m[0]
		if t.moving:
			continue
		m[2] = float(m[2]) - delta
		if float(m[2]) > 0.0:
			continue
		m[2] = _rng.randf_range(7.0, 16.0)
		var here := int(m[1])
		var free: Array = []
		for k in range(_spots.size()):
			if _spots[k][2] == null:
				free.append(k)
		if not free.is_empty() and _rng.randf() < 0.45:
			var to := int(free[_rng.randi() % free.size()])
			_spots[here][2] = null
			_spots[to][2] = t
			m[1] = to
			var job := _job_at(to)
			var yaw := float(_spots[to][1])
			t.arrived = func() -> void: t.stand(job, yaw)
			t.walk(_way(here, to), job, AMBLE)
		else:
			t.stand(_job_at(here), float(_spots[here][1]))


# ---------------------------------------------------------------- the land

## The country's relief, a hex a cell: its heights and its grounds once, by a noise of its own;
## its colours each sync (_colour_land).
func _build_land() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.62
	noise.fractal_octaves = 3
	var ragged := FastNoiseLite.new()
	ragged.seed = 61
	ragged.frequency = 4.2
	var step_x := sqrt(3.0) * HEX_R
	var step_z := 1.5 * HEX_R
	var rows := int(floor((BED.y - HEX_R) / step_z))
	var cols := int(floor(BED.x / step_x))
	var z0 := -float(rows - 1) * step_z * 0.5
	var cap: Vector2 = _places[_capital]
	for row in range(rows):
		var n := cols - (row & 1)
		var x0 := -float(n - 1) * step_x * 0.5
		for col in range(n):
			var at := Vector2(x0 + col * step_x, z0 + row * step_z)
			var v := noise.get_noise_2d(at.x, at.y)
			var kind := LAND
			var h := 0.018 + maxf(0.0, v + 0.1) * 0.2
			if v < -0.2:
				kind = WATER
				h = 0.008
			for id in _places.keys():
				var p: Vector2 = _places[id]
				if str(id) != _capital and _seg_distance(at, p, cap) < HEX_R * 0.95:
					kind = ROAD
					h = 0.016
			for id in _places.keys():
				if at.distance_to(_places[id]) < (CAPITAL_R if str(id) == _capital else CITY_R) + HEX_R * 1.3:
					kind = PAD
					h = 0.02
			_hex_at.append(at)
			_hex_h.append(h)
			_hex_kind.append(kind)
			_hex_edge.append(ragged.get_noise_2d(at.x, at.y))
	# A hex is nineteen corners: its top's middle and six round it, and its six sides' tops and feet.
	for i in range(_hex_at.size()):
		var at := _hex_at[i]
		var h := _hex_h[i]
		var base := i * 19
		_land_v.append(Vector3(at.x, h, at.y))
		_land_uv.append(Vector2(0.0, 0.0))
		var ring: Array = []
		for k in range(6):
			var a := deg_to_rad(60.0 * k + 30.0)
			ring.append(Vector2(at.x + cos(a) * HEX_R * 0.97, at.y + sin(a) * HEX_R * 0.97))
		for k in range(6):
			_land_v.append(Vector3((ring[k] as Vector2).x, h, (ring[k] as Vector2).y))
			_land_uv.append(Vector2(1.0, 0.0))
		for k in range(6):
			_land_v.append(Vector3((ring[k] as Vector2).x, h, (ring[k] as Vector2).y))
			_land_uv.append(Vector2(2.0, 1.0))
		for k in range(6):
			_land_v.append(Vector3((ring[k] as Vector2).x, 0.0, (ring[k] as Vector2).y))
			_land_uv.append(Vector2(2.0, 0.0))
		for k in range(6):
			var k1 := (k + 1) % 6
			_land_ix.append_array([base, base + 1 + k, base + 1 + k1])
			_land_ix.append_array([base + 7 + k, base + 7 + k1, base + 13 + k1, base + 7 + k, base + 13 + k1, base + 13 + k])
	_land = MeshInstance3D.new()
	_land.material_override = _ground
	_land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_land)
	_colour_land()


## The land's grain: each of GRAINS' tiles as a layer of its lightness over the tile's mean, half
## at the mean, so a top's grain brightens and darkens it about its own colour as the tile does.
static func grain() -> Texture2DArray:
	if _grain == null:
		var layers: Array[Image] = []
		for t in GRAINS:
			var src := YardKit.tile(str(Map3D.TILE[t])).get_image()
			if src.is_compressed():
				src.decompress()
			var w := src.get_width()
			var h := src.get_height()
			var mean := 0.0
			for y in range(h):
				for x in range(w):
					mean += _lightness(src.get_pixel(x, y))
			mean = maxf(1e-3, mean / float(w * h))
			var out := Image.create(w, h, false, Image.FORMAT_R8)
			for y in range(h):
				for x in range(w):
					out.set_pixel(x, y, Color(clampf(0.5 * _lightness(src.get_pixel(x, y)) / mean, 0.0, 1.0), 0.0, 0.0))
			out.generate_mipmaps()
			layers.append(out)
		_grain = Texture2DArray.new()
		_grain.create_from_images(layers)
	return _grain


## A colour's lightness, by the eye's weights for its channels.
static func _lightness(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


## What a hex of the land is as the battle's ground: a city's ground its ruins, as a domain's
## tileset dresses it, and the high land rough.
static func _ground_of(kind: int, lift: float) -> int:
	match kind:
		WATER:
			return BattleMap.Terrain.WATER
		ROAD:
			return BattleMap.Terrain.ROAD
		PAD:
			return BattleMap.Terrain.RUINS
	return BattleMap.Terrain.ROUGH if lift > 0.45 else BattleMap.Terrain.PLAIN


## How far `p` stands from the stretch from `a` to `b`.
static func _seg_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The land's colours as the run stands: the projection's own teal by a hex's ground and height,
## grained by the battle's tile for that ground, and over it each rift's domain's ground, out to
## where its bleed has reached, flat as the rift's world is.
func _colour_land() -> void:
	var colours := PackedColorArray()
	colours.resize(_hex_at.size() * 19)
	var layers := PackedVector2Array()   # UV2.x: the hex's grain layer, -1 for none
	layers.resize(_hex_at.size() * 19)
	var bleeds: Array = []   # [the middle, its reach, its domain's ground, the road it has taken (a city's place) or null]
	for s in _sites:
		var id := str(s["id"])
		if not _places.has(id) or (s["rift"] as Dictionary).is_empty() and not bool(s["fallen"]):
			continue
		var at: Vector2 = _places[id]
		var bleed := str((s["rift"] as Dictionary).get("bleed", ""))
		if bool(s["fallen"]) and not bool(s["capital"]):
			bleeds.append([at, BLEED_FALLEN, bleed, at])
		elif bool(s["capital"]):
			bleeds.append([at, CAPITAL_R + 0.12 + BLEED_GROW * (1.0 - float(s["gate"])), bleed, null])
		else:
			bleeds.append([_rift_at(id), BLEED_MIN + BLEED_GROW * (1.0 - float(s["gate"])), bleed, null])
	var cap: Vector2 = _places[_capital]
	for i in range(_hex_at.size()):
		var at := _hex_at[i]
		var kind := int(_hex_kind[i])
		var lift := clampf((_hex_h[i] - 0.018) / 0.14, 0.0, 1.0)
		var c := Color(0.05, 0.22, 0.24).lerp(Color(0.18, 0.6, 0.5), lift)
		match kind:
			WATER:
				c = Color(0.07, 0.14, 0.38)
			ROAD:
				c = Color(0.3, 0.5, 0.46)
			PAD:
				c = Color(0.08, 0.3, 0.3)
		var layer := float(GRAINS.find(_ground_of(kind, lift)))
		for bl in bleeds:
			var reach := float(bl[1]) + _hex_edge[i] * 0.09
			var taken := at.distance_to(bl[0]) < reach
			if not taken and bl[3] != null:
				taken = _seg_distance(at, bl[3], cap) < HEX_R * 2.1 + _hex_edge[i] * 0.03 and at.distance_to(cap) > CAPITAL_R + 0.1
			if taken:
				c = _bleed_colour(str(bl[2]), kind, lift, _hex_edge[i])
				layer = -1.0
		for k in range(19):
			colours[i * 19 + k] = c
			layers[i * 19 + k] = Vector2(layer, 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _land_v
	arrays[Mesh.ARRAY_TEX_UV] = _land_uv
	arrays[Mesh.ARRAY_TEX_UV2] = layers
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = _land_ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_land.mesh = mesh


## A hex's colour under a domain's bleed: the domain's own ground for what the hex is (its tileset's,
## DomainGround), and the rift's violet where no domain leads (the finale's, at the capital). A
## projection is made of light, so a dark ground (the Marsh's, the Peak's basalt) is shown lit, and
## a share of the land by `vein` shows the domain's liquid: the Peak's lava through its rock, the
## Marsh's pools.
func _bleed_colour(bleed: String, kind: int, lift: float, vein: float) -> Color:
	if bleed.is_empty():
		return Color(0.42, 0.24, 0.7).lerp(Color(0.78, 0.64, 1.0), lift)
	var ground := _ground_of(kind, lift)
	if kind == LAND and vein > VEIN_FROM:
		ground = BattleMap.Terrain.WATER
	var c := DomainGround.fill(bleed, ground)
	var top := maxf(c.r, maxf(c.g, c.b))
	if top < BLEED_LIT:
		c = Color(c.r, c.g, c.b) * (BLEED_LIT / maxf(top, 0.04))
		c.a = 1.0
	return c.lightened(0.12 * lift)


# ---------------------------------------------------------------- what stands on it

## A mesh of the projection's own, built a piece at a time and worn in the projection's material:
## a flat mark lies bright all over, a block's top is rimmed in light and its sides fade to its foot.
class Holo:
	extends RefCounted

	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()

	## A flat mark of four corners, in order round it.
	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, colour: Color, light: float = 0.92) -> void:
		var base := v.size()
		for p in [a, b, cc, d]:
			v.append(p)
			c.append(colour)
			uv.append(Vector2(light, 0.0))
		ix.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	## A stretch of a ring lying flat at `y` about `at`: from angle `from` to `to` (radians, 0 at
	## the far side, turning as a clock seen from above), between radii `r0` and `r1`.
	func arc(at: Vector2, r0: float, r1: float, from: float, to: float, y: float, colour: Color, steps: int = 3, light: float = 0.92) -> void:
		for k in range(steps):
			var a0 := lerpf(from, to, float(k) / float(steps))
			var a1 := lerpf(from, to, float(k + 1) / float(steps))
			var d0 := Vector2(sin(a0), -cos(a0))
			var d1 := Vector2(sin(a1), -cos(a1))
			quad(Vector3(at.x + d0.x * r0, y, at.y + d0.y * r0), Vector3(at.x + d0.x * r1, y, at.y + d0.y * r1),
				Vector3(at.x + d1.x * r1, y, at.y + d1.y * r1), Vector3(at.x + d1.x * r0, y, at.y + d1.y * r0), colour, light)

	## A block standing from `y0` to `y1` on four corners of the bed, in order round it.
	func prism(corners: Array, y0: float, y1: float, colour: Color) -> void:
		var mid := Vector2.ZERO
		for p in corners:
			mid += p as Vector2
		mid /= float(corners.size())
		var base := v.size()
		v.append(Vector3(mid.x, y1, mid.y))
		c.append(colour)
		uv.append(Vector2(0.45, 0.0))
		for p in corners:
			v.append(Vector3((p as Vector2).x, y1, (p as Vector2).y))
			c.append(colour)
			uv.append(Vector2(1.0, 0.0))
		var n := corners.size()
		for k in range(n):
			ix.append_array([base, base + 1 + k, base + 1 + (k + 1) % n])
		for k in range(n):
			var p0: Vector2 = corners[k]
			var p1: Vector2 = corners[(k + 1) % n]
			var s := v.size()
			for q in [[p0, y1, 1.0], [p1, y1, 1.0], [p1, y0, 0.0], [p0, y0, 0.0]]:
				v.append(Vector3((q[0] as Vector2).x, float(q[1]), (q[0] as Vector2).y))
				c.append(colour)
				uv.append(Vector2(2.0, float(q[2])))
			ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])

	## A block of `size` (across, along) about `at`, turned `turn` radians.
	func block(at: Vector2, size: Vector2, y0: float, y1: float, colour: Color, turn: float = 0.0) -> void:
		var corners: Array = []
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(at + (q * size * 0.5).rotated(turn))
		prism(corners, y0, y1, colour)

	## A wall from `a` to `b`, `half` its half thickness.
	func wall(a: Vector2, b: Vector2, half: float, y0: float, y1: float, colour: Color) -> void:
		var side := (b - a).normalized().orthogonal() * half
		prism([a - side, b - side, b + side, a + side], y0, y1, colour)

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		if v.is_empty():
			return out
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out


func _hang(mesh: ArrayMesh, material: Material) -> void:
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_live.add_child(mi)


## Where a city's rift stands: outside it, on the side away from the capital.
func _rift_at(id: String) -> Vector2:
	var at: Vector2 = _places[id]
	var cap: Vector2 = _places[_capital]
	if id == _capital:
		return at
	return at + (at - cap).normalized() * RIFT_OUT


## A city: its wall's six sides with a tower at each corner, its blocks inside, and the ring of
## its gate about it, a cell lit for each share of the gate left. The capital stands larger, its
## spire at the middle. A fallen city's wall is breached, its blocks cut down and dark, its ring out.
func _city(blocks: Holo, marks: Holo, s: Dictionary) -> void:
	var id := str(s["id"])
	var at: Vector2 = _places[id]
	var capital := bool(s["capital"])
	var fallen := bool(s["fallen"])
	var r := CAPITAL_R if capital else CITY_R
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var stone := Color(0.46, 0.36, 0.6) if fallen else (Color(0.86, 1.0, 0.94) if capital else Color(0.6, 0.96, 0.84))
	var base := 0.022
	var corners: Array = []
	for k in range(6):
		var a := deg_to_rad(60.0 * k)
		corners.append(at + Vector2(cos(a), sin(a)) * r)
	for k in range(6):
		if fallen and k % 2 == 0:
			continue   # a breach
		blocks.wall(corners[k], corners[(k + 1) % 6], 0.011, base, base + (0.05 if capital else 0.036), stone)
		blocks.block(corners[k], Vector2(0.034, 0.034), base, base + (0.085 if capital else 0.06), stone)
	var count := 24 if capital else 11
	for k in range(count):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (r - 0.055)
		var size := Vector2(rng.randf_range(0.028, 0.06), rng.randf_range(0.028, 0.06))
		var tall := rng.randf_range(0.05, 0.2 if capital else 0.15)
		if fallen:
			if k % 5 < 2:
				continue
			tall *= 0.3
		blocks.block(at + Vector2(cos(a), sin(a)) * d, size, base, base + tall, stone, rng.randf() * 0.6)
	if capital:
		blocks.block(at, Vector2(0.07, 0.07), base, base + (0.12 if fallen else 0.34), stone, PI * 0.25)   # the Council's spire
		blocks.block(at, Vector2(0.13, 0.13), base, base + 0.07, stone, PI * 0.25)
	# The gate's ring.
	var cells := CAPITAL_CELLS if capital else GAUGE_CELLS
	var lit := int(ceil(clampf(float(s["gate"]), 0.0, 1.0) * cells)) if not fallen else 0
	var r0 := r + 0.05
	var span := TAU / float(cells)
	for k in range(cells):
		var on := k < lit
		marks.arc(at, r0, r0 + (0.03 if on else 0.012), k * span + span * 0.14, (k + 1) * span - span * 0.14, base + 0.004,
			Color("f2ecd8") if on else Color(0.2, 0.3, 0.3), 2, 0.92 if on else 0.3)


## A city's road to the capital: a lit line down the road's hexes, the rift's violet once its city
## has fallen and the horde has it.
func _road(marks: Holo, s: Dictionary) -> void:
	if bool(s["capital"]):
		return
	var id := str(s["id"])
	var at: Vector2 = _places[id]
	var cap: Vector2 = _places[_capital]
	var dir := (cap - at).normalized()
	var a := at + dir * (CITY_R + 0.1)
	var b := cap - dir * (CAPITAL_R + 0.2)
	var side := dir.orthogonal() * 0.007
	var colour := Color(0.78, 0.6, 1.0) if bool(s["fallen"]) else Color(0.7, 0.95, 0.88)
	var n := int(a.distance_to(b) / 0.06)
	for k in range(n):   # dashes
		var p0 := a.lerp(b, (float(k) + 0.15) / float(n))
		var p1 := a.lerp(b, (float(k) + 0.85) / float(n))
		marks.quad(Vector3(p0.x - side.x, 0.021, p0.y - side.y), Vector3(p1.x - side.x, 0.021, p1.y - side.y),
			Vector3(p1.x + side.x, 0.021, p1.y + side.y), Vector3(p0.x + side.x, 0.021, p0.y + side.y), colour, 0.7)


## A rift beside the city it besieges: a tear of light standing over rings that turn, one more and
## all of it taller a tier, a ring of the ground swelling out from its foot; a final's wears a crown
## of spikes.
func _rift(s: Dictionary) -> void:
	var id := str(s["id"])
	var rift: Dictionary = s["rift"]
	var tier := clampi(int(rift.get("tier", 0)), 0, 2)
	var at := _rift_at(id)
	var node := Node3D.new()
	node.position = Vector3(at.x, 0.03 + (0.34 if id == _capital else 0.0), at.y)
	_live.add_child(node)
	var violet := Color(0.74, 0.45, 1.0)
	var tall := 0.42 + 0.14 * tier
	var tear := YardKit.own(YardKit.glow(Color(violet, 0.95), 2.4, true))
	tear.albedo_texture = YardKit.falloff()
	for k in range(2):
		var q := QuadMesh.new()
		q.size = Vector2(0.17 + 0.05 * tier, tall * 1.25)
		var blade := YardKit.part(node, q, tear, Vector3(0.0, tall * 0.5, 0.0), false)
		blade.rotation.y = k * PI * 0.5
	_live_glows.append([tear, 2.4, 0.9, float(hash(id) % 7)])
	var core := YardKit.glow(Color(0.95, 0.85, 1.0), 3.0)
	var spindle := CylinderMesh.new()
	spindle.top_radius = 0.0
	spindle.bottom_radius = 0.018
	spindle.height = tall
	spindle.radial_segments = 4
	YardKit.part(node, spindle, core, Vector3(0.0, tall * 0.5, 0.0), false)
	var ring_mat := YardKit.glow(Color(0.8, 0.56, 1.0), 2.6)
	for k in range(tier + 1):
		var ring := TorusMesh.new()
		var r := 0.085 + 0.045 * k
		ring.inner_radius = r - 0.008
		ring.outer_radius = r + 0.008
		ring.rings = 16
		ring.ring_segments = 4
		var turn := Node3D.new()
		turn.position = Vector3(0.0, tall * (0.25 + 0.22 * k), 0.0)
		turn.rotation = Vector3(0.35 - 0.3 * k, 0.0, 0.25 * k)
		node.add_child(turn)
		YardKit.part(turn, ring, ring_mat, Vector3.ZERO, false)
		_spins.append([turn, (0.5 + 0.22 * k) * (1.0 if k % 2 == 0 else -1.0)])
	if bool(rift.get("final", false)):
		var crown := Node3D.new()
		crown.position = Vector3(0.0, tall + 0.03, 0.0)
		node.add_child(crown)
		for k in range(6):
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.012
			spike.height = 0.07
			spike.radial_segments = 4
			var a := TAU * k / 6.0
			var sp := YardKit.part(crown, spike, core, Vector3(cos(a) * 0.075, 0.0, sin(a) * 0.075), false)
			sp.rotation = Vector3(sin(a) * 0.5, 0.0, -cos(a) * 0.5)
		_spins.append([crown, -0.3])
	var swell := TorusMesh.new()
	swell.inner_radius = 0.085
	swell.outer_radius = 0.1
	swell.rings = 20
	swell.ring_segments = 3
	var swell_mat := YardKit.own(YardKit.glow(Color(violet, 0.9), 2.0, true))
	var sw := YardKit.part(node, swell, swell_mat, Vector3(0.0, 0.004, 0.0), false)
	sw.scale = Vector3(1.0, 0.2, 1.0)
	_pulses.append([sw, swell_mat, 2.2, float(hash(id) % 5) * 0.37])


## A fallen city's horde on its road: pips of the rift's violet marching on the capital, one
## after another, for good.
func _horde(s: Dictionary) -> void:
	var id := str(s["id"])
	var at: Vector2 = _places[id]
	var cap: Vector2 = _places[_capital]
	var dir := (cap - at).normalized()
	var mat := YardKit.glow(Color(0.82, 0.6, 1.0), 2.8)
	var pips: Array = []
	for k in range(11):
		var m := CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = 0.017
		m.height = 0.04
		m.radial_segments = 4
		var pip := YardKit.part(_live, m, mat, Vector3.ZERO, false)
		pip.rotation = Vector3(-PI * 0.5, atan2(-dir.x, -dir.y), 0.0)   # its point at the capital
		pips.append(pip)
	_hordes.append([pips, at + dir * (CITY_R * 0.6), cap - dir * (CAPITAL_R + 0.09)])


## Over a front, where a battle can be fought now: a pin of light standing out of the city.
func _beacon(s: Dictionary) -> void:
	var at: Vector2 = _places[str(s["id"])]
	var m := CylinderMesh.new()
	m.top_radius = 0.004
	m.bottom_radius = 0.004
	m.height = 0.5
	m.radial_segments = 4
	var mat := YardKit.own(YardKit.glow(Color(1.0, 1.0, 1.0, 0.55), 2.0, true))
	YardKit.part(_live, m, mat, Vector3(at.x, 0.27, at.y), false)
	_live_glows.append([mat, 2.0, 1.4, float(hash(str(s["id"])) % 9) * 0.3])


## The Convergence about the capital: a dial of a cell for each battle or stand-down of a run, a
## wider gap between its tiers; the ones left lit, the ones spent dark, and the ones a fallen city
## struck off the end crossed.
func _dial_marks(marks: Holo) -> void:
	if _dial.is_empty():
		return
	var at: Vector2 = _places[_capital]
	var of := maxi(1, int(_dial.get("of", 12)))
	var left := int(_dial.get("left", of))
	var struck := int(_dial.get("struck", 0))
	var every := maxi(1, int(_dial.get("every", 4)))
	var spent := of - struck - left
	var r0 := CAPITAL_R + 0.115
	var span := TAU / float(of)
	for k in range(of):
		var gap := span * (0.16 if k % every == 0 else 0.07)
		var from := k * span + gap
		var to := (k + 1) * span - span * 0.07
		if k >= of - struck:
			marks.arc(at, r0 + 0.012, r0 + 0.022, from, to, 0.026, Color(0.78, 0.6, 1.0), 3, 0.6)
			var mid := (from + to) * 0.5
			var d := Vector2(sin(mid), -cos(mid))
			var c := at + d * (r0 + 0.017)
			var across := d.orthogonal() * 0.03
			var up := d * 0.004
			marks.quad(Vector3(c.x - across.x - up.x, 0.027, c.y - across.y - up.y), Vector3(c.x + across.x - up.x, 0.027, c.y + across.y - up.y),
				Vector3(c.x + across.x + up.x, 0.027, c.y + across.y + up.y), Vector3(c.x - across.x + up.x, 0.027, c.y - across.y + up.y), Color(0.9, 0.75, 1.0))
		elif k < spent:
			marks.arc(at, r0 + 0.012, r0 + 0.02, from, to, 0.026, Color(0.16, 0.3, 0.3), 3, 0.3)
		else:
			marks.arc(at, r0, r0 + 0.04, from, to, 0.026, Color("60ffb0"), 3)


## The brackets about the city chosen: four corners of a ring, turning slowly.
func _brackets() -> void:
	if _bracket != null:
		_bracket.queue_free()
		_bracket = null
	if _chosen.is_empty() or not _places.has(_chosen) or _live == null:
		return
	var at: Vector2 = _places[_chosen]
	var r := (CAPITAL_R + 0.2 if _chosen == _capital else CITY_R + 0.11)
	var h := Holo.new()
	for k in range(4):
		var mid := PI * 0.25 + k * PI * 0.5
		h.arc(Vector2.ZERO, r, r + 0.022, mid - 0.34, mid + 0.34, 0.0, Color.WHITE, 5)
		for end in [-0.34, 0.34]:   # each corner's two ticks, so it reads as a bracket and no ring
			var e: float = mid + end
			h.arc(Vector2.ZERO, r - 0.03, r, e - 0.035, e + 0.035, 0.0, Color.WHITE, 1)
	_bracket = MeshInstance3D.new()
	(_bracket as MeshInstance3D).mesh = h.mesh()
	(_bracket as MeshInstance3D).material_override = _marks
	(_bracket as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bracket.position = Vector3(at.x, 0.03, at.y)
	_live.add_child(_bracket)


# ---------------------------------------------------------------- the eye

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = FOV
	_camera.near = 0.2
	_camera.far = 60.0
	add_child(_camera)
	_camera.current = true
	_frame()
	_eye = _eye_goal
	_aim = _aim_goal
	_camera.transform = Transform3D(Basis.looking_at(_aim - _eye, Vector3.UP), _eye)


## Where the eye stands for the glass as it is covered now: close enough that the bed's glass
## reaches the screen's sides at its near end, the table's near edge on the sheet, and looking down
## as steeply as leaves the table's far edge clear of the band; where a tall sheet leaves too little
## for that, it stoops, and at its lowest it backs off.
func _frame() -> void:
	var top := _window.x + HEADROOM
	var foot := _view.y - _window.y - FOOTROOM
	var pitch := PITCH
	var fit := _fit(pitch, foot, 0.0)
	while _project(fit[0], fit[1], Vector3(0.0, TOP, -BED.y * 0.5 - RIM)).y < top and pitch > PITCH_MIN:
		pitch -= 1.0
		fit = _fit(pitch, foot, 0.0)
	if _project(fit[0], fit[1], Vector3(0.0, TOP, -BED.y * 0.5 - RIM)).y < top:
		fit = _fit(pitch, foot, top)
	_eye_goal = fit[0]
	_aim_goal = fit[1]
	if _eye == Vector3.ZERO:
		_eye = _eye_goal
		_aim = _aim_goal


## The nearest eye at `pitch` degrees down whose view holds the bed's glass side to side with the
## table's near edge at `foot` on the glass, and, where `top` is given, its far edge under it:
## [the eye, what it looks at].
func _fit(pitch: float, foot: float, top: float) -> Array:
	var p := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(p), cos(p))
	var hx := BED.x * 0.5 + 0.035
	var hz := BED.y * 0.5 + RIM
	var d := 3.0
	var aim := Vector3(0.0, TOP, 0.0)
	while d < 18.0:
		# Slide what it looks at along the bed until the table's near edge sits at the foot.
		var lo := -5.0
		var hi := 5.0
		for step in range(20):
			var z := (lo + hi) * 0.5
			aim = Vector3(0.0, TOP, z)
			if _project(aim + back * d, aim, Vector3(0.0, TOP, hz)).y > foot:
				lo = z   # too low on the glass: look nearer, and the bed climbs it
			else:
				hi = z
		var eye := aim + back * d
		var wide := _project(eye, aim, Vector3(hx, TOP, BED.y * 0.5)).x <= _view.x - SIDE
		var tall := top <= 0.0 or _project(eye, aim, Vector3(0.0, TOP, -hz)).y >= top
		if wide and tall:
			break
		d += 0.05
	return [aim + back * d, aim]


## Where a point of the room lands on the glass, in design pixels, seen from `eye` looking at `to`.
func _project(eye: Vector3, to: Vector3, point: Vector3) -> Vector2:
	var basis := Basis.looking_at(to - eye, Vector3.UP)
	var local := basis.inverse() * (point - eye)
	var k := maxf(1e-4, -local.z) * tan(deg_to_rad(FOV * 0.5))
	return Vector2((local.x / k * 0.5 + 0.5) * _view.x, _view.y * 0.5 - local.y / k * _view.x * 0.5)


## A frame of the room.
func tick(delta: float) -> void:
	_clock += delta
	var ease := 1.0 - exp(-delta * EYE_EASE)
	_eye = _eye.lerp(_eye_goal, ease)
	_aim = _aim.lerp(_aim_goal, ease)
	if _camera != null:
		var sway := Vector3(sin(_clock * 0.23) * 0.02, sin(_clock * 0.31) * 0.012, 0.0)
		_camera.transform = Transform3D(Basis.looking_at(_aim - _eye, Vector3.UP), _eye + sway)
	for sp in _spins:
		(sp[0] as Node3D).rotate_y(float(sp[1]) * TAU * delta)
	for pu in _pulses:
		var t := fmod(_clock / float(pu[2]) + float(pu[3]), 1.0)
		var node: Node3D = pu[0]
		node.scale = Vector3(0.6 + 2.6 * t, 0.2, 0.6 + 2.6 * t)
		(pu[1] as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - t)
	for g in _glows + _live_glows:
		(g[0] as StandardMaterial3D).emission_energy_multiplier = float(g[1]) * (0.78 + 0.22 * sin(_clock * TAU / float(g[2]) + float(g[3])))
	for h in _hordes:
		var pips: Array = h[0]
		var from: Vector2 = h[1]
		var to: Vector2 = h[2]
		for k in range(pips.size()):
			var t := fmod(float(k) / float(pips.size()) + _clock * 0.045, 1.0)
			var at := from.lerp(to, t)
			var pip: Node3D = pips[k]
			pip.position = Vector3(at.x, 0.05 + 0.012 * absf(sin(_clock * 6.0 + k * 1.3)), at.y)
			pip.scale = Vector3.ONE * clampf(minf(t, 1.0 - t) * 9.0, 0.0, 1.0)
	if _bracket != null:
		_bracket.rotation.y = _clock * 0.5
	_tick_crew(delta)
	for t in _techs:
		(t as Tech).tick(delta)
