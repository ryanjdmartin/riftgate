"""Look tests for the White Rhino (Minerva, tier one, the lure tank: the bible's White Rhino row; its brief in git, git show c607809a:docs/briefs/minerva_lure_tank.md),
on Ryan's notes of 27 November: "I think we should try a half-track for this one, it's not a
silhouette we have yet, right? I can't tell looks without seeing them, so I'll need mock ups";
"Make sure that the model isn't too on the nose for rhino, as with all models. It's tempting to
slap a huge horn on there as a defining feature, when the kit doesn't actually use one. We'll want
a drone model, too"; and of its lock, "it can be the 'horn' such as it is on the model".

So every look is a half-track (steered wheels forward under armoured wings, a track unit under
each side of the rear body), nicknamed for how it acts and never drawn as the animal: the rhino
reads in the mass and the lowered front, and its two kit pieces are its features. The lock's
projector stands where a horn would, a blunt squared emitter with coil collars down it and a lit
tip, its field the lock's; the Drone (its passive, a small ducted-fan spotter) rides a cradle,
the oxpecker on the rhino's back. Three ways to carry them:

    mnlook_rhino_a   the long head: a long armoured bonnet over the front axle, the projector off
                     the bonnet's tip angled up and forward, a cab under a brow, the rear body
                     over the tracks with a raised deck and the Drone's cradle on it
    mnlook_rhino_b   the shoulder: a short bonnet and a high armoured hump over the cab, the
                     projector on the hump's brow, the Drone perched on the hump's crest
    mnlook_rhino_c   the low ram: cab forward over the wheels, a flat armoured face, the
                     projector low between the wheels like a ram, a tall boxy body behind with
                     overlapping skirts down the tracks, the Drone on a post at the rear corner
    mnlook_rhino_drone   the Drone alone, enlarged: a ducted fan in a ring, a pod under it with a
                     lit lens and a stun prong at the nose, two grip legs to perch on a Sprite

Each wears its three hardpoints as placeholders, the stock's classes: hp_1 a barrel (the Rivet
Gun), hp_2 a rack (the Ankle Mortar), hp_3 a bare mount (the Shoring Jack). Minerva's steel and
green, nothing white: the white is in the name. Not content: built only by build_look.py and
sheet.py. x right, y forward, z up, the ground at z = 0.

Later rounds follow, each under its own heading with his read of the one before. A vent on a
look is the Minervan vent (models_low's _minerva_vents on a rear face, _minervan here on any
other), never a flat grille tile (Ryan, 29 November: "Make sure you're making vents into real
Minervan vents"); rounds one and two keep theirs as their sheets drew them.
"""

import math

from bl_low import rect
from models_low import _beam, _chamfered, _minerva_vents, _poly, _spike, _sq, _tube, _vent, _wheel

MN = "minerva"
FIELD = "amber.tesla"   # the projector's lit tip, a placeholder for the field's colour (gameplay information: checked when built)
LENS = "amber.lit"


def _lerp(p0, p1, t):
    return tuple(a + (b - a) * t for a, b in zip(p0, p1))


def _horn(b, base, tip, w0, w1):
    """The lock's projector: a blunt squared emitter from `base` to `tip`, tapering from `w0` to
    `w1` across, three coil collars down its length and a lit tip, its field's mouth."""
    _beam(b, base, _lerp(base, tip, 0.9), _sq(w0, w0), _sq(w1, w1), "steel.plate", "projector")
    for t, k in ((0.28, 1.18), (0.48, 1.16), (0.68, 1.14)):
        w = w0 + (w1 - w0) * t
        _beam(b, _lerp(base, tip, t - 0.05), _lerp(base, tip, t + 0.05), _sq(w * k, w * k), _sq(w * k, w * k), "steel.dark", "projector_coil")
    _beam(b, _lerp(base, tip, 0.88), tip, _sq(w1 * 1.35, w1 * 1.35), _sq(w1 * 0.9, w1 * 0.9), "steel.dark", "projector_mouth")
    _beam(b, _lerp(base, tip, 0.93), _lerp(base, tip, 1.02), _sq(w1 * 0.8, w1 * 0.8), _sq(w1 * 0.6, w1 * 0.6), FIELD, "projector_field")


def _duct(b, cx, cy, zr, R, k, tag=""):
    """A ducted fan: a hollow eight-sided green band of radius `R` at height `zr`, its floor
    dark, the fan's hub and three blades inside it."""
    n = 8
    for i in range(n):
        a0, a1 = 2.0 * math.pi * i / n + math.pi / 8, 2.0 * math.pi * (i + 1) / n + math.pi / 8
        p0 = (cx + R * math.cos(a0), cy + R * math.sin(a0), zr)
        p1 = (cx + R * math.cos(a1), cy + R * math.sin(a1), zr)
        _beam(b, p0, p1, _sq(0.9 * k, 1.5 * k), _sq(0.9 * k, 1.5 * k), "livery.livery2", "drone_ring" + tag)
    b.prism("z", cx, cy, zr - 0.6 * k, R - 0.4 * k, 0.3 * k, "bore.dark", 8, "drone_duct" + tag, phase=math.pi / 8)
    b.prism("z", cx, cy, zr, 1.0 * k, 1.4 * k, "steel.dark", 6, "drone_hub" + tag)
    for a in (0.3, 0.3 + math.pi * 2 / 3, 0.3 + math.pi * 4 / 3):
        dx, dy = math.cos(a) * (R - 0.8 * k), math.sin(a) * (R - 0.8 * k)
        _beam(b, (cx, cy, zr + 0.2 * k), (cx + dx, cy + dy, zr + 0.2 * k), _sq(1.0 * k, 0.25 * k), _sq(0.7 * k, 0.2 * k), "steel.plate", "drone_blade" + tag)


def _drone_body(b, P, k, pod_back=-3.0, pod_front=3.6):
    """The Drone's pod hung under its fans, forward to a lit lens and a stun prong, a tail fin, and
    two grip legs splayed under it to perch on. `P` maps the Drone's own (x, y, z) to the world."""
    _beam(b, P(0.0, pod_back, -1.6), P(0.0, pod_front, -1.9), _sq(2.6 * k, 2.0 * k), _sq(2.2 * k, 1.8 * k), "steel.panel", "drone_pod")
    _beam(b, P(0.0, pod_front, -1.9), P(0.0, pod_front + 1.8, -2.0), _sq(2.2 * k, 1.8 * k), _sq(1.4 * k, 1.2 * k), "steel.dark", "drone_nose")
    _beam(b, P(0.0, pod_front + 1.7, -1.9), P(0.0, pod_front + 2.3, -1.9), _sq(0.9 * k, 0.9 * k), _sq(0.8 * k, 0.8 * k), LENS, "drone_lens")
    _spike(b, P(0.0, pod_front + 1.0, -2.8), P(0.0, pod_front + 3.6, -3.6), 0.28 * k, "steel.dark", "drone_prong")
    _beam(b, P(0.0, pod_back, -1.2), P(0.0, pod_back - 1.4, 0.6), _sq(0.4 * k, 1.4 * k), _sq(0.3 * k, 0.8 * k), "steel.plate", "drone_fin")
    for s in (-1.0, 1.0):
        _beam(b, P(s * 0.9, 0.4, -2.4), P(s * 2.0, 0.9, -5.0), _sq(0.5 * k, 0.5 * k), _sq(0.4 * k, 0.4 * k), "steel.dark", "drone_leg")
        fx, fy, fz = P(s * 2.0, 0.9, -5.0)
        b.box(fx - 0.5 * k, fx + 0.5 * k, fy - 0.9 * k, fy + 1.1 * k, fz - 0.2 * k, fz + 0.2 * k, "steel.dark", "drone_foot")


def _drone_twin(b, o, k=1.0, layout="side"):
    """The Drone with twinned fans: two smaller ducts side by side on a bridge over the pod
    (`layout` "side"), or one ahead of the other along a longer pod ("tandem"), the same pod,
    lens, prong, fin and legs under them."""
    ox, oy, oz = o
    zr = oz + 5.2 * k

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    R = 3.0 * k
    if layout == "side":
        for s, t in ((-1.0, "_l"), (1.0, "_r")):
            _duct(b, ox + s * 3.5 * k, oy, zr, R, k, t)
        _beam(b, P(-2.2, 0.0, -0.4), P(2.2, 0.0, -0.4), _sq(1.6 * k, 1.0 * k), _sq(1.6 * k, 1.0 * k), "steel.plate", "drone_bridge")
        _drone_body(b, P, k)
    else:
        for y, t in ((3.4, "_f"), (-3.4, "_b")):
            _duct(b, ox, oy + y * k, zr, R, k, t)
        _drone_body(b, P, k, pod_back=-5.2, pod_front=4.4)


def _drone(b, o, k=1.0):
    """The Drone at `o` (its feet's height is o's z), `k` its scale: a horizontal ducted fan in
    a green ring, a pod hung under the ring running forward to a lit lens, a stun prong under the
    nose, a small tail fin, and two grip legs splayed under the pod to perch on."""
    ox, oy, oz = o
    zr = oz + 5.2 * k   # the ring's height over the feet

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    _duct(b, ox, oy, zr, 4.3 * k, k)
    _drone_body(b, P, k)


def _cradle(b, cx, cy, z, k=1.0, drone="single"):
    """The Drone's cradle: a low frame of two rails on short posts, the Drone standing on it."""
    for s in (-1.0, 1.0):
        b.box(cx + s * 2.0 * k - 0.6, cx + s * 2.0 * k + 0.6, cy - 3.0 * k, cy + 3.0 * k, z, z + 1.0, "steel.dark", "cradle_rail")
        b.box(cx + s * 2.0 * k - 0.5, cx + s * 2.0 * k + 0.5, cy - 0.5, cy + 0.5, z - 2.0, z, "steel.dark", "cradle_post")
    if drone == "single":
        _drone(b, (cx, cy, z + 1.0), k)
    else:
        _drone_twin(b, (cx, cy, z + 1.0), k, drone)


def _running_gear(b, ty0, ty1, tx, tw, th, wy, wr, ww, wx):
    """The half-track: a track unit under each side of the rear body from `ty0` to `ty1` (its
    centre `tx` out, `tw` wide, `th` tall, the front run climbing to its sprocket), road wheels
    showing on its face; the steered front axle at `wy`, two heavy wheels of radius `wr` and
    width `ww` at `wx` out."""
    for s in (-1.0, 1.0):
        cx = s * tx
        b.loft([(ty0, rect(cx, tw, 5.0, th - 5.0)), (ty0 + 6.0, rect(cx, tw, 0.0, th)), (ty1 - 8.0, rect(cx, tw, 0.0, th)),
                (ty1, rect(cx, tw, 6.0, th - 2.0))], "bore.tread", "tread")
        n = 4
        for i in range(n):
            y = ty0 + 9.0 + i * (ty1 - ty0 - 18.0) / (n - 1)
            b.prism("x", cx + s * (tw / 2.0 + 0.2), y, 6.5, 4.4, 1.2, "steel.dark", 8, "road_wheel", phase=math.pi / 8)
    b.box(-wx, wx, wy - 1.5, wy + 1.5, wr - 1.5, wr + 1.5, "steel.dark", "axle")
    for s in (-1.0, 1.0):
        _wheel(b, s * wx, wy, wr, ww, "wheel_front")


def _wing(b, s, x, w, wy, wr, z_top, front, back):
    """An armoured wing over a front wheel: a plate arched over the tyre's top from `back` to
    `front`, its outer edge dropping to the hub's height so the tyre's foot shows."""
    b.loft([(back, rect(x, w, wr + 1.0, z_top - 3.0)), (wy - wr * 0.55, rect(x, w, z_top - 0.5, z_top + 1.5)),
            (wy + wr * 0.55, rect(x, w, z_top - 0.5, z_top + 1.5)), (front, rect(x, w, wr + 1.0, z_top - 3.0))], "steel.plate", "wing")


def mnlook_rhino_a(b, drone="single"):
    """The long head: a long armoured bonnet over the front axle, the projector off its tip angled
    up and forward, a cab under a brow, the rear body over the tracks with a raised deck at the
    tail and the Drone's cradle on it."""
    _running_gear(b, -44.0, 4.0, 22.0, 16.0, 19.0, 30.0, 12.0, 11.0, 24.5)
    for s in (-1.0, 1.0):
        _wing(b, s, s * 24.5, 13.0, 30.0, 12.0, 25.0, 42.0, 16.0)
        b.box(min(s * 13.0, s * 30.5), max(s * 13.0, s * 30.5), -42.0, 2.0, 18.5, 21.0, "steel.plate", "skirt")
        b.box(min(s * 28.5, s * 31.0), max(s * 28.5, s * 31.0), -40.0, -2.0, 9.0, 19.0, "livery.livery2", "skirt_plate")
    # The frame, the rear body over the tracks and its raised deck at the tail.
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (14.0, rect(0.0, 28.0, 8.0, 17.0)), (42.0, rect(0.0, 18.0, 9.0, 15.0))], "steel.dark", "frame")
    b.loft([(-44.0, _chamfered(0.0, 42.0, 17.0, 28.0, 3.0)), (-38.0, _chamfered(0.0, 50.0, 16.0, 31.0, 4.0)), (2.0, _chamfered(0.0, 50.0, 16.0, 31.0, 4.0))], "steel.panel", "body")
    b.loft([(-44.5, _chamfered(0.0, 40.0, 27.0, 32.0, 3.0)), (-40.0, _chamfered(0.0, 44.0, 28.0, 33.5, 4.0)), (-18.0, _chamfered(0.0, 44.0, 28.0, 33.5, 4.0)), (-14.0, _chamfered(0.0, 40.0, 28.0, 31.0, 2.0))], "livery.livery2", "deck")
    wall = b.loft([(-45.5, rect(0.0, 40.0, 17.0, 31.0)), (-41.0, rect(0.0, 40.0, 17.0, 31.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -45.5, 24.0, width=14.0, height=10.0, slats=4)
    # The cab: the high point, its shoulders broad, a raked slit under a brow.
    b.loft([(-2.0, _chamfered(0.0, 48.0, 16.0, 39.0, 7.0)), (10.0, _chamfered(0.0, 46.0, 16.0, 41.0, 7.0)), (17.0, _chamfered(0.0, 42.0, 15.0, 30.0, 5.0))], "livery.livery2", "cab")
    b.loft([(11.6, rect(0.0, 28.0, 33.0, 37.4)), (16.4, rect(0.0, 27.0, 28.0, 31.6))], "glass.glass", "slit")
    b.loft([(8.0, rect(0.0, 40.0, 40.0, 42.5)), (14.0, rect(0.0, 38.0, 38.5, 40.5))], "steel.plate", "brow")
    # The bonnet: long, lowered toward the nose, a grille on its face.
    b.loft([(17.0, _chamfered(0.0, 34.0, 12.0, 28.0, 4.0)), (30.0, _chamfered(0.0, 30.0, 11.0, 25.0, 4.0)), (42.0, _chamfered(0.0, 24.0, 11.0, 21.0, 3.0)), (46.0, _chamfered(0.0, 20.0, 12.0, 19.0, 2.0))], "steel.panel", "bonnet")
    b.box(-8.0, 8.0, 45.6, 46.6, 13.0, 17.5, "steel.vent", "grille")
    for s in (-1.0, 1.0):
        b.box(s * 7.5 - 1.6, s * 7.5 + 1.6, 45.8, 47.0, 17.8, 19.2, "amber.light", "lamp")
    b.box(-26.0, 26.0, 44.0, 46.5, 7.0, 11.0, "steel.dark", "bumper")
    _horn(b, (0.0, 40.0, 20.5), (0.0, 57.0, 31.0), 7.0, 4.2)
    # Mounts: the gun on a ring on the rear deck, a rack and a bare mount on the body's flanks;
    # the Drone rides the cab's roof, behind the brow.
    b.prism("z", 0.0, -29.0, 33.9, 6.5, 1.2, "steel.dark", 8, "ring")
    with b.joint("turret", (0.0, -29.0, 34.5)):
        b.prism("z", 0.0, -29.0, 36.5, 5.5, 4.0, "steel.plate", 8, "pulpit", phase=math.pi / 8)
        b.stock("hp_1", (0.0, -25.5, 36.7), "barrel", scale=0.85, carries="rivet_gun")
    b.stock("hp_2", (-27.0, -8.0, 31.5), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (27.0, -8.0, 31.5), size=(7.0, 1.0))
    _cradle(b, 0.0, 2.0, 41.0, 1.4, drone)


mnlook_rhino_a.maker = MN


def mnlook_rhino_b(b, drone="single"):
    """The shoulder: a short bonnet and a high armoured hump over the cab, the projector on the
    hump's brow, the Drone perched on the hump's crest behind it."""
    _running_gear(b, -44.0, 2.0, 22.0, 16.0, 19.0, 26.0, 12.0, 11.0, 24.5)
    for s in (-1.0, 1.0):
        _wing(b, s, s * 24.5, 13.0, 26.0, 12.0, 25.0, 38.0, 12.0)
        b.box(min(s * 13.0, s * 30.5), max(s * 13.0, s * 30.5), -42.0, 0.0, 18.5, 21.0, "steel.plate", "skirt")
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (12.0, rect(0.0, 28.0, 8.0, 17.0)), (36.0, rect(0.0, 18.0, 9.0, 15.0))], "steel.dark", "frame")
    # The rear body, low, over the tracks, the engine deck stepping down to the tail.
    b.loft([(-44.0, _chamfered(0.0, 44.0, 17.0, 26.0, 3.0)), (-38.0, _chamfered(0.0, 50.0, 16.0, 29.0, 4.0)), (-12.0, _chamfered(0.0, 50.0, 16.0, 31.0, 4.0))], "steel.panel", "body")
    wall = b.loft([(-45.0, rect(0.0, 40.0, 17.0, 27.0)), (-41.0, rect(0.0, 40.0, 17.0, 27.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -45.0, 22.0, width=14.0, height=8.0, slats=3)
    # The hump: high over the cab and shoulders, chamfered, falling to the bonnet in front.
    b.loft([(-14.0, _chamfered(0.0, 50.0, 16.0, 33.0, 6.0)), (-6.0, _chamfered(0.0, 50.0, 16.0, 44.0, 10.0)), (6.0, _chamfered(0.0, 48.0, 16.0, 46.0, 11.0)),
            (14.0, _chamfered(0.0, 44.0, 15.0, 40.0, 9.0)), (19.0, _chamfered(0.0, 40.0, 14.0, 30.0, 6.0))], "livery.livery2", "hump")
    b.loft([(12.6, rect(0.0, 26.0, 31.5, 35.0)), (17.6, rect(0.0, 25.0, 27.0, 30.0))], "glass.glass", "slit")
    b.loft([(19.0, _chamfered(0.0, 30.0, 12.0, 26.0, 4.0)), (32.0, _chamfered(0.0, 24.0, 11.0, 21.0, 3.0)), (38.0, _chamfered(0.0, 20.0, 12.0, 18.0, 2.0))], "steel.panel", "bonnet")
    b.box(-7.0, 7.0, 37.6, 38.6, 13.0, 16.5, "steel.vent", "grille")
    b.box(-26.0, 26.0, 36.0, 38.5, 7.0, 11.0, "steel.dark", "bumper")
    for s in (-1.0, 1.0):
        b.box(s * 18.0 - 1.6, s * 18.0 + 1.6, 18.0, 19.2, 26.0, 28.0, "amber.light", "lamp")
    _horn(b, (0.0, 12.0, 41.0), (0.0, 30.0, 47.0), 7.5, 4.4)
    # Mounts: the gun on a ring on the rear deck, a rack on the hump's flank, a bare mount.
    b.prism("z", 0.0, -26.0, 29.4, 6.5, 1.2, "steel.dark", 8, "ring")
    with b.joint("turret", (0.0, -26.0, 30.0)):
        b.prism("z", 0.0, -26.0, 32.0, 5.5, 4.0, "steel.plate", 8, "pulpit", phase=math.pi / 8)
        b.stock("hp_1", (0.0, -22.5, 32.2), "barrel", scale=0.85, carries="rivet_gun")
    b.stock("hp_2", (-27.5, 0.0, 33.0), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (27.5, 0.0, 33.0), size=(7.0, 1.0))
    _cradle(b, 0.0, -4.0, 46.5, 1.4, drone)


mnlook_rhino_b.maker = MN


def mnlook_rhino_c(b, drone="single"):
    """The low ram: the cab forward over the wheels with a flat armoured face, the projector low
    between the wheels like a ram, a tall boxy body behind with overlapping skirts down the tracks,
    the Drone on a post at the rear corner."""
    _running_gear(b, -44.0, 6.0, 22.0, 16.0, 19.0, 28.0, 12.0, 11.0, 25.0)
    for s in (-1.0, 1.0):
        _wing(b, s, s * 25.0, 13.0, 28.0, 12.0, 26.0, 40.0, 15.0)
        for i, (y0, y1) in enumerate(((-43.0, -27.0), (-30.0, -14.0), (-17.0, -1.0), (-4.0, 8.0))):
            xo = s * (30.4 + 0.5 * (i % 2))
            b.box(min(xo, xo + s * 1.3), max(xo, xo + s * 1.3), y0, y1, 8.0, 21.0, "livery.livery2" if i % 2 else "steel.plate", "skirt_plate")
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (38.0, rect(0.0, 24.0, 8.0, 16.0))], "steel.dark", "frame")
    # The tall body over the tracks and the cab forward of it, one block, a flat face.
    b.loft([(-45.0, _chamfered(0.0, 48.0, 16.0, 38.0, 5.0)), (14.0, _chamfered(0.0, 52.0, 16.0, 40.0, 6.0)), (22.0, _chamfered(0.0, 48.0, 14.0, 38.0, 6.0)),
            (36.0, _chamfered(0.0, 44.0, 13.0, 32.0, 6.0)), (40.0, _chamfered(0.0, 40.0, 13.0, 26.0, 4.0))], "steel.panel", "body")
    b.loft([(35.0, rect(0.0, 30.0, 27.0, 30.0)), (38.6, rect(0.0, 28.0, 23.5, 26.0))], "glass.glass", "slit")
    b.loft([(30.0, rect(0.0, 42.0, 31.5, 33.5)), (37.0, rect(0.0, 40.0, 30.5, 32.0))], "steel.plate", "brow")
    wall = b.loft([(-46.0, rect(0.0, 42.0, 17.0, 36.0)), (-42.0, rect(0.0, 42.0, 17.0, 36.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -46.0, 27.0, width=14.0, height=12.0, slats=4)
    b.box(-28.0, 28.0, 39.0, 42.0, 7.0, 12.0, "steel.dark", "bumper")
    for s in (-1.0, 1.0):
        b.box(s * 17.0 - 1.8, s * 17.0 + 1.8, 39.8, 41.0, 18.0, 21.0, "amber.light", "lamp")
    _horn(b, (0.0, 39.0, 13.0), (0.0, 58.0, 18.5), 7.5, 4.5)
    # Mounts: the gun on a ring on the roof, a rack and a bare mount on the shoulders.
    b.prism("z", 0.0, -4.0, 40.4, 6.5, 1.2, "steel.dark", 8, "ring")
    with b.joint("turret", (0.0, -4.0, 41.0)):
        b.prism("z", 0.0, -4.0, 43.0, 5.5, 4.0, "steel.plate", 8, "pulpit", phase=math.pi / 8)
        b.stock("hp_1", (0.0, -0.5, 43.2), "barrel", scale=0.85, carries="rivet_gun")
    b.stock("hp_2", (-20.0, 18.0, 40.5), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (20.0, 18.0, 40.5), size=(7.0, 1.0))
    # The Drone's post at the rear left corner.
    b.box(-21.0, -18.0, -41.0, -38.0, 38.0, 46.0, "steel.dark", "drone_post")
    _cradle(b, -19.5, -39.5, 48.0, 1.4, drone)


mnlook_rhino_c.maker = MN


def mnlook_rhino_drone(b):
    """The Drone alone, enlarged five times, standing on its own feet."""
    _drone(b, (0.0, 0.0, 0.0), 5.0)


mnlook_rhino_drone.maker = MN


def mnlook_rhino_drone2_side(b):
    """The Drone with twinned fans side by side, enlarged five times."""
    _drone_twin(b, (0.0, 0.0, 0.0), 5.0, "side")


mnlook_rhino_drone2_side.maker = MN


def mnlook_rhino_drone2_tandem(b):
    """The Drone with twinned fans in tandem, enlarged five times."""
    _drone_twin(b, (0.0, 0.0, 0.0), 5.0, "tandem")


mnlook_rhino_drone2_tandem.maker = MN


def mnlook_rhino_b_twin(b):
    """The shoulder (B) with the side-by-side twin on its crest, to see the Drone at the size it rides."""
    mnlook_rhino_b(b, drone="side")


mnlook_rhino_b_twin.maker = MN


def mnlook_rhino_a_tandem(b):
    """The long head (A) with the tandem Drone on its cab."""
    mnlook_rhino_a(b, drone="tandem")


mnlook_rhino_a_tandem.maker = MN


def mnlook_rhino_b_tandem(b):
    """The shoulder (B) with the tandem Drone on its crest."""
    mnlook_rhino_b(b, drone="tandem")


mnlook_rhino_b_tandem.maker = MN


def mnlook_rhino_c_tandem(b):
    """The low ram (C) with the tandem Drone on its post."""
    mnlook_rhino_c(b, drone="tandem")


mnlook_rhino_c_tandem.maker = MN


## Round two (28 November), on Ryan's read of the first three: "A and C are best starting shapes
## but they're all pretty rough. C at least looks like it could take a hit, but it's otherwise
## very plain. A has visual interest but looks flimsy, it has humvee heritage. The Polarity field
## emitter...thing should be a defining feature but all 3 of them look tacked on there...like a
## horn. There's no reason for it to be where it is, and when it's the entire identity, it needs
## to make an impact on the silhouette. Also gun placements on A and B don't work, at all. And
## the drone needs a real dock, it's an extension of the chassis so it should have a real home to
## either dock into, connect to, or a shielded bay to eject out of"; of the Drone, "very crude and
## flimsy looking ... rugged and durable enough to endure in a combat situation"; and its roots,
## "something like SWAT roots (or the future-tech equivalent)".
##
## So each hull is built round its emitter, each gun has a clear field forward, each Drone has a
## home in the hull, and each Drone is an armoured body with its fans sunk in it:
##
##     mnlook_rhino_d   the yoke (from C): the hull's front is a horseshoe magnet, two armoured
##                      pole arms over the front wheels with coil windings at their roots and lit
##                      shoes, a lit core in the throat between them; a shielded bay sunk in the
##                      rear roof, its lids stood open, the Drone in it
##     mnlook_rhino_e   the turret (from A, armoured): boxed wheel housings, a blunt bonnet and a
##                      push bar; the emitter is its turret, a coil drum and a flared dish on
##                      trunnions over the cab, and the Drone rides a saddle on the turret's bustle
##     mnlook_rhino_f   the plates (from C): two great raked plates stand down the rear deck, the
##                      field's two poles, and the Drone docks in the trench between them
##     mnlook_rhino_drone_brick    two fan wells in one armoured lozenge (the tandem, made solid)
##     mnlook_rhino_drone_shield   four wells in a slab behind a broad front plate
##     mnlook_rhino_drone_drum     one well in a deep armoured drum under a roll cage


def _slab_x(b, x0, x1, outline, material, label):
    """A plate cut to a side-view `outline` of (y, z) points and extruded across x."""
    ring = [(-y, z) for y, z in outline]
    area = sum(ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1] for i in range(len(ring)))
    if area < 0.0:
        ring.reverse()
    x0, x1 = min(x0, x1), max(x0, x1)   # the outline is laid out for +x: the other way mirrors it along y
    return _beam(b, (x0, 0.0, 0.0), (x1, 0.0, 0.0), ring, ring, material, label)


def _leaf(b, y0, y1, hinge, tip, t, material, label):
    """A flat lid from y0 to y1, hinged along `hinge` (x, z) and stood open to `tip`, `t` thick."""
    (hx, hz), (tx, tz) = hinge, tip
    d = math.hypot(tx - hx, tz - hz)
    nx, nz = -(tz - hz) / d * t / 2.0, (tx - hx) / d * t / 2.0
    pts = [(hx + nx, hz + nz), (hx - nx, hz - nz), (tx - nx, tz - nz), (tx + nx, tz + nz)]
    cx, cz = sum(p[0] for p in pts) / 4.0, sum(p[1] for p in pts) / 4.0
    pts.sort(key=lambda p: math.atan2(p[1] - cz, p[0] - cx))
    return b.loft([(y0, pts), (y1, pts)], material, label)


def _housing(b, s, x, w, wy, wr, z_top, back, front):
    """A boxed armoured housing over a front wheel: a flat top, a guard dropped behind the tyre
    and one ahead of it, and a plate hung down its outer face over the tyre's upper half."""
    b.loft([(back, rect(x, w, wr + 2.5, z_top - 2.5)), (back + 4.0, rect(x, w, 2.0 * wr + 1.0, z_top)),
            (front - 5.0, rect(x, w, 2.0 * wr + 1.0, z_top)), (front, rect(x, w, wr + 3.5, z_top - 3.5))], "steel.plate", "housing")
    xo = x + s * (w / 2.0)
    b.box(min(xo, xo + s * 1.2), max(xo, xo + s * 1.2), back + 3.0, front - 4.0, wr + 4.5, z_top - 0.6, "livery.livery2", "housing_plate")


def _skirts(b, s, x, runs, z0=8.0, z1=21.0):
    """Overlapping skirt plates down a track's outer face, alternating steel and the livery."""
    for i, (y0, y1) in enumerate(runs):
        xo = s * (x + 0.5 * (i % 2))
        b.box(min(xo, xo + s * 1.3), max(xo, xo + s * 1.3), y0, y1, z0, z1, "livery.livery2" if i % 2 else "steel.plate", "skirt_plate")


def _pushbar(b, y, w, z0, z1):
    """A push bar ahead of the bumper: two posts and two rails, a breaching vehicle's."""
    for s in (-1.0, 1.0):
        b.box(s * w / 2.0 - 1.3, s * w / 2.0 + 1.3, y, y + 2.0, z0, z1, "steel.dark", "pushbar_post")
    for z in (z1 - 2.6, (z0 + z1) / 2.0 - 1.0):
        b.box(-w / 2.0 - 2.5, w / 2.0 + 2.5, y + 0.4, y + 2.4, z, z + 2.2, "steel.dark", "pushbar_rail")


def _lightbar(b, cy, z, w):
    """A light bar across a roof: a dark base, a lamp at each end and one each side of centre."""
    b.box(-w / 2.0, w / 2.0, cy - 1.3, cy + 1.3, z, z + 1.0, "steel.dark", "lightbar")
    for x in (-w / 2.0 + 2.2, -w / 6.0, w / 6.0, w / 2.0 - 2.2):
        b.box(x - 1.8, x + 1.8, cy - 1.0, cy + 1.0, z + 1.0, z + 2.3, "amber.light", "lightbar_lamp")


def _cupola(b, cx, cy, z, shape="barrel", carries="rivet_gun", name="hp_1"):
    """A gun ring and its pulpit, the stock's barrel forward out of it."""
    b.prism("z", cx, cy, z + 0.5, 6.5, 1.2, "steel.dark", 8, "ring")
    with b.joint("gun_" + name, (cx, cy, z + 1.0)):
        b.prism("z", cx, cy, z + 3.0, 5.5, 4.0, "steel.plate", 8, "pulpit", phase=math.pi / 8)
        b.stock(name, (cx, cy + 3.5, z + 3.2), shape, scale=0.85, carries=carries)


# The Drone, three armoured bodies. Each takes its skids' height `o`, its scale `k`, and heads +y.

def _well(b, cx, cy, zr, R, k, h, tag="", band="livery.livery2", guard=True):
    """A fan well: a thick eight-sided shroud `h` deep round a dark floor, the hub and three
    blades in it, and a two-bar guard across its mouth."""
    n = 8
    for i in range(n):
        a0, a1 = 2.0 * math.pi * i / n + math.pi / 8, 2.0 * math.pi * (i + 1) / n + math.pi / 8
        p0 = (cx + R * math.cos(a0), cy + R * math.sin(a0), zr)
        p1 = (cx + R * math.cos(a1), cy + R * math.sin(a1), zr)
        _beam(b, p0, p1, _sq(1.3 * k, h), _sq(1.3 * k, h), band, "drone_shroud" + tag)
    b.prism("z", cx, cy, zr - h * 0.3, R - 0.3 * k, 0.3 * k, "bore.dark", 8, "drone_well" + tag, phase=math.pi / 8)
    b.prism("z", cx, cy, zr - h * 0.05, 0.9 * k, h * 0.6, "steel.dark", 6, "drone_hub" + tag)
    for a in (0.3, 0.3 + math.pi * 2 / 3, 0.3 + math.pi * 4 / 3):
        dx, dy = math.cos(a) * (R - 0.7 * k), math.sin(a) * (R - 0.7 * k)
        _beam(b, (cx, cy, zr), (cx + dx, cy + dy, zr), _sq(0.9 * k, 0.22 * k), _sq(0.6 * k, 0.18 * k), "steel.plate", "drone_blade" + tag)
    if guard:
        zg = zr + h / 2.0 - 0.1 * k
        for a in (math.pi / 4, -math.pi / 4):
            dx, dy = math.cos(a) * R, math.sin(a) * R
            _beam(b, (cx - dx, cy - dy, zg), (cx + dx, cy + dy, zg), _sq(0.34 * k, 0.3 * k), _sq(0.34 * k, 0.3 * k), "steel.dark", "drone_guard" + tag)


def _chin(b, P, k, y, z, fork=1.2):
    """The Drone's sensor under its nose: a squat armoured turret with a lit lens, and the stun
    fork ahead of it, two prongs."""
    cx, cy, cz = P(0.0, y, z)
    b.prism("z", cx, cy, cz, 1.5 * k, 1.5 * k, "steel.dark", 8, "drone_chin", phase=math.pi / 8)
    lx, ly, lz = P(0.0, y + 1.5, z)
    b.box(lx - 0.7 * k, lx + 0.7 * k, ly - 0.2 * k, ly + 0.35 * k, lz - 0.5 * k, lz + 0.5 * k, LENS, "drone_lens")
    for s in (-1.0, 1.0):
        _beam(b, P(s * fork, y - 0.4, z + 0.5), P(s * fork, y + 2.2, z + 0.3), _sq(0.8 * k, 0.8 * k), _sq(0.6 * k, 0.6 * k), "steel.plate", "drone_fork_root")
        _spike(b, P(s * fork, y + 2.2, z + 0.3), P(s * fork, y + 5.0, z - 0.1), 0.3 * k, "steel.dark", "drone_prong")


def _skids(b, P, k, x, y0, y1, z_body, z_foot):
    """Two skid rails under the Drone, each on two stout struts, their toes turned up."""
    for s in (-1.0, 1.0):
        _beam(b, P(s * x, y0, z_foot), P(s * x, y1, z_foot), _sq(0.7 * k, 0.6 * k), _sq(0.7 * k, 0.6 * k), "steel.dark", "drone_skid")
        _beam(b, P(s * x, y1, z_foot), P(s * x, y1 + 1.2, z_foot + 0.9), _sq(0.7 * k, 0.6 * k), _sq(0.6 * k, 0.5 * k), "steel.dark", "drone_skid_toe")
        for y in (y0 + (y1 - y0) * 0.2, y0 + (y1 - y0) * 0.8):
            _beam(b, P(s * (x - 0.6), y, z_body), P(s * x, y, z_foot + 0.2), _sq(0.8 * k, 0.9 * k), _sq(0.7 * k, 0.8 * k), "steel.plate", "drone_strut")


def _drone_brick(b, o, k=1.0):
    """The brick: two fan wells in tandem sunk in one armoured lozenge, flat flanks, a wedge nose
    and a squared tail with two stub fins, a keel under it, the chin and the fork, two skids."""
    ox, oy, oz = o
    zr = oz + 4.6 * k

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    for y, t in ((3.6, "_f"), (-3.6, "_b")):
        _well(b, ox, oy + y * k, zr, 3.1 * k, k, 2.4 * k, t)
    for s in (-1.0, 1.0):
        x0, x1 = sorted((ox + s * 2.7 * k, ox + s * 4.2 * k))
        b.box(x0, x1, oy - 6.4 * k, oy + 6.4 * k, zr - 1.3 * k, zr + 1.2 * k, "steel.panel", "drone_flank")
        x0, x1 = sorted((ox + s * 4.1 * k, ox + s * 4.6 * k))
        b.box(x0, x1, oy - 4.6 * k, oy + 4.6 * k, zr - 0.9 * k, zr + 0.6 * k, "steel.plate", "drone_flank_plate")
    b.box(ox - 2.9 * k, ox + 2.9 * k, oy - 1.1 * k, oy + 1.1 * k, zr - 1.3 * k, zr + 1.5 * k, "steel.plate", "drone_saddle")
    b.box(ox - 0.7 * k, ox + 0.7 * k, oy - 0.5 * k, oy + 0.5 * k, zr + 1.5 * k, zr + 1.8 * k, LENS, "drone_beacon")
    b.loft([(oy + 6.0 * k, rect(ox, 8.4 * k, zr - 1.3 * k, zr + 1.2 * k)), (oy + 7.4 * k, rect(ox, 7.0 * k, zr - 1.4 * k, zr + 1.0 * k)),
            (oy + 9.0 * k, rect(ox, 3.8 * k, zr - 1.3 * k, zr + 0.2 * k))], "steel.plate", "drone_nose")
    b.loft([(oy - 7.8 * k, rect(ox, 6.6 * k, zr - 1.0 * k, zr + 0.8 * k)), (oy - 6.0 * k, rect(ox, 8.4 * k, zr - 1.3 * k, zr + 1.2 * k))], "steel.plate", "drone_tail")
    for s in (-1.0, 1.0):
        _beam(b, P(s * 2.6, -6.6, 1.0), P(s * 2.9, -8.2, 2.6), _sq(0.5 * k, 1.8 * k), _sq(0.4 * k, 1.0 * k), "livery.livery2", "drone_fin")
    _beam(b, P(0.0, -5.6, -1.9), P(0.0, 6.4, -1.9), _sq(2.8 * k, 1.5 * k), _sq(2.4 * k, 1.4 * k), "steel.dark", "drone_keel")
    _chin(b, P, k, 7.2, -2.3)
    _skids(b, P, k, 3.0, -5.0, 4.6, -1.4, -4.3)


def _drone_shield(b, o, k=1.0):
    """The shield: four fan wells at the corners of a slab, an armoured spine down the middle and
    a broad plate across the front with the lens in a slot, the fork under it."""
    ox, oy, oz = o
    zr = oz + 4.4 * k

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    for x, y, t in ((3.5, 3.3, "_fr"), (-3.5, 3.3, "_fl"), (3.5, -3.3, "_br"), (-3.5, -3.3, "_bl")):
        _well(b, ox + x * k, oy + y * k, zr, 2.6 * k, k, 2.0 * k, t)
    b.loft([(oy - 6.8 * k, _chamfered(ox, 2.6 * k, zr - 1.5 * k, zr + 1.0 * k, 0.5 * k)), (oy - 5.0 * k, _chamfered(ox, 3.4 * k, zr - 1.7 * k, zr + 1.6 * k, 0.8 * k)),
            (oy + 5.4 * k, _chamfered(ox, 3.4 * k, zr - 1.7 * k, zr + 1.6 * k, 0.8 * k))], "steel.panel", "drone_spine")
    b.box(ox - 0.6 * k, ox + 0.6 * k, oy - 4.4 * k, oy + 3.0 * k, zr + 1.6 * k, zr + 1.85 * k, "livery.livery2", "drone_stripe")
    for s in (-1.0, 1.0):
        x0, x1 = sorted((ox + s * 6.2 * k, ox + s * 7.0 * k))
        b.box(x0, x1, oy - 5.6 * k, oy + 5.8 * k, zr - 1.1 * k, zr + 0.9 * k, "steel.plate", "drone_flank")
        b.box(min(ox + s * 1.4 * k, ox + s * 6.4 * k), max(ox + s * 1.4 * k, ox + s * 6.4 * k), oy - 0.9 * k, oy + 0.9 * k, zr - 1.1 * k, zr + 0.9 * k, "steel.plate", "drone_arm")
    b.box(ox - 6.6 * k, ox + 6.6 * k, oy - 6.6 * k, oy - 5.6 * k, zr - 1.0 * k, zr + 0.8 * k, "steel.plate", "drone_tail_bar")
    # The front plate, leant back a little, a slot for the lens through it.
    for x0, x1 in ((-7.2, -1.0), (1.0, 7.2)):
        _beam(b, P((x0 + x1) / 2.0, 6.3, -2.6), P((x0 + x1) / 2.0, 5.5, 1.6), _sq((x1 - x0) * k, 0.8 * k), _sq((x1 - x0) * k, 0.8 * k), "steel.panel", "drone_shield")
    _beam(b, P(0.0, 6.3, -2.6), P(0.0, 6.1, -1.4), _sq(2.0 * k, 0.8 * k), _sq(2.0 * k, 0.8 * k), "steel.panel", "drone_shield_sill")
    _beam(b, P(0.0, 5.75, 0.3), P(0.0, 5.5, 1.6), _sq(2.0 * k, 0.8 * k), _sq(2.0 * k, 0.8 * k), "steel.panel", "drone_shield_brow")
    lx, ly, lz = P(0.0, 6.0, -0.55)
    b.box(lx - 0.9 * k, lx + 0.9 * k, ly - 0.5 * k, ly + 0.2 * k, lz - 0.75 * k, lz + 0.75 * k, LENS, "drone_lens")
    for x in (-5.6, -3.2, 3.2, 5.6):
        sx, sy, sz = P(x, 6.45, -0.6)
        b.box(sx - 0.5 * k, sx + 0.5 * k, sy - 0.1 * k, sy + 0.5 * k, sz - 1.5 * k, sz + 1.7 * k, "livery.livery2", "drone_shield_stripe")
    for s in (-1.0, 1.0):
        _spike(b, P(s * 2.2, 6.2, -2.4), P(s * 2.2, 9.4, -2.9), 0.32 * k, "steel.dark", "drone_prong")
    _skids(b, P, k, 3.5, -5.0, 4.4, -1.1, -4.1)


def _drone_drum(b, o, k=1.0):
    """The drum: one fan well in a deep armoured drum, a roll cage arched over its mouth, four
    stout legs off its corners, a nose block with the lens and the fork, a pack on its tail."""
    ox, oy, oz = o
    zr = oz + 4.6 * k

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    R = 4.3 * k
    _well(b, ox, oy, zr, R, k, 3.2 * k, "", "steel.panel", guard=False)
    b.prism("z", ox, oy, zr + 1.3 * k, R + 0.75 * k, 0.7 * k, "livery.livery2", 8, "drone_rim", phase=math.pi / 8)
    b.prism("z", ox, oy, zr + 1.35 * k, R - 0.5 * k, 0.72 * k, "bore.dark", 8, "drone_mouth", phase=math.pi / 8)
    b.prism("z", ox, oy, zr + 1.4 * k, 1.0 * k, 0.9 * k, "steel.dark", 6, "drone_hub_cap")
    for a in (0.3, 0.3 + math.pi * 2 / 3, 0.3 + math.pi * 4 / 3):
        dx, dy = math.cos(a) * (R - 0.9 * k), math.sin(a) * (R - 0.9 * k)
        _beam(b, (ox, oy, zr + 1.75 * k), (ox + dx, oy + dy, zr + 1.75 * k), _sq(0.9 * k, 0.2 * k), _sq(0.6 * k, 0.16 * k), "steel.plate", "drone_blade_top")
    # The roll cage: two hoops crossed over the mouth.
    for a in (math.pi / 4, -math.pi / 4):
        dx, dy = math.cos(a) * (R + 0.2 * k), math.sin(a) * (R + 0.2 * k)
        ends = [(ox - dx, oy - dy, zr + 1.5 * k), (ox - dx * 0.45, oy - dy * 0.45, zr + 3.4 * k), (ox + dx * 0.45, oy + dy * 0.45, zr + 3.4 * k), (ox + dx, oy + dy, zr + 1.5 * k)]
        for p0, p1 in zip(ends, ends[1:]):
            _beam(b, p0, p1, _sq(0.55 * k, 0.55 * k), _sq(0.55 * k, 0.55 * k), "steel.dark", "drone_cage")
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            _beam(b, P(sx * 3.2, sy * 3.2, -0.8), P(sx * 4.6, sy * 4.6, -4.2), _sq(1.1 * k, 1.1 * k), _sq(0.9 * k, 0.9 * k), "steel.plate", "drone_leg")
            fx, fy, fz = P(sx * 4.6, sy * 4.6, -4.4)
            b.box(fx - 0.9 * k, fx + 0.9 * k, fy - 0.9 * k, fy + 0.9 * k, fz - 0.2 * k, fz + 0.3 * k, "steel.dark", "drone_foot")
    b.loft([(oy + 4.0 * k, rect(ox, 4.4 * k, zr - 1.9 * k, zr + 1.0 * k)), (oy + 6.2 * k, rect(ox, 3.6 * k, zr - 1.8 * k, zr + 0.6 * k)),
            (oy + 7.2 * k, rect(ox, 2.6 * k, zr - 1.6 * k, zr - 0.1 * k))], "steel.plate", "drone_nose")
    lx, ly, lz = P(0.0, 7.2, -0.9)
    b.box(lx - 0.8 * k, lx + 0.8 * k, ly - 0.2 * k, ly + 0.35 * k, lz - 0.5 * k, lz + 0.5 * k, LENS, "drone_lens")
    for s in (-1.0, 1.0):
        _spike(b, P(s * 1.5, 6.6, -1.6), P(s * 1.5, 9.8, -2.2), 0.32 * k, "steel.dark", "drone_prong")
    b.box(ox - 2.0 * k, ox + 2.0 * k, oy - 6.4 * k, oy - 4.2 * k, zr - 1.6 * k, zr + 0.9 * k, "livery.livery2", "drone_pack")


_DRONES = {"brick": _drone_brick, "shield": _drone_shield, "drum": _drone_drum}


def _pole(b, s, cx, w, y0, y1, zb, zt):
    """One arm of the yoke: an armoured pole from the hull's shoulder out over the front wheel,
    three coil windings round its root, a lit shoe on its tip and a lit strip down its inner face."""
    b.loft([(y0, rect(cx, w, zb, zt)), (y1 - 14.0, rect(cx, w, zb, zt - 0.5)), (y1 - 3.0, rect(cx, w - 1.0, zb + 0.5, zt - 3.0)),
            (y1, rect(cx, w - 4.0, zb + 2.0, zt - 5.5))], "steel.panel", "pole")
    for y in (y0 + 20.0, y0 + 25.5, y0 + 31.0):
        b.box(cx - w / 2.0 - 1.3, cx + w / 2.0 + 1.3, y, y + 3.4, zb - 0.9, zt + 1.3, "steel.dark", "pole_coil")
    b.box(cx - w / 2.0 - 0.4, cx + w / 2.0 + 0.4, y1 - 12.0, y1 - 8.0, zb - 0.3, zt - 0.1, "livery.livery2", "pole_band")
    b.box(cx - w / 2.0 + 3.2, cx + w / 2.0 - 3.2, y1 - 0.2, y1 + 0.9, zb + 3.4, zt - 6.8, FIELD, "pole_shoe")
    xi = cx - s * (w / 2.0)
    b.box(min(xi, xi - s * 0.9), max(xi, xi - s * 0.9), y1 - 20.0, y1 - 4.0, zb + 3.2, zt - 4.2, FIELD, "pole_strip")
    xo = cx + s * (w / 2.0)
    b.box(min(xo - s * 1.0, xo + s * 0.4), max(xo - s * 1.0, xo + s * 0.4), y0 + 36.0, y1 - 13.0, zb - 9.0, zb, "steel.plate", "pole_skirt")


def mnlook_rhino_d(b, drone="brick"):
    """The yoke: the hull's front is a horseshoe magnet. Two armoured pole arms reach forward over
    the front wheels, the field thrown from the gap between them; the cab looks down the gap over
    a lit core. The Drone lives in a shielded bay sunk in the rear roof, its lids stood open."""
    _running_gear(b, -44.0, 6.0, 22.0, 16.0, 19.0, 36.0, 12.0, 12.0, 25.5)
    for s in (-1.0, 1.0):
        _pole(b, s, s * 25.5, 15.0, -4.0, 58.0, 25.5, 38.5)
        _skirts(b, s, 30.4, ((-43.0, -27.0), (-30.0, -14.0), (-17.0, -1.0), (-4.0, 8.0)))
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (46.0, rect(0.0, 24.0, 8.0, 15.0))], "steel.dark", "frame")
    # The hull: the high block forward, the rear stepped down into the bay.
    b.loft([(-17.0, _chamfered(0.0, 52.0, 16.0, 41.0, 6.0)), (10.0, _chamfered(0.0, 52.0, 16.0, 41.0, 6.0)), (16.0, _chamfered(0.0, 50.0, 15.0, 39.0, 6.0))], "steel.panel", "body")
    b.loft([(-46.0, _chamfered(0.0, 46.0, 16.0, 31.0, 3.0)), (-41.0, _chamfered(0.0, 52.0, 16.0, 33.0, 3.0)), (-17.0, _chamfered(0.0, 52.0, 16.0, 33.0, 3.0))], "steel.panel", "body_rear")
    wall = b.loft([(-47.0, rect(0.0, 40.0, 17.0, 29.0)), (-43.0, rect(0.0, 40.0, 17.0, 29.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -47.0, 23.0, width=14.0, height=9.0, slats=4)
    # The face: the slit under a visor, the core in the throat, a low glacis down the gap.
    b.box(-14.0, 14.0, 15.6, 16.6, 30.5, 35.0, "glass.glass", "slit")
    b.loft([(11.0, rect(0.0, 36.0, 37.6, 39.8)), (19.0, rect(0.0, 34.0, 35.6, 37.4))], "steel.plate", "visor")
    b.prism("y", 0.0, 17.0, 23.0, 7.6, 3.0, "steel.dark", 8, "core_ring", phase=math.pi / 8)
    b.prism("y", 0.0, 18.2, 23.0, 5.4, 2.2, FIELD, 8, "core", phase=math.pi / 8)
    b.loft([(16.0, rect(0.0, 34.0, 12.0, 17.0)), (42.0, rect(0.0, 32.0, 12.0, 16.0)), (49.0, rect(0.0, 28.0, 12.0, 14.0))], "steel.plate", "glacis")
    for y in (24.0, 31.0, 38.0):
        b.box(-15.0, 15.0, y, y + 2.4, 16.2, 17.6, "steel.dark", "keeper")
    b.box(-17.5, 17.5, 48.0, 50.5, 7.0, 12.5, "steel.dark", "bumper")
    for s in (-1.0, 1.0):
        b.box(s * 13.0 - 1.8, s * 13.0 + 1.8, 49.2, 50.8, 12.6, 14.6, "amber.light", "lamp")
    # The bay: armoured walls round a dark floor, a hazard lip, a lid stood open off each wall.
    for s in (-1.0, 1.0):
        b.box(min(s * 13.0, s * 26.0), max(s * 13.0, s * 26.0), -45.0, -17.0, 33.0, 40.0, "steel.panel", "bay_wall")
        b.box(min(s * 12.4, s * 14.0), max(s * 12.4, s * 14.0), -44.0, -17.0, 40.0, 40.6, "steel.hazard", "bay_lip")
        _leaf(b, -44.0, -18.0, (s * 15.0, 40.4), (s * 20.5, 51.0), 1.4, "livery.livery2", "bay_lid")
        for y in (-38.0, -24.0):
            _beam(b, (s * 22.5, y, 40.0), (s * 18.0, y, 46.0), _sq(0.9, 0.9), _sq(0.9, 0.9), "steel.dark", "bay_strut")
    b.box(-13.0, 13.0, -46.2, -43.4, 33.0, 37.0, "steel.panel", "bay_gate")
    b.box(-12.4, 12.4, -43.4, -17.2, 33.0, 33.5, "bore.dark", "bay_floor")
    for s in (-1.0, 1.0):
        b.box(s * 3.8 - 1.0, s * 3.8 + 1.0, -42.0, -19.0, 33.5, 34.1, "steel.plate", "bay_rail")
    _DRONES[drone](b, (0.0, -32.9, 34.1), 1.25)
    # The roof: the gun ring forward where it fires down the gap, a rack and a bare mount on the
    # shoulders behind it, a light bar on the brow.
    _cupola(b, 0.0, 0.0, 41.0)
    b.stock("hp_2", (-15.0, -9.0, 41.3), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (15.0, -9.0, 41.3), size=(7.0, 1.0))
    _lightbar(b, 9.5, 41.0, 26.0)


mnlook_rhino_d.maker = MN


def _emitter_turret(b, cx, cy, z, drone="drum"):
    """The emitter as a turret: a low armoured house on a wide ring, trunnion cheeks at its front
    carrying a coil drum that flares to a lit dish, and a saddle on its bustle for the Drone."""
    b.prism("z", cx, cy, z + 0.6, 12.5, 1.4, "steel.dark", 8, "turret_ring", phase=math.pi / 8)
    with b.joint("turret", (cx, cy, z + 1.2)):
        b.loft([(cy - 33.0, _chamfered(cx, 21.0, z + 1.2, z + 7.5, 2.0)), (cy - 29.0, _chamfered(cx, 26.0, z + 1.2, z + 8.0, 3.0)),
                (cy + 7.0, _chamfered(cx, 26.0, z + 1.2, z + 8.0, 3.0)), (cy + 12.0, _chamfered(cx, 20.0, z + 1.2, z + 5.5, 3.0))], "steel.panel", "turret")
        for s in (-1.0, 1.0):
            _slab_x(b, cx + s * 9.2, cx + s * 12.6, [(cy - 4.0, z + 1.2), (cy + 13.0, z + 1.2), (cy + 15.0, z + 12.0), (cy + 11.0, z + 17.0), (cy + 3.0, z + 17.0), (cy - 4.0, z + 9.0)],
                    "livery.livery2", "trunnion")
            b.prism("x", cx + s * 13.0, cy + 8.0, z + 11.5, 3.0, 1.2, "steel.dark", 8, "trunnion_pin", phase=math.pi / 8)
        base, tip = (cx, cy + 1.0, z + 10.5), (cx, cy + 25.0, z + 13.5)
        _beam(b, base, _lerp(base, tip, 0.82), _poly(7.4, 8, math.pi / 8), _poly(7.0, 8, math.pi / 8), "steel.plate", "emitter_drum")
        for t in (0.16, 0.36, 0.56):
            _beam(b, _lerp(base, tip, t), _lerp(base, tip, t + 0.11), _poly(8.6, 8, math.pi / 8), _poly(8.6, 8, math.pi / 8), "steel.dark", "emitter_coil")
        _beam(b, _lerp(base, tip, 0.8), tip, _poly(7.6, 8, math.pi / 8), _poly(11.5, 8, math.pi / 8), "steel.dark", "emitter_dish")
        _beam(b, _lerp(base, tip, 0.98), _lerp(base, tip, 1.02), _poly(9.6, 8, math.pi / 8), _poly(9.6, 8, math.pi / 8), FIELD, "emitter_field")
        _beam(b, _lerp(base, tip, 1.0), _lerp(base, tip, 1.1), _poly(2.2, 8, math.pi / 8), _poly(1.4, 8, math.pi / 8), "steel.dark", "emitter_stub")
        _beam(b, _lerp(base, tip, -0.12), base, _poly(5.0, 8, math.pi / 8), _poly(7.4, 8, math.pi / 8), "steel.dark", "emitter_breech")
        # The saddle: two armoured rails and a back stop on the bustle, a hazard lip, the Drone in it.
        for s in (-1.0, 1.0):
            b.box(min(cx + s * 10.0, cx + s * 13.0), max(cx + s * 10.0, cx + s * 13.0), cy - 32.0, cy - 8.0, z + 8.0, z + 12.5, "steel.panel", "saddle_rail")
            b.box(min(cx + s * 9.6, cx + s * 10.8), max(cx + s * 9.6, cx + s * 10.8), cy - 31.6, cy - 8.4, z + 12.5, z + 13.0, "steel.hazard", "saddle_lip")
        b.box(cx - 10.0, cx + 10.0, cy - 33.4, cy - 31.4, z + 7.6, z + 11.5, "steel.panel", "saddle_stop")
        b.box(cx - 9.6, cx + 9.6, cy - 31.4, cy - 8.4, z + 8.0, z + 8.5, "bore.dark", "saddle_floor")
        _DRONES[drone](b, (cx, cy - 21.8, z + 8.5), 1.4)


def mnlook_rhino_e(b, drone="drum"):
    """The turret: an armoured carrier with a blunt bonnet, boxed wheel housings and a push bar,
    and the emitter is its turret, where a riot vehicle carries its cannon: a coil drum flaring to
    a lit dish over the cab, the Drone on a saddle on the turret's bustle behind it."""
    _running_gear(b, -44.0, 4.0, 22.0, 16.0, 19.0, 31.0, 12.5, 12.0, 25.0)
    for s in (-1.0, 1.0):
        _housing(b, s, s * 25.0, 14.0, 31.0, 12.5, 30.0, 15.0, 47.0)
        b.box(min(s * 13.0, s * 30.5), max(s * 13.0, s * 30.5), -42.0, 2.0, 18.5, 21.0, "steel.plate", "skirt")
        _skirts(b, s, 30.4, ((-42.0, -28.0), (-30.0, -16.0), (-18.0, -4.0)), 9.0, 19.0)
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (14.0, rect(0.0, 28.0, 8.0, 17.0)), (44.0, rect(0.0, 20.0, 9.0, 15.0))], "steel.dark", "frame")
    b.loft([(-45.0, _chamfered(0.0, 44.0, 17.0, 28.0, 3.0)), (-39.0, _chamfered(0.0, 52.0, 16.0, 30.0, 4.0)), (0.0, _chamfered(0.0, 52.0, 16.0, 30.0, 4.0))], "steel.panel", "body")
    wall = b.loft([(-46.0, rect(0.0, 40.0, 17.0, 28.0)), (-42.0, rect(0.0, 40.0, 17.0, 28.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -46.0, 22.5, width=14.0, height=8.0, slats=4)
    for s in (-1.0, 1.0):
        b.box(min(s * 15.0, s * 24.0), max(s * 15.0, s * 24.0), -41.0, -27.0, 30.0, 34.0, "livery.livery2", "bin")
        b.box(min(s * 14.6, s * 24.4), max(s * 14.6, s * 24.4), -41.4, -26.6, 34.0, 34.8, "steel.plate", "bin_lid")
    # The cab: broad and square-shouldered, a slit under a brow, a port in each flank.
    b.loft([(-6.0, _chamfered(0.0, 52.0, 16.0, 40.0, 6.0)), (10.0, _chamfered(0.0, 50.0, 16.0, 40.0, 6.0)), (18.0, _chamfered(0.0, 46.0, 15.0, 31.0, 5.0))], "livery.livery2", "cab")
    b.loft([(11.4, rect(0.0, 30.0, 33.6, 37.4)), (17.2, rect(0.0, 29.0, 28.4, 31.6))], "glass.glass", "slit")
    b.loft([(8.0, rect(0.0, 42.0, 39.6, 41.6)), (14.0, rect(0.0, 40.0, 38.0, 39.8))], "steel.plate", "brow")
    for s in (-1.0, 1.0):
        b.box(min(s * 25.6, s * 26.4), max(s * 25.6, s * 26.4), -2.0, 6.0, 29.0, 32.5, "glass.glass", "port")
    # The bonnet: blunt and slab-sided, a slatted face, the push bar ahead of the bumper.
    b.loft([(18.0, _chamfered(0.0, 38.0, 12.0, 29.0, 4.0)), (38.0, _chamfered(0.0, 36.0, 12.0, 27.5, 4.0)), (45.0, _chamfered(0.0, 34.0, 12.0, 23.0, 3.0))], "steel.panel", "bonnet")
    b.box(-11.0, 11.0, 44.6, 45.6, 13.5, 20.0, "steel.vent", "grille")
    for s in (-1.0, 1.0):
        b.box(s * 14.0 - 1.8, s * 14.0 + 1.8, 44.8, 46.0, 16.5, 19.5, "amber.light", "lamp")
    b.box(-30.0, 30.0, 45.0, 48.0, 7.0, 12.0, "steel.dark", "bumper")
    _pushbar(b, 48.0, 20.0, 8.0, 25.0)
    _emitter_turret(b, 0.0, 2.0, 40.0, drone)
    # Mounts, each with the sky and the road ahead clear: the gun on the right housing, the rack
    # on the left, a bare mount on the bonnet.
    b.prism("z", 25.0, 31.0, 30.5, 5.0, 1.0, "steel.dark", 8, "ring")
    b.stock("hp_1", (25.0, 33.0, 31.2), "barrel", scale=0.8, carries="rivet_gun")
    b.stock("hp_2", (-25.0, 30.0, 30.6), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (0.0, 31.0, 28.6), size=(7.0, 1.0))


mnlook_rhino_e.maker = MN


def _plate(b, s, cx, w, drone_y):
    """One of the two great plates: an armoured slab raked forward down the rear deck, coil bands
    round it, a lit strip under the inner edge of its cap and one up its leading edge."""
    x0, x1 = cx - w / 2.0, cx + w / 2.0
    _slab_x(b, x0, x1, [(-45.0, 29.0), (6.0, 29.0), (18.0, 47.0), (14.0, 53.0), (-27.0, 53.0), (-45.0, 41.0)], "steel.panel", "plate")
    for y, zt in ((-33.0, 49.0), (-22.0, 53.9), (-11.0, 53.9), (0.0, 53.9)):
        b.box(x0 - 0.9, x1 + 0.9, y, y + 3.6, 29.0, zt, "steel.dark", "plate_coil")
    b.box(x0 - 1.2, x1 + 1.2, -27.0, 14.5, 53.0, 54.8, "steel.plate", "plate_cap")
    _slab_x(b, x0 - 0.5, x1 + 0.5, [(-43.0, 29.0), (-14.0, 29.0), (-14.0, 34.0), (-43.0, 38.0)], "livery.livery2", "plate_foot")
    xi = cx - s * (w / 2.0)
    b.box(min(xi, xi - s * 0.9), max(xi, xi - s * 0.9), -25.0, 12.0, 46.5, 51.0, FIELD, "plate_strip")
    _beam(b, (cx, 6.9, 30.6), (cx, 17.9, 47.1), _sq(w - 3.0, 1.0), _sq(w - 3.0, 1.0), FIELD, "plate_edge")
    # A charging arm from the plate's inner face to the Drone's flank.
    _beam(b, (xi, drone_y, 38.0), (xi - s * 6.0, drone_y, 36.0), _sq(1.8, 1.4), _sq(1.5, 1.2), "steel.dark", "dock_arm")
    ax = xi - s * 6.0
    b.box(min(ax, ax - s * 1.6), max(ax, ax - s * 1.6), drone_y - 1.6, drone_y + 1.6, 34.6, 37.2, "steel.hazard", "dock_clamp")


def mnlook_rhino_f(b, drone="shield"):
    """The plates: the cab forward over the wheels, and down the rear deck two great raked plates,
    the field's two poles, the Drone docked in the trench between them where they charge it."""
    _running_gear(b, -44.0, 6.0, 22.0, 16.0, 19.0, 30.0, 12.5, 12.0, 25.5)
    for s in (-1.0, 1.0):
        _housing(b, s, s * 25.5, 14.0, 30.0, 12.5, 30.0, 14.0, 46.0)
        _skirts(b, s, 30.4, ((-43.0, -27.0), (-30.0, -14.0), (-17.0, -1.0), (-4.0, 8.0)))
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (40.0, rect(0.0, 24.0, 8.0, 16.0))], "steel.dark", "frame")
    b.loft([(-46.0, _chamfered(0.0, 46.0, 16.0, 27.0, 3.0)), (-41.0, _chamfered(0.0, 52.0, 16.0, 29.0, 3.0)), (9.0, _chamfered(0.0, 52.0, 16.0, 29.0, 3.0))], "steel.panel", "body")
    wall = b.loft([(-47.0, rect(0.0, 40.0, 17.0, 27.0)), (-43.0, rect(0.0, 40.0, 17.0, 27.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-10.0, 10.0), -47.0, 22.0, width=14.0, height=8.0, slats=3)
    # The cab: one armoured block forward, a flat face, the slit under a brow, a push bar.
    b.loft([(8.0, _chamfered(0.0, 50.0, 16.0, 36.5, 6.0)), (30.0, _chamfered(0.0, 50.0, 14.0, 37.5, 6.0)), (40.0, _chamfered(0.0, 46.0, 13.0, 31.0, 6.0)),
            (44.0, _chamfered(0.0, 42.0, 13.0, 25.0, 4.0))], "livery.livery2", "cab")
    b.loft([(38.8, rect(0.0, 30.0, 27.4, 30.4)), (42.6, rect(0.0, 28.0, 23.6, 26.2))], "glass.glass", "slit")
    b.loft([(33.0, rect(0.0, 42.0, 34.6, 36.6)), (40.6, rect(0.0, 40.0, 30.6, 32.2))], "steel.plate", "brow")
    b.box(-28.0, 28.0, 43.0, 46.0, 7.0, 12.0, "steel.dark", "bumper")
    for s in (-1.0, 1.0):
        b.box(s * 16.0 - 1.8, s * 16.0 + 1.8, 43.8, 45.0, 17.0, 20.0, "amber.light", "lamp")
    _pushbar(b, 46.0, 18.0, 8.0, 23.0)
    # The plates and the trench between them: the Drone's pad, an engine house against the cab.
    for s in (-1.0, 1.0):
        _plate(b, s, s * 21.0, 7.0, -21.0)
    b.prism("z", 0.0, -21.0, 29.5, 14.0, 1.0, "steel.dark", 8, "dock_pad", phase=math.pi / 8)
    b.prism("z", 0.0, -21.0, 29.9, 12.4, 0.5, "steel.hazard", 8, "dock_mark", phase=math.pi / 8)
    b.prism("z", 0.0, -21.0, 30.1, 11.2, 0.5, "bore.dark", 8, "dock_floor", phase=math.pi / 8)
    _DRONES[drone](b, (0.0, -22.0, 30.3), 1.35)
    house = b.loft([(-3.0, _chamfered(0.0, 26.0, 29.0, 33.0, 2.0)), (8.0, _chamfered(0.0, 28.0, 29.0, 35.0, 2.0))], "steel.panel", "engine_house")
    b.box(-9.0, 9.0, -3.6, -2.8, 30.0, 32.4, "steel.vent", "engine_vent")
    b.box(-16.0, 16.0, -45.6, -43.6, 27.0, 31.5, "steel.plate", "tailgate")
    # The roof: the gun ring forward, a rack and a bare mount behind its shoulders, a light bar.
    _cupola(b, 0.0, 25.0, 37.3)
    b.stock("hp_2", (-13.0, 14.0, 37.2), "rack", scale=0.7, carries="ankle_mortar")
    b.pad("hp_3", (13.0, 14.0, 37.2), size=(7.0, 1.0))
    _lightbar(b, 33.5, 36.2, 24.0)


mnlook_rhino_f.maker = MN


def mnlook_rhino_drone_brick(b):
    """The brick alone, enlarged four times."""
    _drone_brick(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_brick.maker = MN


def mnlook_rhino_drone_shield(b):
    """The shield alone, enlarged four times."""
    _drone_shield(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_shield.maker = MN


def mnlook_rhino_drone_drum(b):
    """The drum alone, enlarged four times."""
    _drone_drum(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_drum.maker = MN


## Round three (28 November), on Ryan's read of round two: "F is the coolest, but I think we can
## do better. Maybe a LITTLE more evocative of a rhino. The gun on E makes sense, but it's too
## exposed. This thing needs to look like a real solid, sturdy brute of a vehicle. Not graceful,
## strong. Weapons that don't look like they'll get blown off"; and of the Drone, "We should try a
## twinned version of the drone. The 'brick' version you have is ok, but it needs to strike a
## balance between sturdy and graceful. Where the main unit is brute force, the drone has a
## little more finesse."
##
## So three takes on F, the two great plates with the Drone between them, each a brute: a low
## head carried forward of two massive shoulders (the front wheels boxed in, a casemate over
## each), a wide square lip, and the plates standing as the hump over the shoulders, so the
## rhino is in the line and the mass and nowhere drawn. Every weapon is in its port form
## (models_low's variants) in an armoured embrasure in a casemate's face, as E's gun sat but
## buried; the third mount is a collar sunk in the cab's roof.
##
##     mnlook_rhino_g   the back: F made a brute, the plates long down the back, their tips
##                      raked over the shoulders, the Drone on a pad in the trench between them
##     mnlook_rhino_h   the wedge: the plates toed in toward the cab, an arrowhead from above,
##                      the Drone in the wide end of the trench
##     mnlook_rhino_i   the shoulders: two short tall slabs raked up over the front wheels, the
##                      head low between them, the Drone in a lidded nest on a long low back
##     mnlook_rhino_drone_wasp   two fans in tandem with a waist between, a keel, a V tail
##     mnlook_rhino_drone_kite   two fans side by side on a swept wing, a fin and a tailplane
##     mnlook_rhino_drone_boom   two fans against a narrow pod behind a chevron brow, twin
##                               booms to a tailplane

PORT_FITS = {"barrel": "barrel_port", "rack": ("rack_port", 0.7), "twin_barrel": ("twin_barrel_round", 0.7), "dish": ("dish_port", 0.7)}
HOOD_FITS = {"barrel": "barrel_port", "rack": ("rack_port", 0.6), "twin_barrel": ("twin_barrel_round", 0.6), "dish": ("dish_port", 0.6, -2.0)}   # the Kite's nose mount's


def _slab_z(b, z0, z1, outline, material, label):
    """A plate cut to a plan `outline` of (x, y) points and extruded up from z0 to z1."""
    ring = [(x, -y) for x, y in outline]
    area = sum(ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1] for i in range(len(ring)))
    if area < 0.0:
        ring.reverse()
    return _beam(b, (0.0, 0.0, z0), (0.0, 0.0, z1), ring, ring, material, label)


def _brute_base(b, wy=33.0, wide=False, panels=False):
    """The brute's lower works: the half-track's gear, the frame, the hull over the tracks to its
    deck at z = 30, a fender ledge and heavy skirts down each track, the rear wall and its vents.
    `wide` sets the tracks out on the front wheels' line and the hull, its rear wall and its vents
    out with them, the fender carried forward to the shoulder, so the rear stands a little wider
    than the front over its skirts (72.6 to the shoulders' 70.4: Ryan, 29 November, "Make sure
    the rear section is either the same width as the front, or slightly more"). `panels` makes
    every skirt plate steel and stands the livery on them as raised armour panels, as the
    casemates wear their bands (his, the same day: "Can the livery stripes on the outer treads be
    raised armour panels like on the guns?"); the rear measures 72.4 over them."""
    tx, hw, ww, vx, vw, f0, f1, sk, fy = (25.5, 60.0, 50.0, 12.5, 20.0, 29.5, 35.9, 34.5, 16.5) if wide else (22.0, 54.0, 44.0, 11.0, 18.0, 26.0, 32.4, 31.0, 9.0)
    _running_gear(b, -45.0, 6.0, tx, 17.0, 19.0, wy, 12.5, 12.0, 25.5)
    b.loft([(-42.0, rect(0.0, 28.0, 8.0, 17.0)), (52.0, rect(0.0, 24.0, 8.0, 15.0))], "steel.dark", "frame")
    b.loft([(-47.0, _chamfered(0.0, hw - 8.0, 16.0, 27.0, 3.0)), (-42.0, _chamfered(0.0, hw, 15.0, 30.0, 3.0)), (16.0, _chamfered(0.0, hw, 15.0, 30.0, 3.0))], "steel.panel", "hull")
    wall = b.loft([(-48.0, rect(0.0, ww, 16.5, 28.0)), (-44.0, rect(0.0, ww, 16.5, 28.0))], "steel.panel", "rear_wall")
    _minerva_vents(b, [wall], (-vx, vx), -48.0, 22.3, width=vw, height=10.0, slats=4)
    for s in (-1.0, 1.0):
        b.box(min(s * f0, s * f1), max(s * f0, s * f1), -44.0, fy, 19.0, 21.6, "steel.plate", "fender")
        runs = ((-44.0, -30.0), (-32.0, -18.0), (-20.0, -6.0), (-8.0, 9.0))
        if panels:
            for i, (y0, y1) in enumerate(runs):
                xo = s * (sk - 0.3 + 0.4 * (i % 2))
                b.box(min(xo, xo + s * 1.0), max(xo, xo + s * 1.0), y0, y1, 6.5, 19.4, "steel.plate" if i % 2 else "steel.panel", "skirt_plate")
                if i % 2:
                    xq = xo + s * 1.0
                    b.box(min(xq, xq + s * 0.9), max(xq, xq + s * 0.9), y0 + 1.6, y1 - 1.6, 8.6, 17.4, "livery.livery2", "skirt_panel")
        else:
            _skirts(b, s, sk, runs, 6.5, 19.4)
        b.box(s * (f1 - 2.8) - 1.6, s * (f1 - 2.8) + 1.6, -44.8, -44.0, 19.3, 21.3, "amber.light", "tail_lamp")
    b.box(-3.0, 3.0, -49.8, -47.6, 10.0, 14.0, "steel.dark", "tow_hook")


def _shoulder(b, s, wy=33.0, wr=12.5, cx=25.75, w=15.5, y_face=43.0):
    """A shoulder: the front wheel boxed in (a guard behind the tyre and one ahead of it, a
    fender plate down its outer face) and a casemate standing on the box, its face at `y_face`."""
    x, y0, y1 = s * cx, wy - 17.5, wy + 19.0
    b.loft([(y0, rect(x, w, wr + 1.0, 27.5)), (y0 + 4.5, rect(x, w, 2.0 * wr + 1.0, 27.5)), (y1 - 7.0, rect(x, w, 2.0 * wr + 1.0, 27.5)),
            (y1 - 2.5, rect(x, w, wr + 2.0, 25.5)), (y1, rect(x, w - 2.0, wr + 2.0, 19.5))], "steel.panel", "shoulder")
    b.loft([(y0 + 1.0, _chamfered(x, w - 1.0, 27.5, 35.5, 3.0)), (y0 + 4.5, _chamfered(x, w, 27.5, 37.0, 3.5)), (y_face - 2.0, _chamfered(x, w, 27.5, 37.0, 3.5)),
            (y_face, _chamfered(x, w - 0.6, 27.5, 36.0, 3.5))], "steel.panel", "casemate")
    xo = x + s * (w / 2.0)
    b.box(min(xo, xo + s * 1.4), max(xo, xo + s * 1.4), y0 + 2.0, y1 - 6.0, 16.0, 26.8, "steel.plate", "shoulder_fender")
    b.box(min(xo + s * 0.2, xo + s * 1.7), max(xo + s * 0.2, xo + s * 1.7), y0 + 4.0, y_face - 3.0, 28.6, 32.6, "livery.livery2", "shoulder_band")
    b.box(x - 2.6, x + 2.6, y1 - 0.2, y1 + 0.6, 15.4, 18.6, "amber.light", "lamp")
    b.prism("z", x, wy - 5.0, 37.4, 3.6, 0.9, "steel.plate", 8, "casemate_hatch", phase=math.pi / 8)
    b.box(x - 1.4, x + 1.4, wy + 2.0, wy + 4.0, 37.0, 38.0, "steel.dark", "periscope")


def _embrasure(b, cx, cz, y, w=8.0, h=6.2, depth=4.5, t=1.7, hood=2.6):
    """A square gun port standing out of a face at `y`: an armoured frame `t` thick round a dark
    mouth, its hood carried further forward than its cheeks. Returns the socket on its floor."""
    b.box(cx - w / 2.0, cx + w / 2.0, y - 0.2, y + 0.5, cz - h / 2.0, cz + h / 2.0, "bore.dark", "port_floor")
    for sx in (-1.0, 1.0):
        xc = cx + sx * (w / 2.0 + t / 2.0)
        b.loft([(y - 0.5, rect(xc, t, cz - h / 2.0 - t, cz + h / 2.0 + t)), (y + depth, rect(xc, t, cz - h / 2.0 - t * 0.4, cz + h / 2.0 + t))], "steel.plate", "port_cheek")
    b.box(cx - w / 2.0, cx + w / 2.0, y - 0.5, y + depth - 1.0, cz - h / 2.0 - t, cz - h / 2.0, "steel.plate", "port_sill")
    b.box(cx - w / 2.0 - t - 0.5, cx + w / 2.0 + t + 0.5, y - 0.5, y + depth + hood, cz + h / 2.0, cz + h / 2.0 + t + 0.4, "livery.livery2", "port_hood")
    return (cx, y + 0.8, cz)


def _casemate_guns(b, y_face=43.0):
    """The two forward mounts, each class in its port form in a casemate's embrasure."""
    b.stock("hp_1", _embrasure(b, 25.75, 32.0, y_face), "barrel", scale=0.85, carries="rivet_gun", fits=PORT_FITS)
    b.stock("hp_2", _embrasure(b, -25.75, 32.0, y_face), "rack", scale=0.85, carries="ankle_mortar", fits=PORT_FITS)


def _head(b, tip=56.0, lip_w=40.0, lip_y=None, ears=True, boss=False, collar=True, flush=False, hood=None):
    """The head, carried low between the shoulders and forward of them: the cab under a heavy
    brow, a narrow slit in its glacis behind a post and over a sill, a blunt snout with a
    Minervan vent each side of its top where it is long enough (the nostrils), a wide square lip
    across its tip, and the third mount in a collar sunk in the roof (`collar`). `flush` sinks the
    snout's vents level with it. `hood` ("bare" or "fitted") puts the third mount on the snout
    instead, as the Kite's nose mount is made: a low armoured hood on the centreline, the weapon
    in its port form coming out of a round bore in the hood's mouth, a gun in it when fitted. `boss` stands a low blunt block on the snout between the grilles, the stump
    where a horn was cut (Claude's, of his "vengeful version of its species": a rhino dehorned)."""
    yb, yg = 33.0, 42.0
    head = b.loft([(12.0, _chamfered(0.0, 36.0, 15.0, 33.0, 4.0)), (yb, _chamfered(0.0, 36.0, 15.0, 33.5, 4.0)), (yg, _chamfered(0.0, 34.0, 14.0, 25.5, 3.5)),
                   (tip - 4.0, _chamfered(0.0, 33.0, 13.0, 23.0, 3.0)), (tip, _chamfered(0.0, 30.0, 13.0, 19.5, 2.5))], "livery.livery2", "head")
    b.loft([(yb + 3.0, rect(0.0, 20.0, 28.6, 31.3)), (yb + 6.2, rect(0.0, 20.0, 25.8, 28.5))], "glass.glass", "slit")
    b.loft([(yb + 2.6, rect(0.0, 2.2, 29.0, 32.0)), (yb + 6.6, rect(0.0, 2.2, 25.5, 28.6))], "steel.plate", "slit_post")
    b.loft([(yb + 6.4, rect(0.0, 26.0, 25.6, 28.2)), (yb + 8.4, rect(0.0, 26.0, 24.0, 26.4))], "steel.plate", "slit_sill")
    b.loft([(yb - 3.5, rect(0.0, 31.0, 33.3, 35.8)), (yb + 2.4, rect(0.0, 30.0, 31.5, 33.5))], "steel.plate", "brow")
    ya, yc = yg + 1.0, tip - 4.6
    if yc - ya >= 6.0:
        fall = math.degrees(math.atan2(25.5 - 23.0, tip - 4.0 - yg))
        ym = (ya + yc) / 2.0
        zm = 25.5 + (ym - yg) * (23.0 - 25.5) / (tip - 4.0 - yg)
        for s, t in ((-1.0, "l"), (1.0, "r")):
            _minervan(b, [head], (s * 7.8, ym, zm), -fall, 6.6, min(yc - ya, 7.0), 3, "nostril_" + t, out=0.0 if flush else 1.0, proud=0.25 if flush else 0.6)
    if boss:
        b.loft([(tip - 9.2, rect(0.0, 7.0, 23.2, 25.2)), (tip - 7.6, rect(0.0, 6.4, 23.0, 28.4)), (tip - 4.4, rect(0.0, 5.6, 22.4, 27.8)),
                (tip - 2.6, rect(0.0, 6.6, 21.0, 23.6))], "steel.plate", "boss")
    ly = tip - 1.0 if lip_y is None else lip_y
    b.loft([(ly, rect(0.0, lip_w, 7.0, 16.0)), (ly + 3.0, rect(0.0, lip_w - 1.0, 7.5, 15.0)), (ly + 4.5, rect(0.0, lip_w - 4.0, 9.0, 13.5))], "steel.plate", "lip")
    b.box(-lip_w / 2.0 + 1.5, lip_w / 2.0 - 1.5, ly + 0.3, ly + 2.6, 16.0, 16.6, "livery.livery2", "lip_band")
    for s in (-1.0, 1.0):
        b.box(s * 11.0 - 1.7, s * 11.0 + 1.7, ly + 3.6, ly + 6.4, 9.6, 12.8, "steel.dark", "tow_lug")
        if ears:
            b.loft([(14.0, rect(s * 13.0, 3.4, 33.0, 37.4)), (17.6, rect(s * 13.0, 3.4, 33.0, 34.8))], "steel.plate", "ear")
    if collar:
        _tube(b, (0.0, 23.0, 33.2), (0.0, 23.0, 35.6), 5.6, 4.3, 8, "steel.plate", "mount_collar", floor_depth=0.6, phase=math.pi / 8)
        b.pad("hp_3", (0.0, 23.0, 34.8), size=(6.0, 1.0))
    if hood:
        zl, yp, yl = 25.1, 47.0, 49.5   # the weapon's line, the mount point, the hood's lip
        blister = b.loft([(42.0, _chamfered(0.0, 6.4, 24.4, 25.9, 0.6)), (45.0, _chamfered(0.0, 7.6, 23.4, zl + 2.9, 1.7)), (yl, _chamfered(0.0, 7.6, 22.4, zl + 2.9, 1.7))],
                         "steel.plate", "hood_port")
        b.cut([blister, head], (0.0, yp - 0.4, zl), (0.0, yl + 0.1, zl), 2.15, 8, phase=math.pi / 8)
        _tube(b, (0.0, yp - 0.4, zl), (0.0, yl + 0.05, zl), 2.75, 2.1, 8, "steel.dark", "hood_port_bore", floor_depth=0.3, phase=math.pi / 8)
        if hood == "fitted":
            b.stock("hp_3", (0.0, yp, zl), "barrel", scale=0.6, carries="rivet_gun", fits=HOOD_FITS)
        else:
            b.pin("hp_3", (0.0, yp, zl), scale=0.6, carries="", fits=HOOD_FITS)


def _keeper(b, y0, y1, w, z_top=43.0):
    """The keeper that joins the two plates' roots across the deck: an armoured block, a lit
    slot in its face looking forward over the cab's roof."""
    b.loft([(y0, _chamfered(0.0, w, 30.0, z_top - 2.0, 3.0)), (y0 + 3.0, _chamfered(0.0, w, 30.0, z_top, 3.0)), (y1 - 2.0, _chamfered(0.0, w, 30.0, z_top, 3.0)),
            (y1, _chamfered(0.0, w - 2.0, 30.0, z_top - 2.5, 3.0))], "steel.panel", "keeper")
    b.box(-w / 2.0 + 5.0, w / 2.0 - 5.0, y1 - 0.2, y1 + 0.7, 34.8, 39.8, "steel.dark", "core_frame")
    b.box(-w / 2.0 + 6.2, w / 2.0 - 6.2, y1 + 0.5, y1 + 1.1, 35.8, 38.8, FIELD, "core")


def _blade(b, s, stations, w, coils, cap0, strip, edge):
    """One of the two plates. `stations` are (y, cx, z0, z1) down its length, its section a
    rectangle `w` across at each; `coils` the (y0, y1) runs of its windings, `cap0` where its
    armoured cap starts, `strip` the run of the lit strip under the cap on its inner face, and
    `edge` the run of the lit strip up its raked leading edge."""
    b.loft([(y, rect(s * cx, w, z0, z1)) for y, cx, z0, z1 in stations], "steel.panel", "plate")

    def at(y):
        for (ya, ca, a0, a1), (yb, cb, b0, b1) in zip(stations, stations[1:]):
            if ya <= y <= yb:
                t = (y - ya) / (yb - ya)
                return ca + (cb - ca) * t, a0 + (b0 - a0) * t, a1 + (b1 - a1) * t
        raise ValueError("no station at %s" % y)

    for ya, yb in coils:
        (ca, a0, a1), (cb, b0, b1) = at(ya), at(yb)
        b.loft([(ya, rect(s * ca, w + 1.8, a0, a1 + 0.8)), (yb, rect(s * cb, w + 1.8, b0, b1 + 0.8))], "steel.dark", "plate_coil")
    caps = [(cap0,) + at(cap0)] + [st for st in stations if st[0] > cap0]
    b.loft([(y, rect(s * cx, w + 1.4, z1 - 0.8, z1 + 1.6)) for y, cx, z0, z1 in caps], "steel.plate", "plate_cap")
    (ca, a0, a1), (cb, b0, b1) = at(strip[0]), at(strip[1])
    b.loft([(strip[0], rect(s * (ca - w / 2.0 - 0.35), 0.9, a1 - 5.2, a1 - 1.6)), (strip[1], rect(s * (cb - w / 2.0 - 0.35), 0.9, b1 - 5.2, b1 - 1.6))], FIELD, "plate_strip")
    (ca, a0, a1), (cb, b0, b1) = at(edge[0]), at(edge[1])
    _beam(b, (s * ca, edge[0], a0), (s * cb, edge[1], b0), _sq(w - 3.6, 1.1), _sq(w - 3.6, 1.1), FIELD, "plate_edge")


def _dock_pad(b, cy, r, drone, k, dy=0.0, arms=None, z=30.0):
    """The Drone's pad on the deck: a dark octagon, a hazard ring, the Drone on it, and (given a
    wall's x and a reach) a charging arm from each side ending in a clamp."""
    b.prism("z", 0.0, cy, z + 0.5, r, 1.0, "steel.dark", 8, "dock_pad", phase=math.pi / 8)
    b.prism("z", 0.0, cy, z + 0.9, r - 1.6, 0.5, "steel.hazard", 8, "dock_mark", phase=math.pi / 8)
    b.prism("z", 0.0, cy, z + 1.1, r - 2.8, 0.5, "bore.dark", 8, "dock_floor", phase=math.pi / 8)
    _TWINS[drone](b, (0.0, cy + dy, z + 1.35), k)
    if arms:
        xw, reach = arms
        for s in (-1.0, 1.0):
            _beam(b, (s * xw, cy, z + 8.5), (s * (xw - reach), cy, z + 6.2), _sq(1.9, 1.5), _sq(1.5, 1.2), "steel.dark", "dock_arm")
            ax = s * (xw - reach)
            b.box(min(ax, ax - s * 1.7), max(ax, ax - s * 1.7), cy - 1.7, cy + 1.7, z + 4.8, z + 7.5, "steel.hazard", "dock_clamp")


# The Drone twinned: three bodies with two fans, each a shaped hull, not a slab.

def _fan(b, cx, cy, zr, R, k, h=1.9, tag=""):
    """A fan in a shroud: an eight-sided band `h` deep (in the Drone's own units) with a livery
    lip round its mouth, a dark floor, the hub and three blades, and a two-bar guard."""
    n, zl = 8, zr + (h / 2.0 + 0.2) * k
    for i in range(n):
        a0, a1 = 2.0 * math.pi * i / n + math.pi / 8, 2.0 * math.pi * (i + 1) / n + math.pi / 8
        c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        _beam(b, (cx + R * c0, cy + R * s0, zr), (cx + R * c1, cy + R * s1, zr), _sq(1.0 * k, h * k), _sq(1.0 * k, h * k), "steel.panel", "drone_shroud" + tag)
        rl = R + 0.12 * k
        _beam(b, (cx + rl * c0, cy + rl * s0, zl), (cx + rl * c1, cy + rl * s1, zl), _sq(0.7 * k, 0.42 * k), _sq(0.7 * k, 0.42 * k), "livery.livery2", "drone_lip" + tag)
    b.prism("z", cx, cy, zr - h * k * 0.3, R - 0.2 * k, 0.25 * k, "bore.dark", 8, "drone_well" + tag, phase=math.pi / 8)
    b.prism("z", cx, cy, zr - 0.05 * k, 0.8 * k, h * k * 0.75, "steel.dark", 6, "drone_hub" + tag)
    for a in (0.3, 0.3 + math.pi * 2 / 3, 0.3 + math.pi * 4 / 3):
        dx, dy = math.cos(a) * (R - 0.6 * k), math.sin(a) * (R - 0.6 * k)
        _beam(b, (cx, cy, zr + 0.1 * k), (cx + dx, cy + dy, zr + 0.1 * k), _sq(0.85 * k, 0.2 * k), _sq(0.55 * k, 0.16 * k), "steel.plate", "drone_blade" + tag)
    zg = zr + (h / 2.0 + 0.42) * k
    for a in (math.pi / 4, -math.pi / 4):
        dx, dy = math.cos(a) * R, math.sin(a) * R
        _beam(b, (cx - dx, cy - dy, zg), (cx + dx, cy + dy, zg), _sq(0.28 * k, 0.26 * k), _sq(0.28 * k, 0.26 * k), "steel.dark", "drone_guard" + tag)


def _eye(b, P, k, y, z, w=0.9):
    """The Drone's lens, lit, on its nose."""
    lx, ly, lz = P(0.0, y, z)
    b.box(lx - w / 2.0 * k, lx + w / 2.0 * k, ly - 0.15 * k, ly + 0.3 * k, lz - 0.32 * k, lz + 0.32 * k, LENS, "drone_lens")


def _fork(b, P, k, x, y0, y1, z):
    """The stun fork: two slender prongs carried forward past the nose, each from a sleeve."""
    for s in (-1.0, 1.0):
        _beam(b, P(s * x, y0 - 1.6, z + 0.1), P(s * x, y0, z), _sq(0.6 * k, 0.6 * k), _sq(0.45 * k, 0.45 * k), "steel.plate", "drone_fork_root")
        _spike(b, P(s * x, y0, z), P(s * x * 0.85, y1, z - 0.3), 0.24 * k, "steel.dark", "drone_prong")


def _slim_skids(b, P, k, x, y0, y1, z_body, z_foot):
    """Two slim skids, each on two raked struts, their toes turned up."""
    for s in (-1.0, 1.0):
        _beam(b, P(s * x, y0, z_foot), P(s * x, y1, z_foot), _sq(0.5 * k, 0.45 * k), _sq(0.5 * k, 0.45 * k), "steel.dark", "drone_skid")
        _beam(b, P(s * x, y1, z_foot), P(s * x, y1 + 1.0, z_foot + 0.7), _sq(0.5 * k, 0.45 * k), _sq(0.4 * k, 0.35 * k), "steel.dark", "drone_skid_toe")
        for y in (y0 + (y1 - y0) * 0.22, y0 + (y1 - y0) * 0.78):
            _beam(b, P(s * (x - 0.7), y + 0.9, z_body), P(s * x, y, z_foot + 0.15), _sq(0.75 * k, 0.8 * k), _sq(0.65 * k, 0.65 * k), "steel.plate", "drone_strut")


def _drone_frame(o, k, lift=3.8):
    """A Drone's own axes at `o` and scale `k`: P maps a point to the world, S a spine section."""
    ox, oy, oz = o
    zr = oz + lift * k

    def P(x, y, z):
        return (ox + x * k, oy + y * k, zr + z * k)

    def S(y, w, z0, z1, c):
        return (oy + y * k, _chamfered(ox, w * k, zr + z0 * k, zr + z1 * k, c * k))

    def plan(pts, s=1.0):
        return [(ox + s * x * k, oy + y * k) for x, y in pts]

    return ox, oy, zr, P, S, plan


def _drone_wasp(b, o, k=1.0):
    """The wasp: two fans in tandem, the rear the larger and a step higher, a waist between
    them, a keel under both drawn forward to a beak and back to a V tail."""
    ox, oy, zr, P, S, plan = _drone_frame(o, k)
    _fan(b, ox, oy + 3.9 * k, zr, 2.7 * k, k, 1.8, "_f")
    _fan(b, ox, oy - 3.9 * k, zr + 0.3 * k, 3.0 * k, k, 1.9, "_b")
    b.loft([S(-8.4, 1.0, -1.3, -0.3, 0.25), S(-6.8, 2.2, -2.3, -0.8, 0.5), S(0.0, 2.8, -2.7, -1.0, 0.6), S(6.6, 2.6, -2.5, -1.0, 0.6),
            S(8.6, 1.8, -2.2, -1.0, 0.45), S(10.4, 0.8, -1.9, -1.3, 0.2)], "steel.panel", "drone_keel")
    b.loft([S(6.4, 2.6, -1.1, 0.75, 0.6), S(8.4, 1.8, -1.1, 0.0, 0.45), S(10.2, 0.8, -1.4, -0.9, 0.2)], "steel.plate", "drone_head")
    b.loft([S(-1.3, 3.4, -1.0, 1.0, 0.7), S(-0.2, 3.8, -1.0, 1.5, 0.9), S(1.3, 3.4, -1.0, 1.0, 0.7)], "steel.plate", "drone_saddle")
    bx, by, bz = P(0.0, -0.1, 1.5)
    b.box(bx - 0.6 * k, bx + 0.6 * k, by - 0.4 * k, by + 0.4 * k, bz, bz + 0.25 * k, LENS, "drone_beacon")
    b.loft([S(-8.8, 0.9, -0.5, 0.7, 0.2), S(-6.7, 2.4, -1.0, 1.2, 0.6)], "steel.plate", "drone_tail")
    for s in (-1.0, 1.0):
        _beam(b, P(s * 0.5, -7.3, 0.6), P(s * 2.2, -10.2, 2.1), _sq(0.34 * k, 1.9 * k), _sq(0.24 * k, 0.9 * k), "livery.livery2", "drone_fin")
    _eye(b, P, k, 10.45, -1.6)
    _fork(b, P, k, 0.95, 8.6, 12.6, -2.0)
    _slim_skids(b, P, k, 2.0, -4.6, 3.6, -2.4, -3.55)


def _drone_kite(b, o, k=1.0):
    """The kite: two fans side by side on a swept wing, a tapered body between them drawn
    forward to a beak, a swept fin and a small tailplane."""
    ox, oy, zr, P, S, plan = _drone_frame(o, k)
    for s, t in ((-1.0, "_l"), (1.0, "_r")):
        _fan(b, ox + s * 5.8 * k, oy + 0.2 * k, zr + 0.25 * k, 2.8 * k, k, 1.8, t)
        _slab_z(b, zr - 0.35 * k, zr + 0.75 * k, plan([(1.2, 5.0), (3.6, 3.3), (3.6, -1.9), (1.2, -2.6)], s), "steel.plate", "drone_wing")
        _slab_z(b, zr + 0.75 * k, zr + 0.98 * k, plan([(1.2, 5.0), (3.6, 3.3), (3.6, 2.4), (1.2, 4.1)], s), "livery.livery2", "drone_wing_edge")
    b.loft([S(-7.8, 0.9, -0.7, 0.4, 0.2), S(-3.4, 2.4, -1.7, 0.9, 0.6), S(1.2, 3.4, -2.1, 1.3, 0.9), S(5.0, 2.8, -2.0, 0.6, 0.7),
            S(7.6, 1.5, -1.7, -0.3, 0.4), S(9.2, 0.7, -1.5, -0.8, 0.15)], "steel.panel", "drone_body")
    sx, sy, sz = P(0.0, 0.0, 1.3)
    b.box(sx - 0.5 * k, sx + 0.5 * k, sy - 2.6 * k, sy + 2.4 * k, sz, sz + 0.2 * k, "livery.livery2", "drone_stripe")
    _beam(b, P(0.0, -4.0, 0.5), P(0.0, -8.4, 2.5), _sq(0.34 * k, 2.4 * k), _sq(0.24 * k, 1.1 * k), "livery.livery2", "drone_fin")
    _slab_z(b, zr + 0.0 * k, zr + 0.35 * k, plan([(-2.6, -8.2), (2.6, -8.2), (1.0, -6.0), (-1.0, -6.0)]), "steel.plate", "drone_tailplane")
    _eye(b, P, k, 9.25, -1.15)
    _fork(b, P, k, 1.0, 7.4, 11.6, -1.75)
    _slim_skids(b, P, k, 2.3, -3.6, 3.4, -1.9, -3.55)


def _drone_boom(b, o, k=1.0):
    """The twin-boom: two fans hard against a narrow pod, an armoured chevron across their
    front from the pod's nose, a boom back from each fan to a fin, a tailplane joining the two."""
    ox, oy, zr, P, S, plan = _drone_frame(o, k)
    for s, t in ((-1.0, "_l"), (1.0, "_r")):
        _fan(b, ox + s * 3.95 * k, oy + 0.5 * k, zr, 2.7 * k, k, 1.8, t)
        _slab_z(b, zr - 0.45 * k, zr + 0.6 * k, plan([(0.7, 6.4), (7.0, 1.9), (6.5, 1.0), (0.7, 5.0)], s), "steel.plate", "drone_chevron")
        _slab_z(b, zr + 0.6 * k, zr + 0.82 * k, plan([(0.7, 6.4), (7.0, 1.9), (6.8, 1.5), (0.7, 5.9)], s), "livery.livery2", "drone_chevron_edge")
        _slab_z(b, zr - 0.4 * k, zr + 0.5 * k, plan([(0.9, 5.0), (0.9, 3.2), (3.2, 3.2)], s), "steel.panel", "drone_gusset")
        _beam(b, P(s * 3.95, -2.3, 0.1), P(s * 3.3, -8.2, 0.5), _sq(1.0 * k, 0.9 * k), _sq(0.65 * k, 0.6 * k), "steel.plate", "drone_boom")
        _beam(b, P(s * 3.3, -6.9, 0.6), P(s * 3.3, -9.2, 2.1), _sq(0.3 * k, 1.7 * k), _sq(0.22 * k, 0.8 * k), "livery.livery2", "drone_fin")
    b.loft([S(-4.0, 1.4, -1.5, 0.8, 0.35), S(0.8, 2.0, -2.0, 1.2, 0.5), S(5.2, 1.9, -1.9, 0.7, 0.5), S(7.4, 1.2, -1.6, -0.2, 0.3),
            S(8.8, 0.6, -1.4, -0.7, 0.15)], "steel.panel", "drone_pod")
    tx, ty, tz = P(0.0, -8.0, 0.35)
    b.box(tx - 3.5 * k, tx + 3.5 * k, ty - 0.5 * k, ty + 0.5 * k, tz, tz + 0.35 * k, "steel.panel", "drone_tailplane")
    _eye(b, P, k, 8.85, -1.05)
    _fork(b, P, k, 0.9, 7.0, 11.2, -1.6)
    _slim_skids(b, P, k, 2.0, -3.4, 3.4, -1.0, -3.55)


_TWINS = {"wasp": _drone_wasp, "kite": _drone_kite, "boom": _drone_boom}

_BACK = [(-47.0, 22.5, 30.0, 36.0), (-41.0, 22.5, 30.0, 41.5), (-12.0, 22.5, 30.0, 50.5), (10.0, 22.5, 30.0, 54.5), (24.0, 22.5, 46.0, 55.5), (29.5, 22.5, 51.0, 54.5)]
_WEDGE = [(-47.0, 22.6, 30.0, 36.0), (-41.0, 21.8, 30.0, 41.5), (-12.0, 18.0, 30.0, 50.5), (10.0, 15.1, 30.0, 54.5), (24.0, 13.3, 46.0, 55.5), (29.5, 12.5, 51.0, 54.5)]
_SLAB = [(-12.0, 23.0, 30.0, 36.0), (-6.0, 23.0, 30.0, 43.0), (16.0, 23.0, 30.0, 53.0), (34.0, 23.0, 37.0, 56.5), (45.0, 23.0, 49.5, 58.0), (49.0, 23.0, 54.0, 57.5)]
_BACK_COILS = [(-36.0, -32.0), (-27.0, -23.0), (-18.0, -14.0), (-8.0, -4.0), (1.0, 5.0)]


def mnlook_rhino_g(b, drone="kite"):
    """The back: F made a brute. The two plates run long down the back, the hull's own flanks
    carried up, their tips raked forward over the shoulders, the keeper joining their roots
    behind the cab; the Drone docks on a pad in the trench between them."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
        _blade(b, s, _BACK, 9.0, _BACK_COILS, -12.0, (-10.0, 9.0), (10.8, 23.4))
        xo = s * 26.8
        _slab_x(b, min(xo, xo + s * 1.2), max(xo, xo + s * 1.2), [(-46.0, 30.0), (-16.0, 30.0), (-16.0, 35.0), (-46.0, 39.5)], "livery.livery2", "plate_foot")
    _head(b, tip=56.0, boss=True)
    _casemate_guns(b)
    _keeper(b, -1.0, 12.0, 36.0)
    _dock_pad(b, -25.0, 14.5, drone, 1.15, dy=-1.5, arms=(18.0, 5.5))
    b.box(-18.0, 18.0, -47.8, -45.6, 30.0, 34.5, "steel.plate", "tailgate")
    b.box(-18.0, 18.0, -47.6, -45.8, 34.5, 35.0, "steel.hazard", "tailgate_lip")


mnlook_rhino_g.maker = MN


def mnlook_rhino_h(b, drone="wasp"):
    """The wedge: the two plates toed in from the tail to the cab, an arrowhead from above with
    the field's throat at its point; a blunt head and a lip the vehicle's whole width; the Drone
    lies along the wide end of the trench."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
        _blade(b, s, _WEDGE, 9.0, _BACK_COILS, -12.0, (-10.0, 9.0), (10.8, 23.4))
        b.box(min(s * 21.5, s * 26.4), max(s * 21.5, s * 26.4), -2.0, 13.0, 30.0, 33.4, "livery.livery2", "bin")
        b.box(min(s * 21.1, s * 26.8), max(s * 21.1, s * 26.8), -2.4, 13.4, 33.4, 34.1, "steel.plate", "bin_lid")
    _head(b, tip=50.0, lip_w=68.0, lip_y=52.2, ears=False)
    _casemate_guns(b)
    _keeper(b, -1.0, 12.0, 22.0)
    _dock_pad(b, -27.0, 12.5, drone, 1.3, dy=-1.0, arms=(14.8, 8.0))
    b.box(-17.0, 17.0, -47.8, -45.6, 30.0, 34.5, "steel.plate", "tailgate")
    b.box(-17.0, 17.0, -47.6, -45.8, 34.5, 35.0, "steel.hazard", "tailgate_lip")


mnlook_rhino_h.maker = MN


def mnlook_rhino_i(b, drone="boom"):
    """The shoulders: the mass forward. Two short tall slabs rake up over the front wheels out
    of the casemates, their tips over the guns, the head low between them; behind, a long low
    back, the Drone in a walled nest on it, its lids stood open."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
        _blade(b, s, _SLAB, 10.0, [(-3.0, 1.0), (5.0, 9.0), (11.5, 15.5)], 16.0, (0.0, 32.0), (34.6, 44.6))
        b.loft([(-45.0, _chamfered(s * 18.5, 6.0, 30.0, 35.0, 1.5)), (-41.0, _chamfered(s * 18.5, 6.0, 30.0, 37.0, 1.5)), (-15.0, _chamfered(s * 18.5, 6.0, 30.0, 37.0, 1.5)),
                (-12.0, _chamfered(s * 18.5, 6.0, 30.0, 35.0, 1.5))], "steel.panel", "nest_wall")
        b.box(min(s * 15.0, s * 16.4), max(s * 15.0, s * 16.4), -43.5, -13.0, 37.0, 37.5, "steel.hazard", "nest_lip")
        _leaf(b, -43.0, -15.0, (s * 18.0, 37.3), (s * 23.0, 47.0), 1.4, "livery.livery2", "nest_lid")
        for y in (-37.0, -21.0):
            _beam(b, (s * 24.5, y, 30.5), (s * 21.4, y, 43.6), _sq(1.0, 1.0), _sq(1.0, 1.0), "steel.dark", "nest_strut")
    _head(b, tip=54.0)
    _casemate_guns(b)
    _keeper(b, -9.0, 10.0, 36.0)
    _dock_pad(b, -29.0, 13.5, drone, 1.25, dy=-1.0, arms=(15.5, 4.5))
    b.box(-15.5, 15.5, -47.4, -45.2, 30.0, 33.5, "steel.plate", "nest_gate")


mnlook_rhino_i.maker = MN


def mnlook_rhino_drone_wasp(b):
    """The wasp alone, enlarged four times."""
    _drone_wasp(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_wasp.maker = MN


def mnlook_rhino_drone_kite(b):
    """The kite alone, enlarged four times."""
    _drone_kite(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_kite.maker = MN


def mnlook_rhino_drone_boom(b):
    """The twin-boom alone, enlarged four times."""
    _drone_boom(b, (0.0, 0.0, 0.0), 4.0)


mnlook_rhino_drone_boom.maker = MN


## Round four (29 November), on Ryan's read of round three: "Ok, the good is that it looks like a
## beast now. The bad is it also looks like a dump truck. Can you try a couple versions without
## the fins? All three current ones have good elements on the front end, wheels, and guns. Make
## sure you're making vents into real Minervan vents."
##
## So the front end, the wheels and the guns stand (the head, the shoulders and their casemates,
## the lip), and behind them the two plates and their open trench are gone: the back is a closed
## armoured mass, the emitter is part of it, and the Drone's home is sunk in it. Every vent is the
## Minervan vent (the bible's lean of 16 November; models_low's _minerva_vents on a rear face,
## _minervan here on any other), the snout's two included, and none is a flat grille.
##
##     mnlook_rhino_j   the hump: a coil-wound yoke stands as the hump behind the head, a stub
##                      pole forward from each end of it over the shoulders, their faces lit;
##                      the Drone in a bay sunk in a closed back, its lids folded flat
##     mnlook_rhino_k   the crown: the emitter is a great wound ring lying on the back, its
##                      front lip raised, and the Drone nests in its bore
##     mnlook_rhino_l   the turret: the emitter is a wide stub projector between armoured cheeks
##                      in the face of a heavy turret, the Drone in a bay in the turret's bustle

def _minervan(b, cutting, face, alpha, width, height, slats, tag, out=2.0, proud=0.6):
    """A Minervan vent on a face that rises `alpha` degrees toward the front (90 a rear face, 0 a
    top, less than nothing a face that falls toward the front): the dark housing standing `out`
    of the face at `face`, its stripe rim, its heavy louvres a little open, heat banked in its
    floor. models_low's _minerva_vents is this on a rear face. `out` nothing and `proud` small
    sink it flush, the rim alone a little over the face."""
    a = math.radians(alpha)
    o = (face[0], face[1] - math.sin(a) * out, face[2] + math.cos(a) * out)
    return _vent(b, cutting, o, alpha, width, height, slats, "louvre_%s_" % tag, 10.0, 60.0, proud=proud, heat="vent_heat_" + tag)


def _core(b, cx, y, cz, r, tag):
    """One of the emitter's faces, looking forward from `y`: a plate ring, a lit core in it, a
    dark stud at its middle. A lit panel the size of a window reads as a window, so the field's
    faces are these."""
    b.prism("y", cx, y + 0.4, cz, r, 0.8, "steel.plate", 8, tag + "_ring", phase=math.pi / 8)
    b.prism("y", cx, y + 0.8, cz, r * 0.74, 0.8, FIELD, 8, tag + "_core", phase=math.pi / 8)
    b.prism("y", cx, y + 1.3, cz, r * 0.2, 0.7, "steel.dark", 6, tag + "_stud")


def _lerp_row(rows, y):
    """A row of numbers at `y`, between the rows either side of it (each row's first is its y)."""
    for ra, rb in zip(rows, rows[1:]):
        if ra[0] <= y <= rb[0]:
            t = (y - ra[0]) / (rb[0] - ra[0])
            return tuple(p + (q - p) * t for p, q in zip(ra, rb))
    raise ValueError("no row at %s" % y)


_HUMP = [(-15.0, 48.0, 39.5, 5.0), (-9.0, 50.0, 50.0, 7.0), (4.0, 50.0, 51.5, 7.0), (10.0, 48.0, 50.0, 7.0), (15.0, 44.0, 40.0, 6.0)]


def mnlook_rhino_j(b, drone="kite"):
    """The hump: the emitter is a horseshoe magnet laid on its back. Its yoke, wound with three
    coils, stands as the hump behind the head, and a stub pole comes forward from each end of it
    over the shoulders, a lit core in each one's face and a lit strip down the gap between them. Behind it a closed armoured
    back, the Drone's bay sunk in it, its two lids folded flat over the flanks."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
    _head(b, tip=56.0, boss=True)
    _casemate_guns(b)
    back = b.loft([(-47.0, _chamfered(0.0, 44.0, 30.0, 34.5, 3.0)), (-43.0, _chamfered(0.0, 50.0, 30.0, 38.0, 4.0)), (-13.0, _chamfered(0.0, 50.0, 30.0, 38.0, 4.0))], "steel.panel", "back")
    b.cut([back], (0.0, -29.0, 32.0), (0.0, -29.0, 39.0), 0.0, section=[(-13.0, -13.0), (13.0, -13.0), (13.0, 13.0), (-13.0, 13.0)])
    b.box(-12.8, 12.8, -41.8, -16.2, 31.0, 31.4, "bore.dark", "bay_floor")
    for s in (-1.0, 1.0):
        b.box(min(s * 13.0, s * 14.4), max(s * 13.0, s * 14.4), -42.0, -16.0, 38.0, 38.5, "steel.hazard", "bay_lip")
        b.box(s * 2.6 - 1.0, s * 2.6 + 1.0, -41.0, -17.0, 31.4, 32.0, "steel.plate", "bay_rail")
        _leaf(b, -41.5, -16.5, (s * 14.8, 38.7), (s * 26.8, 41.4), 1.1, "livery.livery2", "bay_lid")
    for y0, y1 in ((-43.4, -42.0), (-16.0, -14.6)):
        b.box(-14.4, 14.4, y0, y1, 38.0, 38.5, "steel.hazard", "bay_lip")
    _TWINS[drone](b, (0.0, -30.8, 32.0), 1.15)
    # The yoke: the hump, its three windings, a lit bar between them on its crown, two vents in its rear slope.
    hump = b.loft([(y, _chamfered(0.0, w, 30.0, z1, c)) for y, w, z1, c in _HUMP], "steel.panel", "hump")
    for ya, yb in ((-7.5, -3.5), (-1.0, 3.0), (5.5, 9.0)):
        b.loft([(y, _chamfered(0.0, w + 2.6, 30.0, z1 + 1.3, c + 0.4)) for y, w, z1, c in (_lerp_row(_HUMP, ya), _lerp_row(_HUMP, yb))], "steel.dark", "hump_coil")
    for ya, yb in ((-3.0, -1.5), (3.5, 5.0)):
        z1 = _lerp_row(_HUMP, (ya + yb) / 2.0)[2]
        b.box(-9.0, 9.0, ya, yb, z1 - 0.3, z1 + 0.5, FIELD, "hump_strip")
    for s, t in ((-1.0, "l"), (1.0, "r")):
        _minervan(b, [hump], (s * 11.0, -12.0, 44.75), 60.3, 12.0, 8.5, 4, "hump_" + t, out=1.6)
        # A pole: its root on the cab's edge and the casemate, a winding round it, a dark shoe, a lit face.
        b.box(min(s * 12.0, s * 18.0), max(s * 12.0, s * 18.0), 12.0, 27.0, 31.0, 37.2, "steel.panel", "pole_root")
        b.loft([(9.0, rect(s * 17.5, 11.0, 36.5, 50.0)), (22.0, rect(s * 17.5, 11.0, 37.0, 49.0)), (27.0, rect(s * 17.5, 10.0, 38.5, 46.5))], "steel.panel", "pole")
        b.box(s * 17.5 - 6.4, s * 17.5 + 6.4, 13.0, 17.0, 36.6, 50.3, "steel.dark", "pole_coil")
        b.box(s * 17.5 - 5.6, s * 17.5 + 5.6, 26.4, 28.4, 38.0, 47.2, "steel.dark", "pole_shoe")
        _core(b, s * 17.5, 28.4, 42.6, 3.9, "pole")
        b.box(min(s * 12.0, s * 11.2), max(s * 12.0, s * 11.2), 18.5, 25.5, 40.0, 46.0, FIELD, "pole_strip")


mnlook_rhino_j.maker = MN


def mnlook_rhino_k(b, drone="boom"):
    """The crown: the emitter is a great wound ring lying on the back, its axis up, so the field
    is thrown up and over as an Indirect piece is; eight windings round it, a lit post in each
    corner of its bore, its front lip raised to a cowl. The Drone nests in the bore. A short
    blunt head and a lip the vehicle's whole width."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
        b.loft([(-34.0, rect(s * 23.6, 6.8, 30.0, 37.0)), (-30.0, rect(s * 23.6, 6.8, 30.0, 41.0)), (-10.0, rect(s * 23.6, 6.8, 30.0, 41.0)), (-6.0, rect(s * 23.6, 6.8, 30.0, 37.0))],
               "steel.panel", "sponson")
        xo = s * 27.0
        b.box(min(xo, xo + s * 0.7), max(xo, xo + s * 0.7), -29.0, -11.0, 34.0, 38.0, "livery.livery2", "sponson_band")
    _head(b, tip=50.0, lip_w=68.0, lip_y=52.2, ears=False)
    _casemate_guns(b)
    cy, ph = -20.0, math.pi / 8
    b.loft([(0.0, _chamfered(0.0, 34.0, 30.0, 45.0, 5.0)), (9.0, _chamfered(0.0, 36.0, 30.0, 43.0, 5.0)), (15.0, _chamfered(0.0, 34.0, 30.0, 36.5, 4.0))], "steel.panel", "neck")
    b.prism("z", 0.0, cy, 32.0, 24.0, 4.0, "steel.panel", 8, "crown_plinth", phase=ph)
    _tube(b, (0.0, cy, 33.6), (0.0, cy, 47.0), 21.5, 15.0, 8, "steel.panel", "crown", floor_depth=0.5, phase=ph)
    b.prism("z", 0.0, cy, 37.2, 14.8, 6.8, "bore.dark", 8, "crown_well", phase=ph)
    b.prism("z", 0.0, cy, 40.8, 13.4, 0.5, "steel.hazard", 8, "dock_mark", phase=ph)
    b.prism("z", 0.0, cy, 41.0, 12.0, 0.5, "bore.dark", 8, "dock_floor", phase=ph)
    _TWINS[drone](b, (0.0, cy - 1.2, 41.25), 1.15)
    for i in range(8):
        th = i * math.pi / 4.0
        nx, ny = math.cos(th), math.sin(th)
        tx, ty = -ny, nx
        cx_, cy_ = nx * 17.0, cy + ny * 17.0
        _beam(b, (cx_ - tx * 2.4, cy_ - ty * 2.4, 40.6), (cx_ + tx * 2.4, cy_ + ty * 2.4, 40.6), _sq(7.6, 15.0), _sq(7.6, 15.0), "steel.dark", "crown_coil")
        a0, a1 = ph + i * math.pi / 4.0, ph + (i + 1) * math.pi / 4.0
        _beam(b, (18.2 * math.cos(a0), cy + 18.2 * math.sin(a0), 47.3), (18.2 * math.cos(a1), cy + 18.2 * math.sin(a1), 47.3), _sq(4.6, 0.7), _sq(4.6, 0.7), "livery.livery2", "crown_lip")
        px, py = 14.4 * math.cos(a0), cy + 14.4 * math.sin(a0)
        _beam(b, (px, py, 41.3), (px, py, 46.6), _sq(1.3, 1.3), _sq(1.3, 1.3), FIELD, "crown_post")
        if i in (1, 2, 3):   # the three sides that look forward carry the cowl
            _beam(b, (nx * 17.2 - tx * 7.2, cy + ny * 17.2 - ty * 7.2, 49.6), (nx * 17.2 + tx * 7.2, cy + ny * 17.2 + ty * 7.2, 49.6), _sq(6.4, 4.2), _sq(6.4, 4.2), "steel.plate", "crown_cowl")


mnlook_rhino_k.maker = MN


def _turret_rhino(b, emitter="stub", third="roof", fitted=False, drone="wasp", lip_w=68.0, flush=True):
    """L and what follows from it: the brute's front end, a heavy turret on a barbette with the
    Drone's bay in its bustle and two vents in the bustle's rear face. `emitter` is the turret's
    gun: "stub", a wide stub projector wound with two coils between armoured cheeks, three lit
    cores in its mouth; or "prongs", J's two poles on L's turret, a pair of square pole pieces
    carried forward over the cab's roof, each wound with two coils and drawn down to a shoe with
    a lit core, a thin lit strip down each one's inner face. `third` is where the third mount is: "roof",
    a collar in the turret's roof; "hood", coming out of the hood (_head); "face", an embrasure in
    the turret's face between the prongs. `fitted` shows a gun in it, to see it worn."""
    _brute_base(b)
    for s in (-1.0, 1.0):
        _shoulder(b, s)
    _head(b, tip=54.0, lip_w=lip_w, collar=False, flush=flush, hood=(("fitted" if fitted else "bare") if third == "hood" else None))
    _casemate_guns(b)
    ph = math.pi / 8
    b.prism("z", 0.0, -14.0, 32.0, 21.5, 4.0, "steel.panel", 8, "barbette", phase=ph)
    b.prism("z", 0.0, -14.0, 34.0, 20.0, 0.8, "steel.dark", 8, "turret_ring", phase=ph)

    def top(y):
        return 46.5 + (y + 33.0) * 1.5 / 37.0

    with b.joint("turret", (0.0, -14.0, 34.0)):
        turret = b.loft([(-38.0, _chamfered(0.0, 34.0, 34.0, 43.5, 4.0)), (-33.0, _chamfered(0.0, 42.0, 34.0, 46.5, 5.0)), (4.0, _chamfered(0.0, 44.0, 34.0, 48.0, 6.0)),
                         (11.0, _chamfered(0.0, 38.0, 34.0, 44.0, 5.0))], "steel.panel", "turret")
        b.cut([turret], (0.0, -21.5, 42.0), (0.0, -21.5, 49.0), 0.0, section=[(-8.0, -12.0), (8.0, -12.0), (8.0, 12.0), (-8.0, 12.0)])
        b.box(-7.8, 7.8, -33.3, -9.7, 41.0, 41.4, "bore.dark", "bay_floor")
        for s in (-1.0, 1.0):
            b.loft([(-33.5, rect(s * 8.7, 1.4, top(-33.5), top(-33.5) + 0.5)), (-9.5, rect(s * 8.7, 1.4, top(-9.5), top(-9.5) + 0.5))], "steel.hazard", "bay_lip")
            _leaf(b, -33.0, -10.0, (s * 9.8, 47.4), (s * 17.6, 49.0), 1.0, "livery.livery2", "bay_lid")
        _TWINS[drone](b, (0.0, -23.8, 41.4), 1.1)
        for x, t in ((-8.5, "tl"), (8.5, "tr")):
            _minervan(b, [turret], (x, -38.0, 38.6), 90.0, 13.0, 7.0, 3, t, out=2.5)
        if emitter == "stub":
            for s in (-1.0, 1.0):
                b.loft([(2.0, rect(s * 16.5, 6.0, 34.0, 48.0)), (14.0, rect(s * 16.5, 6.0, 37.6, 46.5)), (19.0, rect(s * 16.5, 5.0, 39.5, 44.0))], "steel.panel", "mantlet_cheek")
            b.loft([(8.0, rect(0.0, 24.0, 38.6, 47.0)), (20.0, rect(0.0, 24.0, 38.6, 47.0))], "steel.plate", "emitter")
            for y0, y1 in ((11.0, 13.6), (15.6, 18.2)):
                b.box(-13.0, 13.0, y0, y1, 38.0, 47.7, "steel.dark", "emitter_coil")
            b.loft([(19.5, rect(0.0, 24.0, 38.6, 47.0)), (24.5, rect(0.0, 30.0, 37.8, 48.6))], "steel.dark", "emitter_mouth")
            b.box(-13.4, 13.4, 24.4, 24.8, 39.0, 47.4, "bore.dark", "emitter_back")
            for x in (-8.6, 0.0, 8.6):
                _core(b, x, 24.7, 43.2, 3.7, "emitter")
        else:
            for s in (-1.0, 1.0):
                x = s * 11.0
                # A prong: square at its root, drawn down over its last third to a blunt shoe, so the pair read as tines.
                b.loft([(2.0, rect(x, 9.0, 38.4, 47.4)), (19.0, rect(x, 9.0, 38.4, 47.4)), (31.0, rect(x, 7.4, 39.6, 45.4))], "steel.panel", "prong")
                for y0, y1 in ((10.5, 13.5), (15.5, 18.5)):
                    b.box(x - 5.3, x + 5.3, y0, y1, 37.8, 48.0, "steel.dark", "prong_coil")
                b.box(x - 4.1, x + 4.1, 30.4, 32.4, 39.1, 45.9, "steel.dark", "prong_shoe")
                _core(b, x, 32.4, 42.5, 2.9, "prong")
                b.loft([(20.0, rect(x, 6.0, 47.2, 47.6)), (29.5, rect(x, 5.0, 45.5, 45.9))], "livery.livery2", "prong_band")
                b.loft([(20.0, rect(x - s * 4.7, 0.7, 42.2, 43.6)), (30.0, rect(x - s * 3.95, 0.7, 41.9, 43.3))], FIELD, "prong_strip")
                b.loft([(2.0, rect(s * 17.6, 4.4, 34.0, 48.0)), (9.0, rect(s * 17.6, 4.4, 36.0, 46.5)), (13.0, rect(s * 17.6, 3.6, 38.5, 44.0))], "steel.panel", "mantlet_cheek")
            if third != "face":
                b.box(-6.5, 6.5, 10.6, 11.3, 38.4, 43.8, "bore.dark", "throat")
        if third == "roof":
            _tube(b, (0.0, -3.0, top(-3.0) - 0.3), (0.0, -3.0, top(-3.0) + 2.0), 5.6, 4.3, 8, "steel.plate", "mount_collar", floor_depth=0.6, phase=ph)
            b.pad("hp_3", (0.0, -3.0, top(-3.0) + 1.2), size=(6.0, 1.0))
        else:
            b.prism("z", 0.0, -3.0, top(-3.0) + 0.45, 4.6, 0.9, "steel.plate", 8, "turret_hatch", phase=ph)
        if third == "face":
            socket = _embrasure(b, 0.0, 40.6, 11.0, w=6.0, h=5.0, depth=3.0, t=1.3, hood=1.6)
            if fitted:
                b.stock("hp_3", socket, "barrel", scale=0.7, carries="rivet_gun", fits=PORT_FITS)
            else:
                b.pin("hp_3", socket, scale=0.7, carries="", fits=PORT_FITS)


def mnlook_rhino_l(b, drone="wasp"):
    """The turret: the emitter is the gun of a heavy turret on a barbette, a wide stub projector
    wound with two coils between armoured cheeks, three lit cores in its mouth; the Drone lives
    in a bay in the turret's bustle, its lids folded flat, and the third mount is a collar in the
    turret's roof. As round four drew it: the narrower lip, the snout's vents standing."""
    _turret_rhino(b, "stub", "roof", drone=drone, lip_w=40.0, flush=False)


mnlook_rhino_l.maker = MN


## Round five (29 November), on Ryan's read of round four: "I like L the most. I want the
## full-width bumper from K. Sink the hood vents in so they're more flush. I wonder about either
## putting the third mount coming out of the hood, or blending J and L kind of, with a pronged
## look, not sure."
##
## So L stands, with K's lip the vehicle's whole width and the snout's two vents sunk level with
## it, and his two wonderings are drawn beside it to be judged (_turret_rhino):
##
##     mnlook_rhino_l2   L as picked, the third mount still the collar in the turret's roof
##     mnlook_rhino_m    the third mount coming out of the hood, a gun fitted to show it
##     mnlook_rhino_n    J and L blended: the turret's gun is two prongs, the third mount in an
##                       embrasure between them, a gun fitted to show it
##     mnlook_rhino_o    the prongs, and the third mount out of the hood, bare as the stock is

def mnlook_rhino_l2(b):
    """L as picked: K's full-width lip, the snout's vents flush, the third mount in the turret's roof."""
    _turret_rhino(b, "stub", "roof")


mnlook_rhino_l2.maker = MN


def mnlook_rhino_m(b):
    """L with the third mount coming out of the hood, a gun fitted in it."""
    _turret_rhino(b, "stub", "hood", fitted=True)


mnlook_rhino_m.maker = MN


def mnlook_rhino_n(b):
    """J and L blended: the pronged emitter on the turret, the third mount between the prongs, a gun fitted."""
    _turret_rhino(b, "prongs", "face", fitted=True)


mnlook_rhino_n.maker = MN


def mnlook_rhino_o(b):
    """The pronged emitter, the third mount coming out of the hood, bare."""
    _turret_rhino(b, "prongs", "hood")


mnlook_rhino_o.maker = MN


## Round six (29 November), on Ryan's read of round five: "Hood mount yes. Prongs, probably, but
## can we make them bigger? Extending over the cab a bit, but not just longer, also thicker too -
## might mean changing the "turret" dimensions too. Make sure the rear section is either the same
## width as the front, or slightly more. Oh also I liked the twin-boom drone the best."
##
## So the third mount comes out of the hood and the Drone is the twin-boom, both settled; the
## rear is built wide (_brute_base), a little over the front; and the prongs and the turret that
## carries them are scaled up two ways for his pick (_pronged_rhino, from _PRONGS):
##
##     mnlook_rhino_p   bigger: the prongs half as thick again and a third longer, their shoes
##                      over the slit, the turret wider and taller to carry them
##     mnlook_rhino_q   bigger still: twice the first prongs' section, their shoes over the
##                      glacis' foot, the turret near the hull's width

_PRONGS = {
    "p": dict(bar=24.5, w_rear=40.0, w_mid=50.0, w_front=52.0, w_nose=46.0, z_rear=44.5, z_back=48.0, z_front=51.5, z_nose=46.5,
              pcx=13.5, pw=12.0, pz0=38.8, pz1=50.3, ptaper=24.0, ptip=38.0, core=3.9),
    "q": dict(bar=26.5, w_rear=44.0, w_mid=54.0, w_front=56.0, w_nose=50.0, z_rear=45.5, z_back=49.5, z_front=53.0, z_nose=48.0,
              pcx=14.5, pw=14.0, pz0=38.8, pz1=51.8, ptaper=26.0, ptip=41.5, core=4.4),
    # Round seven: the same two prongs on a turret whose width is the treads' and not the prongs'. Its sides stand over
    # the middle of each tread (25.5 out, as round five's stood over its treads at 22) and run straight from its bustle
    # to its face; the prongs are set in toward the centre to fit it, and the turret's own corners are their cheeks.
    "p2": dict(bar=24.0, w_rear=45.0, w_mid=51.0, w_front=51.0, w_nose=47.0, z_rear=44.5, z_back=48.0, z_front=51.5, z_nose=46.5,
               pcx=12.0, pw=12.0, pz0=38.8, pz1=50.3, ptaper=24.0, ptip=38.0, core=3.9, cheeks=False, slide=True),
    "q2": dict(bar=24.0, w_rear=45.0, w_mid=51.0, w_front=51.0, w_nose=47.0, z_rear=45.5, z_back=49.5, z_front=53.0, z_nose=48.0,
               pcx=12.5, pw=14.0, pz0=38.8, pz1=51.8, ptaper=26.0, ptip=41.5, core=4.4, cheeks=False, slide=True),
    # Round eight: the turret's top level with the prongs' tops ("q3", and "p3" for P's prongs) or a low rise under
    # them ("q4"), no yoke over their roots; pocket doors on the bay; the livery on raised panels down the treads.
    "q3": dict(bar=24.0, w_rear=45.0, w_mid=51.0, w_front=51.0, w_nose=47.0, z_rear=47.4, z_back=51.8, z_front=51.8, z_nose=48.0,
               pcx=12.5, pw=14.0, pz0=38.8, pz1=51.8, ptaper=26.0, ptip=41.5, core=4.4, cheeks=False, slide=True, pocket=True, panels=True, yoke=False),
    "q4": dict(bar=24.0, w_rear=45.0, w_mid=51.0, w_front=51.0, w_nose=47.0, z_rear=46.2, z_back=50.3, z_front=51.8, z_nose=48.0,
               pcx=12.5, pw=14.0, pz0=38.8, pz1=51.8, ptaper=26.0, ptip=41.5, core=4.4, cheeks=False, slide=True, pocket=True, panels=True, yoke=False),
    "p3": dict(bar=24.0, w_rear=45.0, w_mid=51.0, w_front=51.0, w_nose=47.0, z_rear=46.0, z_back=50.3, z_front=50.3, z_nose=46.5,
               pcx=12.0, pw=12.0, pz0=38.8, pz1=50.3, ptaper=24.0, ptip=38.0, core=3.9, cheeks=False, slide=True, pocket=True, panels=True, yoke=False),
}


def _lift_bay(b, turret, zr, drone, state="open", cy=-22.0, hw=9.5, hl=12.5, depth=8.8, pocket=False):
    """The Drone's bay in a level roof at height `zr` (Ryan, 29 November: "Instead of bay doors for
    the drone, it looks like we should have room to do sliding halves instead, which is more
    Minerva. Even cooler would be if the eventual launch animation would have the launch platform
    rise up from within the bay for the drone to take off from, and sink back in once it docks"):
    a well cut in `turret`; two armoured halves that slide apart across the roof, a rail ahead of
    the well and one behind it (door_l, door_r), their meeting edges striped; and a platform on a
    lift (lift), the Drone on it. `state` draws it "shut" (the halves met over the Drone), "open"
    (the halves apart, the platform down, the Drone docked) or "raised" (the platform at the roof
    on its four rams, the Drone clear to take off). `pocket` makes the halves pocket doors (his,
    the same day: "Can the sliding doors slide INTO the body, so that they're slightly inset when
    closed instead of outset? And not in livery colours"): plain steel, no rail on the roof, a
    little under the roof's plane when shut inside a dark rebate, and run back into the turret's
    body when open, a sliver of each one's striped edge left showing in its slot."""
    zf = zr - depth
    b.cut([turret], (0.0, cy, zf + 1.0), (0.0, cy, zr + 3.0), 0.0, section=[(-hw, -hl), (hw, -hl), (hw, hl), (-hw, hl)])
    b.box(-hw + 0.2, hw - 0.2, cy - hl + 0.2, cy + hl - 0.2, zf, zf + 0.4, "bore.dark", "bay_floor")
    if pocket:
        for x0, x1, y0, y1 in ((-hw, hw, cy - hl, cy - hl + 0.3), (-hw, hw, cy + hl - 0.3, cy + hl), (-hw, -hw + 0.3, cy - hl, cy + hl), (hw - 0.3, hw, cy - hl, cy + hl)):
            b.box(x0, x1, y0, y1, zr - 1.7, zr + 0.05, "steel.dark", "door_rebate")
        for s, t in ((-1.0, "l"), (1.0, "r")):
            x_in = 0.1 if state == "shut" else hw - 0.6   # the half's meeting edge: at the middle, or all but gone into its slot
            with b.joint("door_" + t, (s * x_in, cy, zr - 0.35), slide=(s, 0.0, 0.0)):
                x0, x1 = sorted((s * x_in, s * (hw - 0.3)))
                b.box(x0, x1, cy - hl + 0.3, cy + hl - 0.3, zr - 1.5, zr - 0.35, "steel.plate", "door")
                x0, x1 = sorted((s * x_in, s * min(x_in + 0.9, hw - 0.3)))
                b.box(x0, x1, cy - hl + 0.3, cy + hl - 0.3, zr - 0.35, zr - 0.2, "steel.hazard", "door_edge")
    else:
        for y in (cy - hl - 0.9, cy + hl + 0.9):
            b.box(-2.0 * hw - 1.4, 2.0 * hw + 1.4, y - 0.45, y + 0.45, zr, zr + 0.8, "steel.dark", "door_rail")
    off = 0.15 if state == "shut" else hw + 0.7
    for s, t in (() if pocket else ((-1.0, "l"), (1.0, "r"))):
        with b.joint("door_" + t, (s * off, cy, zr), slide=(s, 0.0, 0.0)):
            x0, x1 = sorted((s * off, s * (off + hw + 0.2)))
            b.box(x0, x1, cy - hl - 0.4, cy + hl + 0.4, zr + 0.15, zr + 1.5, "steel.plate", "door")
            x0, x1 = sorted((s * off, s * (off + 1.1)))
            b.box(x0, x1, cy - hl - 0.4, cy + hl + 0.4, zr + 1.5, zr + 1.95, "steel.hazard", "door_edge")
            x0, x1 = sorted((s * (off + 2.4), s * (off + hw - 1.0)))
            b.box(x0, x1, cy - hl + 2.0, cy + hl - 2.0, zr + 1.5, zr + 1.75, "livery.livery2", "door_panel")
    rise = (depth - 1.4) if state == "raised" else 0.0
    zp = zf + 0.4 + rise
    with b.joint("lift", (0.0, cy, zf + 0.4), slide=(0.0, 0.0, 1.0)):
        b.box(-hw + 0.6, hw - 0.6, cy - hl + 0.6, cy + hl - 0.6, zp, zp + 1.0, "steel.plate", "lift_pad")
        b.box(-hw + 2.2, hw - 2.2, cy - hl + 2.2, cy + hl - 2.2, zp + 1.0, zp + 1.12, "bore.dark", "lift_deck")
        for s in (-1.0, 1.0):
            x0, x1 = sorted((s * (hw - 0.6), s * (hw - 1.6)))
            b.box(x0, x1, cy - hl + 0.6, cy + hl - 0.6, zp + 1.0, zp + 1.2, "steel.hazard", "lift_edge")
            b.box(s * 2.3 - 0.8, s * 2.3 + 0.8, cy - hl + 3.0, cy + hl - 3.0, zp + 1.12, zp + 1.4, "steel.dark", "lift_rail")
        _TWINS[drone](b, (0.0, cy - 1.15, zp + 1.4), 1.15)
    if rise:
        for sx in (-1.0, 1.0):
            for sy in (-1.0, 1.0):
                b.prism("z", sx * (hw - 2.6), cy + sy * (hl - 3.2), zf + 0.4 + rise / 2.0, 1.1, rise, "steel.dark", 8, "lift_ram")


def _pronged_rhino(b, d, fitted=False, drone="boom", bay="open"):
    """The White Rhino as his picks of 29 November stand: the brute's front end with K's lip and
    the hood's vents flush, the third mount coming out of the hood, the rear built wide, a heavy
    turret on a barbette whose gun is two prongs, the Drone (the twin-boom) in a bay in the
    turret's bustle, two vents in the bustle's rear face. `d` is the turret's and the prongs'
    sizes (_PRONGS): each prong square at its root, wound with two coils, drawn down over its
    last third to a dark shoe with a lit core, a thin lit strip down its inner face; a yoke
    across the two at their roots; a cheek outboard of each root (a root block, `cw` across, 5 unless
    `d` says) unless `d` leaves them off. `d` may also bury the prongs' roots under the roof
    (`proot`), place their windings (`coils`) and where their band and strip start (`band0`), place
    the yoke (`yoke_y`, and `yoke_z` its bottom and its top at each end against the prongs' tops),
    and ramp each root block's back down into the turret's chamfered corner over `blend`; stand the
    field's focus on the face between the prongs (`focus`); move the bay (`bay_cy`, its middle)
    and the hatch (`hatch`, its place and size); and stand comms (`antenna`) and a searchlight
    (`spotlight`) on the roof.
    Where `d` asks for it (`slide`) the turret's roof runs level over its bustle and the Drone's
    bay is _lift_bay's, drawn in the state `bay` names; otherwise the bay wears round six's lids."""
    _brute_base(b, wide=True, panels=d.get("panels", False))
    for s in (-1.0, 1.0):
        _shoulder(b, s)
    _head(b, tip=54.0, lip_w=68.0, ears=False, collar=False, flush=True, hood="fitted" if fitted else "bare")
    _casemate_guns(b)
    ph = math.pi / 8
    b.prism("z", 0.0, -14.0, 32.0, d["bar"], 4.0, "steel.panel", 8, "barbette", phase=ph)
    b.prism("z", 0.0, -14.0, 34.0, d["bar"] - 1.5, 0.8, "steel.dark", 8, "turret_ring", phase=ph)

    slide = d.get("slide", False)
    rows = ([(-40.0, d["w_rear"], d["z_rear"], 4.0), (-35.0, d["w_mid"], d["z_back"], 5.0)] + ([(-8.0, d["w_front"], d["z_back"], 5.5)] if slide else [])
            + [(4.0, d["w_front"], d["z_front"], 6.0), (11.0, d["w_nose"], d["z_nose"], 5.0)])

    def roof(y):
        return _lerp_row(rows, y)[2]

    with b.joint("turret", (0.0, -14.0, 34.0)):
        turret = b.loft([(y, _chamfered(0.0, w, 34.0, z1, c)) for y, w, z1, c in rows], "steel.panel", "turret")
        if slide:   # the bay under two sliding halves, the Drone on a lift
            _lift_bay(b, turret, d["z_back"], drone, bay, cy=d.get("bay_cy", -22.0), pocket=d.get("pocket", False))
        else:       # the bay under two lids folded flat, as round six drew it
            zf = roof(-24.0) - 6.0
            b.cut([turret], (0.0, -24.0, zf + 1.0), (0.0, -24.0, zf + 9.0), 0.0, section=[(-9.5, -12.5), (9.5, -12.5), (9.5, 12.5), (-9.5, 12.5)])
            b.box(-9.3, 9.3, -36.3, -11.7, zf, zf + 0.4, "bore.dark", "bay_floor")
            for s in (-1.0, 1.0):
                b.loft([(y, rect(s * 10.2, 1.4, roof(y), roof(y) + 0.5)) for y in (-36.5, -35.0, -11.5)], "steel.hazard", "bay_lip")
                _leaf(b, -35.0, -12.0, (s * 11.4, roof(-24.0) + 0.9), (s * 20.6, roof(-24.0) + 2.6), 1.0, "livery.livery2", "bay_lid")
            _TWINS[drone](b, (0.0, -25.15, zf + 0.4), 1.15)
        for x, t in ((-9.5, "tl"), (9.5, "tr")):
            _minervan(b, [turret], (x, -40.0, 34.0 + (d["z_rear"] - 34.0) * 0.47), 90.0, 14.0, 7.5, 3, t, out=2.5)
        hy, hr = d.get("hatch", (-3.0, 4.6))
        b.prism("z", 0.0, hy, roof(hy) + 0.45, hr, 0.9, "steel.plate", 8, "turret_hatch", phase=ph)
        if d.get("antenna"):   # comms at a rear corner of the roof: a dark mount, a tall whip raked back and splayed out, a short one beside it
            side = d.get("antenna_side", 1.0)   # 1 the right rear, -1 the left
            ax, ay = side * 16.0, -31.0
            az = roof(ay)
            b.box(ax - 1.6, ax + 1.6, ay - 1.6, ay + 1.6, az, az + 1.2, "steel.dark", "antenna_mount")
            b.prism("z", ax, ay, az + 1.7, 0.9, 1.0, "steel.plate", 8, "antenna_socket", phase=ph)
            for dx, length, rake, splay, t0, t1, tag in ((0.0, 17.0, 28.0, d.get("antenna_splay", 0.0), 0.7, 0.45, "antenna"), (0.9, 9.0, 36.0, 12.0 + d.get("antenna_splay", 0.0), 0.6, 0.4, "antenna_short")):
                rk, sp = math.radians(rake), math.radians(splay)
                base = (ax + side * dx, ay + 0.4 * dx, az + 2.2)
                tip = (base[0] + side * length * math.sin(sp), base[1] - length * math.sin(rk) * math.cos(sp), base[2] + length * math.cos(rk) * math.cos(sp))
                _beam(b, base, tip, _sq(t0, t0), _sq(t1, t1), "steel.dark", tag)
                b.box(tip[0] - 0.35, tip[0] + 0.35, tip[1] - 0.35, tip[1] + 0.35, tip[2] - 0.1, tip[2] + 0.5, "steel.plate", tag + "_tip")
        if d.get("spotlight"):   # a searchlight at a front corner of the roof, a riot vehicle's: a pedestal, a bracket, a lamp looking forward
            sx, sy = d.get("spot_x", -14.0), -3.5
            sz = roof(sy)
            b.prism("z", sx, sy, sz + 0.7, 1.3, 1.4, "steel.dark", 8, "spot_pedestal", phase=ph)
            b.box(sx - 2.5, sx + 2.5, sy - 1.0, sy + 1.0, sz + 1.4, sz + 2.0, "steel.plate", "spot_bracket")
            for e in (-1.0, 1.0):
                b.box(sx + e * 2.2 - 0.3, sx + e * 2.2 + 0.3, sy - 1.0, sy + 1.0, sz + 2.0, sz + 4.6, "steel.plate", "spot_cheek")
            b.prism("y", sx, sy + 0.5, sz + 3.4, 1.9, 3.6, "steel.panel", 8, "spot_lamp", phase=ph)
            b.prism("y", sx, sy + 2.45, sz + 3.4, 2.1, 0.5, "steel.dark", 8, "spot_rim", phase=ph)
            b.prism("y", sx, sy + 2.8, sz + 3.4, 1.5, 0.4, "amber.light", 8, "spot_face", phase=ph)
        # The prongs.
        w, z0, z1, yt, yp = d["pw"], d["pz0"], d["pz1"], d["ptaper"], d["ptip"]
        hh = z1 - z0
        zs0, zs1 = z0 + hh * 0.12, z1 - hh * 0.22   # the shoe's end of the taper

        def crown(y):
            return z1 - max(0.0, y - yt) / (yp - yt) * (z1 - zs1)

        def half(y):
            return w / 2.0 - max(0.0, y - yt) / (yp - yt) * w * 0.1

        for s in (-1.0, 1.0):
            x = s * d["pcx"]
            if "proot" in d:   # its root deep in the turret, under the roof, rising to meet it at the roof's front edge
                root = [(d["proot"], rect(x, w, z0, z1 - 1.2)), (4.0, rect(x, w, z0, z1))]
            else:
                root = [(2.0, rect(x, w, z0, z1))]
            b.loft(root + [(yt, rect(x, w, z0, z1)), (yp, rect(x, w * 0.8, zs0, zs1))], "steel.panel", "prong")
            for y0, y1 in d.get("coils", ((11.5, 15.0), (17.5, 21.0))):
                b.box(x - w / 2.0 - 0.9, x + w / 2.0 + 0.9, y0, y1, z0 - 0.6, z1 + 0.6, "steel.dark", "prong_coil")
            b.box(x - w * 0.4 - 0.5, x + w * 0.4 + 0.5, yp - 0.6, yp + 1.6, zs0 - 0.5, zs1 + 0.5, "steel.dark", "prong_shoe")
            _core(b, x, yp + 1.6, (zs0 + zs1) / 2.0, d["core"], "prong")
            ya, yb = d.get("band0", yt + 1.0), yp - 1.5
            runs = [ya] + ([yt] if ya < yt < yb else []) + [yb]   # a station where the crown starts to fall
            zm = (z0 + z1) / 2.0

            def f(y):
                return (y - ya) / (yb - ya)

            b.loft([(y, rect(x, w * (0.66 - 0.11 * f(y)), crown(y) - 0.15, crown(y) + 0.25)) for y in runs], "livery.livery2", "prong_band")
            b.loft([(y, rect(x - s * (half(y) + 0.2), 0.7, zm - 0.8 - 0.1 * f(y), zm + 0.8 - 0.1 * f(y))) for y in runs], FIELD, "prong_strip")
            if d.get("cheeks", True):
                cw = d.get("cw", 5.0)
                xc = s * (d["pcx"] + w / 2.0 + cw / 2.0)
                st = [(2.0, rect(xc, cw, 34.0, d["z_front"] - 0.5)), (9.0, rect(xc, cw, 36.0, z1 - 0.8)), (14.0, rect(xc, cw - 1.0, z0 + 0.2, z1 - 4.0))]
                if d.get("blend"):   # its back ramped down into the turret's chamfered corner, a little under it
                    yr = 2.0 - d["blend"]
                    _, wr, zr, cr = _lerp_row(rows, yr)
                    xl, xr = xc - cw / 2.0, xc + cw / 2.0

                    def under(xx):
                        return zr - max(0.0, abs(xx) - (wr / 2.0 - cr)) - 0.3

                    st = [(yr, [(xl, 34.0), (xr, 34.0), (xr, under(xr)), (xl, under(xl))])] + st
                b.loft(st, "steel.panel", "mantlet_cheek")
        gap = d["pcx"] - w / 2.0
        b.box(-gap, gap, 10.6, 11.3, z0, z0 + hh * 0.6, "bore.dark", "throat")
        if d.get("focus"):   # the field's focus on the turret's face between the prongs: an armoured housing standing four out of
            # the face, its top raked forward under two dark ribs, a lit slot in a dark frame on its face
            fw, yf = 2.0 * gap - 3.0, 15.0
            zf0, zf1, rake = z0 + 0.8, z0 + hh * 0.66, 2.4
            b.loft([(10.8, rect(0.0, fw, zf0, zf1)), (yf, rect(0.0, fw, zf0, zf1 - rake))], "steel.plate", "focus")
            for t in (0.3, 0.65):
                yr, zt = 10.8 + (yf - 10.8) * t, zf1 - rake * t
                b.box(-fw / 2.0 - 0.2, fw / 2.0 + 0.2, yr - 0.45, yr + 0.45, zt - 1.2, zt + 0.35, "steel.dark", "focus_rib")
            zc = (zf0 + zf1 - rake) / 2.0
            b.box(-fw / 2.0 + 0.9, fw / 2.0 - 0.9, yf - 0.15, yf + 0.15, zc - 1.6, zc + 1.6, "steel.dark", "focus_frame")
            b.box(-fw / 2.0 + 1.5, fw / 2.0 - 1.5, yf, yf + 0.3, zc - 0.5, zc + 0.5, FIELD, "focus_slot")
        if d.get("yoke", True):
            span = 2.0 * (d["pcx"] + w / 2.0) + 1.0
            y0, y1 = d.get("yoke_y", (7.0, 12.5))
            lo, hi0, hi1 = d.get("yoke_z", (-0.4, 1.6, 1.0))
            b.loft([(y0, rect(0.0, span, z1 + lo, z1 + hi0)), (y1, rect(0.0, span, z1 + lo, z1 + hi1))], "steel.plate", "prong_yoke")


def mnlook_rhino_p(b):
    """The prongs bigger: half as thick again, their shoes over the slit."""
    _pronged_rhino(b, _PRONGS["p"])


mnlook_rhino_p.maker = MN


def mnlook_rhino_q(b):
    """The prongs bigger still: their shoes over the glacis' foot, the turret near the hull's width."""
    _pronged_rhino(b, _PRONGS["q"])


mnlook_rhino_q.maker = MN


## Round seven (29 November), on Ryan's read of round six: "I don't hate Q, but I would say for
## both that you should keep the sides of the turret square with the treads and not grow it
## horizontally to fit the expanded prongs, instead pushing them towards the center."
##
## So the turret's width is the treads' and not the prongs' (_PRONGS' "p2" and "q2"): its sides
## stand over the middle of each tread, as round five's did, and run straight from bustle to
## face; both sizes of prong are set in toward the centre to fit it, the gap between them
## narrower, and the cheeks outboard of their roots are gone, the turret's corners doing their work.
##
## And, the same day, of the Drone's bay: "Instead of bay doors for the drone, it looks like we
## should have room to do sliding halves instead, which is more Minerva. Even cooler would be if
## the eventual launch animation would have the launch platform rise up from within the bay for
## the drone to take off from, and sink back in once it docks." So the turret's roof runs level
## over its bustle, the bay's two lids are two halves that slide apart across it on rails, and
## the Drone stands on a platform on a lift (_lift_bay), drawn shut, open and raised.

def mnlook_rhino_r(b):
    """P's prongs on the turret kept square with the treads, set in toward the centre."""
    _pronged_rhino(b, _PRONGS["p2"])


mnlook_rhino_r.maker = MN


def mnlook_rhino_s(b):
    """Q's prongs on the turret kept square with the treads, set in toward the centre."""
    _pronged_rhino(b, _PRONGS["q2"])


mnlook_rhino_s.maker = MN


def mnlook_rhino_s_shut(b):
    """Q's prongs set in, the bay shut: the two halves met over the Drone."""
    _pronged_rhino(b, _PRONGS["q2"], bay="shut")


mnlook_rhino_s_shut.maker = MN


def mnlook_rhino_s_up(b):
    """Q's prongs set in, the platform raised to the roof, the Drone clear to take off."""
    _pronged_rhino(b, _PRONGS["q2"], bay="raised")


mnlook_rhino_s_up.maker = MN


## Round eight (29 November), on Ryan's questions of round seven: "Does the turret actually
## rotate? Can the sliding doors slide INTO the body, so that they're slightly inset when closed
## instead of outset? And not in livery colours. Can the livery stripes on the outer treads be
## raised armour panels like on the guns? How would the turret look with its top face made
## level, or at least not so much of a rise to the prongs?"
##
## It rotates: the turret stands on a joint at its ring and the game's view turns such a joint
## onto a target before a spend, so the sheet shoots it turned (look_shot's pose). The bay's two
## halves are pocket doors, plain steel, a little under the roof when shut and gone into the
## turret's body when open (_lift_bay's `pocket`). The treads' skirts are all steel, with the
## livery on raised panels as the casemates wear theirs (_brute_base's `panels`). And the turret's
## top is drawn level with the prongs' tops, and with a low rise to them (_PRONGS' "q3", "q4",
## and "p3" for P's prongs), the yoke across their roots gone into the roof.

def mnlook_rhino_t(b):
    """Q's prongs, the turret's top level with theirs."""
    _pronged_rhino(b, _PRONGS["q3"])


mnlook_rhino_t.maker = MN


def mnlook_rhino_u(b):
    """Q's prongs, the turret's top a low rise under theirs."""
    _pronged_rhino(b, _PRONGS["q4"])


mnlook_rhino_u.maker = MN


def mnlook_rhino_v(b):
    """P's prongs, the turret's top level with theirs."""
    _pronged_rhino(b, _PRONGS["p3"])


mnlook_rhino_v.maker = MN


def mnlook_rhino_t_shut(b):
    """Q's prongs, top level, the bay shut: the two halves met a little under the roof."""
    _pronged_rhino(b, _PRONGS["q3"], bay="shut")


mnlook_rhino_t_shut.maker = MN


def mnlook_rhino_t_up(b):
    """Q's prongs, top level, the platform raised to the roof."""
    _pronged_rhino(b, _PRONGS["q3"], bay="raised")


mnlook_rhino_t_up.maker = MN


## Round nine (29 November), on Ryan's read of round eight: "Top level for sure. Can I see both
## with their prongs pushed farther apart? And with the root blocks back on?"
##
## So the turret's top is level with the prongs' tops (settled), and for both sizes the prongs are
## pushed apart and the root blocks (round six's cheeks, standing outboard of each prong's root)
## are back on, their outer faces flush with the turret's sides (a tenth inside, so the two faces
## never fight), so the turret stays square with the treads (his of round six). Within that width
## the blocks and the spacing share one room: the prongs go as far apart as the blocks leave them,
## their centres 14.4 out, the gap 14.8 between Q's (round eight's 11, round six's 15) and 16.8
## between P's (round eight's 12), Q's blocks 4 across and P's 5.

_PRONGS["q5"] = dict(_PRONGS["q3"], pcx=14.4, cheeks=True, cw=4.0)
_PRONGS["p5"] = dict(_PRONGS["p3"], pcx=14.4, cheeks=True, cw=5.0)


def mnlook_rhino_w(b):
    """Q's prongs on the level top, pushed apart, the root blocks back on and flush with the turret's sides."""
    _pronged_rhino(b, _PRONGS["q5"])


mnlook_rhino_w.maker = MN


def mnlook_rhino_x(b):
    """P's prongs on the level top, pushed apart, the root blocks back on and flush with the turret's sides."""
    _pronged_rhino(b, _PRONGS["p5"])


mnlook_rhino_x.maker = MN


## Round ten (29 November), on Ryan's read of round nine: "Ok I think they need to be pulled into
## the turret more, so they're stubbier and the detailing starts closer to the root. And bring back
## that piece that was in between them at the top. And try to blend the back of the root blocks in
## a bit."
##
## So both sizes of prong are pulled back into the turret, their roots buried under the roof and
## their tips eight and a half (Q) and seven (P) nearer, stubbier for it; their windings start at
## the yoke, the livery band and the lit strip right after them, and the taper starts sooner. The
## yoke, the piece across their roots between them at the top (rounds six and seven), is back,
## its top 0.4 over the level roof as it stood 0.4 over those turrets' faces, deep enough that it
## bridges the top of the gap. And each root block's back ramps down into the turret's chamfered
## corner over nine units, sinking under it, where it had stood up off the roof.

_STUB = dict(proot=-2.0, coils=((9.0, 12.0), (13.5, 16.5)), band0=17.5, yoke=True, yoke_y=(3.0, 8.5), yoke_z=(-2.6, 0.4, -0.2), blend=9.0)
_PRONGS["q6"] = dict(_PRONGS["q5"], ptaper=22.5, ptip=33.0, **_STUB)
_PRONGS["p6"] = dict(_PRONGS["p5"], ptaper=21.0, ptip=31.0, **_STUB)


def mnlook_rhino_y(b):
    """Q's prongs pulled into the turret, stubbier, the yoke back, the root blocks blended in."""
    _pronged_rhino(b, _PRONGS["q6"])


mnlook_rhino_y.maker = MN


def mnlook_rhino_z(b):
    """P's prongs pulled into the turret, stubbier, the yoke back, the root blocks blended in."""
    _pronged_rhino(b, _PRONGS["p6"])


mnlook_rhino_z.maker = MN


## Round eleven (29 November), on Ryan's correction of round ten: "Oh, sorry that's not what I meant
## by stubbier. I meant literally don't change their shapes from round nine, just pull them in a
## bit so the detailing overlaps and blends in with the turret core."
##
## So round ten's shortening is set aside (its prongs were cut down and their detailing crowded;
## it still rebuilds as drawn) and round nine's prongs, their shapes untouched, slide four back
## into the turret: their first winding (7.5 to 11) now sits on the nose's slope, half sunk in it,
## ending at the turret's face, the second just past the face, the band, the strip, the taper and
## the shoe four nearer with them. Their roots are buried under the roof, rising to meet it at its
## front edge, so no top lies in the roof's plane; the part that shows is round nine's. Round ten's
## yoke stands behind the first winding, overlapping it by one as in rounds six and seven, and its
## root blocks' backs stay blended. Much deeper and the yoke sinks into the roof.

_PULL = dict(proot=-2.0, coils=((7.5, 11.0), (13.5, 17.0)), yoke=True, yoke_y=(3.0, 8.5), yoke_z=(-2.6, 0.4, -0.2), blend=9.0)
_PRONGS["q7"] = dict(_PRONGS["q5"], ptaper=22.0, ptip=37.5, **_PULL)
_PRONGS["p7"] = dict(_PRONGS["p5"], ptaper=20.0, ptip=34.0, **_PULL)


def mnlook_rhino_q11(b):
    """Round nine's Q prongs, unchanged in shape, pulled four into the turret; the yoke back, the root blocks blended."""
    _pronged_rhino(b, _PRONGS["q7"])


mnlook_rhino_q11.maker = MN


def mnlook_rhino_p11(b):
    """Round nine's P prongs, unchanged in shape, pulled four into the turret; the yoke back, the root blocks blended."""
    _pronged_rhino(b, _PRONGS["p7"])


mnlook_rhino_p11.maker = MN


## Round twelve (29 November), on Ryan's read of round eleven: "Ok actually go back to the round 8
## turret shape, but pull them in, a bit further than you just did."
##
## So the turret is round eight's again, its front corners its own chamfers with no root blocks and
## no yoke across the prongs' roots (round eight had neither; this deep, the yoke would lie back on
## the roof behind the windings), and the prongs, their shapes round eight's and nine's, slide seven
## back into it where round eleven's slid four: the first winding (4.5 to 8) starts just ahead of
## the roof's front edge and sits on the nose's slope, the second (10.5 to 14) crosses the
## turret's face, the band, the strip, the taper and the shoe seven nearer (Q's tips at 34.5, P's
## at 31), their roots buried under the roof. Whether the prongs keep round nine's spacing was not
## said, so each size is drawn both ways: set in as round eight had them, and apart as round nine.

_IN = dict(proot=-5.0, coils=((4.5, 8.0), (10.5, 14.0)))
_PRONGS["q8"] = dict(_PRONGS["q3"], ptaper=19.0, ptip=34.5, **_IN)
_PRONGS["p8"] = dict(_PRONGS["p3"], ptaper=17.0, ptip=31.0, **_IN)
_PRONGS["q8w"] = dict(_PRONGS["q8"], pcx=14.4)
_PRONGS["p8w"] = dict(_PRONGS["p8"], pcx=14.4)


def mnlook_rhino_q12(b):
    """Round eight's turret, Q's prongs set in as round eight had them, pulled seven into the turret."""
    _pronged_rhino(b, _PRONGS["q8"])


mnlook_rhino_q12.maker = MN


def mnlook_rhino_q12w(b):
    """Round eight's turret, Q's prongs apart as round nine had them, pulled seven into the turret."""
    _pronged_rhino(b, _PRONGS["q8w"])


mnlook_rhino_q12w.maker = MN


def mnlook_rhino_p12(b):
    """Round eight's turret, P's prongs set in as round eight had them, pulled seven into the turret."""
    _pronged_rhino(b, _PRONGS["p8"])


mnlook_rhino_p12.maker = MN


def mnlook_rhino_p12w(b):
    """Round eight's turret, P's prongs apart as round nine had them, pulled seven into the turret."""
    _pronged_rhino(b, _PRONGS["p8w"])


mnlook_rhino_p12w.maker = MN


## Round thirteen (29 November), on Ryan's pick of round twelve: "Ok I like Q, set in, pulled in,
## but let's pull in 9 instead. I think it needs a little something on the turret face between the
## prongs, a bit of detail or geometry or something. And if there's any way for the drone bay to
## not go all the way to the back chamfer, just a little bit of space so it doesn't look like it's
## falling into nothing from the 3/4 angle?"
##
## So Q's prongs, set in as round eight had them, slide nine into the turret: the first winding
## (2.5 to 6) crosses the roof's front edge, the second (8.5 to 12) the turret's face, the tips at
## 32.5. On the face between them stands the field's focus, an armoured housing four out of the face
## with its top raked forward under two dark ribs, a lit slot in a dark frame on its face. And the bay comes forward two and a half (its
## middle at -19.5), so three of level roof lie between its back edge and the back chamfer; the
## hatch comes forward with it, a little smaller, and the prongs' buried roots stop short of it.

_PRONGS["q9"] = dict(_PRONGS["q3"], ptaper=17.0, ptip=32.5, proot=-5.0, coils=((2.5, 6.0), (8.5, 12.0)), focus=True, bay_cy=-19.5, hatch=(-1.5, 4.0))


def mnlook_rhino_q13(b):
    """Q's prongs set in, pulled nine into round eight's turret, the focus between them, the bay forward of the back chamfer."""
    _pronged_rhino(b, _PRONGS["q9"])


mnlook_rhino_q13.maker = MN


## Round fourteen (30 November), on Ryan's read of round thirteen: "Can you draw the prongs out a
## little bit more, and maybe add an raked antenna or something to add some more features to the
## top of the flat turret?"
##
## So the prongs, their shapes round eight's, come out one and a half where round thirteen pulled
## them nine in: seven and a half in, the first winding (4 to 7.5) seated at the roof's front edge,
## the second (10 to 13.5) across the turret's face, the tips at 34. And the flat top gains comms
## at its left rear corner, a tall whip raked back and a short one beside it on one dark mount,
## both splayed out a little, and a searchlight at its right front (the session's, for the riot
## vehicle in its roots: a pedestal, a bracket and a lamp looking forward), both riding the turret.
## The skirmish camera looks down from behind and to the right, so a whip raked back at the right
## rear pointed almost at it (a third of its length showed); at the left rear, splayed, about half
## shows there and all of it from the codex angle.

_PRONGS["q10"] = dict(_PRONGS["q9"], ptaper=18.5, ptip=34.0, coils=((4.0, 7.5), (10.0, 13.5)), antenna=True, antenna_side=-1.0, antenna_splay=10.0,
                      spotlight=True, spot_x=14.0)


def mnlook_rhino_q14(b):
    """Q's prongs set in, drawn out to seven and a half in, the focus between them, comms and a searchlight on the roof."""
    _pronged_rhino(b, _PRONGS["q10"])


mnlook_rhino_q14.maker = MN


## Round fifteen (30 November), on Ryan's read of round fourteen: "Move it back 1, and lengthen
## the actual barrel."
##
## So the prongs go back one, eight and a half into the turret, their windings a unit deeper (3 to
## 6.5 across the roof's front edge, 9 to 12.5 across the turret's face), and the barrel ahead of
## the windings is four longer: the taper starts at 21.5 and the tips reach 37, three past round
## fourteen's, the taper, the band, the strip and the shoe round eight's shape on the longer barrel.

_PRONGS["q11"] = dict(_PRONGS["q10"], ptaper=21.5, ptip=37.0, coils=((3.0, 6.5), (9.0, 12.5)))


def mnlook_rhino_q15(b):
    """Q's prongs set in, eight and a half into the turret, the barrel four longer; the focus, comms and searchlight as round fourteen."""
    _pronged_rhino(b, _PRONGS["q11"])


mnlook_rhino_q15.maker = MN


## Round sixteen (30 November), on Ryan's read of round fifteen: "Too long, shorten back a bit. The
## actual inset at 8.5 is good."
##
## So the prongs stay eight and a half into the turret, their windings where round fifteen put them,
## and the barrel ahead of the windings comes back halfway: two longer than round eight's shape
## where round fifteen's was four, the taper starting at 19.5 and the tips at 35.

_PRONGS["q12"] = dict(_PRONGS["q11"], ptaper=19.5, ptip=35.0)


def mnlook_rhino_q16(b):
    """Q's prongs set in, eight and a half into the turret, the barrel two longer; the focus, comms and searchlight as round fourteen."""
    _pronged_rhino(b, _PRONGS["q12"])


mnlook_rhino_q16.maker = MN


LOOKS = ["mnlook_rhino_a", "mnlook_rhino_b", "mnlook_rhino_c", "mnlook_rhino_drone", "mnlook_rhino_drone2_side",
         "mnlook_rhino_drone2_tandem", "mnlook_rhino_b_twin", "mnlook_rhino_a_tandem", "mnlook_rhino_b_tandem",
         "mnlook_rhino_c_tandem", "mnlook_rhino_d", "mnlook_rhino_e", "mnlook_rhino_f", "mnlook_rhino_drone_brick",
         "mnlook_rhino_drone_shield", "mnlook_rhino_drone_drum", "mnlook_rhino_g", "mnlook_rhino_h", "mnlook_rhino_i",
         "mnlook_rhino_drone_wasp", "mnlook_rhino_drone_kite", "mnlook_rhino_drone_boom", "mnlook_rhino_j", "mnlook_rhino_k", "mnlook_rhino_l",
         "mnlook_rhino_l2", "mnlook_rhino_m", "mnlook_rhino_n", "mnlook_rhino_o", "mnlook_rhino_p", "mnlook_rhino_q",
         "mnlook_rhino_r", "mnlook_rhino_s", "mnlook_rhino_s_shut", "mnlook_rhino_s_up",
         "mnlook_rhino_t", "mnlook_rhino_u", "mnlook_rhino_v", "mnlook_rhino_t_shut", "mnlook_rhino_t_up", "mnlook_rhino_w", "mnlook_rhino_x",
         "mnlook_rhino_y", "mnlook_rhino_z", "mnlook_rhino_q11", "mnlook_rhino_p11",
         "mnlook_rhino_q12", "mnlook_rhino_q12w", "mnlook_rhino_p12", "mnlook_rhino_p12w",
         "mnlook_rhino_q13", "mnlook_rhino_q14", "mnlook_rhino_q15", "mnlook_rhino_q16"]

_VIEWS = ["codex", "above", "skirmish", ("from the side", 90, 8)]
SHEET = {
    "title": "The White Rhino, three half-tracks and its Drone, 27 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino.png",
    "cell": (320, 320),
    "rows": [
        {"model": "mnlook_rhino_a", "label": "A, long head", "views": _VIEWS},
        {"model": "mnlook_rhino_b", "label": "B, shoulder", "views": _VIEWS},
        {"model": "mnlook_rhino_c", "label": "C, low ram", "views": _VIEWS},
        {"model": "mnlook_rhino_drone", "label": "Drone, enlarged", "views": ["codex", ("side", 90, 8), ("front", 0, 12), "above"]},
    ],
}


_DRONE_VIEWS = ["codex", ("side", 90, 8), ("front", 0, 12), "above"]
SHEET2 = {
    "title": "The White Rhino's Drone with twinned fans, 27 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino2.png",
    "cell": (320, 320),
    "rows": [
        {"model": "mnlook_rhino_drone", "label": "One fan (the first sheet)", "views": _DRONE_VIEWS},
        {"model": "mnlook_rhino_drone2_side", "label": "Twinned, side by side", "views": _DRONE_VIEWS},
        {"model": "mnlook_rhino_drone2_tandem", "label": "Twinned, in tandem", "views": _DRONE_VIEWS},
        {"model": "mnlook_rhino_b_twin", "label": "B with the side-by-side twin", "views": ["codex", "above", "skirmish", ("from the side", 90, 8)]},
    ],
}


_LOOK_VIEWS = ["codex", "above", "skirmish", ("from the side", 90, 8)]
SHEET3 = {
    "title": "The White Rhino with the tandem Askari-class Enforcement Drone, 27 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino3.png",
    "cell": (320, 320),
    "rows": [
        {"model": "mnlook_rhino_drone2_tandem", "label": "The Enforcer, tandem, enlarged", "views": _DRONE_VIEWS},
        {"model": "mnlook_rhino_a_tandem", "label": "A, long head", "views": _LOOK_VIEWS},
        {"model": "mnlook_rhino_b_tandem", "label": "B, shoulder", "views": _LOOK_VIEWS},
        {"model": "mnlook_rhino_c_tandem", "label": "C, low ram", "views": _LOOK_VIEWS},
    ],
}



_HULL_VIEWS = ["codex", "above", "skirmish", ("from the side", 90, 8), "rear"]
SHEET4 = {
    "title": "The White Rhino, round two: three hulls built round the emitter, three docks, three Enforcers, 28 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino4.png",
    "cell": (320, 320),
    "rows": [
        {"model": "mnlook_rhino_d", "label": "D, the yoke (bay, brick)", "views": _HULL_VIEWS},
        {"model": "mnlook_rhino_e", "label": "E, the turret (saddle, drum)", "views": _HULL_VIEWS},
        {"model": "mnlook_rhino_f", "label": "F, the plates (trench, shield)", "views": _HULL_VIEWS},
        {"model": "mnlook_rhino_drone_brick", "label": "Enforcer, the brick", "views": _DRONE_VIEWS + ["skirmish"]},
        {"model": "mnlook_rhino_drone_shield", "label": "Enforcer, the shield", "views": _DRONE_VIEWS + ["skirmish"]},
        {"model": "mnlook_rhino_drone_drum", "label": "Enforcer, the drum", "views": _DRONE_VIEWS + ["skirmish"]},
    ],
}


_BRUTE_VIEWS = ["codex", ("head on", 0, 12), "above", "skirmish", ("from the side", 90, 8), "rear"]
_TWIN_VIEWS = ["codex", ("side", 90, 8), ("front", 0, 12), "above", "skirmish"]
SHEET5 = {
    "title": "The White Rhino, round three: F as a brute three ways, and the Enforcer twinned, 28 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino5.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_g", "label": "G, the back (kite; the boss)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_h", "label": "H, the wedge (wasp)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_i", "label": "I, the shoulders (twin-boom)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_drone_wasp", "label": "Enforcer, the wasp", "views": _TWIN_VIEWS, "cell": (360, 300)},
        {"model": "mnlook_rhino_drone_kite", "label": "Enforcer, the kite", "views": _TWIN_VIEWS, "cell": (360, 300)},
        {"model": "mnlook_rhino_drone_boom", "label": "Enforcer, the twin-boom", "views": _TWIN_VIEWS, "cell": (360, 300)},
    ],
}


SHEET6 = {
    "title": "The White Rhino, round four: no fins, three ways, on round three's front end; every vent Minervan, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino6.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_j", "label": "J, the hump (bay, kite)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_k", "label": "K, the crown (bore, twin-boom)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_l", "label": "L, the turret (bustle, wasp)", "views": _BRUTE_VIEWS},
    ],
}


SHEET7 = {
    "title": "The White Rhino, round five: L with K's bumper and flush hood vents, the third mount and the prongs tried, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino7.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_l2", "label": "L as picked", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_m", "label": "M, hood mount (fitted)", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_n", "label": "N, prongs, mount between", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_o", "label": "O, prongs, hood (bare)", "views": _BRUTE_VIEWS},
    ],
}


SHEET8 = {
    "title": "The White Rhino, round six: hood mount, twin-boom, the rear as wide as the front, the prongs and turret bigger two ways, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino8.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_p", "label": "P, bigger", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q", "label": "Q, bigger still", "views": _BRUTE_VIEWS},
    ],
}


SHEET9 = {
    "title": "The White Rhino, round seven: the turret square with the treads, the prongs set in; the bay's sliding halves and its lift, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino9.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_r", "label": "P's prongs, set in", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_s", "label": "Q's prongs, set in", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_s_shut", "label": "Bay shut", "views": ["above", "skirmish", "rear"]},
        {"model": "mnlook_rhino_s_up", "label": "Platform raised", "views": ["above", "skirmish", "rear"]},
    ],
}


_STATE_VIEWS = ["above", "skirmish", "rear"]
SHEET10 = {
    "title": "The White Rhino, round eight: the turret's top level, pocket doors, raised panels on the treads, the turret turned, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino10.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_t", "label": "Q, top level", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_u", "label": "Q, low rise", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_v", "label": "P, top level", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_t_shut", "label": "Bay shut", "views": _STATE_VIEWS},
        {"model": "mnlook_rhino_t_up", "label": "Platform raised", "views": _STATE_VIEWS},
        {"model": "mnlook_rhino_t", "label": "Turret turned 40", "views": [("codex angle", 45, 30, {"turret": 40}), ("from above", 180, 75, {"turret": 40}),
                                                                        ("skirmish angle", 155, 48, {"turret": 40})]},
    ],
}


SHEET11 = {
    "title": "The White Rhino, round nine: the top level, the prongs pushed apart, the root blocks back on, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino11.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_w", "label": "Q, apart, root blocks", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_x", "label": "P, apart, root blocks", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_t", "label": "Q as round eight", "views": [("head on", 0, 12), "above", "codex"]},
        {"model": "mnlook_rhino_v", "label": "P as round eight", "views": [("head on", 0, 12), "above", "codex"]},
    ],
}


_COMPARE = [("from the side", 90, 8), "codex", "rear"]
SHEET12 = {
    "title": "The White Rhino, round ten: the prongs pulled into the turret, the yoke back, the root blocks blended in, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino12.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_y", "label": "Q, stubbier", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_z", "label": "P, stubbier", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_w", "label": "Q as round nine", "views": _COMPARE},
        {"model": "mnlook_rhino_x", "label": "P as round nine", "views": _COMPARE},
    ],
}


_COMPARE9 = [("from the side", 90, 8), "codex", "above"]
SHEET13 = {
    "title": "The White Rhino, round eleven: round nine's prongs pulled into the turret, the yoke back, the root blocks blended in, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino13.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q11", "label": "Q, pulled in", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_p11", "label": "P, pulled in", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_w", "label": "Q as round nine", "views": _COMPARE9},
        {"model": "mnlook_rhino_x", "label": "P as round nine", "views": _COMPARE9},
    ],
}


SHEET14 = {
    "title": "The White Rhino, round twelve: round eight's turret, the prongs pulled seven into it, set in or apart, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino14.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q12", "label": "Q, set in, pulled in 7", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q12w", "label": "Q, apart, pulled in 7", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_p12", "label": "P, set in, pulled in 7", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_p12w", "label": "P, apart, pulled in 7", "views": _BRUTE_VIEWS},
    ],
}


SHEET15 = {
    "title": "The White Rhino, round thirteen: Q set in, pulled nine in, the focus between the prongs, the bay off the back chamfer, 29 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino15.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q13", "label": "Q, set in, pulled in 9", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q13", "label": "Close", "views": [("head on", 0, 12), "codex", "rear"], "cell": (520, 520)},
        {"model": "mnlook_rhino_q12", "label": "As round twelve", "views": [("head on", 0, 12), "codex", "rear"]},
    ],
}


SHEET16 = {
    "title": "The White Rhino, round fourteen: the prongs drawn out to seven and a half, a raked antenna and a searchlight on the roof, 30 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino16.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q14", "label": "Q, in 7.5, antenna, light", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q14", "label": "Close", "views": ["codex", "skirmish", "rear"], "cell": (520, 520)},
        {"model": "mnlook_rhino_q13", "label": "As round thirteen", "views": [("from the side", 90, 8), "codex", "skirmish"]},
    ],
}


SHEET17 = {
    "title": "The White Rhino, round fifteen: the prongs back one, the barrel four longer, 30 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino17.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q15", "label": "Q, in 8.5, barrel +4", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q15", "label": "Close", "views": ["codex", ("from the side", 90, 8), "skirmish"], "cell": (520, 520)},
        {"model": "mnlook_rhino_q14", "label": "As round fourteen", "views": [("from the side", 90, 8), "codex", "above"]},
    ],
}


SHEET18 = {
    "title": "The White Rhino, round sixteen: the inset at eight and a half, the barrel two longer, 30 November (look tests, not content)",
    "out": "docs/looks/minerva_white_rhino18.png",
    "cell": (300, 300),
    "rows": [
        {"model": "mnlook_rhino_q16", "label": "Q, in 8.5, barrel +2", "views": _BRUTE_VIEWS},
        {"model": "mnlook_rhino_q16", "label": "Close", "views": ["codex", ("from the side", 90, 8), "skirmish"], "cell": (520, 520)},
        {"model": "mnlook_rhino_q15", "label": "As round fifteen", "views": [("from the side", 90, 8), "codex", "above"]},
    ],
}
