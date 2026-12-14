class_name MechView3D
extends SubViewport

## A player mech drawn in 3D for the skirmish screen. The model (art/models/<chassis>.glb,
## exported from Blender with materials named by role) is lit by the spriter's toon shader,
## framed by an orthographic camera at the sprites' angle (30 degrees down, turned 45 off
## head-on), then outlined in 2D. `texture` is a Texture2D the UnitView can draw like a sprite.
##
## One look, "clean": rendered at 160x192 with smooth shading, drawn at 1x, so it is
## sprite-sized on screen but twice the resolution and no pixel grid: real 3D against the
## 2D foes. (The "pixel" look, hard tone steps at 80x96, was an experiment of 16 September
## and went on the 22nd.) RIFTGATE_MECH3D=off draws placeholders instead.

const PIXEL_FRAME := Vector2i(80, 96)
const CLEAN_SCALE := 2
const PITCH := 30.0
const YAW_FRONT := 45.0     # front three-quarter: the codex hero angle
const YAW_REAR := 225.0     # rear three-quarter, kept for hero shots
const YAW_SKIRMISH := 155.0 # the old skirmish pose and the act tools': rear three-quarter facing the foes above, turned to the left (the claw side shows)
const YAW_FIELD := 0.0      # the skirmish on its floor (29 October): facing the foes, seen from behind by the floor's camera; `field.turn` turns each toward the middle
const FILL := 0.92
## How much of its frame a machine fills, by its class by mass (chassis `size`; Ryan, 5
## October: the machines' scale): the skirmish sets `size_k` from it, so the team stands in
## proportion, an assault machine filling its slot and a scout car well inside its own. The
## codex and the hangar frame every machine whole.
const SIZE_FILL := {"light": 0.7, "medium": 0.82, "heavy": 0.92, "assault": 1.0}

# The spriter's tones, so 3D and sprites share a palette (tools/spriter/spriter.py).
const RAMPS := {
	"steel": ["2b3038", "4a525e", "737d8a", "a3acb6"],
	"steel_dark": ["1f2329", "2b3038", "4a525e", "737d8a"],
	"rubber": ["16181c", "22262c", "35393f", "454a51"],
	"tread": ["16181c", "22262c", "35393f", "454a51"],
	"glass": ["1c6f8a", "2fa7c9", "6fe3ff", "c8f6ff"],
	"amber": ["7a5217", "a8741f", "e8a93a", "ffd27a"],
	"hot": ["7a2018", "b0342a", "e0473a", "ff8a6a"],
	"bore": ["0b0d10", "0b0d10", "14171c", "1f2329"],
	"white": ["8f8a7a", "a9a291", "d8d2c2", "f0ebdc"],
	"grille": ["1f2329", "2b3038", "4a525e", "737d8a"],
	"rivet": ["2b3038", "4a525e", "737d8a", "a3acb6"],
	"panel": ["2b3038", "4a525e", "737d8a", "a3acb6"],
}
# What the shader's surface pass needs to know about a material: which kind of thing it is.
const ROLE_INDEX := {
	"steel": 0, "rivet": 0, "panel": 0, "white": 0,
	"steel_dark": 1, "grille": 1, "bore": 1,
	"livery": 2,
	"glass": 3,
	"amber": 4,
	"hot": 5,
	"rubber": 6, "tread": 6,
}
# The maker's finish, for the shader's gloss lever: Kestrel gloss-coats, the wagon-builders barely.
const GLOSS := {"minerva": 0.35, "kestrel": 1.0, "wainwright_sutler": 0.15, "aphelion": 0.75, "arsenal": 0.5}
# The same finish on a textured (lowforge) model: roughness, metallic, specular (Ryan, 22
# September). Kestrel is chrome and shines like it, the signature; Minerva and the
# wagon-builders are strict matte; Aphelion's white has a pearl sheen (gloss without
# metal, so the white stays white); the Arsenal is black chrome, a dark mirror.
# Glossy makers' meshes also sit on this render layer, which only the sheen light lights.
const SHEEN_LAYER := 20
const FINISH := {"minerva": [0.92, 0.0, 0.2], "kestrel": [0.15, 1.0, 1.0], "wainwright_sutler": [0.96, 0.0, 0.15], "aphelion": [0.3, 0.3, 0.9], "arsenal": [0.2, 0.9, 1.0]}
const LIVERY := {
	# The livery tones, after the metals decided with the ally art (21 September; the
	# earlier red, bone, orange and yellow retired 22 September). Only untextured models
	# read these; lowforge models carry their maker's tiles.
	"minerva": ["1e2614", "35401f", "6b8047", "8fa668"],       # military green
	"kestrel": ["132148", "1c3270", "2d4fa8", "4a74d8"],       # cobalt
	"wainwright_sutler": ["3a2010", "5c3218", "85492a", "a8683f"],   # warm brown
	"aphelion": ["5a0c0c", "8c1414", "db1f1f", "f05a5a"],      # red on white
	"arsenal": ["2a2c30", "3f4247", "5c6169", "7f858e"],       # gunmetal
}

var texture: Texture2D
var mode: String = "clean"
var spin: bool = false            # turn slowly, for the codex
var sway: bool = false            # a slow idle: a breath of yaw and a bob, for the skirmish
var sway_phase: float = 0.0
var sway_bob: float = 0.35        # model units of vertical drift; a flyer hovers, a tank does not
var sway_yaw: float = 0.035       # radians of yaw drift
var sway_pitch: float = 0.0       # radians of pitch drift
var balance: HoverBalance = null  # a hovercraft's idle in place of the bob and pitch: it balances on its cushion as the currents shift it (Ryan, 5 October); sway_bob scales its heave
var _t := 0.0
var yaw: float = YAW_FRONT
var pitch: float = PITCH          # camera tilt down; the map tokens look steeper (tools/map_tokens.gd)
var token: bool = false           # a 24 px map token: no detail parts, no surface pass, lit from the viewer's side
var hide_detail: bool = true      # in token mode: drop ".detail" parts (a structure sprite keeps them)
var paint: Dictionary = {}        # optional repaint: {"primary": Color, "secondary": Color} over the maker's livery and bone plating
var frame_override: Vector2i = Vector2i.ZERO
var size_k: float = 1.0           # the share of FILL the model takes (SIZE_FILL); set before it is in the tree
## The skirmish's floor (29 October, the field), set by make_on_floor: the machine is drawn as
## the floor's own camera sees it standing on its hex, through a window of that camera's view,
## rather than framed alone at the sprites' angle. focal (design px) and height (hexes) are the
## camera's, level, its centre `principal` (design px) on the horizon; `at` the hex's centre on
## the floor (x across, y deep, in hexes); `window` the view's rect on the screen (design px);
## `fill` the machine's size in hexes; `lift` how far off the floor it flies; `turn` the degrees
## it turns from facing the foes, positive to its left.
var field: Dictionary = {}
const SPIN_SPEED := 0.7           # radians per second
## A model flown by its caller (the White Rhino's Enforcer across the skirmish's field): set
## `steered` and the turntable takes `steer_deg` each frame, x its nose up, y its heading (the
## turntable's yaw) and z its bank, in place of the spin and the sway. Framed as a spinning model
## is (`spin` at make), so it fits the frame at every heading.
var steered := false
var steer_deg := Vector3.ZERO
## Forms a screen keys from code, never from a status (the White Rhino's drone_out: its Enforcer
## out of the bay): name -> held. hold_statuses leaves these as keyed (key_form).
var keyed_forms: Dictionary = {}

# The model's tags (tools/lowforge/bl_low.py): `joint_<name>` is a pivot with the limb's
# parts under it, `hp_<n>` is a weapon socket with its stock part under it. Both come
# through the glTF as plain Node3Ds by name. The rig reads them and the model's sidecar
# (art/models/<id>.rig.json) and plays the idle acts and the strikes (MechRig).
var rig := MechRig.new()
var joints: Dictionary = {}       # "shoulder_l" -> Node3D (the rig's)
var hardpoints: Dictionary = {}   # 1 -> Node3D (the rig's)
var _aim_rest: Dictionary = {}    # 1 -> the degrees its gun points to the machine's left as built (aim_rest)
var fx_nodes: Dictionary = {}     # a fixed weapon -> the fx_<component> node at its business end (its sidecar's `fx`), riding its joint
var plan: Array = []              # what the pins wear instead of their built parts (plan_for's rows), applied in _setup
var wears_stock := true           # whether the model's own stock parts are its machine's kit (false on a borrowed model)
var _burns: Array = []            # the burn weapons' fire hung over their classes (wear_burns), each node carrying its component's id
var _flares: Array = []           # [node, component, look]: each weapon's muzzle flares on its class (wear_flares)
var pivots := false               # aims by turning its whole body (a hover or a flyer): the skirmish sets it; a model may say so too (its sidecar's `pivots`)
const FLARE_SHADER := preload("res://game/ui/flare.gdshader")
const HIT_SHADER := preload("res://game/ui/hit_flash.gdshader")
const PLUME_SHADER := preload("res://game/ui/plume.gdshader")
## RIFTGATE_PLUME=off draws a booster's exhaust as it was, its halo's ring in place of the plume
## (a trial, 3 November), to compare.
static var PLUMES := OS.get_environment("RIFTGATE_PLUME") != "off"
var _plumes: Array = []               # [plume material, the lit material it burns with, that material's light at rest]
var _launches: Dictionary = {}        # a fixed weapon -> its launches, each a flight's row (launches_of): what it fires out of the machine
var _flights: Array = []              # {row, t: seconds since it left, negative while it waits}: launches in the air
const HIT_PEAK := 0.8        # a blow on the hull lays heat's colour this thick over it at the top (hit),
const HIT_UP := 0.04         # in this many seconds,
const HIT_HOLD := 0.08       # held this long,
const HIT_DOWN := 0.3        # and gone over this long
const OUTLINE_LOST := 0.35   # a machine lost keeps this much of its outline (lose)
const LAND := 1.1            # seconds a lost flyer or hover with no death of its own takes to come down onto the floor (lose)
const DROP_FULL := 0.33      # field units (hexes): a lost machine falling this far or further falls the whole way to its death's landing, as a flyer does; a shorter fall (a hover's) the share of that time its height asks under the same pull, at its end, so it lands as hard (lose)
const LAUNCH_LIGHT := 14.0   # a launch's lit parts burn this many rests over its own the whole way out, unless its row names its own (launch)
var _land_t := -1.0          # seconds into a lost machine coming down; negative when not
var _land_at := -1.0         # seconds from the kill to its death's landing, the stage meeting the floor as its pose does (lose); negative for a slump, on LAND's clock
var _land_from := 0.0        # where the stage starts down from then: its lift, its lowest point's gap off its own floor taken in
var _land_drop := 0.0        # the seconds its fall takes, ending as its pose lands (DROP_FULL)
var _sway_k := 1.0           # how much of its idle drift a machine keeps: none once a lost one has landed
var _hit_mat: ShaderMaterial          # the flash laid over the hull as a blow lands (hit)
var _hit_t := -1.0                    # seconds into it; negative when none
var _hit_k := 1.0                     # its strength, a blow the armour turned at half
var _outline_mat: ShaderMaterial      # the 2D outline pass, dimmed when the machine is lost
var _lose_t := -1.0                   # seconds into the outline dimming as it is lost; negative when not
var model_id: String = ""         # the glTF drawn: the chassis, or the fallback when it has no model

var _inner: SubViewport
var _camera: Camera3D
var _model: Node3D
var _pivot: Node3D = null   # the model's turntable, at its bounds' centre
var _stage: Node3D = null   # where the pivot stands: the world's origin, or on the floor its hex at the floor's scale
var _field_scale := 1.0     # on the floor: hexes a model unit


## The sky a chrome finish mirrors: the nineties chrome map, pale blue overhead running
## down to a white horizon, cool dark ground below, both gradients wide and soft so that
## neighbouring flat facets (one reflection sample each under the orthographic camera)
## shade continuously instead of snapping between sky and ground as the model turns
## (Ryan, 22 September: "random faces glitching"). Never drawn; the background stays
## transparent.
static func chrome_sky() -> Sky:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("6e9bd6")   # a real blue overhead: the top facets go light blue, not white
	mat.sky_horizon_color = Color("ffffff")
	mat.sky_curve = 0.3   # the white hugs the horizon as a band; chrome reads by the band against the blue
	mat.sky_energy_multiplier = 1.25
	mat.ground_horizon_color = Color("7d8894")   # cool below, so dark parts stay steel, not bronze
	mat.ground_bottom_color = Color("0b0d10")
	mat.ground_curve = 0.35
	mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	return sky


## The sheen: a light that rides with the camera, from a little above it, so a glossy
## facet facing the viewer carries a highlight at every pose. The sun's highlight only
## lands when a facet's normal bisects sun and camera, which the spin passes through near
## north-south and the map's and skirmish's three-quarter pose never does (Ryan, 22
## September). Its cull mask keeps it off the matte makers; chrome shows no diffuse, so
## on Kestrel and the Arsenal it is pure highlight. A child of the camera.
const SHEEN := 3.6            # hot on purpose: on a phone an effect has to be exaggerated to be obvious (Ryan, 22 September)
const SHEEN_SKIRMISH := 5.4   # the skirmish's rear pose shows fewer facets to the light; hotter to match the codex (Ryan)


static func sheen_light(energy: float = SHEEN) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = "Sheen"
	l.light_energy = energy
	l.light_specular = 1.0
	l.shadow_enabled = false
	l.light_cull_mask = 1 << (SHEEN_LAYER - 1)
	l.rotation_degrees = Vector3(-50.0, 0.0, 0.0)   # from well above the camera, so the spine's upper strakes catch it at the skirmish's rear pose too
	return l


## When both its views render (SubViewport's update modes): the battle map's portraits render
## their first two frames and hold them as stills (BattleMapView.portrait_of).
func set_update(mode: int) -> void:
	render_target_update_mode = mode
	if _inner != null:
		_inner.render_target_update_mode = mode


## How hot this view's sheen is; the skirmish asks for more than the codex.
func set_sheen(energy: float) -> void:
	var l := _camera.get_node_or_null("Sheen")
	if l is DirectionalLight3D:
		(l as DirectionalLight3D).light_energy = energy


## Whether a model's file is in the game, asked of the resource loader once a model. The map
## asks it of every cache twice a frame, and on the phone each ask is a lookup in the package
## (3 December: the caches cost the battle map more than its whole move range).
static var _has_model := {}

static func has_model(chassis_id: String) -> bool:
	if not _has_model.has(chassis_id):
		_has_model[chassis_id] = ResourceLoader.exists("res://art/models/%s.glb" % chassis_id)
	return _has_model[chassis_id]


## Four toon tones from one colour, the way the maker ramps are built: two darker, the
## colour itself, one lighter.
static func ramp_for(c: Color) -> Array:
	return [c.darkened(0.55).to_html(false), c.darkened(0.3).to_html(false), c.to_html(false), c.lightened(0.3).to_html(false)]


## Which glTF a chassis draws: its own, else the fallback named, else the stand-in (below).
## RIFTGATE_MECH3D_MODEL=<id> shows another exported file in every slot instead, for previewing
## a model without installing it.
static func model_for(chassis_id: String, fallback: String = "") -> String:
	var over := OS.get_environment("RIFTGATE_MECH3D_MODEL")
	if not over.is_empty() and has_model(over):
		return over
	if has_model(chassis_id):
		return chassis_id
	return fallback if not fallback.is_empty() else stand_in()


## The model a chassis without one of its own borrows: the first chassis in content's order that
## has one, so the default comes from content and a renamed id renames it (CLAUDE.md's rule).
static var _stand_in := ""

static func stand_in() -> String:
	if _stand_in.is_empty():
		for id in ContentDB.load_default().chassis.keys():
			if has_model(str(id)):
				_stand_in = str(id)
				break
	return _stand_in


## What a node name in the model means: ["joint", "shoulder_l"], ["hp", 1], or [] for a part
## (MechRig.parse_tag; kept here for the tools that read it).
static func parse_tag(node_name: String) -> Array:
	return MechRig.parse_tag(node_name)


## Which look the screens use: "clean" by default, RIFTGATE_MECH3D=off for the 2D sprites. A
## headless run (the tests) draws the placeholders unless RIFTGATE_MECH3D=clean asks for the models,
## so a test can measure a machine as the floor draws it (test_skirmish_field's band over the row).
static func look_setting() -> String:
	var env := OS.get_environment("RIFTGATE_MECH3D")
	if env == "off" or (env != "clean" and DisplayServer.get_name() == "headless"):
		return ""
	return "clean"


## Build a view of a chassis in one of the two looks. Falls back to the given chassis when
## the wanted one has no model, so a screen can show one model in every slot (none given, the
## stand-in).
static func make(chassis_id: String, maker: String, look: String, fallback: String = "", yaw_deg: float = YAW_REAR, frame: Vector2i = Vector2i.ZERO, spinning: bool = false, paint_arg: Dictionary = {}, plan_arg: Array = []) -> MechView3D:
	var v := MechView3D.new()
	v.mode = look
	v.yaw = yaw_deg
	v.frame_override = frame
	v.spin = spinning
	v.paint = paint_arg
	var id := model_for(chassis_id, fallback)
	v.model_id = id
	v.plan = plan_arg if id == chassis_id else []   # a borrowed model never wears another machine's kit
	v.wears_stock = id == chassis_id
	v._setup(id, maker)
	return v


## A machine standing on the skirmish's floor, drawn by the floor's camera (`field`, above).
static func make_on_floor(chassis_id: String, maker: String, look: String, field_arg: Dictionary, paint_arg: Dictionary = {}, plan_arg: Array = []) -> MechView3D:
	var v := MechView3D.new()
	v.mode = look
	v.yaw = YAW_FIELD + float(field_arg.get("turn", 0.0))
	v.field = field_arg
	v.paint = paint_arg
	var id := model_for(chassis_id, "")
	v.model_id = id
	v.plan = plan_arg if id == chassis_id else []
	v.wears_stock = id == chassis_id
	v._setup(id, maker)
	return v


## The silhouette classes (decided 29 September; ContentDB.SHAPES is the list): a fitted
## component wears its class at the pin, in its own maker's metal, from
## art/models/shapes/<shape>_<maker>.glb; a class's variant the same way.
static func shape_model(shape: String, maker: String) -> String:
	return "shapes/%s_%s" % [shape, maker]


## How a class sits at a mount, [shape, scale, sink]: the variant, the scale on the pin's own and
## how far back along the pin's line it sits (in the pin's units) that the model's sidecar
## declares for it there (lowforge's `fits`; Ryan, 2 November: "Hardpoint just needs to declare
## shape (if offered) and scaling"; 11 November, of the Polar Bear's ports: its guns "start
## deeper", a round rack flush), else the class itself at the pin's scale and at the pin. A round
## port takes a round launcher (the variant rack_round) and a dish small enough to pass its bore.
static func fit_of(model_name: String, n: int, shape: String) -> Array:
	return fit_in(MechRig.load_sidecar(model_name) if not model_name.is_empty() else {}, n, shape)


## The same from a sidecar already read.
static func fit_in(side: Dictionary, n: int, shape: String) -> Array:
	var fits = side.get("fits", {})
	var pin = fits.get("hp_%d" % n, {}) if fits is Dictionary else {}
	var how = pin.get(shape, {}) if pin is Dictionary else {}
	if not (how is Dictionary):
		return [shape, 1.0, 0.0]
	var variant := str(how.get("shape", shape))
	return [shape if variant.is_empty() else variant, maxf(0.01, float(how.get("scale", 1.0))), float(how.get("sink", 0.0))]


## Where a class hung on a pin stands for its fit's sink: back along the pin's line, which the
## glTF carries as the pin's +z (lowforge builds a pin's line along its +y).
static func sink_offset(sink: float) -> Vector3:
	return Vector3(0.0, 0.0, sink)


## What a machine's mounts must change to show its fitted die instead of a stock loadout
## (the rule, 30 September): the model's pins are gun mounts, hp_1 onward, and the die's
## shaped components (a weapon, or anything else that looks like one) take them in the die's
## order; a component with no shape (armour, a vent) takes a die entry and no mount. One row
## [k, component, shape, maker] per mount whose component is not the one the stock loadout put
## there, with an empty component for a mount left bare (the stock part hides and nothing
## replaces it). Empty when the die is the stock kit.
static func mount_plan(die: Die, stock: Array, db: ContentDB) -> Array:
	var stock_mounts: Array = []
	for cid in stock:
		if _shaped(str(cid), db):
			stock_mounts.append(str(cid))
	return pins_plan(die, stock_mounts, db)


## The same against what each pin was built carrying, in pin order ("" a bare mount;
## pin_record): a pin whose built part is another component wears the fitted one's class
## shape, and a pin the die leaves without one is bared. So a stock that has moved on since
## the model was built shows its own class shapes, never the parts of the old one (Ryan's go,
## 28 October), and a model that numbers a bare mount among its guns still mounts the die in
## the die's order.
static func pins_plan(die: Die, pins: Array, db: ContentDB, fold: int = 0) -> Array:
	var out: Array = []
	if die == null:
		return out
	var fitted: Array = []
	if fold > 0:
		# A folded die (the Clydesdale's batteries): each battery's shaped components take its own
		# mounts in order, hp_1 on for the first and the next `fold` for the second, so a piece that
		# shows nowhere leaves its own battery's last mount bare, never another battery's gun on it.
		var batteries: Array = [[], []]
		var k := 0
		for f in die.faces:
			if f.fixed:
				continue
			if k < 2 * fold and not f.component.is_empty() and _shaped(f.component, db):
				(batteries[0 if k < fold else 1] as Array).append(f.component)
			k += 1
		for battery in batteries:
			for j in range(fold):
				fitted.append(str(battery[j]) if j < (battery as Array).size() else "")
	else:
		for f in die.faces:
			if f.fixed or f.component.is_empty():
				continue
			if _shaped(f.component, db):
				fitted.append(f.component)
	for k in range(maxi(fitted.size(), pins.size())):
		var want := str(fitted[k]) if k < fitted.size() else ""
		var have := str(pins[k]) if k < pins.size() else ""
		if want == have:
			continue
		if want.is_empty():
			out.append([k + 1, "", "", ""])
		else:
			var c: Dictionary = db.components.get(want, {})
			out.append([k + 1, want, str(c.get("shape", "")), str(c.get("maker", ""))])
	return out


## Whether a component takes a mount: it has a shape other than none.
static func _shaped(cid: String, db: ContentDB) -> bool:
	var shape := str(db.components.get(cid, {}).get("shape", ContentDB.SHAPE_NONE))
	return not shape.is_empty() and shape != ContentDB.SHAPE_NONE


## What each of a model's pins was built carrying, hp_1 first: a component's id, or "" for a
## bare mount (lowforge's `carries`, the sidecar's `pins`). Null when its sidecar names none.
static func pin_record(model_id: String) -> Variant:
	var pins = MechRig.load_sidecar(model_id).get("pins", null)
	if not (pins is Dictionary):
		return null
	var out: Array = []
	for key in pins.keys():
		var tag := MechRig.parse_tag(str(key))
		if tag.is_empty() or str(tag[0]) != "hp":
			continue
		var n := int(tag[1])
		while out.size() < n:
			out.append("")
		out[n - 1] = "" if pins[key] == null else str(pins[key])
	return out


## The model's mounts that show nothing, stock or fitted, by number (1 -> true): lowforge's
## b.pin(hidden=True), the sidecar's `hidden_pins`. The Cottonmouth's guns sit inside its drum
## (Ryan, 19 October: "the guns mounted (invisibly) inside"), so its die is mounted and recorded
## as any machine's and nothing is hung on those pins (wear, mount). Empty for most models.
static func hidden_pins(model_id: String) -> Dictionary:
	var out := {}
	if model_id.is_empty():
		return out
	var hidden = MechRig.load_sidecar(model_id).get("hidden_pins", [])
	if not (hidden is Array):
		return out
	for key in hidden:
		var tag := MechRig.parse_tag(str(key))
		if tag.size() == 2 and str(tag[0]) == "hp":
			out[int(tag[1])] = true
	return out


## The plan for a unit: against what its model's pins were built carrying, or, for a model
## whose sidecar names none, its chassis's stock loadout in content.
static func plan_for(u: Unit, db: ContentDB) -> Array:
	if u == null or db == null:
		return []
	var pins = pin_record(u.chassis_id)
	if pins != null:
		return pins_plan(u.die, pins, db, Effects.folds_die(u))
	var stock: Array = db.chassis.get(u.chassis_id, {}).get("loadout", [])
	return mount_plan(u.die, stock, db)


## A plan from a debug spec, "1:enfilade_beam,4:halo_projector" (RIFTGATE_FIT in tools/hero_shot.gd):
## the pin's number and the component to hang there, or "1:" to empty a socket.
static func plan_from_spec(spec: String, db: ContentDB) -> Array:
	var out: Array = []
	for item in spec.split(",", false):
		var parts := item.strip_edges().split(":")
		if parts.size() != 2 or not parts[0].is_valid_int():
			continue
		var cid := parts[1].strip_edges()
		if cid.is_empty():
			out.append([int(parts[0]), "", "", ""])
		elif db.components.has(cid) and _shaped(cid, db):
			var c: Dictionary = db.components[cid]
			out.append([int(parts[0]), cid, str(c.get("shape", "")), str(c.get("maker", ""))])
	return out


## Hold what each status the machine carries holds on its model, and let it go when it does not:
## a form of the same name (the Polar Bear's Sealed: its guns sink and its ports shut) and a spin
## (the Cassowary's Spun Up: its capacitor turns). A borrowed model holds nothing.
func hold_statuses(u: Unit) -> void:
	if u == null or rig == null or model_id != u.chassis_id:
		return
	for name in rig.forms.keys():
		rig.set_form(str(name), bool(keyed_forms[name]) if keyed_forms.has(name) else MechRig.holds_form(u, str(name)))
	for status in rig.held_spins.keys():
		if rig.hold_spin(str(status), Effects.has(u, str(status))) and is_inside_tree():
			set_process(true)


## The 2D outline's width in design pixels (CLEAN_SCALE's 2 by default): thinner for a model drawn
## small, the White Rhino's flying Enforcer, whose booms and fans a 2-pixel line swallows.
func set_outline(width_px: float) -> void:
	if _outline_mat != null:
		_outline_mat.set_shader_parameter("width", width_px * density)


## Hold a form from code rather than from a status (keyed_forms): the White Rhino's drone_out as
## its Enforcer launches (the bay's halves slide, the lift rises, the docked drone drops out of
## sight as the flying one takes over) and docks (the same played back). True where the model
## has the form.
func key_form(name: String, on: bool) -> bool:
	keyed_forms[name] = on
	if rig == null or not rig.forms.has(name):
		return false
	rig.set_form(name, on)
	if is_inside_tree():
		set_process(true)
	return true


## Where a part's tip is on the screen, in the view's own pixels (muzzle_px's): the middle of its
## mesh's bounds at its frontmost face (the model faces -z), as the part stands now, so a part riding a
## turret follows it. The White Rhino's prong cores, where its field's two beams leave it. Null where
## the model has no such part.
var _tips: Dictionary = {}   # part name -> [MeshInstance3D, its tip in its mesh's space], found once

func part_tip_px(name: String):
	if _camera == null or not is_inside_tree() or _model == null:
		return null
	if not _tips.has(name):
		var found = _model.find_child(name, true, false)
		if found is MeshInstance3D and (found as MeshInstance3D).mesh != null:
			var box := (found as MeshInstance3D).mesh.get_aabb()
			_tips[name] = [found, Vector3(box.get_center().x, box.get_center().y, box.position.z)]
		else:
			_tips[name] = []
	var t: Array = _tips[name]
	if t.is_empty() or not is_instance_valid(t[0]):
		return null
	return _camera.unproject_position((t[0] as MeshInstance3D).global_transform * (t[1] as Vector3)) / density


## A status this machine lays leaving it (its sidecar's `emitters`; Ryan, 2 December, of the
## Echidna: "is there a way to actually incorporate the spines into when it applies Sonic Needle"):
## the next part it leaves from flares (MechRig.emit), and where that part's tip is on the screen
## comes back, in the view's own pixels (part_tip_px), for the status's flight; null where the model
## names no part for it, or the machine is lost.
func emit(sid: String):
	if rig == null or not is_inside_tree():
		return null
	var part := rig.emit(sid)
	if part.is_empty():
		return null
	set_process(true)
	return part_tip_px(part)


## Every part a status leaves from flaring at once (the Echidna's whole bristle as its needles' bolt
## fires): where each tip is on the screen, as emit gives one; empty where the model names none.
func emit_all(sid: String) -> Array:
	var out: Array = []
	if rig == null or not is_inside_tree():
		return out
	for part in rig.emit_all(sid):
		var px = part_tip_px(part)
		if px is Vector2:
			out.append(px)
	if not out.is_empty():
		set_process(true)
	return out


## Where a joint rests on its parent as the parent stands now, on the screen in the view's own
## pixels (muzzle_px's): the White Rhino's Enforcer's seat on its lift, the place the flying drone
## leaves the bay from and lands on, whether the seat itself has dropped out of sight or not. The
## drawing's middle where the model has no such joint.
func seat_px(name: String) -> Vector2:
	var at = _seat_point(name, Vector3.ZERO)
	if at == null or _camera == null or not is_inside_tree():
		return _model_rect.get_center() / density
	return _camera.unproject_position(at) / density


## Design pixels a model unit spans across the screen where that joint rests (seat_px): the size a
## part riding the joint is drawn at, so the flying Enforcer is drawn as big as its docked self.
## Nought where the model has no such joint.
func seat_unit_px(name: String) -> float:
	var at = _seat_point(name, Vector3.ZERO)
	var side = _seat_point(name, Vector3.RIGHT)
	if at == null or side == null or _camera == null or not is_inside_tree():
		return 0.0
	return _camera.unproject_position(side).distance_to(_camera.unproject_position(at)) / density


## A point in a joint's rest frame on its parent, in the world (seat_px), or null.
func _seat_point(name: String, local: Vector3):
	var j = rig.joints.get(name) if rig != null else null
	if j == null or not is_instance_valid(j) or not (j.get_parent() is Node3D):
		return null
	return (j.get_parent() as Node3D).global_transform * (rig.rest_position(name) + local)


## Design pixels a model unit spans in this view (its camera's framing at make): the flying
## Enforcer's scale beside its docked self's (seat_unit_px). A floor view's camera is the floor's,
## so nought there.
func unit_px() -> float:
	if _camera == null or not field.is_empty() or _camera.size <= 0.0:
		return 0.0
	return float(size.y) / density / _camera.size


## Show its machine's numbers on the model's count displays (the Cassowary's capacitor, a cell a
## counted shot: MechRig.show_counts), as count_values reads them. A borrowed model shows none.
func show_counts(ms: Skirmish.MechState) -> void:
	if ms == null or rig == null or model_id != ms.unit.chassis_id:
		return
	if rig.show_counts(count_values(ms)) and is_inside_tree():
		set_process(true)


## Show its machine's heat on the model's heat glow (the Puffin's shield-lit parts, 20 November:
## MechRig.show_heat): its heat over its maximum, past one while it overheats. A borrowed model
## shows none.
func show_heat(ms: Skirmish.MechState) -> void:
	if ms == null or rig == null or model_id != ms.unit.chassis_id:
		return
	if rig.show_heat(float(ms.heat) / float(maxi(1, ms.heat_max))) and is_inside_tree():
		set_process(true)


## The numbers a count display may show (MechRig.COUNT_SOURCES), for one machine in a fight:
## `sustained_recoil` its stacks (the Cassowary's capacitor, a cell lit a stack, five lit when its
## next hit doubles), `ammo` its magazine's rounds (the Musk Ox's).
static func count_values(ms: Skirmish.MechState) -> Dictionary:
	return {"sustained_recoil": Effects.stacks_of(ms.unit, "sustained_recoil"), "ammo": ms.ammo}


## Wear the plan: each row hangs its class shape on its pin, or bares the socket; then a burn
## weapon's fire over its class, wearing the halo, and every weapon's muzzle flares on its class.
func _apply_plan() -> void:
	wear(hardpoints, plan, mode, paint, token, hide_detail, model_id)
	var db := ContentDB.load_default()
	_burns = wear_burns(hardpoints, burn_rows(model_id, plan, db, wears_stock), mode, paint, token)
	for part in _burns:
		rig.wear_hot(part)
	_flares = [] if token else wear_flares(hardpoints, flare_rows(model_id, plan, db, wears_stock), db)
	if not token and wears_stock:
		_flares += wear_fx_flares(fx_nodes, MechRig.load_sidecar(model_id).get("fx", {}), db)


## Whether a component burns: its entry's keywords hold "ablate" (content says, never an id).
static func burning(cid: String, db: ContentDB) -> bool:
	var face = db.components.get(cid, {}).get("face", {})
	var words = face.get("keywords", []) if face is Dictionary else []
	return words is Array and (words as Array).has("ablate")


## A burn weapon's fire (Ryan, 31 October: "every burn-causing weapon", "on the actual swappable
## classes, not on the model"): the shaped rows whose component burns and whose class has a fire
## built (art/models/shapes/burn_<class>.glb).
static func burn_rows(model_name: String, rows: Array, db: ContentDB, stock_too: bool = true) -> Array:
	var out: Array = []
	for row in shaped_rows(model_name, rows, db, stock_too):
		if burning(str(row[1]), db) and has_model("shapes/burn_%s" % str(row[3])):
			out.append(row)
	return out


## Every mount that shows a class and carries a component, as [pin, component, class, shape,
## scale, sink]: a swapped row's class, or the stock part's, which lowforge built as its class (the
## sidecar's `stock_shapes`), with the shape, scale and sink the mount wears it in (fit_of: a
## variant, or the class itself).
static func shaped_rows(model_name: String, rows: Array, db: ContentDB, stock_too: bool = true) -> Array:
	var out: Array = []
	var hidden := hidden_pins(model_name)   # a hidden mount shows no class, so it wears no flare and no fire (Ryan, 2 November: "I'd rather suppress them to avoid any clipping or effects bleed through the drum")
	var swapped := {}
	for row in rows:
		if row.size() >= 4:
			swapped[int(row[0])] = row
	var stock = pin_record(model_name) if stock_too else null
	var side := MechRig.load_sidecar(model_name) if not model_name.is_empty() else {}
	var shapes = side.get("stock_shapes", {})
	var count := maxi(stock.size() if stock is Array else 0, 0)
	for n in swapped.keys():
		count = maxi(count, int(n))
	for n in range(1, count + 1):
		var cid := ""
		var shape := ""
		if swapped.has(n):
			cid = str(swapped[n][1])
			shape = str(swapped[n][2])
		elif stock is Array and n <= (stock as Array).size() and shapes is Dictionary:
			cid = str(stock[n - 1])
			shape = str((shapes as Dictionary).get("hp_%d" % n, ""))
		if cid.is_empty() or shape.is_empty() or hidden.has(n):
			continue
		var fit := fit_in(side, n, shape)
		out.append([n, cid, shape, str(fit[0]), float(fit[1]), float(fit[2])])
	return out


## Every mount that shows a gun and where its muzzle flares bloom, as [pin, component, class,
## places]: its class's places, swapped or stock (shaped_rows), at the scale the mount wears it;
## a stock gun is its class too (Ryan, 11 November: no stock gun is built by hand).
static func flare_rows(model_name: String, rows: Array, db: ContentDB, stock_too: bool = true) -> Array:
	var out: Array = []
	for row in shaped_rows(model_name, rows, db, stock_too):
		var places: Array = []
		for p in MuzzleFlare.places(str(row[3])):   # the shape the mount wears, at its scale and its depth there
			places.append([(p[0] as Vector3) * float(row[4]) + sink_offset(float(row[5])), float(p[1]) * float(row[4])])
		out.append([int(row[0]), str(row[1]), str(row[2]), places])
	return out


## Each booster's plume along its thrust (its sidecar's `plumes`, lowforge's plume(); Ryan, 31
## October, of the Stingray's exhaust: "can it be directional?"): a flame out of the plume node's
## mouth (plume.gdshader), lit with the part it burns with. [material, lit material, its rest] each.
static func setup_plumes(model: Node, side: Dictionary, r: MechRig, ceiling := 0.48) -> Array:
	var out: Array = []
	for pl in side.get("plumes", []):
		var node := model.find_child(str(pl.get("node", "")), true, false)
		var lit: Array = r._lit_materials(str(pl.get("part", ""))) if r != null else []
		if not (node is Node3D) or lit.is_empty():
			continue
		var reach := float(pl.get("reach", 20.0))
		var breadth := float(pl.get("breadth", 8.0))
		var mi := MeshInstance3D.new()
		mi.name = "plume"
		mi.mesh = QuadMesh.new()
		mi.custom_aabb = AABB(Vector3(-breadth, -breadth, -reach - 2.0), Vector3(breadth * 2.0, breadth * 2.0, reach + 3.0))   # down its -z, as the shader runs it
		var mat := ShaderMaterial.new()
		mat.shader = PLUME_SHADER
		mat.set_shader_parameter("reach", reach)
		mat.set_shader_parameter("breadth", breadth)
		mat.set_shader_parameter("ceiling", ceiling)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("halo", true)   # no trace, no hull flash, no halo of its own
		mi.set_meta("plume", true)   # and no part of the frame
		(node as Node3D).add_child(mi)
		var m: StandardMaterial3D = lit[0]
		out.append([mat, m, MechRig._rest_of(m)])
		mat.set_shader_parameter("strength", plume_k(m.emission_energy_multiplier, MechRig._rest_of(m)))
	return out


## A plume's strength from its booster's light now against its rest: gone at rest (Ryan, 3
## November: "It needs to dissapear when idle"), full as the booster burns at eight rests over its
## own (a surge, a run at full speed).
static func plume_k(light: float, rest: float) -> float:
	if rest <= 0.0:
		return 0.0
	var top := MechRig.light(8.0)
	return clampf((light / rest - 1.0) / maxf(0.01, top - 1.0), 0.0, 1.0)


## The parts made of light a sidecar names (`beams`: the Macaque's blades and kites of light),
## hidden as a model loads, before it is measured, framed or welded, so no frame and no fit takes in a
## light that is out; the rig shows each while a glow lights it (MechRig._setup_beams).
static func hide_beams(model: Node, side: Dictionary) -> void:
	var named = side.get("beams", [])
	if not (named is Array) or (named as Array).is_empty() or model == null:
		return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for part in named:
			if MechRig.labelled(str(mi.name), str(part)):
				(mi as Node3D).visible = false


## What each fixed weapon fires out of the machine (lowforge's launch(): the Lammergeier's drones,
## the Swallowtail's flares, the Musk Ox's rockets, shell and casing), by its sidecar's `launches`:
## a flight's row each (flight_at), the node hidden until it flies (launch). Hidden before a weld,
## so its parts stay its own.
static func launches_of(model: Node, side: Dictionary) -> Dictionary:
	var out := {}
	var ls = side.get("launches", {})
	if not (ls is Dictionary) or model == null:
		return out
	for cid in (ls as Dictionary).keys():
		var rows: Array = []
		for l in ls[cid]:
			if not (l is Dictionary):
				continue
			var n := model.find_child(str(l.get("node", "")), true, false) as Node3D
			if n == null:
				continue
			n.visible = false
			var row := flight_row(n, l)
			if l.has("lands"):
				row["lands"] = model.find_child(str(l["lands"]), true, false) as Node3D
			rows.append(row)
		out[str(cid)] = rows
	return out


## A launch's flight, from its sidecar row (lowforge's launch()): the node and its transform at
## rest, the seconds it waits after the firing and flies, how far along its line it goes and how
## it gathers there (`ease`: "in" gathering speed, a drone or a rocket; "out" slowing, a lobbed
## round; "line" at one speed, a shell), how far gravity pulls it down by the flight's end
## (`drop`), the degrees it turns end over end (`spin`), the seconds it hangs where the flight
## ends and how far it sinks meanwhile (`hang`, `sink`: a flare under its chute), the last seconds
## its light dies over (`fade`), and the light it burns at (`light`). A row that `lands` somewhere
## (the node it lands in, set by launches_of) takes its line at the moment it leaves, from where it
## is to where that node is then, so the Musk Ox's casing finds the forge mouth however the gun has
## turned (_fly).
static func flight_row(node: Node3D, l: Dictionary) -> Dictionary:
	return {
		"node": node, "rest": node.transform if node != null else Transform3D.IDENTITY,
		"delay": float(l.get("delay", 0.0)), "seconds": maxf(0.05, float(l.get("seconds", 0.6))),
		"reach": float(l.get("reach", 100.0)), "ease": str(l.get("ease", "in")),
		"drop": float(l.get("drop", 0.0)), "spin": float(l.get("spin", 0.0)),
		"hang": maxf(0.0, float(l.get("hang", 0.0))), "sink": float(l.get("sink", 0.0)),
		"fade": maxf(0.0, float(l.get("fade", 0.0))), "light": float(l.get("light", LAUNCH_LIGHT)),
		"lands": null,
	}


## How long a launch is out: its flight and its hang.
static func flight_span(row: Dictionary) -> float:
	return float(row["seconds"]) + float(row["hang"])


## The way a launch goes and how far, in its parent's frame: its own line (lowforge's +y, its -z
## here) its reach long.
static func flight_line(row: Dictionary) -> Vector3:
	var rest: Transform3D = row["rest"]
	return -rest.basis.z.normalized() * float(row["reach"])


## Where a launch is `t` seconds after it left, in its parent's frame as it was when it left: carried
## along `line` (flight_line, or the way to where it lands) by its ease, pulled `drop` along `down`
## (the world's down in that frame, one unit long) by the square of the flight's share, turned
## `spin` degrees about its own x; then held where the flight ended while it hangs, sinking `sink`.
static func flight_at(row: Dictionary, t: float, down: Vector3, line: Vector3) -> Transform3D:
	var rest: Transform3D = row["rest"]
	var u := clampf(t / float(row["seconds"]), 0.0, 1.0)
	var e := u * u
	match str(row["ease"]):
		"out":
			e = u * (2.0 - u)
		"line":
			e = u
	var p := rest.origin + line * e + down * float(row["drop"]) * u * u
	var hang := float(row["hang"])
	if hang > 0.0 and t > float(row["seconds"]):
		p += down * float(row["sink"]) * clampf((t - float(row["seconds"])) / hang, 0.0, 1.0)
	var basis := rest.basis
	if float(row["spin"]) != 0.0:
		basis = basis * Basis(Vector3.RIGHT, deg_to_rad(float(row["spin"]) * u))
	return Transform3D(basis, p)


## The light a launch burns at `t` seconds after it left, in rests over its own: its row's the whole
## way, dying to nothing over its last `fade` seconds.
static func flight_light(row: Dictionary, t: float) -> float:
	var fade := float(row["fade"])
	var left := flight_span(row) - t
	if fade > 0.0 and left < fade:
		return float(row["light"]) * clampf(left / fade, 0.0, 1.0)
	return float(row["light"])


## Fire `cid`'s launches: each leaves its delay on (after `lead`), lit.
func launch(cid: String, lead := 0.0) -> void:
	for row in _launches.get(cid, []):
		_flights.append({"row": row, "t": -float(row["delay"]) - lead, "frame": Transform3D.IDENTITY, "down": Vector3.DOWN, "line": flight_line(row)})
	if not _flights.is_empty():
		set_process(true)


## Each launch in the air flies its flight (flight_at), lit as it leaves, its light dying over its
## fade, and is hidden at home once its time is up. Once it leaves it is the world's, not the
## machine's: it flies in its parent's frame as that stood at the moment it left, so a rack
## lowering or a hull settling never drags it (a flare hanging over the field stays where it hangs).
func _fly(delta: float) -> void:
	for f in _flights:
		var row: Dictionary = f["row"]
		var node: Node3D = row["node"]
		if not is_instance_valid(node):
			f["t"] = INF
			continue
		var was := float(f["t"])
		f["t"] = was + delta
		var t := float(f["t"])
		if t < 0.0:
			continue
		if t >= flight_span(row):
			node.visible = false
			node.transform = row["rest"]
			f["t"] = INF
			_burn(node, 1.0)
			continue
		if was < 0.0:
			_leave(f)
			node.visible = true
			_burn(node, float(row["light"]))
		elif float(row["fade"]) > 0.0:
			_burn(node, flight_light(row, t))
		node.transform = _frame_of(node.get_parent()).affine_inverse() * (f["frame"] as Transform3D) * flight_at(row, t, f["down"], f["line"])
	_flights = _flights.filter(func(f): return float(f["t"]) != INF)


## The moment a launch leaves: the frame it flies in (its parent's, as it stands now), the world's
## down in that frame, and its line, or the way to where it lands as that stands now.
static func _leave(f: Dictionary) -> void:
	var row: Dictionary = f["row"]
	var node: Node3D = row["node"]
	var frame := _frame_of(node.get_parent())
	var down := (frame.basis.orthonormalized().inverse() * Vector3.DOWN).normalized()
	var line := flight_line(row)
	var lands = row.get("lands", null)
	if lands is Node3D and is_instance_valid(lands):
		line = (frame.affine_inverse() * _frame_of(lands).origin - (row["rest"] as Transform3D).origin) - down * float(row["drop"])
	f["frame"] = frame
	f["down"] = down
	f["line"] = line


## A node's transform in its world, from its own chain of 3D ancestors (its global transform in the
## tree, and the same out of it), identity for none.
static func _frame_of(node: Node) -> Transform3D:
	var frame := Transform3D.IDENTITY
	while node is Node3D:
		frame = (node as Node3D).transform * frame
		node = node.get_parent()
	return frame


## Light every lit part under a launch at `k` rests over its own (1 puts it back).
func _burn(node: Node3D, k: float) -> void:
	var mats: Array = []
	rig._lit_under(node, mats)
	for m in mats:
		rig._light_to(m, MechRig._rest_of(m), k)


## Each fixed weapon's business end, by its sidecar's `fx` (lowforge's fx()): the node named
## fx_<component> in the model, which rides the joint carrying the weapon.
static func fx_of(model: Node, side: Dictionary) -> Dictionary:
	var out := {}
	var fx = side.get("fx", {})
	if model == null or not (fx is Dictionary):
		return out
	for cid in (fx as Dictionary).keys():
		var node := model.find_child("fx_" + str(cid), true, false)
		if node is Node3D:
			out[str(cid)] = node
	return out


## A fixed weapon's muzzle flares at its business end (fx_of), as a mounted gun's hang on its pin:
## [node, component, look, delay] each, in the looks its tags give it, sized by its sidecar's `fx`.
## Equipment takes none.
static func wear_fx_flares(nodes: Dictionary, sizes: Dictionary, db: ContentDB) -> Array:
	var out: Array = []
	for cid in nodes.keys():
		var c: Dictionary = db.components.get(str(cid), {})
		var face = c.get("face", {})
		if not (face is Dictionary) or str(face.get("kind", "")) != "attack":
			continue
		var tags = c.get("tags", [])
		var looks := MuzzleFlare.looks_for(tags if tags is Array else [], str(c.get("shape", "")))
		for k in range(looks.size()):
			var node := flare_node([Vector3.ZERO, float(sizes.get(cid, 16.0))], str(looks[k]), pow(MuzzleFlare.LAYER_SCALE, k))
			(nodes[cid] as Node3D).add_child(node)
			out.append([node, str(cid), str(looks[k]), MuzzleFlare.LAYER_DELAY * k])
	return out


## Hang each weapon's muzzle flares on its pin at its places, hidden until it fires, a layer a
## look its tags give it (MuzzleFlare.looks_for: the delivery first and full size, what it carries
## smaller and a beat behind). Returns [node, component, look, delay] for each. A component that
## is not a weapon (a shield's dish) takes none.
static func wear_flares(pins: Dictionary, rows: Array, db: ContentDB) -> Array:
	var out: Array = []
	for row in rows:
		if not pins.has(int(row[0])):
			continue
		var c: Dictionary = db.components.get(str(row[1]), {})
		var face = c.get("face", {})
		if not (face is Dictionary) or str(face.get("kind", "")) != "attack":
			continue
		var tags = c.get("tags", [])
		var looks := MuzzleFlare.looks_for(tags if tags is Array else [], str(row[2]))
		for place in row[3]:
			for k in range(looks.size()):
				var node := flare_node(place, str(looks[k]), pow(MuzzleFlare.LAYER_SCALE, k))
				(pins[int(row[0])] as Node3D).add_child(node)
				out.append([node, str(row[1]), str(looks[k]), MuzzleFlare.LAYER_DELAY * k])
	return out


## One flare: a quad facing the eye at a place (MuzzleFlare), in its look's colour, core and rays,
## `size_k` of its place's size.
static func flare_node(place: Array, look: String, size_k: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "flare"
	var q := QuadMesh.new()
	var w := float(place[1]) * float(MuzzleFlare.BEATS.get(look, MuzzleFlare.BEATS["ballistic"])["scale"]) * size_k
	q.size = Vector2(w, w)
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = FLARE_SHADER
	var c := MuzzleFlare.colour(look)
	mat.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("core", float(MuzzleFlare.CORES.get(look, 0.6)))
	mat.set_shader_parameter("rays", float(MuzzleFlare.BEATS.get(look, MuzzleFlare.BEATS["ballistic"])["rays"]))
	mi.material_override = mat
	mi.position = place[0]
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("halo", true)   # no trace, no hull, no halo of its own
	return mi


## The mounts carrying a component, by number: a swapped row's, else what the pin was built
## carrying (when the model's stock is its machine's).
func carrying(cid: String) -> Array:
	var out: Array = []
	if cid.is_empty():
		return out
	var swapped := {}
	for row in plan:
		if row.size() >= 2:
			swapped[int(row[0])] = str(row[1])
	var stock = pin_record(model_id) if wears_stock else null
	for n in hardpoints.keys():
		var here := str(swapped[n]) if swapped.has(n) else (str(stock[int(n) - 1]) if stock is Array and int(n) <= (stock as Array).size() else "")
		if here == cid:
			out.append(int(n))
	out.sort()
	return out


## Hang each burn row's fire on its pin (art/models/shapes/burn_<shape>.glb), over the shape the
## pin shows, so it points and scales as the shape does. Returns the hung nodes.
static func wear_burns(pins: Dictionary, burns: Array, look: String, paint_arg: Dictionary = {}, as_token: bool = false) -> Array:
	var out: Array = []
	for row in burns:
		if not pins.has(int(row[0])):
			continue
		var worn := str(row[3]) if row.size() >= 5 else str(row[2])
		var part: Node3D = (load("res://art/models/shapes/burn_%s.glb" % worn) as PackedScene).instantiate()
		part.scale = Vector3.ONE * (float(row[4]) if row.size() >= 5 else 1.0)
		part.position = sink_offset(float(row[5]) if row.size() >= 6 else 0.0)
		part.set_meta("mounted", true)
		part.set_meta("burn", str(row[1]))
		(pins[int(row[0])] as Node3D).add_child(part)
		toon(part, "", look, paint_arg, as_token, false)
		out.append(part)
	return out


## A model's pins by number (1 -> the hp_1 node), found by name as the rig finds them.
static func pins_of(root: Node) -> Dictionary:
	var out := {}
	for c in root.get_children():
		var tag := MechRig.parse_tag(str(c.name))
		if not tag.is_empty() and str(tag[0]) == "hp":
			out[int(tag[1])] = c
		out.merge(pins_of(c))
	return out


## Wear a plan on a model's pins (`hardpoints`: the pin's number to its node, as the rig finds
## them): each row hides the pin's stock part and hangs its component's class shape there in
## that component's own metal, in the variant and at the scale the mount declares for the class
## (fit_of), or leaves the socket bare. A hidden mount (hidden_pins, read by `model_name`) is left
## bare whatever the row fits. Shared with the map, which builds its machines without a view
## (Map3D).
static func wear(pins: Dictionary, rows: Array, look: String, paint_arg: Dictionary = {}, as_token: bool = false, drop_detail: bool = true, model_name: String = "") -> void:
	var side := MechRig.load_sidecar(model_name) if not model_name.is_empty() else {}
	var hidden := hidden_pins(model_name)
	for row in rows:
		if row.size() < 4 or not pins.has(int(row[0])):
			continue
		var pin: Node3D = pins[int(row[0])]
		for c in pin.get_children():
			if c is Node3D:
				(c as Node3D).visible = false
		if str(row[1]).is_empty() or hidden.has(int(row[0])):
			continue
		var fit := fit_in(side, int(row[0]), str(row[2]))
		var id := shape_model(str(fit[0]), str(row[3]))
		if not has_model(id):
			push_warning("no shape model for %s (%s) on hp_%d of %s" % [row[1], fit[0], int(row[0]), model_name])
			continue
		var part: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		part.scale = Vector3.ONE * float(fit[1])
		part.position = sink_offset(float(fit[2]))
		part.set_meta("mounted", true)
		pin.add_child(part)
		toon(part, str(row[3]), look, paint_arg, as_token, drop_detail)
		MechWeld.weld(part)


var density := 1.0              # device pixels a design pixel: the render is this much larger than `frame_px` (Hud.density)
var frame_px := Vector2i.ZERO   # the design-size frame the render stands for; a consumer draws the texture at this size

func _setup(chassis_id: String, maker: String) -> void:
	var frame := frame_override if frame_override != Vector2i.ZERO else PIXEL_FRAME * CLEAN_SCALE
	if not field.is_empty():
		frame = Vector2i((field["window"] as Rect2).size.round())
	frame_px = frame
	density = Hud.density(self)
	var px := Vector2i((Vector2(frame) * density).round())
	# The outer viewport holds the outlined 2D result; the inner one renders the 3D, both
	# at the glass's density (Ryan, 29 September: the skirmish's machines get the map's
	# sharpness too).
	size = px
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	canvas_item_default_texture_filter = SubViewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST

	var nested := OS.get_environment("RIFTGATE_MECH3D_FLAT") != "1"   # debug: no outline pass, 3D straight into this viewport
	if nested:
		_inner = SubViewport.new()
		_inner.size = px
		_inner.own_world_3d = true     # otherwise every mech view shares one world and the models overlap
		_inner.transparent_bg = true
		_inner.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_inner.msaa_3d = Hud.msaa_3d()
		_inner.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED   # FXAA is refused by the Compatibility renderer (the phone's), so no screen-space AA anywhere
		add_child(_inner)
	else:
		_inner = self
		own_world_3d = true
		msaa_3d = Hud.msaa_3d()

	var scene: PackedScene = load("res://art/models/%s.glb" % chassis_id)
	_model = scene.instantiate()
	hide_beams(_model, MechRig.load_sidecar(chassis_id))   # a part made of light is out at rest, and the frame below never takes it in
	# The model hangs off a pivot at its own bounds' centre (a model's origin is wherever
	# its author put it; the Badger's is off to one side, and it turned around that, Ryan
	# 22 September). Yaw, spin and sway all turn the pivot. The ground stays at y = 0.
	_stage = Node3D.new()
	_inner.add_child(_stage)
	_pivot = Node3D.new()
	_stage.add_child(_pivot)
	_pivot.add_child(_model)
	var corners: Array[Vector3] = []
	_collect_corners_local(_model, _model, corners)   # before the tree: relative transforms, never global
	var widest := 0.0
	if not corners.is_empty():
		var lo := corners[0]
		var hi := corners[0]
		for c in corners:
			lo = Vector3(minf(lo.x, c.x), minf(lo.y, c.y), minf(lo.z, c.z))
			hi = Vector3(maxf(hi.x, c.x), maxf(hi.y, c.y), maxf(hi.z, c.z))
		_model.position = -Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.z + hi.z) * 0.5)
		widest = maxf(hi.x - lo.x, hi.z - lo.z)
		if not field.is_empty():
			# On its hex at the floor's scale, a tall machine kept to the same share of the hex
			# a wide one is; the pivot under the stage still turns and bobs in model units.
			var tall := hi.y - minf(lo.y, 0.0)
			var stand := float(MechRig.load_sidecar(chassis_id).get("stand", 1.0))   # a model's own share beside its class's (lowforge's `stand`: the Macaque's and the Ammit's)
			_field_scale = float(field.get("fill", 0.86)) * stand / maxf(0.001, maxf(widest, tall * 0.8))
			var at: Vector2 = field["at"]
			_stage.position = Vector3(at.x, float(field.get("lift", 0.0)), -at.y)
			_stage.scale = Vector3.ONE * _field_scale
	_pivot.rotation.y = deg_to_rad(yaw)
	_apply_materials(_model, maker)
	var side := MechRig.load_sidecar(chassis_id)
	_launches = launches_of(_model, side)   # hidden before the weld, which keeps a hidden node's parts as they are
	MechWeld.weld(_model, MechWeld.kept_parts(chassis_id))   # a mesh a material in each moving group (the battery plan), before the rig and the traces read it
	rig.place = "skirmish"
	if PLUMES:
		for pl in side.get("plumes", []):
			rig.halo_skip.append(str(pl.get("part", "")))   # a plume burns where its ring was
	rig.setup(_model, chassis_id)   # after the materials: the acts' glows look for the lit surfaces
	if widest > 0.0:
		# The debug drive (RIFTGATE_MOVE_DEBUG) runs at the machine's own pace on the map.
		var c: Dictionary = ContentDB.load_default().chassis.get(chassis_id, {})
		rig.top_speed = MechRig.map_speed(widest, int(c.get("movespeed", Unit.MECH_MOVE)), Map3D.fit_for(str(c.get("size", ""))))
	joints = rig.joints
	hardpoints = rig.hardpoints
	_aim_rest = {}
	for n in hardpoints.keys():
		_aim_rest[n] = rest_bearing(_model, hardpoints[n])   # at rest still: nothing has played yet
	fx_nodes = fx_of(_model, side)
	_apply_plan()   # before the traces attach and the camera frames, so a mounted shape gets both
	if PLUMES and not token:
		_plumes = setup_plumes(_model, side, rig, 0.48 if _inner != self else 0.9)
	if not token:
		# The skirmish's machines carry the display's trace too (Ryan, 21 September); the
		# screen's scan bar lights it through set_sweep_screen.
		var tmode := TraceLines.mode()
		if spin:
			# The codex: black ink only, no scan (Ryan, 22 September).
			_trace_mat = TraceLines.ink_material()
		elif tmode == "pulse":
			_trace_mat = TraceLines.pulse_material(Palette.HUD)
		elif TraceLines.inked(tmode, "asset"):
			_trace_mat = TraceLines.ink_material()
		else:
			_trace_mat = TraceLines.light_material(Palette.HUD)
		if _trace_mat is ShaderMaterial:
			(_trace_mat as ShaderMaterial).set_shader_parameter("gain", 0.8)
			if not field.is_empty():
				# The scan's reach and wake are in world units, the model's own until the floor
				# made the world hexes.
				(_trace_mat as ShaderMaterial).set_shader_parameter("lead", 10.0 * _field_scale)
				(_trace_mat as ShaderMaterial).set_shader_parameter("tail", 75.0 * _field_scale)
		TraceLines.attach(_model, _trace_mat)
	if OS.get_environment("RIFTGATE_MECH3D_WIRE") == "1":
		# Wireframe trial (21 September): the reconstruction's own telemetry drawing.
		_inner.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
	# One sun from the front-left and above, a little cool ambient, and shadows, so the
	# tiled facets and overhangs read. The toon shader carries its own light and ignores it.
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.7
	sun.rotation_degrees = Vector3(-55.0, (yaw if field.is_empty() else YAW_FIELD) - 150.0, 0.0)   # on the floor one sun for the squad, however each is turned
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 2000.0 if field.is_empty() else 30.0   # the floor's world is in hexes
	if not field.is_empty():
		# On the floor, one shadow map fitted to the machine's own distance from the floor's
		# camera (Ryan, 2 November: "there's a shadow on middle units in the skirmish screen when
		# controls set to middle"): the split maps over thirty hexes put a machine on the Middle
		# layout, nearly twice as far from the camera as on the Bottom one, in a coarse split
		# whose bias shaded its lower body. Fitted, both layouts light a machine alike.
		var at: Vector2 = field.get("at", Vector2.ZERO)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = Vector3(at.x, float(field.get("height", 0.0)), at.y).length() + 3.0
	_inner.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a0b4c8")
	e.ambient_light_energy = 0.7
	# A plain sky for reflections only (the ambient stays the flat colour above), so chrome
	# has something to mirror: Kestrel shines, the signature (Ryan, 22 September).
	e.sky = chrome_sky()
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.0
	env.environment = e
	_inner.add_child(env)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	if not field.is_empty():
		# The floor's camera, level at its height, looking down the floor; this view is the
		# window of its picture where the machine stands: a frustum shifted off its centre.
		var win: Rect2 = field["window"]
		var principal: Vector2 = field["principal"]
		var focal := float(field["focal"])
		var c := win.get_center()
		_camera.projection = Camera3D.PROJECTION_FRUSTUM
		_camera.near = 0.05
		_camera.far = 400.0
		_camera.size = _camera.near * win.size.y / focal
		_camera.frustum_offset = Vector2(_camera.near * (c.x - principal.x) / focal, -_camera.near * (c.y - principal.y) / focal)
		_camera.position = Vector3(0.0, float(field["height"]), 0.0)
	_inner.add_child(_camera)
	_camera.add_child(sheen_light())
	# Framing needs global transforms, so it waits for the tree (see _ready).

	if nested:
		var rect := TextureRect.new()
		rect.texture = _inner.get_texture()
		rect.size = px
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/ui/outline.gdshader")
		mat.set_shader_parameter("width", float(CLEAN_SCALE) * density)
		rect.material = mat
		_outline_mat = mat
		add_child(rect)
	texture = get_texture()


func _ready() -> void:
	_frame_camera()
	set_process(spin or sway or steered or rig.alive())


func _process(delta: float) -> void:
	if _model == null:
		return
	_t += delta
	if steered:
		_pivot.rotation = Vector3(deg_to_rad(steer_deg.x), deg_to_rad(steer_deg.y), deg_to_rad(steer_deg.z))
	elif spin:
		_pivot.rotation.y += SPIN_SPEED * delta
	elif sway:
		_pivot.rotation.y = deg_to_rad(yaw) + sin(_t * 0.9 + sway_phase) * sway_yaw * _sway_k
		if balance != null:
			balance.quiet = rig.in_act()
			balance.step(delta)
			_pivot.rotation.x = balance.pitch * _sway_k
			_pivot.rotation.z = balance.roll * _sway_k
			_pivot.position.y = balance.heave * sway_bob * _sway_k
		else:
			_pivot.rotation.x = sin(_t * 0.7 + sway_phase * 0.5) * sway_pitch * _sway_k
			_pivot.position.y = (sin(_t * 1.9 + sway_phase) * sway_bob + sin(_t * 0.6 + sway_phase) * sway_bob * 0.5) * _sway_k
	# A lost machine comes down onto the floor (Ryan, 3 November: "flyers and hovers landing"), never
	# through it (the second notes: "don't fall through the floor"; a flyer's wings reach below its
	# origin, a hover's skirt stands above it). With a death of its own it falls, slow at first and
	# meeting the floor at speed as its pose lands, a flyer the whole way and a hover, low already,
	# dropping late, its drift gone by then (Ryan, 2 December: the flyers and hovers "don't impact
	# enough when they hit the ground"; they had eased onto the floor after their landing's beat had
	# fired in the air). A slump eases its lift and drift out together after its lights have begun
	# to go, until its lowest point standing rests on the floor (MechRig.collapse_floor).
	if _land_t >= 0.0:
		_land_t += delta
		var g := 0.0
		var k := 0.0
		if _land_at > 0.0:
			g = clampf(_land_t / _land_at, 0.0, 1.0)
			k = MechRig.fall_k((_land_t - _land_at + _land_drop) / _land_drop)
		else:
			g = clampf((_land_t - MechRig.COLLAPSE_AT) / LAND, 0.0, 1.0)
			k = g * g * (3.0 - 2.0 * g)
		_sway_k = 1.0 - g * g * (3.0 - 2.0 * g)
		if _stage != null and not field.is_empty():
			if _land_at > 0.0:
				_stage.position.y = _land_from * (1.0 - k)
			else:
				var lift := float(field.get("lift", 0.0))
				_stage.position.y = lerpf(lift, -rig.collapse_floor * _field_scale if rig.airborne else 0.0, k)
		if g >= 1.0:
			_land_t = -1.0
	# A grounded machine's idle is its acts, what the pilot does with it every few seconds
	# (the idle-acts row, 2 October); the rig plays them and the strikes from the model's
	# sidecar. It never sways.
	rig.tick(delta)
	if not _flights.is_empty():
		_fly(delta)
	for pl in _plumes:
		(pl[0] as ShaderMaterial).set_shader_parameter("strength", plume_k((pl[1] as StandardMaterial3D).emission_energy_multiplier, float(pl[2])))
	if _hit_t >= 0.0:
		_hit_t += delta
		_hit_mat.set_shader_parameter("strength", HIT_PEAK * _hit_k * hit_k(_hit_t))
		if _hit_t >= HIT_UP + HIT_HOLD + HIT_DOWN:
			_hit_t = -1.0
			_overlay(_model, null)
	if _lose_t >= 0.0:
		_lose_t += delta
		_outline_to(lerpf(1.0, OUTLINE_LOST, clampf(_lose_t / MechRig.GUTTER, 0.0, 1.0)))
		if _lose_t >= MechRig.GUTTER:
			_lose_t = -1.0


## A blow lands on this machine (the to-do's hit reaction, on Ryan's go of 3 November):
## `kind` "hull" (the hull took it) or "block" (its armour turned it on the bare hull, at half): the
## whole machine is shoved back from it on its body's servo (MechRig.jolt) and its hull flashes for
## a beat in heat's colour, strongest on the side the blow came from; "shield" (its shield took
## it whole) moves nothing here, the shield's ripple being the unit view's. `side`, -1 to 1, where
## across the screen the blow came from, left to right.
func hit(kind: String, side: float = 0.0) -> void:
	if _model == null or kind == "shield" or rig.dead:
		return
	_hit_k = 0.5 if kind == "block" else 1.0
	side = clampf(side, -1.0, 1.0)
	if rig.body != null:
		rig.jolt((rig.body.transform.basis * Vector3(-side * 0.5, 0.0, 1.0)).normalized(), _hit_k)
	if _hit_mat == null:
		_hit_mat = ShaderMaterial.new()
		_hit_mat.shader = HIT_SHADER
		var c := Palette.HEAT
		_hit_mat.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
	_hit_mat.set_shader_parameter("toward", Vector3(side * 0.8, 0.45, 0.6))
	_hit_mat.set_shader_parameter("strength", 0.0)
	if _hit_t < 0.0:
		_overlay(_model, _hit_mat)
	_hit_t = 0.0
	set_process(true)


## The flash's strength `t` seconds into a blow, 0 to 1: up fast, held, eased out.
static func hit_k(t: float) -> float:
	if t < 0.0 or t >= HIT_UP + HIT_HOLD + HIT_DOWN:
		return 0.0
	if t < HIT_UP:
		return t / HIT_UP
	if t < HIT_UP + HIT_HOLD:
		return 1.0
	var g := (t - HIT_UP - HIT_HOLD) / HIT_DOWN
	return (1.0 - g) * (1.0 - g)


## The machine is lost (the kill's beat, Ryan's go of 3 November): its lit parts gutter out
## (MechRig.kill) and its outline dims to OUTLINE_LOST over the same beat. revive() puts both back,
## for the hit debug switch.
func lose() -> void:
	if _model == null or rig.dead:
		return
	rig.airborne = float(field.get("lift", 0.0)) > 0.0   # a flyer or a hover comes down onto its lowest point
	rig.kill()
	# Its own death holds its lowest point on its floor from now on: the stage starts where that point
	# stood, so nothing jumps as it goes, and comes down to the floor as the pose lands.
	_land_at = rig.death_lands_at()
	_land_from = maxf(0.0, float(field.get("lift", 0.0)) + (rig.floor_gap() * _field_scale if _land_at > 0.0 else 0.0))   # never rising as it dies
	_land_drop = _land_at * clampf(sqrt(_land_from / DROP_FULL), 0.2, 1.0)
	_lose_t = 0.0
	_land_t = 0.0
	set_process(true)


## Seconds from lose() until its death has played: the rig's (MechRig.death_seconds), its outline
## dimmed over the gutter, and a slumping flyer's or hover's way down onto the floor (LAND after
## MechRig.COLLAPSE_AT). Nought while it stands.
func death_seconds() -> float:
	if rig == null or not rig.dead:
		return 0.0
	var end := maxf(rig.death_seconds(), MechRig.GUTTER)
	if _land_at <= 0.0 and rig.airborne:
		end = maxf(end, MechRig.COLLAPSE_AT + LAND)
	return end


func revive() -> void:
	rig.revive()
	_lose_t = -1.0
	_land_t = -1.0
	_land_at = -1.0
	_sway_k = 1.0
	if _stage != null and not field.is_empty():
		_stage.position.y = float(field.get("lift", 0.0))
	_outline_to(1.0)


## How long a spend's firing winds up before its blow (MechRig.fire_wind): a fixed weapon whose
## slice names its blow, the caller holding the blow's sound and its landing until then; nought for
## a gun on a mount or a marked business end, which fire on the blow.
func fire_wind(cid: String) -> float:
	if rig == null:
		return 0.0
	if fires_hidden(cid):
		return rig.hidden_wind()
	if not carrying(cid).is_empty() or fx_nodes.has(cid):
		return 0.0
	return rig.fire_wind(cid)


## How long a spend's firing slice plays (MechRig.fire_span), for an aim held until it ends.
func fire_span(cid: String) -> float:
	if rig == null:
		return 0.0
	if fires_hidden(cid):
		return rig.hidden_span()
	if not carrying(cid).is_empty() or fx_nodes.has(cid):
		return 0.0
	return rig.fire_span(cid)


## Whether component `cid` fires from hidden mounts alone and the model fires them with a slice of
## its own (MechRig.fire_hidden: the Cottonmouth's drum turning two chambers on, 16 November).
func fires_hidden(cid: String) -> bool:
	if rig == null or rig.hidden_fire.is_empty():
		return false
	var mounts := carrying(cid)
	if mounts.is_empty():
		return false
	var hidden := hidden_pins(model_id)
	for n in mounts:
		if not hidden.has(int(n)):
			return false
	return true


func _outline_to(k: float) -> void:
	if _outline_mat == null:
		return
	var c := Color(0.102, 0.114, 0.137) * k   # the outline's line (outline.gdshader), premultiplied as its pass stores it
	_outline_mat.set_shader_parameter("line", Color(c.r, c.g, c.b, k))


## Lay `mat` over every surface of the machine (null takes it off): its hull, its fitted parts, never
## a halo, a flare or a trace.
static func _overlay(node: Node, mat: Material) -> void:
	if node is MeshInstance3D and not node.has_meta("halo") and not node.has_meta("is_trace"):
		(node as MeshInstance3D).material_overlay = mat
	for c in node.get_children():
		_overlay(c, mat)


## The node-space axis a joint turns about when its sidecar names none: a turret
## (`joint_turret`, `joint_turret_l`...), a caster, a steering knuckle, a head or a sensor
## about its up axis; a limb about its x, the axle line (MechRig.axis_for).
static func joint_axis(name: String) -> Vector3:
	return MechRig.axis_vector(MechRig.axis_for(name))


## A blow: the shoulders swing the arms forward and back. Ranged: every joint carrying a
## weapon socket kicks about its own axis, a recoil; a turret with a mount flinches on its
## traverse. A melee blow leaves turrets alone. Does nothing on an untagged model (MechRig).
## `cid`, the component that struck: a burn weapon's fire flares on its mount as it fires.
## A spend: the weapon that fired moves and flares (Ryan, 31 October: "It would obviously be
## really cool if the actual weapon from the die fired"). The joints of the mounts carrying it
## kick, a gun on the body kicks the whole machine back along its line, its muzzle flares bloom
## and a burn weapon's fire flares; a weapon on no mount (a fixed one: the fists, the claws) fires
## with its own act (MechRig.fire_act), or where the model names none strikes as every machine
## did before, its arms swinging or its guns kicking. A caller that aims first strikes once the
## turn is done (aim_at), so the turn comes before the blow and its sound.
func strike(ranged: bool, cid: String = "") -> void:
	if not is_inside_tree():
		return
	var lead := 0.0
	var mounts := carrying(cid)
	if mounts.is_empty() and fx_nodes.has(cid):
		# A fixed weapon with its business end marked (fx): the joint carrying it kicks, or the whole
		# machine back along its line where no joint does, and it flares there (below).
		var fx: Node3D = fx_nodes[cid]
		var owner := rig.joint_of(fx)
		var recoil := Vector3.ZERO
		if owner.is_empty() and rig.body != null:
			var forward := (rig.body.global_transform.basis.inverse() * fx.global_transform.basis * Vector3(0.0, 0.0, -1.0)).normalized()
			recoil = rig.body.transform.basis * (-forward * MechRig.RECOIL_BODY)
		rig.strike(ranged, [owner] if not owner.is_empty() else [], recoil, lead)
	elif mounts.is_empty():
		if not rig.fire_act(cid, lead):   # a fixed weapon fires with its own act where the model names one
			rig.strike(ranged, [], Vector3.ZERO, lead)
		launch(cid, lead)   # and what it fires out of the machine flies (the Lammergeier's drones)
	elif fires_hidden(cid) and rig.fire_hidden(lead):
		pass   # a weapon on a hidden mount fires as the model's slice for them (the Cottonmouth's drum), no kick or flare at the mount
	else:
		var only: Array = []
		var recoil := Vector3.ZERO
		for n in mounts:
			var pin: Node3D = hardpoints[n]
			var owner := rig.joint_of(pin)
			if not owner.is_empty():
				if not only.has(owner):
					only.append(owner)
			elif rig.body != null:
				# Back along the gun's line: the pin points its class down its own -z.
				var forward := (rig.body.global_transform.basis.inverse() * pin.global_transform.basis * Vector3(0.0, 0.0, -1.0)).normalized()
				recoil += rig.body.transform.basis * (-forward * MechRig.RECOIL_BODY)
		rig.strike(ranged, only, recoil, lead)
	for fl in _flares:
		if str(fl[1]) == cid:
			rig.fire_flare(fl[0], str(fl[2]), lead + float(fl[3]))
	for part in _burns:
		if not cid.is_empty() and str((part as Node).get_meta("burn", "")) == cid:
			rig.flash_under(part)
	set_process(true)


## Where component `cid`'s shot leaves, in this view's frame pixels (its design size, as a unit
## view draws it): the middle of its muzzle flares through the view's camera (its class's muzzles
## on its mount, or a fixed weapon's marked business end), else high on the drawing's middle. For
## a shot crossing the field (ShotTrail); read as it fires, so a turn to aim is already in it.
func muzzle_px(cid: String) -> Vector2:
	if _camera != null and is_inside_tree():
		var sum := Vector2.ZERO
		var n := 0
		for fl in _flares:
			if str(fl[1]) == cid and is_instance_valid(fl[0]):
				sum += _camera.unproject_position((fl[0] as Node3D).global_position)
				n += 1
		if n > 0:
			return sum / float(n) / density
	return Vector2(_model_rect.get_center().x, _model_rect.position.y + _model_rect.size.y * 0.3) / density


## An entry used on a machine (a buff; an Integrated shield or vent alike): one built in moves with its slice of an act
## where the model names one (its sidecar's `fires`; Ryan's go of 3 November: the Puffin's Ionizer
## sweeping its dish, the Giant Petrel's booster banks burning and its uplink swinging onto an ally).
## True when it plays.
func use(cid: String) -> bool:
	if not is_inside_tree() or rig.dead or not rig.fire_act(cid):
		return false
	set_process(true)
	return true


## Turn onto a target before a spend (Ryan, 31 October: "If there's a cheap way of aiming (torso
## twist, hover pivot, gimbal) then yeah lets do that. If a quad has to step around to fire like
## the armadillo, then don't bother"): `deg` to the machine's left, held `hold` seconds. The
## joint that turns is the nearest above the weapon's mount that turns about its up axis (a
## turret, a waist, a head with guns); a weapon on no mount turns the joint its model names for
## it (its sidecar's `aims`: the Funnel-web's Web Bomb rides the head) or the waist; with none, a
## machine that turns on the spot (a hover, a flyer, a tank's tracks, a castered chassis) turns
## its whole body, and anything else fires where it points. True when it turns: the caller
## strikes once the turn is done (MechRig.AIM_UP), before the blow's sound.
func aim_at(cid: String, deg: float, hold: float) -> bool:
	if not is_inside_tree() or absf(deg) < 1.0:
		return false
	var joint := aim_joint_for(cid)
	if joint.is_empty():
		return false
	rig.aim(joint, deg, hold)
	set_process(true)
	return true


## Hold the joint that aims a component on a bearing, `deg` to the machine's left as aim_at takes it,
## for as long as it is asked (MechRig.hold_aim: the body turning under it), or let it go. True where
## the component has a joint to hold.
func hold_aim(cid: String, deg: float) -> bool:
	var joint := aim_joint_for(cid)
	if joint.is_empty() or joint == MechRig.BODY or not is_inside_tree():
		return false
	rig.hold_aim(joint, deg)
	set_process(true)
	return true


func release_aim(cid: String) -> void:
	var joint := aim_joint_for(cid)
	if not joint.is_empty() and joint != MechRig.BODY:
		rig.release_aim(joint)


## The joint that turns to aim a component (aim_at), or "" when it fires where it points.
## How far the gun spending `cid` already points to the machine's left as built, in degrees: its
## mount's line on the model, level; nought for a gun built facing forward, ninety for one built
## facing out to its left, a half turn for one built facing aft (the Giant Petrel's quarter gun
## houses). A turn to aim is the target's bearing less this (SkirmishScreen._aim_plan), so a
## turret built facing off ahead swings from where it points rather than as though it pointed ahead. The mount is the one aim_joint_for
## turns; a weapon on no mount points ahead.
func aim_rest(cid: String) -> float:
	var mounts := carrying(cid)
	for n in mounts:
		if not rig.aim_joint_over(hardpoints[n]).is_empty():
			return float(_aim_rest.get(n, 0.0))
	return float(_aim_rest.get(mounts[0], 0.0)) if not mounts.is_empty() else 0.0


## The degrees a pin's line (its -z, down which its class points) runs to the model's left as
## built: its basis carried up through every node to the model's root, then levelled.
static func rest_bearing(root: Node, pin: Node3D) -> float:
	var basis := Basis.IDENTITY
	var p: Node = pin
	while p != null and p != root:
		if p is Node3D:
			basis = (p as Node3D).transform.basis * basis
		p = p.get_parent()
	return bearing_left(basis * Vector3(0.0, 0.0, -1.0))


## The degrees a line in the model's axes runs to the left of its forward (-z), level: nought
## ahead, ninety to the left (-x), minus ninety to the right, nought for a line straight up or down.
static func bearing_left(d: Vector3) -> float:
	if Vector2(d.x, d.z).length() < 0.001:
		return 0.0
	return rad_to_deg(atan2(-d.x, -d.z))


func aim_joint_for(cid: String) -> String:
	var mounts := carrying(cid)
	for n in mounts:
		var joint := rig.aim_joint_over(hardpoints[n])
		if not joint.is_empty():
			return joint
	if mounts.is_empty():
		var named := str(rig.aims.get(cid, ""))
		if rig.joints.has(named):
			return named
		if rig.joints.has("waist") and str(rig.meta.get("waist", {}).get("axis", "")) == "yaw":
			return "waist"
	if pivots or rig.pivots:
		return MechRig.BODY
	return ""


## Hang a component's model on a socket: the stock part under `hp_<n>` is hidden and the
## scene is added under the pin, so it points where the pin points and wears the pin's
## scale (lowforge sets both; a Kite's pins are half size). Returns false when the
## model has no such socket, or hides it (hidden_pins).
func mount(n: int, scene: PackedScene, maker: String) -> bool:
	if not hardpoints.has(n) or hidden_pins(model_id).has(n):
		return false
	var pin: Node3D = hardpoints[n]
	for c in pin.get_children():
		if c is Node3D:
			c.visible = false
	var part := scene.instantiate()
	part.set_meta("mounted", true)
	pin.add_child(part)
	_apply_materials(part, maker)
	MechWeld.weld(part as Node3D)
	return true


func _apply_materials(node: Node, maker: String) -> void:
	toon(node, maker, mode, paint, token, hide_detail)


## Give every mesh under `node` the toon shader in the maker's tones (or a repaint), the way
## the skirmish and the codex draw a mech. Shared with the 3D battlefield (Map3D).
static func toon(node: Node, maker: String, look: String, paint_arg: Dictionary = {}, as_token: bool = false, drop_detail: bool = true) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		for i in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i)
			var role := "steel"
			if src != null:
				role = src.resource_name.get_slice(".", 0).to_lower()
			var ramp: Array = LIVERY.get(maker, LIVERY.values()[0]) if role == "livery" else RAMPS.get(role, RAMPS["steel"])
			# A repaint: the primary colour takes the livery panels, the secondary the bone plating.
			if role == "livery" and paint_arg.has("primary"):
				ramp = ramp_for(paint_arg["primary"])
			elif role == "white" and paint_arg.has("secondary"):
				ramp = ramp_for(paint_arg["secondary"])
			if src is StandardMaterial3D and (src as StandardMaterial3D).albedo_texture != null:
				# A lowforge model (the ally register, decided 21 September): its own tiled
				# texture, nearest filtered through its mipmaps, flat facets, lit by the scene's sun, gloss by
				# maker. The toon pass below is for untextured models (the structures).
				var tm: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
				tm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS   # its mipmaps, so a machine drawn small never sparkles
				var finish: Array = FINISH.get(maker, FINISH.values()[0])
				if float(finish[1]) >= 0.25:
					mi.layers |= 1 << (SHEEN_LAYER - 1)   # the sheen light finds it
				tm.roughness = float(finish[0])
				tm.metallic = float(finish[1])
				tm.metallic_specular = float(finish[2])
				tm.cull_mode = BaseMaterial3D.CULL_DISABLED   # wings and fins are single plates
				# Opaque and writing depth, whatever the export said: a machine stands on the
				# grid and hides it, like a prop or the wall (Ryan, 22 September).
				tm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				tm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
				if role == "amber":
					# Lamps, engines and light strips glow: the reconstruction's own light.
					tm.emission_enabled = true
					tm.emission_texture = tm.albedo_texture
					tm.emission_energy_multiplier = MechRig.light(MechRig.GLOW_BASE)   # eased on the phone's renderer, so a flare holds its colour
				elif role == "glass":
					tm.roughness = 0.25
					tm.metallic = 0.35
				elif role == "bore" and src.resource_name.to_lower().ends_with(".void"):
					# The near-black inside a deep bay takes no finish: a chrome maker's gloss
					# lit the far wall of a deep bay as a bright band (the Swift's cheek
					# bays, Ryan, 14 November: "the weird cuts are still weird"). The void alone:
					# a bore's "dark" tile is a mid grey a metal finish keeps dark, and matte it
					# lit pale (the Kite's port mouth and the Swift's pod intakes, 15
					# November).
					tm.roughness = 1.0
					tm.metallic = 0.0
					tm.metallic_specular = 0.0
				mi.set_surface_override_material(i, tm)
				continue
			var m := ShaderMaterial.new()
			m.shader = load("res://game/ui/mech_toon.gdshader")
			for t in range(4):
				m.set_shader_parameter("tone%d" % t, Color(ramp[t]))
			m.set_shader_parameter("bands", 0)
			m.set_shader_parameter("role", ROLE_INDEX.get(role, 0))
			m.set_shader_parameter("gloss", float(GLOSS.get(maker, 0.4)))
			if as_token:
				# At 24 px the surface pass is noise and the wear is mud: flat tones, lit
				# from above and the viewer's side so the top and front read.
				for u in ["grime", "wear", "dust", "seams", "chips"]:
					m.set_shader_parameter(u, 0.0)
				m.set_shader_parameter("gloss", 0.0)
				m.set_shader_parameter("light_dir", Vector3(-0.4, 0.8, -0.45))
			mi.set_surface_override_material(i, m)
		if as_token and drop_detail and node.name.contains("detail"):
			mi.visible = false   # the spriter drops detail parts from tokens too
	for c in node.get_children():
		toon(c, maker, look, paint_arg, as_token, drop_detail)


## The world height an orthographic camera shows so a model whose projection spans `extent`
## fills FILL of a frame `aspect` wide to tall, times `k` (its class's share, SIZE_FILL).
static func view_height(extent: Vector2, aspect: float, k: float = 1.0) -> float:
	return maxf(extent.y, extent.x / aspect) / (FILL * clampf(k, 0.1, 1.0))


## Orthographic camera on the sprites' angle, sized so the model fills the frame the way
## blendforge fits it: the projected extents of every mesh's bounds, with a little slack. On
## the floor the camera is the floor's and fixed; only where the drawing lands is measured.
func _frame_camera() -> void:
	if not field.is_empty():
		_frame_field()
		return
	var corners: Array[Vector3] = []
	_collect_corners(_model, corners)
	if corners.is_empty():
		return
	if spin:
		# A turning model must fit at every angle: sweep the corners around the model's axis.
		var swept: Array[Vector3] = []
		for c in corners:
			for step in range(12):
				swept.append(c.rotated(Vector3.UP, deg_to_rad(step * 30.0)))
		corners = swept
	var tilt := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(tilt), -cos(tilt))   # from the model toward the camera
	var up := Vector3(0.0, cos(tilt), sin(tilt))
	var right := Vector3(1.0, 0.0, 0.0)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var centre := Vector3.ZERO
	for c in corners:
		centre += c
		var p := Vector2(c.dot(right), c.dot(up))
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	centre /= corners.size()
	var extent := hi - lo
	var aspect := float(size.x) / float(size.y)
	var height := view_height(extent, aspect, size_k)
	_camera.size = height
	var mid := (lo + hi) * 0.5
	# Where the drawing lands in the frame, in pixels: every vertex projected the same way,
	# so a view can hug the model without reading the rendered image back from the GPU.
	# Vertices, not box corners: a tilted box projects taller than the thing inside it.
	var px_per_unit := float(size.y) / height
	var verts: Array[Vector3] = []
	_collect_vertices(_model, verts)
	var vlo := Vector2(INF, INF)
	var vhi := Vector2(-INF, -INF)
	for v in (verts if not verts.is_empty() else corners):
		var p := Vector2(v.dot(right), v.dot(up))
		vlo = Vector2(minf(vlo.x, p.x), minf(vlo.y, p.y))
		vhi = Vector2(maxf(vhi.x, p.x), maxf(vhi.y, p.y))
	_model_rect = Rect2(
		Vector2(size.x * 0.5 + (vlo.x - mid.x) * px_per_unit, size.y * 0.5 - (vhi.y - mid.y) * px_per_unit),
		(vhi - vlo) * px_per_unit)
	var target := right * mid.x + up * mid.y + back * centre.dot(back)
	_camera.position = target + back * 500.0
	_camera.look_at(target, up)
	_target = target
	_screen_down = -up


var _trace_mat: Material = null
var _target := Vector3.ZERO
var _model_rect := Rect2()


## On the floor: where the drawing lands in this view's pixels, every vertex through the
## floor's camera, so the gauges hug it without reading the render back.
func _frame_field() -> void:
	var verts: Array[Vector3] = []
	_collect_vertices(_model, verts)
	if verts.is_empty():
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in verts:
		var p := _camera.unproject_position(v)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	_model_rect = Rect2(lo, hi - lo)
	_screen_down = Vector3(0.0, -1.0, 0.0)


## The model's projected bounds in this view's pixels, from the camera's framing. Gauges
## and chips hug this; nothing reads the viewport's image back (a GPU readback every frame
## on a phone, and an empty one before the first render, which left gauges floating).
func model_rect() -> Rect2:
	return _model_rect
var _screen_down := Vector3.ZERO

## The screen's scan bar, in this view's own pixels from its top: the traces under it light.
func set_sweep_screen(local_y: float) -> void:
	if _trace_mat == null or not (_trace_mat is ShaderMaterial) or _camera == null:
		return
	if not field.is_empty():
		# The floor's camera is level: the band's row is a height at the machine's depth.
		var win: Rect2 = field["window"]
		var at: Vector2 = field["at"]
		var row := win.position.y + local_y / maxf(0.01, density)
		var y := float(field["height"]) - (row - (field["principal"] as Vector2).y) * at.y / float(field["focal"])
		(_trace_mat as ShaderMaterial).set_shader_parameter("sweep_p", -y)
		(_trace_mat as ShaderMaterial).set_shader_parameter("screen_down", Vector3(0.0, -1.0, 0.0))
		return
	var per_px := _camera.size / float(size.y)   # world units per view pixel
	var p := _target.dot(_screen_down) + (local_y - size.y * 0.5) * per_px
	(_trace_mat as ShaderMaterial).set_shader_parameter("sweep_p", p)
	(_trace_mat as ShaderMaterial).set_shader_parameter("screen_down", _screen_down)
	_camera.near = 1.0
	_camera.far = 2000.0


func _collect_vertices(node: Node, out: Array[Vector3]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).visible and (node as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = node
		for v in mi.mesh.get_faces():
			out.append(mi.global_transform * v)
	for c in node.get_children():
		_collect_vertices(c, out)


## Every mesh's box corners in `root`'s own space, by walking the parent chain: usable
## before anything is in the tree, where global transforms are not. A welded mesh gives its
## parts' boxes (MechWeld.corners).
func _collect_corners_local(node: Node, root: Node3D, out: Array[Vector3]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).visible:
		var mi: MeshInstance3D = node
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != root:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		for c in MechWeld.corners(mi):
			out.append(xf * c)
	for c in node.get_children():
		_collect_corners_local(c, root, out)


func _collect_corners(node: Node, out: Array[Vector3]) -> void:
	if node.has_meta("plume"):
		return   # a booster's flame trails off the machine; the frame is the machine's
	if node is MeshInstance3D and (node as MeshInstance3D).visible:
		var mi: MeshInstance3D = node
		for c in MechWeld.corners(mi):
			out.append(mi.global_transform * c)
	for c in node.get_children():
		_collect_corners(c, out)
