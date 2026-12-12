class_name YardKit
extends RefCounted

## What the campaign's places are built from (the staging ground, the briefing room's table, the
## maintenance bay): ground, buildings and props made by code, as the battlefield builds its city
## blocks, and skinned with the models' own 64 pixel tiles, so a shed stands beside a Frame in the
## Frame's own paint. A place is real, never the reconstruction (the bible's art direction: the
## battlefield is CARE's holographic reconstruction), so it is lit by a sun or its lamps and seen
## through a lens, and one unit of it is a metre: a tech stands 1.8 and a Frame is sized by its
## class (frame_metres).

const TILE_M := 3.2           # metres one 64 pixel tile covers on a place's walls and ground
const TECH_M := 1.8           # a tech, helmet and all
const BULK_M := {"light": 4.2, "medium": 5.2, "heavy": 6.2, "assault": 7.2}   # a Frame's bulk by its class by mass: the cube root of its bounds' volume, in metres

static var _skins: Dictionary = {}
static var _flats: Dictionary = {}
static var _glows: Dictionary = {}
static var _tiles: Dictionary = {}
static var _falloff: Texture2D = null


## A tile's texture, a model's (`gate_panel`) or a terrain's (`concrete`); null for none.
static func tile(name: String) -> Texture2D:
	if not _tiles.has(name):
		var found: Texture2D = null
		for path in ["res://art/models/%s.png" % name, "res://art/terrain/%s.png" % name]:
			if ResourceLoader.exists(path):
				found = load(path)
				break
		_tiles[name] = found
	return _tiles[name]


## A tile as a lit material laid by where a thing stands, so every box wears it at one scale with
## no seams to author; `local` lays it by the thing's own space, for what moves.
static func skin(name: String, tint: Color = Color.WHITE, metres: float = TILE_M, rough: float = 0.92, metal: float = 0.0, local: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%.2f|%.2f|%.2f|%s" % [name, tint.to_html(), metres, rough, metal, local]
	if not _skins.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tile(name)
		m.albedo_color = tint
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_world_triplanar = not local
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / metres
		m.roughness = rough
		m.metallic = metal
		_skins[key] = m
	return _skins[key]


## A flat colour, lit and matte.
static func flat(colour: Color, rough: float = 1.0, metal: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [colour.to_html(), rough, metal]
	if not _flats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.roughness = rough
		m.metallic = metal
		_flats[key] = m
	return _flats[key]


## A lamp's glass, a lit window, a wand: unshaded and bright past white, so the place's glow
## bleeds it. `additive` for light with nothing behind it (a beam, a projection).
static func glow(colour: Color, energy: float = 2.0, additive: bool = false) -> StandardMaterial3D:
	var key := "%s|%.2f|%s" % [colour.to_html(), energy, additive]
	if not _glows.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = colour
		m.emission_enabled = true
		m.emission = Color(colour, 1.0)
		m.emission_energy_multiplier = energy
		if additive or colour.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		if additive:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glows[key] = m
	return _glows[key]


## A soft round falloff, white at its middle to nothing at its rim, for a light with no edge.
static func falloff() -> Texture2D:
	if _falloff == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_falloff = t
	return _falloff


## A material of its own from one of the shared ones, for a thing whose light changes by itself
## (a beacon, a wand).
static func own(material: StandardMaterial3D) -> StandardMaterial3D:
	return material.duplicate()


## Hazard paint: yellow and black on the slant, drawn here so it lies on any face at any height
## with no band to line up (the models' own hazard tiles carry one band across a tile).
static func hazard(metres: float = 1.6) -> StandardMaterial3D:
	var key := "hazard|%.2f" % metres
	if not _skins.has(key):
		var img := Image.create(32, 32, true, Image.FORMAT_RGB8)
		for y in range(32):
			for x in range(32):
				img.set_pixel(x, y, Color("f2c21a") if posmod(x + y, 16) < 8 else Color("17181a"))
		img.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / metres
		m.roughness = 0.9
		_skins[key] = m
	return _skins[key]


## A city block's face at dusk: storeys of windows, some lit, the lit ones glowing. `lit` is the
## share of them lit and `warm` their light; one tile covers `metres` each way.
static func facade(seed_value: int, wall: Color, lit: float = 0.3, warm: Color = Color(1.0, 0.82, 0.5), metres: float = 24.0, energy: float = 1.6) -> StandardMaterial3D:
	var key := "facade|%d|%s|%.2f|%s|%.1f|%.1f" % [seed_value, wall.to_html(), lit, warm.to_html(), metres, energy]
	if not _skins.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var face := Image.create(64, 64, true, Image.FORMAT_RGB8)
		var light := Image.create(64, 64, true, Image.FORMAT_RGB8)
		face.fill(wall)
		light.fill(Color.BLACK)
		for row in range(8):
			for col in range(16):
				var on := rng.randf() < lit
				var glass := warm.darkened(rng.randf_range(0.0, 0.35)) if on else wall.darkened(0.55)
				for y in range(3):
					for x in range(2):
						face.set_pixel(col * 4 + 1 + x, row * 8 + 2 + y, glass)
						if on:
							light.set_pixel(col * 4 + 1 + x, row * 8 + 2 + y, glass)
		face.generate_mipmaps()
		light.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(face)
		m.emission_enabled = true
		m.emission_texture = ImageTexture.create_from_image(light)
		m.emission_energy_multiplier = energy
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / metres
		m.roughness = 1.0
		_skins[key] = m
	return _skins[key]


## Words painted on a wall or the ground, or hung in the air: `size` their height in metres. Flat
## on the ground when `rot` lays them down; unlit, so paint reads in any light.
static func words(parent: Node, text: String, at: Vector3, size: float, colour: Color, rot: Vector3 = Vector3.ZERO, font: Font = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font if font != null else Hud.display_bold()
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.outline_size = 0
	l.modulate = colour
	l.shaded = false
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.position = at
	l.rotation = rot
	parent.add_child(l)
	return l


## What stands still in a place, gathered a mesh a material: every box, drum and roof added is
## laid into its material's one surface, and `build` hangs the lot under a node.
class Batch:
	extends RefCounted

	var _tools: Dictionary = {}   # material -> SurfaceTool
	var _order: Array = []

	func add(mesh: Mesh, xf: Transform3D, material: Material) -> void:
		if not _tools.has(material):
			_tools[material] = SurfaceTool.new()
			_order.append(material)
		(_tools[material] as SurfaceTool).append_from(mesh, 0, xf)

	## A box of `size`, its middle at `at`, turned `rot` (radians, as a node's rotation).
	func box(size: Vector3, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(Basis.from_euler(rot), at), material)

	## A drum or a cone standing on its end: `top` and `bottom` its radii.
	func cyl(top: float, bottom: float, height: float, sides: int, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = sides
		m.rings = 1
		add(m, Transform3D(Basis.from_euler(rot), at), material)

	## A ridge roof or a ramp: a prism of `size`, its ridge along z and `lean` from -1 to 1 where
	## across it the ridge stands (0 in the middle, 1 a lean-to).
	func prism(size: Vector3, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, lean: float = 0.0) -> void:
		var m := PrismMesh.new()
		m.size = size
		m.left_to_right = 0.5 + 0.5 * lean
		add(m, Transform3D(Basis.from_euler(rot), at), material)

	## A ball of few faces: a helmet, a tank's end.
	func ball(radius: float, at: Vector3, material: Material, squash: Vector3 = Vector3.ONE, sides: int = 8) -> void:
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = sides
		m.rings = maxi(2, sides / 2)
		add(m, Transform3D(Basis.from_scale(squash), at), material)

	## The lot as one mesh under `parent`, a surface a material.
	func build(parent: Node, shadows: bool = true) -> MeshInstance3D:
		var mesh := ArrayMesh.new()
		for material in _order:
			(_tools[material] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		_tools = {}
		_order = []
		return mi


## One mesh on a node of its own, for what moves or is lit by itself.
static func part(parent: Node, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## A lamp's beam through the air: a cone of light from `at` down to a pool `radius` wide on the
## ground, added over what stands behind it.
static func beam(parent: Node, at: Vector3, radius: float, colour: Color, strength: float = 0.05) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.2
	m.bottom_radius = radius
	m.height = at.y
	m.radial_segments = 10
	m.rings = 1
	m.cap_top = false
	m.cap_bottom = false
	return part(parent, m, glow(Color(colour, strength), 1.0, true), Vector3(at.x, at.y * 0.5, at.z), false)


## The viewport a place renders in, at the glass's density as the battlefield's is.
static func stage(vp: SubViewport, view_size: Vector2, density: float) -> void:
	vp.size = Vector2i((view_size * density).round())
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Hud.msaa_3d()
	vp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED   # refused by the phone's renderer, as everywhere


## A place's air: its sky or the dark of a room, the light that fills its shade, a little glow so
## lamps and strips bleed as a screen's would, and a haze that takes the far end. Returns the
## Environment, the place's to tune.
static func air(vp: SubViewport, ambient: Color, ambient_energy: float, sky: Sky = null, haze: Color = Color(0, 0, 0, 0), haze_density: float = 0.0) -> Environment:
	var e := Environment.new()
	if sky != null:
		e.background_mode = Environment.BG_SKY
		e.sky = sky
	else:
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(haze, 1.0) if haze.a > 0.0 else Color.BLACK
		e.sky = MechView3D.chrome_sky()   # reflections only, so chrome still shines indoors
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = ambient_energy
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_bloom = 0.1
	e.glow_hdr_threshold = 0.9
	if haze_density > 0.0:
		e.fog_enabled = true
		e.fog_light_color = Color(haze, 1.0)
		e.fog_density = haze_density
		e.fog_sky_affect = 0.0
	var env := WorldEnvironment.new()
	env.environment = e
	vp.add_child(env)
	return e


## The sun, or a place's one key lamp: from `degrees` (its pitch down and its turn), casting.
static func sun(vp: Node, degrees: Vector2, colour: Color, energy: float, reach: float = 260.0) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.rotation_degrees = Vector3(degrees.x, degrees.y, 0.0)
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = reach
	l.shadow_bias = 0.06
	l.shadow_normal_bias = 1.2
	vp.add_child(l)
	return l


## How many metres a model unit of a chassis is in a place: its bounds' bulk set to its class's
## (BULK_M), so a tall narrow Frame and a long low one of one class weigh the same to the eye.
static func frame_metres(size_class: String, bounds: AABB) -> float:
	var bulk := pow(maxf(1.0, bounds.size.x * bounds.size.y * bounds.size.z), 1.0 / 3.0)
	return float(BULK_M.get(size_class, BULK_M["heavy"])) / bulk
