class_name ShellLooks
extends RefCounted
## Trial looks for the rift's shell (Ryan, 22 December: "The look of the barrier still seems less
## like part of the painted world to me. I wonder if we can try a few different ideas for what it
## should look like - not just as hex borders, even"; then: "Yes mock them all up"): five ways the
## seal over the seven hexes beside the rift could stand, each drawn in the painting's own terms
## (letter art at the painting's pixel as DomainGround's is, in the rift's inks, and lightning
## plotted a design pixel at a time as the vortex's own is), and each with its standing state,
## what a Fracture does to it and what the Rupture does. The wall on the seven's outer edges is
## the game's (BattleMapView._draw_wall); Settings.shell_look() stands one of these in its place,
## a debug build's TRIALS or RIFTGATE_SHELL_LOOK on any run, and the page's BARRIER DEMO (or
## RIFTGATE_SHELL_DEBUG=1) runs it through its Fractures and its Rupture over and over. First
## cuts, a session's art, judged running: the looks not chosen leave with this file.
##
## pylons: spires round the seven, one a Fracture the Rupture takes, the rift's lightning chained
## from top to top between two anchors at the field's edge; a Fracture fells one, ends first.
## bramble: the rift's tendrils grown into a thorned thicket over the seven; a Fracture withers
## its share of the hexes to husks, ends first.
## dome: a membrane over the seven and the rift, shimmering; a Fracture runs a crack up it.
## ground: no wall; the seven flooded with the rift's floor, its veins beating out from the mouth
## and lightning crawling on it; a Fracture drains its share of the hexes to a stain.
## storm: the rift's lightning striking down along the seven's outer edge, a scorch where it
## lands; a Fracture thins it.

const LOOKS := ["pylons", "bramble", "dome", "ground", "storm"]   # the five, beside the wall (Settings.SHELL_LOOKS)
const PX := 2.0             # map pixels a design pixel: the painting's (DomainGround.scale_of at the map's hex)
const HEX := 48.0           # BattleMapView.HEX_SIZE, read here so the art's sizes are in one place
const DEBUG_EVERY := 2.4    # seconds a Fracture under the demo: slower than the wall's, a look's Fracture being a share of it
const FALL_S := 0.7         # seconds a Fracture's change takes to play
const FLARE_S := 0.24       # of them, the flare before the thing gives
const TICK_S := 0.085       # seconds a stroke of lightning holds its shape
const ROUGH := 0.62         # each halving's throw against the last: above a half, so a stroke kinks and never waves

## The rift's own inks (art/terrain/rift.png): its tendrils' darks, its purples, its magentas and
## its lightning; `dead` what a spent piece wears, its colour gone to ash and its hot marks out,
## so spent reads from standing by its shape and its light and never by a hue.
const INKS := {
	"alive": {"o": "14161c", "k": "1c151d", "d": "2e1c33", "p": "573d64", "q": "8a6a9c", "m": "6a1b68", "M": "a22f8c", "H": "cf47c1", "h": "f0a0ee", "L": "c0c9e0", "W": "ffffff"},
	"pulse": {"o": "14161c", "k": "1c151d", "d": "2e1c33", "p": "573d64", "q": "8a6a9c", "m": "a22f8c", "M": "cf47c1", "H": "f0a0ee", "h": "ffffff", "L": "ffffff", "W": "ffffff"},
	"dead": {"o": "14161c", "k": "1c151d", "d": "26222b", "p": "45414d", "q": "6f6a7a", "m": "26222b", "M": "45414d", "H": "45414d", "h": "6f6a7a", "L": "6f6a7a", "W": "8d8898"},
}
const BOLT := Color("ffffff")        # a stroke's core
const BOLT_PALE := Color("c0c9e0")   # the vortex's own lightning
const BOLT_EDGE := Color("6a1b68")   # its outline, so it reads on any ground
const BOLT_HOT := Color("f0a0ee")

## Letter art, a row of letters a row of design pixels, "." clear, a one-pixel outline, lit from
## the upper left (DomainGround.SPRITES' terms).
const SPRITES := {
	"spire": [
		"..........oWo..........",
		".........oLWLo.........",
		"......o.oHLWLHo.o......",
		".....oqoMHLWLHMopo.....",
		"......oqoHLWLHopo......",
		"......oqooHLHoopo......",
		".......oqooHoodo.......",
		".......oqqoooddo.......",
		"........oqppHkdo.......",
		"........oqppMkdo.......",
		"........oqppdMdo.......",
		"........oqppdMdo.......",
		"........oqppdHkdo......",
		"........oqppdkMdo......",
		"........oqppdkMdo......",
		"........oqppdkkdo......",
		"........oqppdkkdo......",
		"........oqMpdkkdo......",
		".......oqqMpdkkkdo.....",
		".......oqqMpdkkkdo.....",
		".......oqqMpdkkkdo.....",
		"......oqqpMddkkkdo.....",
		"......oqqppMdkkkdo.....",
		"......oqqppMdkkkdo.....",
		".....oqqpppdMkkkdo.....",
		".....oqqpppddMkkdo.....",
		".....oqqMppddMkkdo.....",
		"....oqqpMppddkMkddo....",
		"....oqqpHppddkMkddo....",
		"....oqqpMppddkkMddo....",
		"....oqqppMpddkkkddo....",
		"...oqqqppMdddkkkddo....",
		"...oqqqpppHddkkkddo....",
		"...oqqqpppdMdkkkkddo...",
		"..oqqqppppddMkkkkddo...",
		"..oqqqppppdddkMkkddo...",
		"..oqqqppppdddkkHkkddo..",
		"..oqqqppppdddkkMkkddo..",
		".oqqqpppppdddkkkMkddo..",
		".oqqqpppppdddkkkMkddo..",
		".oqqqpppppddddkkkkkddo.",
		".oqqqMppppddddkkkkkddo.",
		"oqqqqMpppddddkkkkkkddo.",
		"oqqqqMppppddddkkkkkkddo",
		".ooooooooooooooooooooo.",
	],
	"stump": [
		".........o.o...........",
		"........oqoko..........",
		".......oqpooko.o.o.....",
		".....ooqppdokkopopo....",
		"....oqqppddkkkkopo.....",
		"...oqqppppddkkkkko.....",
		"..oqqqpppdddkkkkkkoo...",
		".oqqqpppppdddkkkkkkko..",
		"oqqqqppppddddkkkkkkkko.",
		"oqqqqpppppddddkkkkkkkko",
		".ooooooooooooooooooooo.",
	],
	"anchor": [
		".....oWo.....",
		"....oLWLo....",
		"...oHLWLHo...",
		"...oqHLHpo...",
		"...oqoHopo...",
		"....oqodo....",
		"...oqpMkko...",
		"...oqpMkko...",
		"...oqpdMko...",
		"...oqpdMko...",
		"..oqqpdMkko..",
		"..oqqpdMkko..",
		"..oqqpMkkko..",
		".oqqpMddkkko.",
		".oqqMpddkkko.",
		".oqqMpddkkko.",
		"oqqpMpddkkkko",
		"oqqppMddkkkko",
		"oqqpppMdkkkko",
		"qqqpppddMkkkk",
		"ooooooooooooo",
	],
	"cane_a": [
		"........o.....................",
		".....ooopooo..................",
		"....oqHMqddLooo...............",
		"....oopddkddopqooo............",
		"...oppqoookddopdHMo...........",
		"...oopdo.ookdppkddooo.........",
		"..oLqpo.oLooqHMqkkdpLo........",
		"...opdooLLpqppddddHMoo........",
		"...opoopopppdddpkddddpo.......",
		"..opdopoqqqdokdookddddo.o.....",
		".opqooopdpdo.odoookddddopo....",
		"..opoqpdopo..okdLookddqdo.o...",
		".oppqqpqqdo...odo..okddkdoqo..",
		".oqdppdopo....odo...okdpddoo..",
		".opqpdopdo....oddo...oddkddpo.",
		"opppdoopo.....okdo...okddkdo..",
		"oqpqooqdo......odo....oddokdo.",
		"oqpdoopo.......odo....odkooddo",
		"okkkooko.......oko....okkookko",
		"oddo..o.........o......oko.oko",
	],
	"husk_a": [
		".........o.....o..............",
		"........oqoooooqooo...........",
		"....oooopqpppddpdddooooo......",
		"...oqpqppddkpqpddkdddddqooo...",
		"..oqppqpqppppdpkddddddddoqqo..",
		".oppdppppppddododdkkkkdkddddo.",
		".oqdodddqddoo.ookddoooddkdkkdo",
		"okkkokkkkkko...okkko.okkkkkkko",
		"oddo.oooooo.....ooko..okoooko.",
	],
	"cane_b": [
		"............o...........",
		"........ooooqo..o.......",
		"......oopHMdqooopo......",
		".....oLopppppddHMo......",
		"....opopqpqkddkddLo.....",
		"....ooqpddHMkdLkddoo....",
		"...oLppdqddddddokdopo...",
		"...oqpqpdokkdddookdoo...",
		"..opppppo.ookddpooddqo..",
		".oopppqdo...okddoqkdoo..",
		"oqoqqpdo.....okddooddpo.",
		".oppppo......oqddookdo..",
		".oppqpo.......odkdpodo..",
		"oqpqpdo.......oddddokdo.",
		"opdppo........okdkdoodo.",
		"okkkko........okkkkkokko",
		"ododo..........okokkooko",
	],
	"husk_b": [
		".................o........",
		"........o.oooooooqo.......",
		".......oqoqpqddddqoo......",
		".....ooqpqppqppdddddoo....",
		"....oqqppdpddddkkdddodooo.",
		"..ooopppdodooooookdddkoddo",
		".oqppdddo.o......okddookko",
		"okkkkkkko........okkkookko",
		"odddddoo..........ooko.oo.",
	],
	"cane_c": [
		"...............o..........",
		"............o.oLoooo......",
		"...........opoqHMHMpo.....",
		"..........o.opppdddooo....",
		".........oqopqddkkddpqo...",
		"........oqoppdoooodddoo...",
		".....o.oHMdddoo..okddopo..",
		"....opopdppqddLooookddo...",
		"....oopdoopdkdHMppooddo...",
		"...oLqpooppppqddddoLddpo..",
		"....opdLppdppdkdkddokddLo.",
		"...opdoopqpqdooddkdooddo..",
		"..oppopoqppdo.okdopdpkdo..",
		"..opqooppqpo...oddoddpddo.",
		"..opdoopppdo...okdokdqddo.",
		".oqpoqoqqpo.....okdLddddqo",
		".opqooppqpo......odokdkdpo",
		"oppdoopppdo......oddpkdddo",
		".opoopdppo.......okdoodddo",
		".oqooqqqpo........odoodddo",
		"opdoopppdo........okdokddo",
		"okkookkkko........okkokkko",
		"odo..oddo..........okoooko",
	],
	"husk_c": [
		".............ooooooo.........",
		"......oooooooppddpqdooo......",
		".....oppqppdodpqppdddddo.....",
		"...ooodpppqpdddddqdkkkddoo.o.",
		".ooqpppqdddqpqkddoddddkdddoqo",
		"opppddddoooppdokkdkkkkddddddo",
		"odppoooo..oqdo.ookooookkddddo",
		"okkko....okkko..okko.okkkkkko",
		"odoo.....oddo....oko..ooookko",
	],
	"cane_d": [
		"............o.........",
		".........o.oqoo.o.....",
		"......ooopoHMddopo....",
		"....ooppddHMdkkddoo...",
		"...oLppqkpddHMLkdoLo..",
		"..o.opddpqdkdddokdoo..",
		".opoqdpppdookdddoddpo.",
		".oopppqqdo..okdddkdo..",
		"oqopqppdo....okddddoo.",
		".opqqppo......okddkdqo",
		".opppqdo.......okdddo.",
		"oqppppo.........oddddo",
		"oqpqpdo.........okdddo",
		"odppqo...........oddko",
		"okkkko...........okkko",
		".oddo.............okko",
	],
	"husk_d": [
		"....o.o..o..o........",
		"...oqoqooqooqoo......",
		".ooopppdddddddqooo...",
		"oqpppqpppkkddddddqo..",
		".oppppdddookkkkkdddo.",
		".okkkkkkkookkkkkkkkko",
		"..odooooo..oooookkkko",
	],
}
const SPIRE_TOP := 41.0    # design pixels from a spire's foot to its crystal's middle
const ANCHOR_TOP := 18.0   # and an anchor's

static var _textures := {}

var _view: BattleMapView
var _geo := {}
var _geo_key := ""


func _init(view: BattleMapView) -> void:
	_view = view


## How many of the seven's hexes `count` Fractures of `need` have spent, for the looks that spend
## hexes: six by the last Fracture before the Rupture, the boss's own left for it.
static func spent_hexes(count: int, need: int) -> int:
	if need <= 1:
		return 0
	return clampi(roundi(float(count) * 6.0 / float(need - 1)), 0, 6)


## Each spent hex's place round the rift -> the number of the Fracture that spent it, in
## `order` (BattleMapView.SHELL_CRACK_ORDER: the ends first, the boss's last).
static func spent(count: int, need: int, order: Array) -> Dictionary:
	var out := {}
	for k in range(1, count + 1):
		for j in range(spent_hexes(k - 1, need), spent_hexes(k, need)):
			out[int(order[j])] = k - 1
	return out


## Places 0 to n-1 in the order they give: the ends first, the middle last.
static func ends_first(n: int) -> Array:
	var out: Array = []
	for j in range(n):
		out.append(j / 2 if j % 2 == 0 else n - 1 - j / 2)
	return out


## What the look stands on the field this frame, each {"y" (its place down the glass, for the
## order the field is drawn in), "draw" (a Callable), "rect" (what it covers, in map space, so a
## machine in front of it is drawn over it)}. `now` is the shell's state (BattleMapView._shell_now).
func items(map: BattleMap, now: Dictionary, look: String) -> Array:
	var g := _geometry(map)
	if g.is_empty():
		return []
	match look:
		"pylons":
			return _pylons(g, now)
		"bramble":
			return _bramble(g, now)
		"dome":
			return _dome(g, now)
		"storm":
			return _storm(g, now)
	return []


## What the look lays on the ground, under the rift, the overlays and everything standing: drawn
## here, and what it covers returned (map space).
func draw_ground(map: BattleMap, now: Dictionary, look: String) -> Array:
	var g := _geometry(map)
	if g.is_empty():
		return []
	match look:
		"ground":
			return _ground(g, now)
		"storm":
			return _scorch(g, now)
	return []


# --- the seven's geometry ---

## The seven as the looks read them, found once a map and a view: "hexes" (in order round the
## rift), "inside" (them and the rift's five), "ring" (the corners of their outer edge in order
## from one end of the rift's row to the other, each {"p" (its place on the grid), "at" (where a
## thing stands there, on the glass)}), "run" (map pixels along the ring to each corner) and its
## "length", "mouth" (the middle of the rift's five on the glass; "mouth_grid" on the grid), "eye"
## (the vortex's) and "hull" (round all twelve).
func _geometry(map: BattleMap) -> Dictionary:
	var key := "%d/%s/%s" % [map.get_instance_id(), str(MapOrient.wall_left), str(_view._origin)]
	if key == _geo_key:
		return _geo
	_geo_key = key
	_geo = {}
	var hexes := map.shell_hexes()
	var inside := {}
	for h in hexes:
		inside[h] = true
	for r in map.rift_hexes:
		inside[r] = true
	var verts := {}    # a corner's cell -> {"p", "hexes" (those meeting at it), "edges"}
	var edges: Array = []
	for i in range(hexes.size()):
		var corners := MapOrient.corners(_view.base(hexes[i]), HEX)
		for n in Hex.neighbors(hexes[i]):
			if not map.has(n) or inside.has(n):
				continue
			var nc: Vector2 = _view.base(n)
			var order := range(6)
			order.sort_custom(func(x: int, y: int) -> bool: return corners[x].distance_to(nc) < corners[y].distance_to(nc))
			var e := {"plate": i, "ends": []}
			for k in [order[0], order[1]]:
				var p: Vector2 = corners[k]
				var cell := Vector2i(roundi(p.x / 4.0), roundi(p.y / 4.0))
				if not verts.has(cell):
					verts[cell] = {"p": p, "hexes": {}, "edges": []}
				verts[cell]["hexes"][hexes[i]] = true
				verts[cell]["hexes"][n] = true
				(verts[cell]["edges"] as Array).append(edges.size())
				(e["ends"] as Array).append(cell)
			edges.append(e)
	if edges.is_empty():
		return _geo
	# The chain from one end to the other: an end is a corner one stretch reaches; it starts
	# from the end the first hex round the rift stands at.
	var start = null
	for cell in verts:
		if (verts[cell]["edges"] as Array).size() == 1:
			var ei := int(verts[cell]["edges"][0])
			if start == null or int(edges[ei]["plate"]) < int(edges[int(verts[start]["edges"][0])]["plate"]):
				start = cell
	if start == null:
		start = (edges[0]["ends"] as Array)[0]
	var chain: Array = [start]
	var used := {}
	var at = start
	while true:
		var next := -1
		for ei in verts[at]["edges"]:
			if not used.has(ei):
				next = int(ei)
				break
		if next < 0:
			break
		used[next] = true
		var ends: Array = edges[next]["ends"]
		at = ends[1] if ends[0] == at else ends[0]
		chain.append(at)
	var ring: Array = []
	var run: Array = []
	var along := 0.0
	for i in range(chain.size()):
		var v: Dictionary = verts[chain[i]]
		var p: Vector2 = v["p"]
		# On the seal's own ground, or on top of what is raised in front of it. Raised ground behind
		# shows its face above the foot and never lifts it, where the wall climbs both.
		var top := -INF
		for h in v["hexes"]:
			if inside.has(h) or _view.base(h).y > p.y:
				top = maxf(top, _stands(map, h))
		if i > 0:
			along += p.distance_to(ring[i - 1]["p"])
		ring.append({"p": p, "at": Vector2(p.x, p.y - top)})
		run.append(along)
	var mouth := Vector2.ZERO
	var mouth_grid := Vector2.ZERO
	for r in map.rift_hexes:
		mouth += _view.center(r)
		mouth_grid += _view.base(r)
	mouth /= float(maxi(1, map.rift_hexes.size()))
	mouth_grid /= float(maxi(1, map.rift_hexes.size()))
	# The vortex's eye: the middle of its picture as the map stands it (BattleMapView._draw_rift).
	var eye: Vector2 = _view.center(_view.rift_foot(map)) + Vector2(BattleMapView.rift_shift(), HEX * BattleMapView.rift_drop() - 128.0)
	# Round the seven and the rift's five together: the hull of every corner of the twelve.
	var all := PackedVector2Array()
	for h in inside:
		all.append_array(MapOrient.corners(_view.center(h), HEX))
	_geo = {"hexes": hexes, "inside": inside, "ring": ring, "run": run, "length": along,
		"mouth": mouth, "mouth_grid": mouth_grid, "eye": eye, "hull": Geometry2D.convex_hull(all)}
	return _geo


## How high a hex's ground stands on the glass: its column's lift, and a range's footing on it as
## the painting stands it (BattleMapView._ledge reads the same).
func _stands(map: BattleMap, h: Vector2i) -> float:
	var top: float = _view._lift_at(h)
	if map.terrain_of(h) == BattleMap.Terrain.MOUNTAIN:
		var look: Dictionary = DomainGround.RANGE_LOOKS.get(str(map.wall_look.get(h, "")), {})
		top += float(look.get("lift", 0)) * DomainGround.scale_of(HEX)
	return top


## The ring's corner nearest `f` of the way along it: never one of its two ends, nor the one
## straight in front of the boss's own hex (with the wall at the bottom), where a pylon would
## stand over the boss.
func _corner_at(g: Dictionary, f: float) -> int:
	var run: Array = g["run"]
	var boss: Vector2 = _view.base(g["hexes"][int(BattleMapView.SHELL_CRACK_ORDER.back())])
	var want := float(g["length"]) * f
	var best := -1
	for i in range(1, run.size() - 1):
		var p: Vector2 = g["ring"][i]["p"]
		if absf(p.x - boss.x) < HEX * 0.25 and p.y > boss.y:
			continue
		if best < 0 or absf(float(run[i]) - want) < absf(float(run[best]) - want):
			best = i
	return maxi(1, best)


## Where a thing stands `f` of the way along the ring, between its corners.
func _ring_at(g: Dictionary, f: float) -> Vector2:
	var ring: Array = g["ring"]
	var run: Array = g["run"]
	var want := float(g["length"]) * clampf(f, 0.0, 1.0)
	for i in range(1, run.size()):
		if float(run[i]) >= want:
			var span := float(run[i]) - float(run[i - 1])
			return (ring[i - 1]["at"] as Vector2).lerp(ring[i]["at"], (want - float(run[i - 1])) / maxf(0.001, span))
	return ring[ring.size() - 1]["at"]


## Seconds since the hex at `place` round the rift was spent, or -1 while it stands.
func _spent_for(now: Dictionary, place: int) -> float:
	var cracked: Dictionary = now["cracked"]
	if not cracked.has(place):
		return -1.0
	return _view._ring_t - float((now["crack_at"] as Dictionary).get(int(cracked[place]), -1.0e6))


# --- the pieces every look draws with ---

static func _h(a: int, b: int) -> float:
	return fmod(absf(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453), 1.0)


static func _sprite(name: String, ink: String, mirror := false) -> ImageTexture:
	var ck := "%s/%s/%d" % [name, ink, int(mirror)]
	if _textures.has(ck):
		return _textures[ck]
	var rows: Array = SPRITES[name]
	var inks: Dictionary = INKS[ink]
	var w := 0
	for row in rows:
		w = maxi(w, str(row).length())
	var s := int(PX)
	var img := Image.create_empty(w * s, rows.size() * s, false, Image.FORMAT_RGBA8)
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			if row[x] != ".":
				img.fill_rect(Rect2i(x * s, y * s, s, s), Color(str(inks[row[x]])))
	if mirror:
		img.flip_x()
	var tex := ImageTexture.create_from_image(img)
	_textures[ck] = tex
	return tex


static func _snap(p: Vector2) -> Vector2:
	return (p / PX).floor() * PX


## Where a sprite standing on `foot` is drawn: its foot's middle there, on the painting's pixel.
static func _stood(tex: Texture2D, foot: Vector2) -> Rect2:
	var ts := tex.get_size()
	return Rect2(_snap(foot - Vector2(ts.x * 0.5, ts.y - PX)), ts)


## A stroke of lightning's corners through `via` (two points or more): each leg halved and thrown
## aside `depth` times over, each throw `ROUGH` of the last, by `seed` alone.
static func _stroke(via: PackedVector2Array, seed: int, sway: float, depth := 4) -> PackedVector2Array:
	var pts := via
	var amp := via[0].distance_to(via[via.size() - 1]) * sway
	for d in range(depth):
		var next := PackedVector2Array()
		for i in range(pts.size() - 1):
			var side := (pts[i + 1] - pts[i]).orthogonal().normalized()
			next.append(pts[i])
			next.append((pts[i] + pts[i + 1]) * 0.5 + side * (_h(seed, d * 97 + i) - 0.5) * 2.0 * amp)
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= ROUGH
	return pts


## The design pixels a line through `pts` passes, in order.
static func _cells(pts: PackedVector2Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(pts.size() - 1):
		var p := pts[i] / PX
		var q := pts[i + 1] / PX
		var n := maxi(1, int(ceil(maxf(absf(q.x - p.x), absf(q.y - p.y)))))
		for s in range(n + 1):
			var cell := Vector2i(p.lerp(q, float(s) / float(n)).floor())
			if out.is_empty() or out[out.size() - 1] != cell:
				out.append(cell)
	return out


## The same line as few rectangles as may be, in map space: a run along a row or a column is one.
static func _runs(pts: PackedVector2Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cells := _cells(pts)
	var from := cells[0]
	var to := from
	var way := Vector2i.ZERO
	for i in range(1, cells.size() + 1):
		if i < cells.size():
			var step := cells[i] - to
			if absi(step.x) + absi(step.y) == 1 and (way == Vector2i.ZERO or way == step):
				way = step
				to = cells[i]
				continue
		out.append(Rect2(Vector2(from.min(to)) * PX, Vector2((to - from).abs() + Vector2i.ONE) * PX))
		if i < cells.size():
			from = cells[i]
			to = from
			way = Vector2i.ZERO
	return out


## A line's runs drawn, `fat` design pixels wider all round.
func _lay(runs: Array[Rect2], col: Color, fat := 0) -> void:
	for r in runs:
		_view.draw_rect(r.grow(float(fat) * PX), col)


## Lightning inked as the rift's own is, pale on a dark edge so it reads on any ground; `hot`
## heavier and white.
func _ink(runs: Array[Rect2], hot: bool, pale: bool) -> void:
	_lay(runs, BOLT_EDGE, 2 if hot else 1)
	if hot:
		_lay(runs, BOLT_HOT, 1)
	_lay(runs, BOLT_PALE if pale and not hot else BOLT)


var _struck := {}       # this tick's strokes, each worked out once: its runs, then its forks' (_bolt)
var _struck_tick := -1

## A stroke of lightning through `via`, a fork or two thrown off it. `key` names the stroke, so each
## holds its own shape a tick (TICK_S) and takes another.
func _bolt(via: PackedVector2Array, key: int, sway: float, hot := false) -> void:
	var tick := int(_view._ring_t / TICK_S)
	if tick != _struck_tick:
		_struck_tick = tick
		_struck = {}
	var id := hash([via, key, hot])
	if not _struck.has(id):
		var seed := key * 131 + tick
		var pts := _stroke(via, seed, sway)
		var reach := via[0].distance_to(via[via.size() - 1])
		var lines: Array = [_runs(pts)]
		for f in range(2 if hot else (1 if _h(seed, 5) < 0.6 else 0)):
			var at := 2 + int(_h(seed, 11 + f) * float(pts.size() - 5))
			var turn := (0.5 + 0.5 * _h(seed, 13 + f)) * (1.0 if _h(seed, 17 + f) < 0.5 else -1.0)
			var dir := (pts[at + 1] - pts[at - 1]).normalized().rotated(turn)
			var tip := pts[at] + dir * minf(HEX * 0.9, reach * (0.10 + 0.14 * _h(seed, 19 + f)))
			lines.append(_runs(_stroke(PackedVector2Array([pts[at], tip]), seed + 7 + f, 0.22, 3)))
		_struck[id] = lines
	var struck: Array = _struck[id]
	for f in range(1, struck.size()):
		_ink(struck[f], false, true)
	_ink(struck[0], hot, tick % 3 == 0)


## A spark where something lets go: pixels thrown out from `at`, `f` (0 to 1) of the way through.
func _spark(at: Vector2, key: int, f: float, reach: float, count := 10) -> void:
	for i in range(count):
		var ang := TAU * (float(i) + _h(key, i)) / float(count)
		var far := reach * (0.35 + 0.65 * _h(key, i + 40)) * (1.0 - pow(1.0 - f, 2.0))
		var p := _snap(at + Vector2(cos(ang), sin(ang) * 0.7) * far + Vector2(0.0, reach * 0.5 * f * f))
		var size := PX * (2.0 if f < 0.7 else 1.0)
		_view.draw_rect(Rect2(p, Vector2(size, size)), Color(BOLT if i % 2 == 0 else BOLT_HOT, 1.0 - f * f))


# --- pylons ---

func _pylons(g: Dictionary, now: Dictionary) -> Array:
	var out: Array = []
	var need := maxi(1, int(now["need"]))
	var count := mini(int(now["count"]), need)
	var burst := float(now["burst"])
	var t: float = _view._ring_t
	var ring: Array = g["ring"]
	var order := ends_first(need)
	# Seconds since each pylon fell; one the Rupture takes falls as the burst begins.
	var fell := {}
	for k in range(count):
		fell[int(order[k])] = t - float((now["crack_at"] as Dictionary).get(k, -1.0e6))
	if burst >= 0.0:
		for i in range(need):
			if not fell.has(i):
				fell[i] = burst * BattleMapView.SHELL_BURST_S
	var fade := 1.0 - clampf((burst - 0.45) / 0.55, 0.0, 1.0) if burst >= 0.0 else 1.0
	# The chain the lightning runs: an anchor at each end, the pylons still standing between.
	var posts: Array = [{"foot": ring[0]["at"], "top": ANCHOR_TOP, "hot": false}]
	for i in range(need):
		var foot: Vector2 = ring[_corner_at(g, (float(i) + 0.5) / float(need))]["at"]
		var age := float(fell.get(i, -1.0))
		var standing := age < 0.0 or age < FLARE_S
		if standing:
			posts.append({"foot": foot, "top": SPIRE_TOP, "hot": age >= 0.0})
		out.append({"y": foot.y, "rect": _stood(_sprite("spire", "alive"), foot).grow(PX * 4.0),
			"draw": _draw_pylon.bind(foot, i, age, fade)})
	posts.append({"foot": ring[ring.size() - 1]["at"], "top": ANCHOR_TOP, "hot": false})
	for e in [0, posts.size() - 1]:
		var foot: Vector2 = posts[e]["foot"]
		out.append({"y": foot.y, "rect": _stood(_sprite("anchor", "alive"), foot),
			"draw": _draw_anchor.bind(foot, e, fade, burst < 0.0 or burst < 0.2)})
	if burst < 0.0 or burst < 0.2:
		for i in range(posts.size() - 1):
			var a: Vector2 = _snap(posts[i]["foot"]) - Vector2(0.0, float(posts[i]["top"]) * PX)
			var b: Vector2 = _snap(posts[i + 1]["foot"]) - Vector2(0.0, float(posts[i + 1]["top"]) * PX)
			var hot: bool = bool(posts[i]["hot"]) or bool(posts[i + 1]["hot"]) or burst >= 0.0
			out.append({"y": maxf(posts[i]["foot"].y, posts[i + 1]["foot"].y) + 0.5,
				"rect": Rect2(a, Vector2.ZERO).expand(b).grow(HEX * 0.3),
				"draw": _draw_arc.bind(a, b, i, hot)})
	return out


func _draw_pylon(foot: Vector2, i: int, age: float, fade: float) -> void:
	var t: float = _view._ring_t
	if age >= FLARE_S:
		# Fallen: its stump, and for a moment what it threw.
		var stump := _sprite("stump", "dead", i % 2 == 1)
		_view.draw_texture_rect(stump, _stood(stump, foot), false, Color(1, 1, 1, fade))
		var f := (age - FLARE_S) / (FALL_S - FLARE_S)
		if f < 1.0:
			# The spire going down into its own stump, shaking, and what it throws.
			var tex := _sprite("spire", "pulse", i % 2 == 1)
			var whole := _stood(tex, foot + Vector2(PX * (1.0 if int(t / 0.04) % 2 == 0 else -1.0), 0.0))
			var left := _snap(Vector2(0.0, whole.size.y * (1.0 - f))).y
			_view.draw_texture_rect_region(tex, Rect2(whole.position + Vector2(0.0, whole.size.y - left), Vector2(whole.size.x, left)),
				Rect2(0.0, 0.0, whole.size.x, left), Color(1, 1, 1, fade))
			_spark(foot - Vector2(0.0, left), 700 + i, f, HEX * 0.8, 18)
		return
	var hot := age >= 0.0
	var beat := hot or sin(t * 3.1 + float(i) * 1.7) > 0.55
	var tex := _sprite("spire", "pulse" if beat else "alive", i % 2 == 1)
	var shake := Vector2(PX * (1.0 if int(t / 0.04) % 2 == 0 else -1.0), 0.0) if hot else Vector2.ZERO
	_view.draw_texture_rect(tex, _stood(tex, foot + shake), false)
	if hot:
		_spark(foot - Vector2(0.0, SPIRE_TOP * PX), 300 + i, age / FLARE_S, HEX * 0.35, 8)


func _draw_anchor(foot: Vector2, i: int, fade: float, lit: bool) -> void:
	var t: float = _view._ring_t
	var tex := _sprite("anchor", ("pulse" if sin(t * 3.1 + float(i)) > 0.55 else "alive") if lit else "dead", i > 0)
	_view.draw_texture_rect(tex, _stood(tex, foot), false, Color(1, 1, 1, fade))


func _draw_arc(a: Vector2, b: Vector2, i: int, hot: bool) -> void:
	_bolt(PackedVector2Array([a, b]), 11 + i, 0.1, true)   # heavy always: the chain is the seal
	if hot:
		_bolt(PackedVector2Array([a, b]), 51 + i, 0.2)
	for p in [a, b]:
		_view.draw_rect(Rect2(_snap(p) - Vector2(PX, PX), Vector2(PX, PX) * 2.0), BOLT)


# --- bramble ---

const CANES := ["a", "b", "c", "d"]
const CLUMPS := 6   # the clumps a hex wears: five round its middle and one on it

func _bramble(g: Dictionary, now: Dictionary) -> Array:
	var out: Array = []
	var hexes: Array = g["hexes"]
	var burst := float(now["burst"])
	# What stands on a hex of the seven keeps its middle clear, and a cache its front too.
	var held := {}
	for u in _view.field.units:
		held[u.pos] = 1
	for c in _view.caches_shown():
		held[c["pos"]] = 2
	var turn := TAU * 0.05   # off the hex's own lines, so the thicket never reads as a border
	for i in range(hexes.size()):
		var h: Vector2i = hexes[i]
		var c: Vector2 = _view.center(h)
		var age := _spent_for(now, i)
		for k in range(CLUMPS):
			var off := Vector2.ZERO if k == CLUMPS - 1 else Vector2.from_angle(TAU * float(k) / float(CLUMPS - 1) + turn) * HEX * 0.5
			if held.has(h) and (k == CLUMPS - 1 or (int(held[h]) == 2 and off.y > HEX * 0.2)):
				continue
			var key := i * 7 + k
			var foot := c + off + Vector2((_h(key, 6) - 0.5) * 10.0, 10.0 + (_h(key, 7) - 0.5) * 8.0)
			var late := age - float(k) * 0.05 if age >= 0.0 else -1.0
			out.append({"y": foot.y, "rect": Rect2(foot - Vector2(HEX * 0.7, HEX), Vector2(HEX * 1.4, HEX * 1.1)),
				"draw": _draw_cane.bind(foot, key, late, burst, g["mouth"])})
		# Now and then the rift's lightning jumps the canes of a hex still standing.
		var tick := int(_view._ring_t / (TICK_S * 2.0))
		if age < 0.0 and burst < 0.0 and _h(tick, i * 13 + 5) < 0.22:
			var a := c + Vector2.from_angle(_h(tick, i + 20) * TAU) * HEX * 0.5 - Vector2(0.0, HEX * 0.3)
			var b := c + Vector2.from_angle(_h(tick, i + 40) * TAU) * HEX * 0.5 - Vector2(0.0, HEX * 0.3)
			out.append({"y": c.y + HEX, "rect": Rect2(c - Vector2(HEX, HEX), Vector2(HEX, HEX) * 2.0),
				"draw": _bolt.bind(PackedVector2Array([a, b]), 900 + i, 0.2)})
	return out


func _draw_cane(foot: Vector2, key: int, age: float, burst: float, mouth: Vector2) -> void:
	var t: float = _view._ring_t
	var kind: String = CANES[int(_h(key, 1) * 4.0) % 4]
	var mirror := _h(key, 2) < 0.5
	var alpha := 1.0
	var at := foot
	if burst >= 0.0:
		# Thrown up and out from the mouth, and gone.
		var e := 1.0 - pow(1.0 - burst, 2.0)
		at += (foot - mouth).normalized() * HEX * 1.5 * e + Vector2(0.0, -HEX * 1.1 * sin(e * PI * 0.8))
		alpha = 1.0 - burst
	if age >= FLARE_S:
		var husk := _sprite("husk_" + kind, "dead", mirror)
		_view.draw_texture_rect(husk, _stood(husk, at), false, Color(1, 1, 1, alpha))
		var f := (age - FLARE_S) / (FALL_S - FLARE_S)
		if f < 1.0 and burst < 0.0:
			_spark(at - Vector2(0.0, HEX * 0.3), 500 + key, f, HEX * 0.45, 6)
		return
	var hot := age >= 0.0 or (burst >= 0.0 and burst < 0.15)
	var beat := hot or sin(t * 2.3 + _h(key, 3) * TAU) > 0.7
	var tex := _sprite("cane_" + kind, "pulse" if beat else "alive", mirror)
	var breathe := Vector2(0.0, PX if burst < 0.0 and sin(t * 1.3 + _h(key, 4) * TAU) > 0.5 else 0.0)
	_view.draw_texture_rect(tex, _stood(tex, at + breathe), false, Color(1, 1, 1, alpha))


# --- ground ---

const POOL_HALF := 26   # design pixels from a pool's middle to its picture's edge
const POOL := {"floor": "140a1f", "swirl": "24103a", "crest": "3d1250", "pit": "0b0510", "edge": "14161c", "lip": "573d64",
	"vein": "a22f8c", "vein_hot": "f0a0ee", "stain": "26222b", "stain_pale": "45414d"}

## One hex of the flooded ground, painted once: its body (the rift's floor, the vortex's arms
## turning on out of the mouth across it, a shore where it meets ground that is not the seven's or
## the rift's), its veins apart, so they can beat, and the stain it drains to.
func _pool(g: Dictionary, i: int) -> Dictionary:
	if not g.has("pools"):
		g["pools"] = {}
	if (g["pools"] as Dictionary).has(i):
		return g["pools"][i]
	var h: Vector2i = g["hexes"][i]
	var grid: Vector2 = _view.base(h)
	var corners := MapOrient.corners(Vector2.ZERO, HEX)
	var side := POOL_HALF * 2
	var body := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var veins := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var stain := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var shores: Array = []   # the hex's edges the flood ends at
	for n in Hex.neighbors(h):
		if (g["inside"] as Dictionary).has(n):
			continue
		var nc: Vector2 = _view.base(n) - grid
		var order := range(6)
		order.sort_custom(func(x: int, y: int) -> bool: return corners[x].distance_to(nc) < corners[y].distance_to(nc))
		shores.append([corners[order[0]], corners[order[1]]])
	var mouth: Vector2 = g["mouth_grid"]
	var reach := HEX * 1.05
	for y in range(side):
		for x in range(side):
			var p := Vector2(float(x - POOL_HALF) + 0.5, float(y - POOL_HALF) + 0.5) * PX
			if p.length() > reach or not Geometry2D.is_point_in_polygon(p, corners):
				continue
			var at := grid + p   # this pixel on the grid: the pattern runs on across the seven
			var cell := Vector2i(floori(at.x / PX), floori(at.y / PX))
			var d := 1.0e6
			for sh in shores:
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, sh[0], sh[1])))
			d /= PX
			var inset := maxf(0.5, 1.6 + 1.3 * sin(at.x * 0.21 + at.y * 0.13) + 0.9 * sin(at.y * 0.31 - at.x * 0.07))
			if d < inset:
				continue
			var dither := posmod(cell.x + cell.y, 2) == 0
			if d < inset + 1.0:
				body.set_pixel(x, y, Color(str(POOL["edge"])))
				if posmod(cell.x + cell.y, 3) != 0:
					stain.set_pixel(x, y, Color(str(POOL["edge"])))
				continue
			if dither and _h(cell.x, cell.y + 9) < 0.8:
				stain.set_pixel(x, y, Color(str(POOL["stain_pale" if _h(cell.x + 3, cell.y) < 0.2 else "stain"])))
			if d < inset + 2.0:
				body.set_pixel(x, y, Color(str(POOL["lip"])))
				continue
			var rel := at - mouth
			var turn := rel.length() * 0.085 - rel.angle() * 2.0 + 0.9 * sin(at.x * 0.05 + at.y * 0.07)
			var v := sin(turn)
			var ink: String = POOL["floor"]
			if _h(cell.x / 2, cell.y / 2 + 77) < 0.07:
				ink = POOL["pit"]
			elif v > 0.74:
				ink = POOL["crest"]
			elif v > 0.3 or (v > 0.1 and dither):
				ink = POOL["swirl"]
			body.set_pixel(x, y, Color(ink))
			if absf(wrapf(turn - 1.9, -PI * 0.5, PI * 0.5)) < 0.13:
				veins.set_pixel(x, y, Color(str(POOL["vein_hot" if _h(cell.x, cell.y) < 0.3 else "vein"])))
	var made := {"body": ImageTexture.create_from_image(body), "veins": ImageTexture.create_from_image(veins),
		"stain": ImageTexture.create_from_image(stain)}
	g["pools"][i] = made
	return made


func _ground(g: Dictionary, now: Dictionary) -> Array:
	var rects: Array = []
	var t: float = _view._ring_t
	var hexes: Array = g["hexes"]
	var burst := float(now["burst"])
	var gone := 1.0 - burst if burst >= 0.0 else 1.0
	var wet: Array = []   # the hexes still flooded, for the lightning
	for i in range(hexes.size()):
		var pool := _pool(g, i)
		var c: Vector2 = _view.center(hexes[i])
		var r := Rect2(_snap(c) - Vector2(POOL_HALF, POOL_HALF) * PX, Vector2(POOL_HALF, POOL_HALF) * 2.0 * PX)
		rects.append(r)
		var age := _spent_for(now, i)
		var dry := clampf((age - FLARE_S) / (FALL_S - FLARE_S), 0.0, 1.0) if age >= 0.0 else 0.0
		if dry > 0.0:
			_view.draw_texture_rect(pool["stain"], r, false, Color(1, 1, 1, dry * gone))
		if dry < 1.0:
			_view.draw_texture_rect(pool["body"], r, false, Color(1, 1, 1, (1.0 - dry) * gone))
			# The veins beat out from the mouth, a hex after a hex; one draining burns white first.
			var hot := age >= 0.0 or (burst >= 0.0 and burst < 0.2)
			var beat := 1.0 if hot else 0.3 + 0.7 * (0.5 + 0.5 * sin(t * 2.6 - c.distance_to(g["mouth"]) * 0.03))
			_view.draw_texture_rect(pool["veins"], r, false, Color(1, 1, 1, beat * (1.0 - dry) * gone))
			if hot:
				_view.draw_texture_rect(pool["veins"], r.grow(PX), false, Color(1, 1, 1, 0.6 * gone))
			if age < 0.0:
				wet.append(c)
	# The rift's lightning crawling on what is still flooded.
	if burst < 0.0 or burst < 0.25:
		var tick := int(t / (TICK_S * 2.0))
		for j in range(mini(4, wet.size())):
			var c: Vector2 = wet[int(_h(tick, j * 5 + 1) * float(wet.size())) % wet.size()]
			var a := c + Vector2.from_angle(_h(tick, j + 20) * TAU) * HEX * 0.62 * _h(tick, j + 30)
			var b := c + Vector2.from_angle(_h(tick, j + 40) * TAU) * HEX * 0.62
			_bolt(PackedVector2Array([a, b]), 800 + j, 0.24, burst >= 0.0)
	return rects


# --- storm ---

const STRIKES := 11        # the places along the ring the lightning strikes at when the seal is whole
const STRIKE_EVERY := 0.55 # seconds between a place's strikes
const STRIKE_HOLD := 0.8   # of them, the share a strike stands

## The storm's strikes this frame, each [place, where it lands, its number, how far through it is
## (0 to 1 while it stands, above while its ember fades)]: fewer places the more Fractures earned,
## thinned evenly along the ring so no stretch of it reads as open.
func _strikes(g: Dictionary, now: Dictionary) -> Array:
	var need := maxi(1, int(now["need"]))
	var count := mini(int(now["count"]), need)
	var burst := float(now["burst"])
	var live := maxi(3, roundi(float(STRIKES) * (1.0 - 0.7 * float(count) / float(maxi(1, need - 1)))))
	var out: Array = []
	for j in range(STRIKES):
		if (j * 7) % STRIKES >= live and burst < 0.0:
			continue
		var clock: float = _view._ring_t / STRIKE_EVERY + _h(j, 5)
		var number := int(floorf(clock))
		var f := (clock - floorf(clock)) / STRIKE_HOLD
		if burst >= 0.0:
			f = burst / 0.4   # every place at once, and held, as the seal goes
		out.append([j, _ring_at(g, (float(j) + _h(j * 31 + number, 9)) / float(STRIKES)), number, f])
	return out


func _storm(g: Dictionary, now: Dictionary) -> Array:
	var out: Array = []
	var burst := float(now["burst"])
	for st in _strikes(g, now):
		var p: Vector2 = st[1]
		if float(st[3]) >= 1.0:
			continue
		out.append({"y": p.y, "rect": Rect2(g["eye"], Vector2.ZERO).expand(p).grow(HEX * 0.9),
			"draw": _draw_strike.bind(g["eye"], p, int(st[0]) * 100 + int(st[2]) % 100, float(st[3]), burst >= 0.0)})
	return out


## A strike: the rift's lightning thrown from its eye up and over to where it lands, a splash there.
func _draw_strike(eye: Vector2, p: Vector2, key: int, f: float, hot: bool) -> void:
	var over := (eye + p) * 0.5 + Vector2(0.0, -eye.distance_to(p) * 0.42)
	var via := PackedVector2Array()
	for s in range(5):
		var u := float(s) / 4.0
		via.append(eye.lerp(over, u).lerp(over.lerp(p, u), u))
	_bolt(via, key, 0.045, hot)
	var at := _snap(p)
	_view.draw_rect(Rect2(at - Vector2(PX * 3.0, 0.0), Vector2(PX * 7.0, PX)), BOLT)
	_view.draw_rect(Rect2(at - Vector2(0.0, PX * 3.0), Vector2(PX, PX * 7.0)), BOLT)
	_view.draw_rect(Rect2(at - Vector2(PX, PX), Vector2(PX, PX) * 3.0), BOLT)
	_spark(p, key, clampf(f, 0.0, 1.0), HEX * 0.4, 7)


## The scorch along the ring, painted once: its middle solid, its edges broken up.
func _scorch_mark(g: Dictionary) -> Dictionary:
	if g.has("scorch"):
		return g["scorch"]
	var line := PackedVector2Array()
	var box := Rect2(g["ring"][0]["at"], Vector2.ZERO)
	for v in g["ring"]:
		line.append(v["at"])
		box = box.expand(v["at"])
	var from := Vector2i((box.position / PX).floor()) - Vector2i(2, 2)
	var size := Vector2i((box.end / PX).ceil()) + Vector2i(3, 3) - from
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ink := Color(str(POOL["edge"]))
	var cells := _cells(line)
	for cell in cells:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var p := cell - from + Vector2i(x, y)
				if img.get_pixelv(p).a < 0.5 and _h(cell.x + x, cell.y + y) < 0.75:
					img.set_pixelv(p, Color(ink, 0.75))
	for cell in cells:
		img.set_pixelv(cell - from, Color(ink, 0.95))
	g["scorch"] = {"tex": ImageTexture.create_from_image(img), "rect": Rect2(Vector2(from) * PX, Vector2(size) * PX)}
	return g["scorch"]


## The storm's mark on the ground: the scorch along the ring, and an ember where each strike last
## landed.
func _scorch(g: Dictionary, now: Dictionary) -> Array:
	var burst := float(now["burst"])
	var gone := 1.0 - burst if burst >= 0.0 else 1.0
	var mark := _scorch_mark(g)
	_view.draw_texture_rect(mark["tex"], mark["rect"], false, Color(1, 1, 1, gone))
	for st in _strikes(g, now):
		var f := float(st[3])
		if f >= 1.0:
			var cool := clampf((f - 1.0) / (1.0 / STRIKE_HOLD - 1.0), 0.0, 1.0)
			_view.draw_rect(Rect2(_snap(st[1]) - Vector2(PX, PX), Vector2(PX, PX) * 2.0), Color(BOLT_HOT.lerp(Color(str(POOL["vein"])), cool), (1.0 - cool) * gone))
	return [mark["rect"]]


# --- dome ---

const DOME_BINS := 96
const DOME := {"tint": "6a1b68", "rim": "f0a0ee", "foot": "a22f8c", "near": "cf47c1", "mid": "a22f8c", "far": "8a4a9c", "glint": "ffffff"}

## The dome's shape, found once: its foot round the mouth by bearing (the ring's corners, the gap
## behind the rift bridged and the corners rounded off), its height, and from them its outline on
## the glass a column at a time ("top" and "foot", design pixels down from "at"), and the membrane
## painted in it: a thin tint, thick at its edge and thin at its middle as a bubble is, a light on
## its upper left.
func _dome_shape(g: Dictionary) -> Dictionary:
	if g.has("dome"):
		return g["dome"]
	var mouth: Vector2 = g["mouth"]
	var hull: PackedVector2Array = g["hull"]
	var foot := PackedFloat32Array()
	foot.resize(DOME_BINS)
	for b in range(DOME_BINS):
		var out := mouth + Vector2.from_angle(TAU * float(b) / float(DOME_BINS) - PI) * HEX * 40.0
		foot[b] = HEX
		for i in range(hull.size() - 1):
			var hit = Geometry2D.segment_intersects_segment(mouth, out, hull[i], hull[i + 1])
			if hit != null:
				foot[b] = mouth.distance_to(hit)
	for pass_no in range(3):
		var next := PackedFloat32Array()
		next.resize(DOME_BINS)
		for b in range(DOME_BINS):
			next[b] = (foot[(b + DOME_BINS - 1) % DOME_BINS] + 2.0 * foot[b] + foot[(b + 1) % DOME_BINS]) * 0.25
		foot = next
	var far := 0.0
	var mean := 0.0
	for b in range(DOME_BINS):
		foot[b] *= 1.03
		far = maxf(far, foot[b])
		mean += foot[b] / float(DOME_BINS)
	var height := mean * 0.5
	# The outline: down each column of design pixels, the ground under the dome from back to front,
	# each point lifted by the dome's height over it; the highest is the column's top, the front its foot.
	var half := int(ceil(far / PX)) + 2
	var rise := int(ceil(height / PX)) + 2
	var tops := PackedInt32Array()
	var feet := PackedInt32Array()
	tops.resize(half * 2)
	feet.resize(half * 2)
	for x in range(half * 2):
		var top := 1 << 20
		var low := -(1 << 20)
		var dx := (float(x - half) + 0.5) * PX
		for y in range(-half, half):
			var rel := Vector2(dx, (float(y) + 0.5) * PX)
			var r := foot[int(fposmod(rel.angle() + PI, TAU) / TAU * float(DOME_BINS)) % DOME_BINS]
			var s := rel.length() / r
			if s > 1.0:
				continue
			top = mini(top, y - int(height * sqrt(1.0 - s * s) / PX))
			low = maxi(low, y)
		tops[x] = top + half + rise if low > -(1 << 20) else -1
		feet[x] = low + half + rise if low > -(1 << 20) else -1
	var first := 0
	while first < tops.size() and tops[first] < 0:
		first += 1
	var last := tops.size() - 1
	while last > first and tops[last] < 0:
		last -= 1
	var img := Image.create_empty(half * 2, half * 2 + rise, false, Image.FORMAT_RGBA8)
	for x in range(first, last + 1):
		img.fill_rect(Rect2i(x, tops[x], 1, feet[x] - tops[x] + 1), Color(Color(str(DOME["tint"])), 0.3))
		for y in range(tops[x], feet[x] + 1):
			# How far in from the outline, by the nearest of its top, its foot and its sides.
			var e := mini(mini(y - tops[x], feet[x] - y), mini(x - first, last - x))
			for k in [3, 6, 10]:
				for n in [x - k, x + k]:
					if n < first or n > last or y < tops[n] or y > feet[n]:
						e = mini(e, k - 1)
			var ink := ""
			if e <= 1:
				ink = DOME["foot"] if feet[x] - y <= 1 and y - tops[x] > 1 else DOME["rim"]
			elif e <= 4:
				ink = DOME["near"] if posmod(x + y, 2) == 0 else ""
			elif e <= 9:
				ink = DOME["mid"] if posmod(x, 2) == 0 and posmod(y, 2) == 0 else ""
			elif e <= 16:
				ink = DOME["far"] if posmod(x, 4) == 0 and posmod(y, 4) == (2 if posmod(x, 8) == 0 else 0) else ""
			if ink != "":
				img.set_pixel(x, y, Color(ink))
	# The light on it: an arc on its upper left, as on a bubble.
	var mid_x := float(first + last) * 0.5
	var span_x := float(last - first) * 0.5
	for a in range(400, 500):
		for w in range(4):
			var ang := deg_to_rad(float(a) * 0.5)
			if a > 478 and a < 488:
				continue   # the arc and its dot, as a bubble's light is drawn
			var x := int(mid_x + cos(ang) * span_x * (0.76 - 0.014 * float(w)))
			if x < first or x > last:
				continue
			var mid_y := float(tops[x] + feet[x]) * 0.5
			var y := int(mid_y + sin(ang) * float(feet[x] - tops[x]) * 0.5 * (0.76 - 0.014 * float(w)))
			img.set_pixel(x, y, Color(str(DOME["glint" if w == 1 or w == 2 else "rim"])))
	var made := {"tex": ImageTexture.create_from_image(img), "at": _snap(mouth) - Vector2(half, half + rise) * PX,
		"tops": tops, "feet": feet, "first": first, "last": last, "size": Vector2(half * 2, half * 2 + rise) * PX}
	g["dome"] = made
	return made


func _dome(g: Dictionary, now: Dictionary) -> Array:
	var d := _dome_shape(g)
	var low := 0.0
	for x in range(int(d["first"]), int(d["last"]) + 1):
		low = maxf(low, float(d["feet"][x]))
	var at: Vector2 = d["at"]
	return [{"y": at.y + low * PX, "rect": Rect2(at, d["size"]), "draw": _draw_dome.bind(d, now)}]


## A point on the membrane: `fx` of the way across it, `fy` of the way up it from its foot.
func _dome_at(d: Dictionary, fx: float, fy: float) -> Vector2:
	var x := clampi(int(lerpf(float(d["first"]), float(d["last"]), fx)), int(d["first"]), int(d["last"]))
	var y := lerpf(float(d["feet"][x]), float(d["tops"][x]), fy)
	return (d["at"] as Vector2) + Vector2(float(x), y) * PX


func _draw_dome(d: Dictionary, now: Dictionary) -> void:
	var t: float = _view._ring_t
	var at: Vector2 = d["at"]
	var size: Vector2 = d["size"]
	var tex: Texture2D = d["tex"]
	var need := maxi(1, int(now["need"]))
	var count := mini(int(now["count"]), need)
	var burst := float(now["burst"])
	var first := int(d["first"])
	var last := int(d["last"])
	if burst >= 0.0:
		# The Rupture: the membrane in shards, thrown out from its middle and falling, and gone.
		var e := 1.0 - pow(1.0 - burst, 2.0)
		var cut := 5
		var cell := size / float(cut)
		var mesh: Array = []   # the shards' corners: a lattice, its inner corners thrown off it
		for j in range(cut + 1):
			for i in range(cut + 1):
				var inner := i > 0 and i < cut and j > 0 and j < cut
				mesh.append(cell * (Vector2(i, j) + (Vector2(_h(i, j + 50), _h(i + 50, j)) - Vector2(0.5, 0.5)) * (0.7 if inner else 0.0)))
		var fade := PackedColorArray([Color(1, 1, 1, 1.0 - burst)])
		for cy in range(cut):
			for cx in range(cut):
				var row := cy * (cut + 1) + cx
				var q: Array = [mesh[row], mesh[row + 1], mesh[row + cut + 2], mesh[row + cut + 1]]
				var turn := 1 if _h(cx + 7, cy + 3) < 0.5 else 0   # which way the cell breaks in two
				for half in range(2):
					var tri := PackedVector2Array([q[turn], q[(turn + 1 + half) % 4], q[(turn + 2 + half) % 4]])
					var mid := (tri[0] + tri[1] + tri[2]) / 3.0
					var away := (mid - size * 0.5) / size
					var key := row * 2 + half
					var shift := _snap(away * HEX * 3.4 * e * (0.7 + 0.6 * _h(key, 1)) + Vector2(0.0, HEX * 1.2 * e * e)
						+ away.orthogonal() * HEX * 0.6 * e * (_h(key, 2) - 0.5))
					var uvs := PackedVector2Array()
					var pts := PackedVector2Array()
					for v in tri:
						uvs.append(v / size)
						pts.append(at + v + shift)
					_view.draw_polygon(pts, fade, uvs, tex)
		if burst < 0.3:
			for k in range(8):
				_spark(_dome_at(d, (float(k) + 0.5) / 8.0, _h(k, 3)), 600 + k, burst / 0.3, HEX * 0.8, 6)
		return
	# Whole: breathing, brighter as a Fracture lands.
	var newest := t - float((now["crack_at"] as Dictionary).get(count - 1, -1.0e6)) if count > 0 else 1.0e6
	_view.draw_texture_rect(tex, Rect2(at, size), false, Color(1, 1, 1, 0.82 + 0.18 * sin(t * 1.3)))
	if newest < FLARE_S * 1.5:
		_view.draw_texture_rect(tex, Rect2(at, size), false, Color(1, 1, 1, 1.0 - newest / (FLARE_S * 1.5)))
	# A band of light sliding across it, and glints.
	var band := fposmod(t * 0.16, 1.4) - 0.2
	for x in range(first, last + 1):
		var u := float(x - first) / float(maxi(1, last - first))
		var top := float(d["tops"][x])
		var feet := float(d["feet"][x])
		var mid := lerpf(feet, top, clampf((band - u) * 2.2 + 0.5, -1.0, 2.0))
		var y0 := clampf(mid - 16.0, top + 2.0, feet - 2.0)
		var y1 := clampf(mid + 16.0, top + 2.0, feet - 2.0)
		if y1 > y0:
			_view.draw_rect(Rect2(at + Vector2(float(x), floorf(y0)) * PX, Vector2(1.0, floorf(y1) - floorf(y0)) * PX), Color(Color(str(DOME["rim"])), 0.2))
	for k in range(7):
		var clock := t * 0.9 + _h(k, 7) * 3.0
		var phase := clock - floorf(clock)
		if phase < 0.3:
			var p := _snap(_dome_at(d, 0.08 + 0.84 * _h(k + int(floorf(clock)) * 13, 1), 0.1 + 0.8 * _h(k + int(floorf(clock)) * 13, 2)))
			_view.draw_rect(Rect2(p - Vector2(PX, 0.0), Vector2(PX * 3.0, PX)), BOLT)
			_view.draw_rect(Rect2(p - Vector2(0.0, PX), Vector2(PX, PX * 3.0)), BOLT)
	# A crack up it for each Fracture earned, run from its foot.
	for k in range(count):
		var age := t - float((now["crack_at"] as Dictionary).get(k, -1.0e6))
		var fx := (float(ends_first(need - 1 if need > 1 else 1)[k % maxi(1, need - 1)]) + 1.0) / float(need)
		var from := _dome_at(d, fx, 0.0)
		var to := _dome_at(d, fx + (_h(k, 21) - 0.5) * 0.16, 0.62 + 0.2 * _h(k, 22))
		var pts := _stroke(PackedVector2Array([from, to]), 4000 + k, 0.11)
		var run := pts.slice(0, maxi(2, int(ceil(clampf(age / FALL_S, 0.0, 1.0) * float(pts.size())))))
		var ink := _runs(run)
		_lay(ink, Color(str(POOL["edge"])), 1)
		_lay(ink, BOLT)
		for f in range(2):
			var j := 3 + int(_h(k, 30 + f) * float(pts.size() - 7))
			if j < run.size() - 1:
				var dir := (pts[j + 1] - pts[j - 1]).normalized().rotated(0.9 if f == 0 else -0.9)
				var fork := _stroke(PackedVector2Array([pts[j], pts[j] + dir * HEX * (0.5 + 0.4 * _h(k, 40 + f))]), 4100 + k * 3 + f, 0.2, 3)
				var split := _runs(fork)
				_lay(split, Color(str(POOL["edge"])), 1)
				_lay(split, BOLT)
		if age < FALL_S:
			_spark(run[run.size() - 1], 4200 + k, age / FALL_S, HEX * 0.5, 8)
