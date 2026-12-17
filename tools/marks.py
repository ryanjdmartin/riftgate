"""The chip marks: every SVG in art/glyphs/, built from geometry to the house standard.

The standard (art/glyphs/README.md) is held here as constants and helpers, so a new mark is a few
shapes on the grid and comes out at the set's weight, corners and margins. Each mark is a function
returning a shapely geometry on a 24-unit grid, y down; the build unions, checks and writes it as
one white path (evenodd), with a "keep" import beside it so the file ships as it is.

    python3 tools/marks.py            # rebuild every mark
    python3 tools/marks.py --check    # rebuild in memory and fail if a file differs or breaks the standard

Needs shapely (`pip install shapely`; tools/spriter/.venv has it on the desk).
"""

import math
import sys
from pathlib import Path

from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "glyphs"

GRID = 24.0
MARGIN = 2.0      # nothing inside it: a mark lives in 2..22
BAR = 2.4         # the set's one weight: a bar, a stroke, a ring
BAR_MIN = 2.0     # no bar thinner
CUT = 1.6         # a cut-out's width (no cut-out thinner than 1.5)
CUT_MIN = 1.5
CORNER = 1.5      # a box's corners are cut at 45 degrees by this much
ARC = 24          # segments a quarter circle is drawn with

# ---- the helpers: every shape a mark is made of


def poly(*pts):
    return Polygon(pts)


def cbox(x0, y0, x1, y1, k=CORNER):
    """A box with its corners cut at 45 degrees, as the HUD's boxes are."""
    k = min(k, (x1 - x0) / 2.0, (y1 - y0) / 2.0)
    return poly((x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k))


def disc(x, y, r):
    return Point(x, y).buffer(r, quad_segs=ARC)


def ring(x, y, r, w=BAR):
    return disc(x, y, r).difference(disc(x, y, r - w))


def bar(*pts, w=BAR, cap="flat"):
    """A stroke along the points, mitred at its joins."""
    return LineString(pts).buffer(w / 2.0, cap_style=cap, join_style="mitre", mitre_limit=2.0)


def arc_pts(x, y, r, a0, a1, n=None):
    """Points along a circle from a0 to a1 degrees (0 is right, 90 is down)."""
    n = n or max(4, int(abs(a1 - a0) / 6))
    return [(x + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def arc(x, y, r, a0, a1, w=BAR, cap="flat"):
    return bar(*arc_pts(x, y, r, a0, a1), w=w, cap=cap)


def star_pts(x, y, ro, ri, n, rot=-90.0):
    pts = []
    for i in range(n * 2):
        r = ro if i % 2 == 0 else ri
        a = math.radians(rot + i * 180.0 / n)
        pts.append((x + r * math.cos(a), y + r * math.sin(a)))
    return pts


def star(x, y, ro, ri, n, rot=-90.0):
    return Polygon(star_pts(x, y, ro, ri, n, rot))


def ngon(x, y, r, n, rot=-90.0):
    return Polygon([(x + r * math.cos(math.radians(rot + i * 360.0 / n)), y + r * math.sin(math.radians(rot + i * 360.0 / n))) for i in range(n)])


def arrowhead(tip, direction, size=4.6, spread=1.0):
    """A solid triangle pointing along direction (degrees) with its tip at tip."""
    a = math.radians(direction)
    bx, by = tip[0] - size * math.cos(a), tip[1] - size * math.sin(a)
    px, py = -math.sin(a) * size * 0.62 * spread, math.cos(a) * size * 0.62 * spread
    return poly(tip, (bx + px, by + py), (bx - px, by - py))


def arrow(p0, p1, head=4.6, w=BAR):
    """A shaft from p0 to p1 with its head at p1."""
    d = math.degrees(math.atan2(p1[1] - p0[1], p1[0] - p0[0]))
    a = math.radians(d)
    back = (p1[0] - (head - 0.6) * math.cos(a), p1[1] - (head - 0.6) * math.sin(a))
    return unary_union([bar(p0, back, w=w), arrowhead(p1, d, head)])


def gap(shape, around, w=CUT):
    """Cuts a gap of w around another shape, so the two read apart where they meet."""
    return shape.difference(around.buffer(w, join_style="mitre"))


def shrink(shape, k, at=(12.0, 12.0)):
    return affinity.scale(shape, k, k, origin=at)


def move(shape, dx, dy):
    return affinity.translate(shape, dx, dy)


def turn(shape, deg, at=(12.0, 12.0)):
    return affinity.rotate(shape, deg, origin=at)


def flip_y(shape):
    return affinity.scale(shape, 1, -1, origin=(12.0, 12.0))


def flip_x(shape):
    return affinity.scale(shape, -1, 1, origin=(12.0, 12.0))


U = unary_union

# ---- shared parts: one picture for one idea, reused where the idea is the same


def flame(x=12.0, y=12.0, k=1.0):
    """Fire: a tongue of flame with a smaller one cut inside it."""
    outer = poly((12, 2), (15.6, 7.4), (16.8, 5.2), (19.6, 10.6), (19.6, 15.0), (16.4, 21.2), (7.6, 21.2), (4.4, 15.0), (4.4, 10.6), (7.2, 6.4), (8.4, 9.6))
    inner = poly((12, 11.2), (14.8, 15.2), (14.0, 18.6), (10.0, 18.6), (9.2, 15.2))
    return move(shrink(outer.difference(inner), k), x - 12.0, y - 12.0)


def cracked_plate():
    """Brittle: a plate split by a crack."""
    plate = cbox(3, 3, 21, 21, 2.5)
    crack = bar((9.5, 2), (11.5, 8.5), (8.5, 12), (13.5, 15.5), (12, 22), w=CUT)
    return plate.difference(crack)


def bolt():
    """Electricity."""
    return poly((11, 2), (17.5, 2), (14.5, 8.3), (19.5, 8.3), (8.6, 22), (11.1, 12.8), (5.5, 12.8))


def sword(x=12.0, y=12.0, k=1.0, deg=0.0):
    """A blade, point up: a blow."""
    blade = poly((12, 2), (14.2, 4.6), (14.2, 14.6), (9.8, 14.6), (9.8, 4.6))
    guard = cbox(6.6, 15.0, 17.4, 17.4, 0.8)
    grip = box(10.9, 17.4, 13.1, 20.4)
    pommel = cbox(9.8, 20.4, 14.2, 22.0, 0.6)
    s = U([blade, guard, grip, pommel])
    return move(turn(shrink(s, k), deg), x - 12.0, y - 12.0)


def heart(x=12.0, y=12.0, k=1.0):
    h = U([disc(8.2, 8.6, 4.8), disc(15.8, 8.6, 4.8), poly((3.6, 10.2), (20.4, 10.2), (12, 20.6))])
    return move(shrink(h, k), x - 12.0, y - 12.0)


def shield_shape(k=1.0):
    s = poly((4, 3), (20, 3), (20, 12), (12, 21.5), (4, 12))
    return shrink(s, k)


def ghost():
    head = U([disc(12, 9.6, 7.0), box(5, 9.6, 19, 18.4)])
    hem = poly((5, 18.4), (5, 21.6), (8.5, 18.8), (12, 21.6), (15.5, 18.8), (19, 21.6), (19, 18.4))
    return U([head, hem])


def pin(x, y):
    """A pin, holding what it is set in: a head and a point."""
    head = cbox(x - 3.6, y - 4.8, x + 3.6, y - 1.6, 0.8)
    stem = poly((x - 1.3, y - 1.6), (x + 1.3, y - 1.6), (x, y + 4.8))
    return U([head, stem])


def pinned(base):
    """A status held in place: the status smaller, up and to the left, and a pin at its lower right."""
    small = move(shrink(base, 0.78, (2, 2)), 0.4, 0.4)
    p = pin(17.6, 16.6)
    return U([gap(small, p), p])


def tip_arrow(up):
    """A blow raised or lowered: the arrow beside the blade, its head large and its tail short."""
    if up:
        return arrow((17.6, 14.4), (17.6, 2.4), head=7.0, w=2.6)
    return arrow((17.6, 9.6), (17.6, 21.6), head=7.0, w=2.6)


def shell(x, y0, y1, w):
    """A round: a pointed nose, a body and a rim."""
    return U([poly((x - w / 2, y0 + w * 0.9), (x, y0), (x + w / 2, y0 + w * 0.9)), box(x - w / 2, y0 + w * 0.9, x + w / 2, y1 - 1.4), box(x - w / 2 - 0.6, y1 - 1.4, x + w / 2 + 0.6, y1)])


def loaded(base):
    """A status a weapon carries to what it hits (Primed, Charged, Supercooled): the status smaller,
    up and to the left, as a held one is, and a round at its lower right where the pin stands."""
    small = move(shrink(base, 0.74, (2, 2)), 0.3, 0.3)
    r = shell(18.0, 11.6, 22.0, 4.4)
    return U([gap(small, r), r])


def snowflake():
    """Cold: six arms, each with a V of branches."""
    parts = [ngon(12, 12, 2.8, 6, 0)]
    for i in range(6):
        a = math.radians(-90 + i * 60)
        ux, uy = math.cos(a), math.sin(a)
        parts.append(bar((12, 12), (12 + 9.6 * ux, 12 + 9.6 * uy), w=2.2))
        bx, by = 12 + 5.6 * ux, 12 + 5.6 * uy
        for d in (-50, 50):
            b = a + math.radians(d)
            parts.append(bar((bx, by), (bx + 3.6 * math.cos(b), by + 3.6 * math.sin(b)), w=1.9))
    return U(parts).intersection(box(MARGIN, MARGIN, GRID - MARGIN, GRID - MARGIN))


PAUSE = U([box(8.2, 7.4, 10.6, 16.6), box(13.4, 7.4, 15.8, 16.6)])   # Suppressed's pause, shared with Numbed


def ankh(x=12.0, k=1.0):
    """Essence, the Ammit's: an ankh, life given up and taken."""
    loop = U([disc(12, 7.0, 4.4)]).difference(disc(12, 7.4, 2.2).union(poly((10.4, 8.0), (13.6, 8.0), (12, 10.6))))
    arm = cbox(4.4, 10.4, 19.6, 12.8, 0.6)
    stem = poly((10.8, 12.8), (13.2, 12.8), (14.0, 21.6), (10.0, 21.6))
    return move(shrink(U([loop, arm, stem]), k, (12.0, 12.0)), x - 12.0, 0)


# ---- the marks, one function an id


def m_ablate():
    return flame()


def m_pin_ablate():
    return pinned(flame())


def m_brittle():
    return cracked_plate()


def m_pin_brittle():
    return pinned(cracked_plate())


def m_aftershock():
    # Aftershock: the ground cracked by a hit, its tremors rising off it.
    ground = cbox(2.4, 16.4, 21.6, 21.6, 1.2).difference(bar((11.0, 16.0), (13.4, 18.4), (11.0, 20.0), (12.6, 22.0), w=CUT))
    waves = U([arc(12, 16.4, 4.6, 200, 340, w=2.2), arc(12, 16.4, 9.2, 205, 335, w=2.2)])
    return U([ground, waves]).intersection(box(2, 2, 22, 22))


def m_all():
    # Every Frame: three frames.
    return U([cbox(3, 12.6, 11, 20.6), cbox(13, 12.6, 21, 20.6), cbox(8, 3, 16, 11)])


def m_aloft():
    # In the air: a bird on the wing over the ground it has left.
    wing = poly((12.0, 10.6), (9.6, 5.8), (6.2, 3.6), (2.2, 3.4), (3.6, 6.4), (4.8, 9.2), (8.0, 11.6), (10.6, 14.4))
    body = U([wing, flip_x(wing), disc(12, 11.4, 2.4), poly((10.4, 12.6), (13.6, 12.6), (12, 16.8))])
    ground = U([box(3, 19.0, 7.6, 21.0), box(9.7, 19.0, 14.3, 21.0), box(16.4, 19.0, 21, 21.0)])
    return U([body, ground])


def m_barrier():
    # Barrier: a force field, a cluster of its cells, until the next blow breaks it.
    r = 3.9
    cells = [(0.0, 0.0)] + [(r * 1.78 * math.cos(math.radians(a)), r * 1.78 * math.sin(math.radians(a))) for a in range(-90, 270, 60)]
    return U([ngon(12 + dx, 12 + dy, r - CUT / 1.7, 6, 0) for dx, dy in cells])


def m_blank():
    # Jammed: a plate struck through with the jam's stripes.
    plate = cbox(3, 3, 21, 21, 2.5)
    stripes = U([bar((x - 12, 24), (x + 12, 0), w=CUT * 1.25) for x in (6.5, 12, 17.5)])
    return plate.difference(stripes)


def m_blast():
    # Self-Destruct: an explosion, its spikes uneven.
    radii = [10.0, 4.4, 7.4, 4.0, 9.8, 4.6, 7.0, 3.8, 9.4, 4.2, 7.8, 4.4]
    pts = [(12 + r * math.cos(math.radians(-90 + i * 30)), 12.4 + r * math.sin(math.radians(-90 + i * 30))) for i, r in enumerate(radii)]
    return Polygon(pts).difference(disc(12, 12.4, 1.6))


def _carriage(letter_b):
    # Changed Over: the carriage that is active, A or B, on a plate.
    plate = cbox(3, 3, 21, 21, 2.5)
    if not letter_b:
        letter = U([bar((7.6, 18.2), (12, 6.2), (16.4, 18.2), w=2.4), box(9.4, 13.0, 14.6, 15.0)])
    else:
        letter = U([
            box(8, 6.2, 10.4, 18.0),
            bar((8, 7.4), (13.4, 7.4), (15.2, 9.2), (15.2, 10.2), (13.4, 12.0), (8, 12.0), w=2.4),
            bar((8, 12.0), (14.0, 12.0), (16.0, 14.0), (16.0, 15.0), (14.0, 16.8), (8, 16.8), w=2.4),
        ])
    return plate.difference(letter)


def m_carriage_a():
    return _carriage(False)


def m_carriage_b():
    return _carriage(True)


def m_caustic():
    # Caustic Coating: a flask, and the drops it sheds.
    flask = U([poly((6.4, 9.2), (9.4, 3.2), (12.4, 9.2), (12.4, 17.8), (6.4, 17.8)), box(5.4, 19.0, 13.4, 21.4)])
    band = box(6.4, 11.0, 12.4, 12.6)
    drops = U([_drop(17.8, 8.0, 2.6), _drop(18.4, 15.2, 1.7)])
    return U([flask.difference(band), drops])


def _drop(x, top, r):
    """A drop of liquid, its point up, its round foot r wide."""
    body = disc(x, top + r * 2.3, r)
    tip = poly((x, top), (x + r * 0.98, top + r * 2.1), (x - r * 0.98, top + r * 2.1))
    return U([body, tip])


def m_chain():
    # Chain: two links, one through the other.
    def link(cx, cy):
        outer = U([disc(cx, cy - 3.0, 3.6), disc(cx, cy + 3.0, 3.6), box(cx - 3.6, cy - 3.0, cx + 3.6, cy + 3.0)])
        inner = U([disc(cx, cy - 3.0, 1.4), disc(cx, cy + 3.0, 1.4), box(cx - 1.4, cy - 3.0, cx + 1.4, cy + 3.0)])
        return turn(outer.difference(inner), -45, (cx, cy))
    a, b = link(8.8, 8.8), link(15.2, 15.2)
    # the second link passes over the first at one crossing and under it at the other
    upper = box(12, 0, 24, 12)
    lower = box(0, 12, 12, 24)
    a = a.difference(b.buffer(CUT * 0.7).intersection(upper))
    b = b.difference(a.buffer(CUT * 0.7).intersection(lower))
    return U([a, b])


def m_cleanse():
    # Cleanse: clean, a glint and a smaller one.
    return U([star(10.4, 13.2, 8.8, 2.4, 4), star(18.2, 5.6, 3.8, 1.2, 4)])


def m_cleave():
    # Spread: one blow that forks to three.
    stem = bar((12, 22), (12, 13.2))
    fork = bar((5.2, 7.8), (5.2, 10.2), (12, 13.6), (18.8, 10.2), (18.8, 7.8), w=BAR)
    mid = bar((12, 13.6), (12, 7.2))
    heads = U([arrowhead((5.2, 2.6), -90, 5.0), arrowhead((12, 2.2), -90, 5.0), arrowhead((18.8, 2.6), -90, 5.0)])
    return U([stem, fork, mid, heads])


def m_cooldown():
    # Cooldown: an hourglass, sand fallen to its foot.
    caps = U([cbox(4.6, 2.4, 19.4, 4.8, 0.8), cbox(4.6, 19.2, 19.4, 21.6, 0.8)])
    glass = poly((6.2, 4.8), (17.8, 4.8), (17.8, 6.2), (13.4, 12), (17.8, 17.8), (17.8, 19.2), (6.2, 19.2), (6.2, 17.8), (10.6, 12), (6.2, 6.2))
    empty = poly((8.6, 6.8), (15.4, 6.8), (12, 10.9))
    above = poly((12, 13.6), (14.2, 16.6), (9.8, 16.6))
    return U([caps, glass.difference(U([empty, above]))])


def m_corrupt():
    # Corrupted: a block glitched, its bands knocked off true (Ryan, 9 December, of four drafts: "Use D
    # for corrupted"; the chip with its circuit broken was lost at a phone's scale).
    bands = []
    y = 3.0
    for dx in (-1.8, 2.2, -0.6, 1.4):
        bands.append(box(5.0 + dx, y, 19.0 + dx, y + 3.2))
        y += 3.2 + 1.6
    return U(bands)


def m_cryo():
    return snowflake()


def m_dispel():
    # Purge: struck off, a disc with a cross cut through it.
    return disc(12, 12, 9.6).difference(U([bar((7, 7), (17, 17), w=2.6, cap="square"), bar((17, 7), (7, 17), w=2.6, cap="square")]))


def m_disrupt():
    # Disrupt: a move knocked off its line.
    a = bar((2.4, 8.4), (10.0, 8.4))
    b = arrow((14.0, 15.6), (21.8, 15.6), head=6.0)
    snap = bar((10.0, 8.4), (14.0, 15.6), w=BAR)
    return U([a, snap, b])


def m_drone():
    # A drone: a body and four rotors.
    arms = U([bar((6.4, 6.4), (17.6, 17.6), w=2.2), bar((17.6, 6.4), (6.4, 17.6), w=2.2)])
    rotors = U([ring(x, y, 4.0, 2.0) for x, y in ((6.2, 6.2), (17.8, 6.2), (6.2, 17.8), (17.8, 17.8))])
    body = cbox(8.8, 8.8, 15.2, 15.2, 1.4)
    return U([gap(arms, body, 0.01), rotors, body]).difference(disc(12, 12, 1.2))


def m_essence():
    return ankh()


def m_essence_flare():
    # Essence Flare: the ankh, and the arrow up its Empowered keeps.
    return U([ankh(8.6, 0.78), arrow((18.4, 14.4), (18.4, 2.4), head=6.0, w=2.6)])


def m_exposed():
    # Exposed and Expose: a target, its armour gone, as the Sprites read it.
    ticks = U([bar((12, 2.0), (12, 7.4)), bar((12, 16.6), (12, 22.0)), bar((2.0, 12), (7.4, 12)), bar((16.6, 12), (22.0, 12))])
    return U([ring(12, 12, 8.0, 2.2), ticks, disc(12, 12, 2.2)])


def m_eye():
    # Omen: an eye.
    almond = Polygon(arc_pts(12, 21.0, 13.4, -132, -48) + arc_pts(12, 3.0, 13.4, 48, 132))
    return almond.difference(ring(12, 12, 4.6, CUT))


def m_gas():
    # Volatile Gas: a cloud.
    cloud = U([disc(8.4, 13.4, 4.6), disc(13.4, 10.0, 5.6), disc(17.4, 14.4, 4.0), cbox(4.0, 13.4, 21.4, 18.4, 0.01)])
    cloud = U([cloud, disc(5.0, 16.0, 2.4), disc(20.0, 16.0, 2.4)])
    return cloud.difference(arc(13.4, 10.6, 3.0, 190, 280, w=CUT)).intersection(box(2, 2, 22, 22))


def m_hardened():
    # Hardened: a cut gem.
    gem = poly((7.0, 3.6), (17.0, 3.6), (21.6, 9.0), (12, 21.4), (2.4, 9.0))
    facets = U([bar((2.4, 9.0), (21.6, 9.0), w=CUT), bar((7.0, 3.6), (9.6, 9.0), (12, 21.4), w=CUT), bar((17.0, 3.6), (14.4, 9.0), (12, 21.4), w=CUT)])
    return gem.difference(facets)


def m_heart():
    # A heart: a Sprite's heal, and Drain.
    return heart()


def m_regenerating():
    # Regenerating: the heart, mending.
    plus = U([box(10.8, 6.6, 13.2, 14.4), box(8.1, 9.3, 15.9, 11.7)])
    return heart().difference(plus)


def m_heat():
    # Heat: a thermometer.
    tube = U([cbox(9.2, 2.2, 14.8, 15.2, 2.0), disc(12, 17.4, 4.6)])
    bore = U([box(11.0, 5.4, 13.0, 15.0)])
    marks = U([box(15.8, 5.0, 19.6, 6.6), box(15.8, 8.4, 18.4, 10.0), box(15.8, 11.8, 19.6, 13.4)])
    return U([tube.difference(bore), marks])


def m_armoured():
    # Armoured: a breastplate with its shoulders, a ridge down its middle and its hem a shallow angle.
    top, w = 6.0, 5.4
    r = 12 + w
    plate = poly((12 - w, top), (9.6, top), (12, top + 2.8), (14.4, top), (r, top), (r + 0.6, top + 4.6), (r - 0.8, top + 8.4),
                 (r - 0.4, top + 12.0), (12, top + 13.8), (24 - (r - 0.4), top + 12.0), (24 - (r - 0.8), top + 8.4), (24 - (r + 0.6), top + 4.6))
    cap = disc(6.6, 9.4, 4.6).intersection(box(0, 0, 12, 10.6))
    caps = U([cap, flip_x(cap)]).difference(plate.buffer(CUT))
    g = U([plate.difference(bar((12, 10.2), (12, 18.0), w=CUT)), caps])
    lo, hi = g.bounds[1], g.bounds[3]
    return affinity.translate(g, 0, 12 - (lo + hi) / 2)


def m_coolant():
    # Coolant (the commander's Cold Front): heat shed a stack a turn, the thermometer and an arrow down.
    tube = U([cbox(5.4, 2.2, 11.0, 15.2, 2.0), disc(8.2, 17.4, 4.6)])
    bore = box(7.2, 5.4, 9.2, 15.0)
    return U([tube.difference(bore), tip_arrow(False)])


def m_hopper():
    # Ore: a nugget of it, faceted.
    rock = poly((7.8, 4.0), (15.4, 3.0), (20.8, 8.6), (20.0, 16.2), (13.2, 21.0), (5.2, 19.0), (3.0, 10.8))
    facets = U([bar((3.0, 10.8), (10.6, 9.6), (15.4, 3.0), w=CUT), bar((10.6, 9.6), (13.2, 21.0), w=CUT), bar((10.6, 9.6), (20.8, 8.6), w=CUT)])
    return rock.difference(facets)


def m_hull():
    # Hull: a riveted plate.
    plate = cbox(3.6, 3.6, 20.4, 20.4, 2.8)
    rivets = U([disc(x, y, 1.35) for x, y in ((7.6, 7.6), (16.4, 7.6), (7.6, 16.4), (16.4, 16.4))])
    seam = box(3.6, 11.2, 20.4, 12.8)
    return plate.difference(U([rivets, seam]))


def m_instant():
    # Instant: a stopwatch, its hand at nought.
    face = disc(12, 13.4, 8.2)
    crown = U([cbox(9.8, 2.0, 14.2, 4.0, 0.6), box(11.0, 4.0, 13.0, 5.6)])
    button = turn(box(17.4, 3.4, 19.6, 6.4), 40, (18.5, 4.9))
    hand = U([bar((12, 13.4), (12, 7.6), w=CUT), disc(12, 13.4, 1.6)])
    return U([face.difference(hand), crown, button])


def m_juggernaut():
    # Juggernaut Drive: a war helm, round in the crown, its cheeks flared, a V for a brow and the
    # face open below it down to the chin (after Ryan's two helms, 5 December).
    crown = U([Polygon(arc_pts(12, 10.6, 8.6, 180, 360)), poly((3.4, 10.6), (20.6, 10.6), (21.6, 21.6), (2.4, 21.6))])
    opening = poly((5.8, 10.8), (9.0, 9.4), (12, 12.4), (15.0, 9.4), (18.2, 10.8), (17.2, 14.6), (14.4, 15.8), (14.4, 22.0), (9.6, 22.0), (9.6, 15.8), (6.8, 14.6))
    rivets = U([disc(x, 18.6, 0.9) for x in (5.6, 18.4)])
    return crown.difference(U([opening, rivets])).intersection(box(2, 2, 22, 22))


def m_buckler():
    # A Sprite's defend and Buckler Up: a round shield, a buckler, its boss and four rivets.
    rivets = U([disc(12 + 6.6 * math.cos(math.radians(a)), 12 + 6.6 * math.sin(math.radians(a)), 0.9) for a in (45, 135, 225, 315)])
    return U([disc(12, 12, 9.8).difference(U([ring(12, 12, 4.8, CUT), rivets])), disc(12, 12, 3.2)])


def m_lock():
    # A lock.
    body = cbox(4.8, 10.2, 19.2, 21.4, 1.6)
    shackle = U([arc(12, 9.4, 4.6, 180, 360, w=2.4), box(5.6, 9.4, 8.0, 10.2), box(16.0, 9.4, 18.4, 10.2)])
    hole = U([disc(12, 14.6, 1.7), box(11.2, 14.6, 12.8, 18.4)])
    return U([body, shackle]).difference(hole)


def m_lure():
    # Lure: every eye drawn to one point, four arrows in on it.
    heads = U([arrow((3.0 if sx < 0 else 21.0, 3.0 if sy < 0 else 21.0), (12 + sx * 3.4, 12 + sy * 3.4), head=5.4, w=2.4) for sx in (-1, 1) for sy in (-1, 1)])
    return U([heads, disc(12, 12, 2.2)])


def m_mine():
    # A mine: a ball of contact horns.
    spikes = U([turn(box(11.0, 1.8, 13.0, 6.0), a) for a in range(0, 360, 45)])
    return U([disc(12, 12, 6.6), spikes]).difference(disc(9.8, 9.8, 1.5))


def m_needle():
    # Sonic Needle: a needle, and the sound it carries.
    n = poly((3.0, 21.0), (5.6, 14.2), (13.8, 6.0), (16.0, 8.2), (7.8, 16.4))
    waves = U([arc(16.0, 8.0, 3.6, -100, 10, w=2.0), arc(16.0, 8.0, 6.8, -95, 5, w=2.0)])
    return U([n.difference(poly((12.2, 8.4), (13.6, 9.8), (12.8, 10.6), (11.4, 9.2))), waves]).intersection(box(2, 2, 22, 22))


def m_numbed():
    # Numbed: no Suppressed, its ring and pause struck through.
    slash = bar((5.2, 18.8), (18.8, 5.2), w=2.4)
    return U([ring(12, 12, 9.8, 2.4), gap(PAUSE, slash, 1.4), slash])


def m_overcharge():
    # Empowered and its kind: the blade, and an arrow up (Ryan, 12 November: "Yes use the up sword
    # for empowered").
    return U([sword(7.8, 12.0, 0.86), tip_arrow(True)])


def m_sap():
    # Sapped: the blade, and an arrow down.
    return U([sword(7.8, 12.0, 0.86), tip_arrow(False)])


def m_paradox():
    # Paradox: an impossible triangle.
    t = ngon(12, 13.6, 10.6, 3)
    hole = ngon(12, 13.6, 4.4, 3)
    cuts = U([bar((12, 13.6), p, w=CUT) for p in ([(12, 3.0)][0], (21.2, 18.9), (2.8, 18.9))])
    cuts = turn(cuts, 12, (12, 13.6))
    return t.difference(hole).difference(cuts).intersection(box(2, 2, 22, 22))


def m_parts():
    # Parts: a body of pieces, one of them gone.
    return U([cbox(3.4, 3.4, 11.0, 11.0), cbox(13.0, 3.4, 20.6, 11.0), cbox(3.4, 13.0, 11.0, 20.6), cbox(13.0, 13.0, 20.6, 20.6).difference(cbox(15.0, 15.0, 18.6, 18.6, 0.6))])


def m_penetrate():
    # Penetrate: a blow through a plate.
    plate = cbox(10.4, 2.4, 13.6, 21.6, 0.8)
    a = arrow((2.2, 12), (21.8, 12), head=6.0)
    return U([gap(plate, a), a])


def m_phased():
    # Phased: there and not, a disc in slices.
    d = disc(12, 12, 9.6)
    slices = U([box(2, y, 22, y + CUT) for y in (7.0, 11.2, 15.4)])
    return d.difference(slices)


def m_primed():
    # Primed: a weapon loaded with Ablate.
    return loaded(flame())


def m_rapid():
    # Rapid and its kind: again and again, two chevrons.
    return U([bar((4.0, 4.0), (11.6, 12), (4.0, 20.0), w=3.0), bar((12.0, 4.0), (19.6, 12), (12.0, 20.0), w=3.0)])


def m_reroll():
    # A reroll: a die, and the arrow round it.
    loop = bar(*arc_pts(12, 13.2, 7.6, -10, 236), w=2.3)
    head = arrowhead(arc_pts(12, 13.2, 7.6, 284, 284)[0], 284 + 90, 5.2, 0.95)
    die = cbox(8.8, 10.0, 15.2, 16.4, 1.2).difference(disc(12, 13.2, 1.1))
    return U([loop, head, die])


def m_ricochet():
    # Ricochet: a blow off the ground and back.
    path = bar((2.6, 4.6), (9.4, 16.2), w=2.4)
    back = arrow((9.4, 16.2), (19.4, 5.6), head=5.6)
    ground = box(3, 19.4, 21, 21.6)
    return U([path, back, ground])


def m_offhand_rifle():
    # The Macaque's offhand in its rifle's slot (the Beam Rifle, the Beam Bazooka): a long gun, level,
    # its stock, its body and grip, the barrel and a sight on top.
    stock = poly((2.2, 9.4), (7.6, 10.4), (7.6, 14.6), (2.2, 15.6))
    body = cbox(7.0, 9.0, 16.4, 13.6, 0.8)
    barrel = box(16.0, 10.2, 21.8, 12.4)
    grip = poly((9.0, 13.4), (11.8, 13.4), (11.0, 18.6), (8.2, 18.6))
    sight = cbox(9.2, 5.4, 14.4, 7.6, 0.6)
    post = box(11.0, 7.4, 12.6, 9.2)
    return U([stock, body, barrel, grip, sight, post]).buffer(0)


def m_offhand_shield():
    # The offhand in its shield's slot (the Beam Shield, the Buckler, the Pavise): a kite shield of
    # light, cut through with bands, apart from the shield's own bevelled one.
    s = poly((4, 3), (20, 3), (20, 12), (12, 21.5), (4, 12))
    return s.difference(U([box(2, y, 22, y + CUT) for y in (7.2, 11.4, 15.6)]))


def m_offhand_sword():
    # The offhand in its sword's slot (the Beam Sword, the Saber): a beam on a banded hilt, its hot
    # core cut along it, apart from a blow's sword by its hollow blade and its collar for a guard.
    grip = cbox(10.7, 16.0, 13.3, 22.0, 0.6).difference(box(10.0, 18.2, 14.0, 19.4))
    collar = cbox(8.8, 14.0, 15.2, 16.0, 0.8)
    blade = U([box(9.6, 3.6, 14.4, 12.8), poly((9.6, 3.6), (12.0, 1.2), (14.4, 3.6))])
    blade = blade.difference(bar((12.0, 3.4), (12.0, 11.2), w=1.8))
    return turn(U([grip, collar, gap(blade, collar, 1.0)]), 45).intersection(box(2, 2, 22, 22))


def m_parry():
    # Parry: a rounded shield in profile turning a blow back the way it came.
    shield = Polygon(arc_pts(-6.0, 12.0, 14.8, -40, 40) + arc_pts(-6.0, 12.0, 12.0, 40, -40))
    blow = bar((20.4, 3.4), (11.2, 10.6), w=2.4)
    back = arrow((11.2, 13.4), (20.6, 20.6), head=5.6)
    return U([shield, blow, back]).intersection(box(2, 2, 22, 22))


def m_scorch():
    # Scorched and Heated Momentum: heat rising off a hot plate.
    waves = U([bar(*[(x + 1.2 * math.sin(t / 48.0 * math.pi * 3), 16.4 - t * 13.6 / 48.0) for t in range(49)], w=2.4) for x in (5.8, 12.0, 18.2)])
    return U([waves, cbox(2.6, 18.8, 21.4, 21.6, 1.0)]).intersection(box(2, 2, 22, 22))


def m_seal():
    # Sealed, Burrowed, Frozen, and the Polar Bear's face that shuts it: shut in a shell.
    shell = Polygon(arc_pts(12, 17.4, 9.6, 180, 360))
    seams = U([arc(12, 17.4, 5.4, 180, 360, w=CUT), box(11.2, 7.6, 12.8, 17.4)])
    base = box(2.4, 19.0, 21.6, 21.4)
    return U([shell.difference(seams), base])


def m_unseal():
    # The shell thrown open (the Polar Bear's face that opens it): the shell's halves apart.
    shell = shrink(m_seal(), 0.84, (12, 21))
    left = shell.intersection(box(0, 0, 11.2, 24))
    right = shell.intersection(box(12.8, 0, 24, 24))
    return U([turn(left, -14, (4, 20)), turn(right, 14, (20, 20))])


def m_shield():
    # The shield: a shield, its face bevelled.
    s = shield_shape()
    inner = poly((7.2, 6.2), (16.8, 6.2), (16.8, 11.0), (12, 16.8), (7.2, 11.0))
    return s.difference(inner.difference(shrink(inner, 0.6, (12, 10.4))))


def m_shield_vent():
    # Rebooting: power, off and on.
    return U([arc(12, 13.0, 8.0, -55, 235, w=2.6), box(10.7, 2.0, 13.3, 12.6)])


def m_shieldbreak():
    # Broken: the shield, split.
    s = shield_shape()
    crack = bar((13.4, 2.0), (10.6, 9.0), (14.0, 13.4), (11.0, 22.0), w=CUT * 1.3)
    halves = s.difference(crack)
    parts = list(halves.geoms) if isinstance(halves, MultiPolygon) else [halves]
    parts.sort(key=lambda g: g.centroid.x)
    return U([move(parts[0], -0.8, 0.6)] + [move(p, 0.8, -0.2) for p in parts[1:]])


def m_shock():
    return bolt()


def m_shocked():
    return bolt()


def skull(k=1.0, at=(12.0, 12.0), dy=0.0):
    # The skull, drawn on the full grid, then scaled about a point and moved down.
    head = U([disc(12, 10.4, 8.2), cbox(7.4, 12.0, 16.6, 19.0, 1.6)])
    jaw = box(8.4, 19.0, 15.6, 21.6)
    holes = U([disc(8.8, 11.0, 2.4), disc(15.2, 11.0, 2.4), poly((12, 13.6), (13.4, 16.6), (10.6, 16.6))])
    teeth = U([box(10.4, 19.0, 11.2, 21.6), box(12.8, 19.0, 13.6, 21.6)])
    return move(shrink(U([head, jaw]).difference(U([holes, teeth])), k, at), 0.0, dy)


def m_skull():
    # Death: a skull. A death's rider (Last Gasp, Undying) is the skull with something added.
    return skull()


def m_knell():
    # Knell: a bell tolling for the hit to come.
    dome = U([Polygon(arc_pts(12, 9.0, 5.8, 180, 360)), poly((6.2, 9.0), (17.8, 9.0), (19.6, 16.0), (4.4, 16.0))])
    lip = cbox(2.6, 15.6, 21.4, 18.0, 0.8)
    top = cbox(10.4, 2.0, 13.6, 3.8, 0.4)
    return U([dome, lip, top, disc(12, 20.0, 1.9)])


def m_last_gasp():
    # Last Gasp: one last act as it falls, the skull roaring, its roar going out on the diagonals.
    roar = U([arc(12, 12, r, a - 10, a + 10, w=1.9) for a in (-135, -45, 45, 135) for r in (8.8, 11.6)])
    return U([skull(0.6), roar]).intersection(box(2, 2, 22, 22))


def m_chambers():
    # Spun Up: a revolver's cylinder end on, solid, six flutes round its rim, and the arrow of its spin
    # beside it (Ryan, 17 December: "The spinner icon should be revolver chambers, not a..propeller?",
    # then "just the solid scalloped chamber, without the actual holes in it? That would help split it
    # from barrier. The line could have an arrowhead on it to make it clear as well", then "Make the
    # arrow one sided so it doesn't touch the chambers. Can we exaggerate the flutes any more?", and of
    # the trial's shallowest flutes, "set it back to row 1"). Barrier is a buff in the same green on the
    # same Frame (the Cassowary's Halo Projector). Each flute is 1.3 deep and 4.3 wide. The head's barb
    # is on the outside alone, its inner edge the arc's own.
    cx, cy, r = 10.0, 12.0, 10.6
    flutes = U([disc(cx + 9.3 * math.cos(math.radians(a)), cy + 9.3 * math.sin(math.radians(a)), 2.8) for a in range(-60, 300, 60)])
    cylinder = disc(cx, cy, 7.8).difference(flutes)
    base, tip, out = 40.0, 72.0, r + BAR / 2.0 + 2.8
    barb = (cx + out * math.cos(math.radians(base)), cy + out * math.sin(math.radians(base)))
    head = Polygon([barb] + arc_pts(cx, cy, r - BAR / 2.0, tip, base))
    return U([cylinder, arc(cx, cy, r, -55, base + 2.0), head])


def m_spin():
    # The Mole's drill and its momentum, turning: three blades.
    blade = Polygon(arc_pts(12, 12, 9.8, -100, -40) + arc_pts(12, 12, 4.0, -10, -100))
    return U([turn(blade, a) for a in (0, 120, 240)] + [disc(12, 12, 3.6)]).difference(disc(12, 12, 1.4))


def m_strikes():
    # Strikes: hits per use, three cuts side by side as a tally is kept, the count after the mark (Ryan,
    # 9 December: "show the total number, and have hits be an icon"). A session's draft.
    def cut(x0, y0, x1, y1, w=4.4):
        dx, dy = x1 - x0, y1 - y0
        k = math.hypot(dx, dy)
        nx, ny = -dy / k * w / 2.0, dx / k * w / 2.0
        mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
        return poly((x0, y0), (mx + nx, my + ny), (x1, y1), (mx - nx, my - ny))
    return U([cut(2.4 + i * 6.6, 21.0, 8.0 + i * 6.6, 3.0) for i in range(3)])


def m_suppress():
    # Suppressed: cannot act, a pause in a ring (Numbed is the same, struck through).
    return U([ring(12, 12, 9.8, 2.4), PAUSE])


def m_swallowed():
    # Swallowed: jaws, open, their teeth bared.
    upper = Polygon(arc_pts(12, 10.6, 8.6, 180, 360)).difference(disc(15.4, 6.4, 1.4))
    lower = Polygon(arc_pts(12, 14.6, 7.0, 0, 180))
    fangs_u = U([poly((x, 10.4), (x + 3.2, 10.4), (x + 1.6, 14.0)) for x in (4.4, 8.4, 12.4, 16.4)])
    fangs_l = U([poly((x, 14.8), (x + 3.0, 14.8), (x + 1.5, 11.6)) for x in (6.0, 10.5, 15.0)])
    return U([upper, fangs_u, gap(U([lower, fangs_l]), U([upper, fangs_u]), 1.2)])


def m_taken():
    # Appropriated: what a foe took, a blade poking out of its sack.
    bag = poly((6.8, 11.4), (11.2, 11.4), (14.0, 19.4), (4.0, 19.4)).buffer(1.6, join_style="round")
    tie = box(6.2, 8.4, 11.8, 9.8)
    flap = U([poly((4.2, 4.6), (7.6, 8.4), (9.0, 8.4)), poly((13.4, 4.4), (10.6, 8.4), (9.0, 8.4)), poly((8.2, 8.4), (9.0, 5.2), (9.8, 8.4))])
    blade = sword(15.6, 9.6, 0.78, 40)
    body = U([bag.difference(tie.buffer(0.8, join_style="mitre")), tie, flap])
    return U([gap(body, blade, 1.0), blade]).intersection(box(2, 2, 22, 22))


def m_vitriol():
    # Vitriol: acid, a drop and the smaller ones it throws.
    return U([_drop(10.0, 2.4, 5.8), disc(19.2, 7.2, 2.1), disc(19.6, 13.0, 1.5)]).difference(arc(10.0, 15.8, 3.4, 100, 170, w=CUT))


def m_timid():
    # Timid: a hare's ears laid back over its small round head, fear in the ears (Ryan, 9 December, of
    # four drafts: "D for timid"; it had worn the shield).
    head = disc(12.0, 15.6, 5.6)
    ear = affinity.scale(disc(0, 0, 1.0), 1.9, 5.2)
    left = affinity.rotate(move(ear, 8.6, 9.0), -48, origin=(10.0, 12.6))
    right = affinity.rotate(move(ear, 15.4, 9.0), 48, origin=(14.0, 12.6))
    eyes = U([disc(10.0, 15.6, 1.0), disc(14.0, 15.6, 1.0)])
    return U([gap(U([left, right]), head, 1.0), head.difference(eyes)])


def m_ward():
    # Ward: a warding ring, a sign held in it.
    return U([ngon(12, 12, 10.0, 6).difference(ngon(12, 12, 7.6, 6)), star(12, 12, 5.2, 1.8, 4)])


def m_warning():
    # Countdown: a warning, something coming.
    t = poly((12, 2.4), (22.0, 20.6), (2.0, 20.6))
    mark = U([poly((10.8, 8.6), (13.2, 8.6), (12.7, 14.6), (11.3, 14.6)), disc(12, 17.2, 1.3)])
    return t.difference(mark)


def m_web():
    # Web Bomb: a web.
    spokes = U([bar((12, 12), (12 + 10 * math.cos(math.radians(a)), 12 + 10 * math.sin(math.radians(a))), w=2.0) for a in range(-90, 270, 60)])
    rings = U([ngon(12, 12, r, 6).boundary.buffer(1.0, join_style="mitre") for r in (4.0, 7.8)])
    return U([spokes, rings]).intersection(ngon(12, 12, 10.4, 6))


def m_sword():
    # A blow: a Sprite's attack, and a blade wherever one stands.
    return sword(12.0, 12.0, 1.0, 45)


def _shift_mark(up):
    # A buff or a debuff a Sprite lays: an arrow off a bar, up or down.
    a = arrow((12, 19.4), (12, 2.4), head=8.0, w=3.2)
    b = box(4.4, 19.6, 19.6, 21.8)
    m = U([a, b])
    return m if up else flip_y(m)


def m_buff():
    return _shift_mark(True)


def m_debuff():
    return _shift_mark(False)


def m_rises():
    # A foe that gets back up (Undying, and a kill it rises from): the skull on wings.
    wing = U([bar((8.2, 12.6 + 2.4 * i), (2.8 + 0.8 * i, 6.8 + 3.8 * i), w=2.0, cap="round") for i in range(3)])
    wing = wing.difference(disc(12, 13.0, 5.6))
    return U([skull(0.56, (12.0, 12.0), 1.0), wing, flip_x(wing)]).intersection(box(2, 2, 22, 22))


def m_splits():
    # A kill that splits a foe in two: one body, and arrows aimed at the two smaller ones it becomes.
    big_c, big_r, small_r = (12.0, 6.6), 4.4, 2.8
    smalls = [(5.0, 19.0), (19.0, 19.0)]
    parts = [disc(*big_c, big_r)] + [disc(x, y, small_r) for x, y in smalls]
    for x, y in smalls:
        dx, dy = x - big_c[0], y - big_c[1]
        n = math.hypot(dx, dy)
        ux, uy = dx / n, dy / n
        start = (big_c[0] + ux * (big_r + 1.2), big_c[1] + uy * (big_r + 1.2))
        tip = (x - ux * (small_r + 1.2), y - uy * (small_r + 1.2))
        parts.append(arrow(start, tip, head=3.0, w=1.9))
    return U(parts)


def m_drain():
    # Drain: fangs, and the drop they take back.
    gum = cbox(3.4, 2.6, 20.6, 6.4, 1.2)
    fangs = U([poly((x - 2.6, 6.0), (x + 2.6, 6.0), (x + 0.4, 15.2), (x - 0.4, 15.2)) for x in (7.8, 16.2)])
    drop = U([disc(16.2, 19.4, 2.2), poly((14.1, 18.8), (18.3, 18.8), (16.2, 16.0))])
    return U([gum, fangs, drop])


def m_charged():
    # Charged: a weapon loaded with Shocked.
    return loaded(bolt())


def m_supercooled():
    # Supercooled: a weapon loaded with Cryo.
    return loaded(snowflake())


def m_overdrive():
    # Maximum Overdrive (the Puffin's Afterburner, 7 December): every stack of Ablate carried by the
    # next weapon at once, a round driven by its fire, flying up and to the right with Ablate's flame
    # behind it. Its own silhouette, never Primed's round beside the flame.
    r = shell(12.0, 2.6, 9.6, 5.6)
    fire = shrink(flip_y(flame()), 0.66)
    fire = move(fire, 0, 11.2 - fire.bounds[1])
    g = turn(U([gap(fire, r), r]), 45)
    x0, y0, x1, y1 = g.bounds
    return move(g, 12.0 - (x0 + x1) / 2.0, 12.0 - (y0 + y1) / 2.0)


def m_ammo():
    # Ammo: three rounds standing.
    def shell(x):
        return U([poly((x - 2.2, 9.0), (x, 4.2), (x + 2.2, 9.0)), box(x - 2.2, 9.0, x + 2.2, 19.8), box(x - 2.8, 19.8, x + 2.8, 21.6)]).difference(box(x - 2.2, 10.6, x + 2.2, 11.8))
    return U([shell(5.6), shell(12.0), shell(18.4)])


def m_syrinx_drone():
    # The Syrinx Drone: a small body under the arcs of its call.
    return U([disc(12, 16.0, 4.0), arc(12, 16.0, 8.2, 215, 325, w=2.2), arc(12, 16.0, 12.6, 225, 315, w=2.2)]).intersection(box(2, 2, 22, 22))


# ---- the rules' marks: a rule written on its piece, by what it does (Ryan, 9 December, of the one star
# every rule wore: "I think it's worth trying to replace all stars"). Drafts, a session's, his to judge;
# a rule that works on something with a mark already wears that mark (DieFaceView.RULE_MARKS).


def _struck(base):
    # A defence a blow goes through (Ignores Armour, Ward, Barrier): the defence, a slash across it.
    slash = bar((3.2, 20.8), (20.8, 3.2), w=2.4)
    return U([gap(base, slash, 1.5), slash])


def m_ignores_armour():
    return _struck(m_armoured())


def m_ignores_ward():
    return _struck(m_ward())


def m_ignores_barrier():
    return _struck(m_barrier())


def m_per_missing():
    # More damage for every HP the target is missing: the heart, emptied, and the arrow up a raised blow wears.
    h = heart(8.8, 12.0, 0.74)
    hollow = h.difference(heart(8.8, 12.6, 0.36))
    return U([hollow, tip_arrow(True)])


def m_finisher():
    # A blow multiplied on a target at or below half its Max HP: the heart, its lower half full and its
    # upper half an outline, cut at the half.
    h = heart()
    top = h.difference(heart(12.0, 12.6, 0.62)).intersection(box(0, 0, 24, 11.4))
    low = h.intersection(box(0, 11.4 + CUT, 24, 24))
    return U([top, low])


def m_lights():
    # Lights laid over the enemy's ranks, each bursting as the round ends: lights over a rank's slots.
    slots = U([cbox(2.4 + i * 7.0, 17.6, 7.8 + i * 7.0, 21.6, 0.8) for i in range(3)])
    lights = U([star(5.6 + i * 6.4, 10.8 - (4.8 if i == 1 else 0.0), 3.6, 1.2, 4) for i in range(3)])
    return U([slots, lights])


def m_self_ablate():
    # Ablate on its own machine: the flame smaller, up and to the left as a held one stands, and an arrow
    # turning back on it at its lower right.
    small = move(shrink(flame(), 0.74, (2, 2)), 0.3, 0.3)
    hook = U([bar(*arc_pts(16.2, 15.6, 4.6, 0, 150), w=2.4), arrowhead(arc_pts(16.2, 15.6, 4.6, 168, 168)[0], 168 + 90 + 12, 4.8)])
    return U([gap(small, hook), hook]).intersection(box(2, 2, 22, 22))


def m_act_again():
    # The target acts again: a Frame's turn played (a play mark) and the arrow round it to play once more.
    play = poly((8.2, 8.0), (16.6, 13.2), (8.2, 18.4))
    loop = bar(*arc_pts(12, 13.2, 8.8, 200, 330), w=2.3)
    head = arrowhead(arc_pts(12, 13.2, 8.8, 344, 344)[0], 344 + 90, 5.0, 0.95)
    return U([play, loop, head]).intersection(box(2, 2, 22, 22))


def m_changeover():
    # Swap Carriages: the two carriages' plates, and the arrows trading them.
    a = cbox(2.4, 2.4, 10.0, 10.0, 1.2)
    b = cbox(14.0, 14.0, 21.6, 21.6, 1.2)
    to_b = U([bar((12.4, 6.2), (17.8, 6.2), w=2.2), arrowhead((17.8, 12.0), 90, 4.4)]).union(bar((17.8, 5.1), (17.8, 9.0), w=2.2))
    to_a = U([bar((11.6, 17.8), (6.2, 17.8), w=2.2), arrowhead((6.2, 12.0), -90, 4.4)]).union(bar((6.2, 18.9), (6.2, 15.0), w=2.2))
    return U([a, b, to_b, to_a])


def m_advance():
    # Components advanced along the die: three entries in a row, and the arrow over them.
    entries = U([cbox(2.4 + i * 7.0, 14.0, 7.8 + i * 7.0, 19.4, 1.0) for i in range(3)])
    return U([entries, arrow((3.0, 7.6), (21.4, 7.6), head=5.4, w=2.4)])


def m_muster():
    # A charged form, bought with the Muster store: a cell, charged.
    cell = cbox(6.2, 5.0, 17.8, 22.0, 1.6).difference(cbox(8.4, 7.2, 15.6, 19.8, 0.8))
    nub = box(9.8, 2.4, 14.2, 5.0)
    charge = U([box(9.9, 15.0, 14.1, 18.4), box(9.9, 10.4, 14.1, 13.6)])
    return U([cell, nub, charge])


def m_levels():
    # A form by each Charge it holds: three bars, rising.
    return U([cbox(3.4, 15.0, 7.8, 21.6, 0.8), cbox(9.8, 9.4, 14.2, 21.6, 0.8), cbox(16.2, 3.0, 20.6, 21.6, 0.8)])


def m_gated():
    # A keyword gated to a condition: a portcullis.
    top = cbox(2.4, 2.4, 21.6, 5.4, 0.8)
    bars = U([poly((x - 1.3, 5.4), (x + 1.3, 5.4), (x + 1.3, 19.4), (x, 21.6), (x - 1.3, 19.4)) for x in (5.6, 10.0, 14.4, 18.8)])
    rail = box(3.2, 12.0, 20.8, 14.2)
    return U([top, bars, rail])


def m_spill():
    # Damage past a kill carried into the Sprite behind: the blow through the foe killed, hollow, and on
    # into the next.
    killed = ring(6.4, 12.0, 4.4, 2.2)
    behind = disc(18.2, 12.0, 3.8)
    blow = arrow((2.0, 12.0), (13.6, 12.0), head=4.4, w=2.4)
    return U([gap(killed, blow, 1.5), blow, gap(behind, blow, 1.5)]).intersection(box(2, 2, 22, 22))


def m_hold():
    # A status held through the round, none of it reduced: a pin.
    cap = cbox(7.0, 2.4, 17.0, 5.6, 0.8)
    body = poly((9.2, 5.6), (14.8, 5.6), (15.6, 12.2), (8.4, 12.2))
    base = cbox(5.6, 12.2, 18.4, 14.8, 0.8)
    point = poly((10.9, 14.8), (13.1, 14.8), (12.0, 21.8))
    return U([cap, body, base, point])


MARKS = {name[2:]: fn for name, fn in sorted(globals().items()) if name.startswith("m_") and callable(fn)}

# ---- the build


def _ring_d(coords):
    pts = list(coords)[:-1]
    return "M" + " L".join("%s %s" % (_n(x), _n(y)) for x, y in pts) + " Z"


def _n(v):
    s = "%.2f" % v
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def svg(geom) -> str:
    geom = geom.buffer(0)
    polys = list(geom.geoms) if isinstance(geom, MultiPolygon) else [geom]
    parts = []
    for p in polys:
        if p.is_empty:
            continue
        parts.append(_ring_d(p.exterior.coords))
        for hole in p.interiors:
            parts.append(_ring_d(hole.coords))
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
            '<path fill="#ffffff" fill-rule="evenodd" d="%s"/></svg>\n' % " ".join(parts))


KEEP = '[remap]\n\nimporter="keep"\n'


def check(name, geom) -> list:
    """What breaks the standard: ink in the margin, or a mark that is empty."""
    errs = []
    if geom.is_empty or geom.area < 20:
        errs.append("%s: nearly empty (%.1f units)" % (name, geom.area))
    x0, y0, x1, y1 = geom.bounds
    slack = 0.45   # a mitre or an arc's chord may lean into the margin by less than half a unit
    if x0 < MARGIN - slack or y0 < MARGIN - slack or x1 > GRID - MARGIN + slack or y1 > GRID - MARGIN + slack:
        errs.append("%s: ink in the margin (%.1f %.1f %.1f %.1f)" % (name, x0, y0, x1, y1))
    return errs


def main():
    only_check = "--check" in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    errs, stale = [], []
    for name, fn in MARKS.items():
        geom = fn().buffer(0)
        errs += check(name, geom)
        text = svg(geom)
        path = OUT / (name + ".svg")
        if only_check:
            if not path.exists() or path.read_text() != text:
                stale.append(name)
        else:
            path.write_text(text)
            (OUT / (name + ".svg.import")).write_text(KEEP)
    if not only_check:
        for p in OUT.glob("*.svg"):
            if p.stem not in MARKS:
                p.unlink()
                (OUT / (p.name + ".import")).unlink(missing_ok=True)
    for e in errs:
        print(e)
    if stale:
        print("out of date: " + ", ".join(stale))
    print("%d marks%s" % (len(MARKS), "" if not (errs or stale) else ", %d problems" % (len(errs) + len(stale))))
    sys.exit(1 if errs or stale else 0)


if __name__ == "__main__":
    main()
