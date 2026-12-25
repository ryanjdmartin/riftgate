"""Looks for a mount, 24 December (Ryan: "I'd like you to work on coming up with some new weapon
and equipment models. They need to work with the existing shapes and geometries. They don't need
to be limited to the existing content set. I'm particularly interested in equipment looks, so that
hardpoints don't necessarily need to look empty when a buff face is slotted, say."). Thirty: twelve
buffs, eight debuffs and ten weapons. Not content: mount_sheet.py beside this builds them, lays
them out under docs/looks/ and deletes them again.

A look borrows the fit every mount already declares for one of the four classes (LIKE: equipment
the dish's, a weapon the barrel's, the twin barrel's or the rack's), its scale and its sink, so no
machine changes for one. Where that fit names a round port's variant, the look wears its own port
form (FORMS, `<look>_port`): the same head on the port dish's mast, or a gun cut to the bore.

A session's leans, Ryan's to overrule. A gun is a length down the mount's line; equipment is a
squat body on it, so the two part by outline before any colour. A debuff turns something at the
foe (a lens, a mouth, a light, a pole, an aerial) and a buff stands to itself or opens to the sky.
A look's light is one mark on it, never violet, which is the enemy's. A fight looks down on a
machine from behind, so what makes a look is on its top or shows from its back. Equipment stands a
third larger than the dish whose fit it borrows (STAND): at the dish's own size it is a dozen
pixels in a fight on the phone. A broad one is cut at its top corners: the Polar Bear runs its
mounts in to seal itself, and what stands there keeps inside its shoulders (z + y + 1.4 |x| under
23 or so).

Built as the classes are (models_low.SHAPES): x right, y down the mount's line, z up, the socket at
the origin."""

import math

import bmesh
from mathutils import Matrix, Vector

from bl_low import rect
from models_low import _beam, _poly, _quad, _rings, _sq, _tube

STAND = 1.3                # equipment's size beside the dish's, on a mount that takes it whole
MIDDLE = (0.0, 5.5, 0.0)   # the middle of a head's depth: a tile is centred there, so a plate's seams fall at its edges


class Place:
    """The builder's calls under one placement, so a look is drawn once at the socket and stands as
    well, smaller and further out, on a port's mast. Tiles are mapped after the placement, so a
    small head keeps its metal's grain; `tile` is how much of the world one covers."""

    def __init__(self, b, m=None, tile=None):
        self.b, self.m = b, Matrix.Identity(4) if m is None else m
        self.k = self.m.to_scale().x
        self.tile = b.tile_world if tile is None else tile

    def turned(self, at=(0.0, 0.0, 0.0), k=1.0, pitch=0.0, yaw=0.0, roll=0.0):
        """The same calls moved to `at`, scaled by `k` and turned (degrees: pitch lifts the front,
        yaw swings it to the left, roll leans it to the right)."""
        turn = Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(pitch), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Y")
        return Place(self.b, self.m @ Matrix.Translation(at) @ turn @ Matrix.Scale(k, 4), self.tile)

    def at(self, p):
        return self.m @ Vector(p)

    def way(self, v):
        return (self.m.to_3x3() @ Vector(v)).normalized()

    def frame(self, centre=MIDDLE, tile=None):
        """The tiles' frame, a tile centred on `centre`: down the line, across it and up. `tile`,
        given, is one tile's size in the look's own units."""
        size = self.tile if tile is None else tile * self.k
        half = size / 2.0 / self.k
        return (self.at(Vector(centre) - Vector((half, half, half))), self.way((0, 1, 0)), self.way((1, 0, 0)), self.way((0, 0, 1)), (size, size))

    def loft(self, sections, material, label, cap=True, centre=MIDDLE, tile=None, local=None):
        return self.b.loft(sections, material, label, self.m if local is None else self.m @ local, cap, self.frame(centre, tile))

    def rings(self, rings, material, label, centre=MIDDLE):
        """A loft through rings of points in any plane."""
        return _rings(self.b, [[self.at(p) for p in ring] for ring in rings], material, label, self.frame(centre))

    def box(self, x0, x1, y0, y1, z0, z1, material, label, centre=MIDDLE, tile=None):
        s = rect((x0 + x1) / 2.0, x1 - x0, z0, z1)
        return self.loft([(y0, s), (y1, s)], material, label, centre=centre, tile=tile)

    def case(self, x0, x1, y0, y1, z0, z1, c, material, label):
        """A box with all four long corners cut by `c`."""
        s = [(x0 + c, z0), (x1 - c, z0), (x1, z0 + c), (x1, z1 - c), (x1 - c, z1), (x0 + c, z1), (x0, z1 - c), (x0, z0 + c)]
        return self.loft([(y0, s), (y1, s)], material, label)

    def spun(self, axis, at, profile, material, label, sides=8, phase=None, cap=True, centre=None, tile=None):
        """A turned part: (along, radius) pairs spun about an axis through `at`."""
        ph = math.pi / sides if phase is None else phase
        turn = {"y": Matrix.Identity(4), "x": Matrix.Rotation(-math.pi / 2, 4, "Z"), "z": Matrix.Rotation(math.pi / 2, 4, "X")}[axis]
        return self.loft([(a, _poly(r, sides, ph)) for a, r in profile], material, label, cap, at if centre is None else centre, tile, Matrix.Translation(at) @ turn)

    def prism(self, axis, at, r, length, material, label, sides=8, phase=None, tile=None):
        """A low-count cylinder centred on `at`."""
        return self.spun(axis, at, [(-length / 2.0, r), (length / 2.0, r)], material, label, sides, phase, tile=tile)

    def beam(self, p0, p1, w, h, material, label, taper=1.0):
        """A straight member from point to point, `w` across and `h` deep, its far end `taper` of that."""
        k = self.k
        return _beam(self.b, self.at(p0), self.at(p1), _sq(w * k, h * k), _sq(w * k * taper, h * k * taper), material, label)

    def tube(self, p0, p1, r_out, r_in, sides, material, label, floor=0.0):
        """A hollow cylinder open at `p1`; `floor`, given, is how deep a dark floor lies from `p0`."""
        k = self.k
        return _tube(self.b, self.at(p0), self.at(p1), r_out * k, r_in * k, sides, material, label, "bore.void", floor * k, floor=floor > 0.0)

    def rim(self, outer, inner, y0, y1, material, label, centre=MIDDLE):
        """The band between two outlines of as many points each, from `y0` to `y1` down the line."""
        bm = bmesh.new()
        o0, o1, i0, i1 = [[bm.verts.new(self.at((x, y, z))) for x, z in pts] for pts in (outer, inner) for y in (y0, y1)]
        for i in range(len(outer)):
            j = (i + 1) % len(outer)
            for quad in ([o0[i], o0[j], o1[j], o1[i]], [o1[i], o1[j], i1[j], i1[i]], [i1[i], i1[j], i0[j], i0[i]], [i0[i], i0[j], o0[j], o0[i]]):
                bm.faces.new(quad)
        return self.b._finish(bm, material, label, None, self.frame(centre))

    def ring(self, at, r_out, r_in, depth, material, label, sides=12, phase=None):
        """An open ring about the line, `depth` along it from `at`: a hole you see through."""
        ph = math.pi / sides if phase is None else phase
        outer, inner = ([(at[0] + x, at[2] + z) for x, z in _poly(r, sides, ph)] for r in (r_out, r_in))
        return self.rim(outer, inner, at[1], at[1] + depth, material, label, at)

    def disc(self, at, r, material, label, sides=12, phase=None):
        """A flat face square to the line, wearing one whole tile."""
        ph = math.pi / sides if phase is None else phase
        size = 2.0 * r * self.k
        corner = self.at((at[0] + r, at[1], at[2] - r))
        pts = [tuple(self.at((at[0] - x, at[1], at[2] + z))) for x, z in _poly(r, sides, ph)]
        return _quad(self.b, pts, material, label, (corner, self.way((0, 0, 1)), self.way((-1, 0, 0)), self.way((0, 1, 0)), (size, size)))

    def pane(self, x, y, z0, z1, material, label):
        """An upright pane facing down the line, `x` either side of it, wearing one whole tile."""
        pts = [self.at(p) for p in ((x, y, z0), (-x, y, z0), (-x, y, z1), (x, y, z1))]
        u, v = pts[1] - pts[0], pts[3] - pts[0]
        return _quad(self.b, [tuple(p) for p in pts], material, label, (pts[0], v.normalized(), u.normalized(), self.way((0, 1, 0)), (u.length, v.length)))

    def slab(self, w0, w1, y0, y1, z0, z1, material, label):
        """A bar across the mount, `w0` either side of the line at `z0` and `w1` at `z1`."""
        s = [(-w0, z0), (w0, z0), (w1, z1), (-w1, z1)]
        return self.loft([(y0, s), (y1, s)], material, label)

    def hazard(self, x0, x1, y0, y1, z0, z1, label, cut=(0.0, 0.0)):
        """A bar across the mount in hazard stripes from edge to edge, its ends drawn in by `cut` at `z0` and at `z1`."""
        tile = (z1 - z0) / 0.3125   # the stripes take 5/16 of their tile, from 11/32 up it
        s = [(x0 + cut[0], z0), (x1 - cut[0], z0), (x1 - cut[1], z1), (x0 + cut[1], z1)]
        f = (self.at((x0, y0 - 0.34375 * tile, z0 - 0.34375 * tile)), self.way((0, 0, 1)), self.way((1, 0, 0)), self.way((0, 1, 0)), (tile * self.k, tile * self.k))
        return self.b.loft([(y0, s), (y1, s)], "steel.stripe", label, self.m, True, f)


# ---------------------------------------------------------------- buffs: a body of its own on the mount

def coil(h):
    """Rings stacked on a lit core."""
    h.box(-2.4, 2.4, 0.0, 3.4, -2.4, 2.4, "steel.dark", "coil_arm")
    h.prism("z", (0.0, 5.8, -0.25), 4.0, 10.5, "amber.corona", "coil_core", 10)
    for z, r in ((-5.6, 5.8), (-2.0, 5.5), (1.6, 5.2), (5.2, 4.9)):
        h.prism("z", (0.0, 5.8, z), r, 1.5, "steel.dark", "coil_ring", 10)
    h.spun("z", (0.0, 5.8, 0.0), [(5.9, 3.6), (6.7, 2.8), (7.3, 1.0)], "livery.livery", "coil_cap")


def bottles(h):
    """Two pressure bottles strapped side by side, a hose off each valve."""
    h.box(-4.2, 4.2, 0.0, 3.1, -4.4, 3.4, "steel.dark", "bottle_back")
    for x in (-3.4, 3.4):
        h.spun("z", (x, 5.9, 0.0), [(-7.1, 1.9), (-6.0, 3.2), (2.9, 3.2), (4.5, 1.5)], "livery.livery", "bottle")
        h.prism("z", (x, 5.9, 5.0), 1.1, 1.6, "steel.dark", "bottle_neck", 6)
        h.prism("z", (x, 5.9, 6.4), 2.0, 1.4, "steel.plate", "bottle_valve", 6)
        h.beam((x, 5.6, 5.0), (x * 0.45, 2.4, 2.6), 1.2, 1.2, "steel.dark", "bottle_hose")
    h.case(-6.9, 6.9, 2.6, 9.3, -2.6, -1.0, 0.1, "steel.plate", "bottle_strap")


def hive(h):
    """A honeycomb of seven cells stood open to the sky at uneven heights, three of them lit."""
    h.box(-2.0, 2.0, 0.0, 6.0, -5.4, -2.0, "steel.dark", "hive_arm")
    t = h.turned(at=(0.0, 6.4, -1.0), pitch=74.0)
    cells = [(0.0, 0.0, 5.8, True)]
    for i, (y, lit) in enumerate(((4.2, False), (5.2, True), (3.6, False), (4.8, False), (4.0, True), (5.4, False))):
        a = math.pi / 2 + i * math.pi / 3
        cells.append((3.6 * math.cos(a), 3.6 * math.sin(a), y, lit))
    for x, z, y, lit in cells:
        t.spun("y", (x, 0.0, z), [(-4.4, 1.5), (-3.2, 2.05), (y, 2.05)], "steel.plate", "hive_cell", 6, phase=0.0, centre=(x, 0.0, z))
        t.ring((x, y - 0.05, z), 2.05, 1.5, 0.7, "steel.dark", "hive_wall", 6, phase=0.0)
        t.disc((x, y + 0.12, z), 1.5, "amber.corona" if lit else "bore.void", "hive_light" if lit else "hive_hole", 6, phase=0.0)


def door(h):
    """A blast door on a ram: two leaves meeting in a stepped seam between hazard bars."""
    h.prism("y", (0.0, 1.5, 0.0), 3.0, 3.0, "steel.dark", "door_ram")
    h.prism("y", (0.0, 3.5, 0.0), 2.0, 2.2, "steel.plate", "door_rod")
    h.box(-6.0, 6.0, 3.6, 5.4, -1.7, 1.7, "steel.dark", "door_beam")
    h.box(-6.6, 6.6, 5.2, 7.2, -4.8, 4.8, "bore.void", "door_gap")
    for x0, x1, z0, z1 in ((0.5, 7.0, 0.4, 4.8), (2.6, 7.0, -4.8, 0.4), (-7.0, 1.7, -4.8, -0.4), (-7.0, -0.4, -0.4, 4.8)):
        h.box(x0, x1, 5.2, 8.2, z0, z1, "steel.plate", "door_leaf")
    for z0, z1, cut in ((4.8, 7.2, (0.0, 2.0)), (-7.2, -4.8, (2.0, 0.0))):
        h.hazard(-7.0, 7.0, 4.8, 8.4, z0, z1, "door_bar", cut)


def jack(h):
    """A hydraulic pit prop stood between two pads."""
    h.box(-2.4, 2.4, 0.0, 3.0, -4.6, -0.6, "steel.dark", "jack_arm")
    for z0, z1, label in ((-7.2, -5.4, "jack_foot"), (5.4, 7.2, "jack_head")):
        h.box(-5.2, 5.2, 0.6, 8.6, z0, z1, "steel.plate", label, centre=(0.0, 4.6, (z0 + z1) / 2.0))
    h.prism("z", (0.0, 4.6, -2.5), 3.4, 6.0, "steel.panel", "jack_ram")
    h.prism("z", (0.0, 4.6, 0.9), 4.0, 2.0, "steel.stripe", "jack_collar")
    h.prism("z", (0.0, 4.6, 3.6), 2.1, 4.2, "steel.dark", "jack_rod")
    for s in (-1.0, 1.0):
        h.beam((s * 4.6, 4.6, -5.6), (s * 3.0, 4.6, -0.4), 1.4, 2.4, "steel.dark", "jack_stay")


def halo(h):
    """An open ring on an arm, lit inside its rim, a lamp in the socket behind it."""
    h.spun("y", (0.0, 0.0, 0.0), [(0.0, 2.8), (1.6, 2.8), (2.6, 2.0)], "steel.dark", "halo_foot")
    h.disc((0.0, 2.75, 0.0), 1.7, "amber.corona", "halo_lamp", 8)
    h.beam((0.0, 0.9, -1.4), (0.0, 7.8, -5.6), 2.4, 1.8, "steel.dark", "halo_arm")
    t = h.turned(at=(0.0, 6.2, 0.2), pitch=20.0)
    t.ring((0.0, -1.2, 0.0), 6.9, 5.5, 2.4, "steel.plate", "halo_ring")
    t.ring((0.0, -0.75, 0.0), 5.55, 4.5, 1.5, "amber.corona", "halo_light")
    for i in range(4):
        t.turned(roll=45.0 + i * 90.0).box(-1.5, 1.5, -1.7, 1.7, 4.9, 7.4, "steel.dark", "halo_node")


def fins(h):
    """A radiator: four upright plates, the heat showing between them."""
    h.box(-3.0, 3.0, 0.0, 2.0, -3.0, 3.0, "steel.dark", "fin_arm")
    h.box(-5.6, 5.6, 1.6, 7.2, -5.2, 5.2, "amber.glow", "fin_core")
    for x in (-5.85, -1.95, 1.95, 5.85):
        h.box(x - 0.75, x + 0.75, 1.0, 8.4, -5.4, 5.4, "steel.plate", "fin", centre=(x, 4.7, 0.0))
    for z0, z1, w0, w1 in ((-7.2, -5.0, 5.2, 6.4), (5.0, 7.2, 6.4, 5.2)):
        h.slab(w0, w1, 1.4, 7.6, z0, z1, "steel.dark", "fin_header")


def shells(h):
    """Three big rounds stood in a caddy."""
    h.box(-2.6, 2.6, 0.0, 3.4, -4.0, 1.0, "steel.dark", "shell_arm")
    h.box(-7.2, 7.2, 3.0, 9.0, -7.2, -1.4, "steel.panel", "shell_caddy")
    h.hazard(-7.4, 7.4, 2.8, 9.2, -3.2, -0.8, "shell_band")
    for x in (-4.7, 0.0, 4.7):
        h.prism("z", (x, 6.0, 0.6), 2.1, 4.8, "steel.plate", "shell_case")
        h.spun("z", (x, 6.0, 0.0), [(3.0, 2.1), (5.2, 1.6), (7.3, 0.4)], "livery.livery", "shell_nose")


def drone(h):
    """A small drone sat on its pad, four guarded rotors and one eye."""
    h.box(-2.0, 2.0, 0.0, 9.6, -5.8, -4.2, "steel.dark", "drone_pad")
    h.box(-2.0, 2.0, 0.0, 2.0, -5.8, 1.0, "steel.dark", "drone_arm")
    h.box(-3.6, 3.6, 3.0, 9.0, -4.4, -3.4, "steel.stripe", "drone_deck", centre=(0.0, 6.0, -3.4))
    h.spun("y", (0.0, 6.0, -0.4), [(-4.0, 1.6), (-2.6, 2.7), (2.6, 2.7), (4.0, 1.9)], "livery.livery", "drone_body")
    h.disc((0.0, 10.12, -0.4), 1.7, "glass.glass", "drone_eye", 8)
    for x in (-5.0, 5.0):
        for y in (2.7, 9.3):
            h.beam((x * 0.32, 6.0 + (y - 6.0) * 0.36, 0.0), (x, y, 1.6), 1.3, 1.3, "steel.dark", "drone_spar")
            r = h.turned(at=(x, y, 1.6), pitch=90.0)
            r.ring((0.0, -0.9, 0.0), 2.5, 1.8, 1.8, "steel.plate", "drone_guard", 8)
            r.prism("y", (0.0, 0.0, 0.0), 1.85, 0.5, "bore.void", "drone_rotor")
            r.prism("y", (0.0, 0.2, 0.0), 0.7, 1.4, "steel.plate", "drone_hub", 6)


def censer(h):
    """A caged lantern hung from a crook, embers in it."""
    for p0, p1, d in (((0.0, 1.2, 0.0), (0.0, 1.9, 5.4), 2.2), ((0.0, 1.4, 5.2), (0.0, 4.2, 6.9), 1.6), ((0.0, 3.8, 6.8), (0.0, 7.2, 6.4), 1.6)):
        h.beam(p0, p1, 1.5, d, "steel.dark", "censer_crook")
    c = (0.0, 6.4, 0.0)
    h.spun("z", c, [(-7.2, 0.5), (-5.4, 2.0), (-3.6, 4.0), (-2.7, 4.2)], "steel.plate", "censer_bowl", 6)
    h.prism("z", (0.0, 6.4, 0.1), 3.4, 5.6, "amber.glow", "censer_ember", 6, tile=9.0)
    for x, y in _poly(3.7, 6, math.pi / 6):
        h.beam((x, 6.4 + y, -2.9), (x, 6.4 + y, 2.8), 1.0, 1.0, "steel.dark", "censer_bar")
    h.spun("z", c, [(2.6, 4.5), (3.4, 4.5), (5.6, 1.4)], "steel.plate", "censer_roof", 6)


def panels(h):
    """Three leaves of glass cells opened to the sky over the mount."""
    h.box(-1.8, 1.8, 0.0, 6.6, -1.8, 1.8, "steel.dark", "panel_arm")
    t = h.turned(at=(0.0, 6.7, 2.4), pitch=58.0)
    t.box(-3.4, 3.4, -1.9, -0.6, -2.0, 2.0, "steel.dark", "panel_spine")
    leaves = [(t, 3.0, 6.4)] + [(t.turned(at=(s * 5.2, -1.3, 0.0), yaw=-s * 34.0), 2.4, 5.2) for s in (-1.0, 1.0)]
    for p, w, up in leaves:
        p.box(-w, w, -0.8, 0.6, -up, up, "steel.plate", "panel_leaf")
        cell = (2.0 * up - 0.8) / 3.0
        for j in range(3):
            z = -up + 0.65 + j * cell
            p.pane(w - 0.65, 0.8, z, z + cell - 0.5, "glass.glass", "panel_cell")


def fork(h):
    """A tuning fork stood on its stem, a field lit between the tines."""
    h.box(-2.2, 2.2, 0.0, 5.0, -4.6, 0.6, "steel.dark", "fork_arm")
    h.case(-5.8, 5.8, 3.8, 8.8, -5.6, -1.8, 1.4, "steel.plate", "fork_yoke")
    for x in (-4.45, 4.45):
        tine = [[(x - w, y0, z), (x + w, y0, z), (x + w, y1, z), (x - w, y1, z)] for z, w, y0, y1 in ((-2.0, 1.35, 4.2, 8.4), (6.2, 1.35, 4.2, 8.4), (8.1, 0.8, 5.0, 7.6))]
        h.rings(tine, "steel.plate", "fork_tine", centre=(x, 6.3, 3.0))
    for z in (0.8, 4.6):
        h.box(-3.2, 3.2, 5.7, 6.9, z - 0.75, z + 0.75, "amber.corona", "fork_field")


# ---------------------------------------------------------------- debuffs: something turned at the foe

def eye(h):
    """A sensor ball in a yoke, one big lens."""
    h.prism("y", (0.0, 0.8, 0.0), 3.4, 1.6, "steel.dark", "eye_foot")
    h.box(-7.0, 7.0, 0.9, 2.3, -1.5, 1.5, "steel.dark", "eye_yoke")
    for x in (-6.25, 6.25):
        h.box(x - 0.75, x + 0.75, 0.9, 7.6, -1.5, 1.5, "steel.dark", "eye_arm")
    r = 5.1
    h.spun("y", (0.0, 6.4, 0.0), [(-r * math.cos(a), r * math.sin(a)) for a in (math.radians(d) for d in (8, 36, 64, 92, 120, 138))], "steel.plate", "eye_ball", 10)
    h.ring((0.0, 9.6, 0.0), 3.9, 2.9, 1.5, "steel.dark", "eye_bezel", 10)
    h.disc((0.0, 10.5, 0.0), 2.95, "glass.glass", "eye_lens", 10)
    h.loft([(4.6, rect(0.0, 4.6, 4.2, 5.7)), (11.0, rect(0.0, 6.6, 3.8, 5.4))], "livery.livery", "eye_brow")


def horn(h):
    """A square-mouthed horn on its driver, a beacon over it."""
    h.prism("y", (0.0, 1.6, 0.0), 3.4, 3.2, "steel.dark", "horn_driver")
    def mouth(w, t, c):
        return [(-w + c, -t), (w - c, -t), (w, -t + c), (w, t - c), (w - c, t), (-w + c, t), (-w, t - c), (-w, -t + c)]
    h.loft([(2.4, mouth(1.9, 1.6, 0.5)), (5.2, mouth(3.0, 2.2, 0.8)), (7.6, mouth(5.0, 3.4, 1.4)), (9.2, mouth(7.1, 4.7, 1.9))], "steel.plate", "horn_bell", cap=False)
    h.loft([(4.0, mouth(1.5, 1.2, 0.4)), (5.8, mouth(2.6, 1.9, 0.7)), (8.0, mouth(4.6, 3.0, 1.1)), (9.7, mouth(6.1, 3.7, 1.5))], "livery.livery", "horn_throat", cap=False)
    h.disc((0.0, 4.4, 0.0), 1.6, "bore.void", "horn_dark", 8)
    h.rim(mouth(7.4, 5.0, 2.0), mouth(6.0, 3.6, 1.5), 8.8, 10.0, "steel.plate", "horn_rim")
    h.prism("z", (0.0, 1.8, 3.7), 2.5, 1.4, "steel.plate", "horn_seat")
    h.spun("z", (0.0, 1.8, 4.3), [(0.0, 2.1), (2.0, 2.1), (3.0, 1.1)], "amber.lit", "horn_beacon")


def aerial(h):
    """A mast with three bars across it, each lit at its tips."""
    h.box(-1.8, 1.8, 0.0, 7.0, -1.8, 1.8, "steel.dark", "aerial_arm")
    h.box(-1.2, 1.2, 6.4, 8.8, -7.0, 7.2, "steel.plate", "aerial_mast")
    for z, w in ((-4.6, 6.6), (-0.4, 5.0), (3.8, 3.4)):
        h.box(-w, w, 6.7, 8.5, z - 0.9, z + 0.9, "steel.dark", "aerial_bar")
        for x in (-w, w):
            h.box(x - 0.7, x + 0.7, 6.4, 8.8, z - 1.2, z + 1.2, "amber.corona", "aerial_tip", centre=(x, 7.6, z))


def flares(h):
    """Five short tubes fanned out of one block."""
    h.case(-4.4, 4.4, 0.0, 3.8, -5.6, 0.0, 1.0, "steel.panel", "flare_block")
    base = h.turned(at=(0.0, 1.4, -3.6), pitch=52.0)
    for a, y in ((-52.0, 8.3), (-26.0, 9.2), (0.0, 9.6), (26.0, 9.2), (52.0, 8.3)):
        t = base.turned(yaw=a)
        t.tube((0.0, 1.5, 0.0), (0.0, y - 0.3, 0.0), 1.8, 1.25, 8, "steel.dark", "flare_tube", floor=6.0)
        t.tube((0.0, y - 3.3, 0.0), (0.0, y, 0.0), 2.2, 1.25, 8, "livery.livery", "flare_cap")


def saucer(h):
    """A radar saucer turning over its set on two struts, lit round its rim."""
    h.box(-4.0, 4.0, 0.0, 8.4, -7.2, -3.4, "steel.panel", "saucer_set", centre=(0.0, 4.2, -5.3))
    h.box(-4.2, 4.2, 5.8, 8.6, -6.2, -4.4, "livery.livery", "saucer_stripe")
    for s in (-1.0, 1.0):
        h.beam((s * 3.0, 3.2, -3.8), (s * 1.2, 6.0, 2.6), 1.5, 2.4, "steel.dark", "saucer_strut")
    c = (0.0, 6.0, 4.4)
    h.spun("z", c, [(-2.2, 2.6), (-0.7, 5.7), (0.7, 5.7), (2.2, 2.8)], "steel.plate", "saucer", 12)
    h.prism("z", c, 6.0, 0.8, "amber.corona", "saucer_rim", 12)
    h.spun("z", c, [(1.9, 2.0), (3.0, 1.4)], "livery.livery", "saucer_cap")


def fan(h):
    """A blower in an open square housing, four broad blades in the maker's livery."""
    h.prism("y", (0.0, 1.8, 0.0), 2.4, 3.6, "steel.dark", "fan_motor")
    h.box(-6.4, 6.4, 3.0, 4.4, -0.8, 0.8, "steel.dark", "fan_stay")
    c, w = 2.2, 7.0
    square = [(-w + c, -w), (w - c, -w), (w, -w + c), (w, w - c), (w - c, w), (-w + c, w), (-w, w - c), (-w, -w + c)]
    h.rim(square, _poly(6.5, 8, math.radians(-112.5)), 4.2, 7.4, "steel.plate", "fan_housing")
    for i in range(4):
        # A blade: a paddle from the hub to the hole, pitched, less so at its tip.
        t = h.turned(at=(0.0, 6.8, 0.0), roll=45.0 + i * 90.0)
        blade = [[(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z) for x, y in ((-wide, -0.4), (wide, -0.4), (wide, 0.4), (-wide, 0.4))]
                 for z, wide, a in ((1.2, 1.5, 0.6), (6.1, 2.9, 0.42))]
        t.rings(blade, "livery.livery", "fan_blade", centre=(0.0, 0.0, 3.6))
    h.spun("y", (0.0, 0.0, 0.0), [(4.4, 1.9), (8.0, 1.9), (8.9, 1.0)], "steel.plate", "fan_hub")


def lamp(h):
    """A signal lamp, its light behind three shutters and in a band round the drum."""
    h.box(-2.0, 2.0, 0.0, 3.0, -2.0, 2.0, "steel.dark", "lamp_arm")
    h.spun("y", (0.0, 0.0, 0.0), [(2.2, 3.4), (4.4, 6.2), (6.4, 6.2)], "livery.livery", "lamp_drum", 10)
    h.prism("y", (0.0, 7.5, 0.0), 5.6, 2.6, "amber.lit", "lamp_band", 10)
    h.ring((0.0, 8.6, 0.0), 6.9, 5.7, 2.2, "steel.plate", "lamp_bezel", 10)
    h.disc((0.0, 9.3, 0.0), 5.8, "amber.lit", "lamp_light", 10)
    for z, w in ((-3.4, 4.6), (0.0, 5.7), (3.4, 4.6)):
        h.box(-w, w, 9.5, 10.7, z - 0.55, z + 0.55, "steel.dark", "lamp_shutter")


def magnet(h):
    """A horseshoe magnet, its poles down the line and the field lit between them."""
    h.box(-2.6, 2.6, 0.0, 2.4, -3.2, 3.2, "steel.dark", "magnet_foot")
    out, bore, bend, y1, t = 6.8, 3.0, 7.4, 8.4, 2.7
    arc = [math.radians(a) for a in range(180, 361, 30)]
    shoe = [(out * math.cos(a), bend + out * math.sin(a)) for a in arc] + [(out, y1), (bore, y1)]
    shoe += [(bore * math.cos(a), bend + bore * math.sin(a)) for a in reversed(arc)] + [(-bore, y1), (-out, y1)]
    h.rings([[(x, y, z) for x, y in shoe] for z in (-t, t)], "livery.livery", "magnet_shoe")
    for x0, x1 in ((-out, -bore), (bore, out)):
        h.box(x0, x1, y1, 11.4, -t, t, "steel.plate", "magnet_pole", centre=((x0 + x1) / 2.0, 9.9, 0.0))
    for z in (-1.3, 1.3):
        h.box(-bore, bore, 9.3, 10.5, z - 0.55, z + 0.55, "amber.corona", "magnet_field")


# ---------------------------------------------------------------- weapons: a length down the mount's line

def rotary(h):
    """Six barrels in two clamps, turning off a round housing."""
    h.spun("y", (0.0, 0.0, 0.0), [(-4.0, 3.2), (-3.0, 4.2), (4.6, 4.2), (6.0, 3.4)], "steel.panel", "rotary_drum", 10)
    h.box(-1.6, 1.6, -1.6, 3.4, 3.6, 5.3, "steel.dark", "rotary_motor")
    _cluster(h, 5.5, 28.3, 2.55, 1.05, 4.0, (10.0, 24.5))


def _cluster(h, y0, y1, ring, r, clamp, clamps):
    h.prism("y", (0.0, (y0 + y1) / 2.0 - 1.0, 0.0), ring * 0.6, y1 - y0 - 2.0, "bore.void", "rotary_core", 6)
    for x, z in _poly(ring, 6):
        h.prism("y", (x, (y0 + y1) / 2.0, z), r, y1 - y0, "steel.dark", "barrel", 6)
    for y in clamps:
        h.prism("y", (0.0, y, 0.0), clamp, 1.9, "steel.plate", "rotary_clamp", 10)


def rails(h):
    """Two flat rails, the charge showing in the slot between them."""
    h.case(-6.0, 6.0, -4.0, 5.0, -3.5, 3.5, 1.2, "steel.panel", "receiver")
    _rails(h, 4.4, 28.0, 2.2, 5.2, 2.7, (9.0, 18.0), 5.9, 3.4)


def _rails(h, y0, y1, xa, xb, t, clamps, cw, ch):
    c, w = (xa + xb) / 2.0, xb - xa
    for x in (-c, c):
        h.loft([(y0, rect(x, w, -t, t)), (y1 - 3.0, rect(x, w, -t, t)), (y1, rect(x, w, -t * 0.5, t * 0.5))], "steel.plate", "rail", centre=(x, 0.0, 0.0))
    h.box(-xa - 0.1, xa + 0.1, y0, y1 - 2.0, -t * 0.6, -t * 0.3, "bore.void", "rail_slot")
    h.box(-xa * 0.55, xa * 0.55, y0, y1 - 1.2, -t * 0.3, t * 0.45, "amber.corona", "rail_charge")
    for y in clamps:
        h.case(-cw, cw, y, y + 2.2, -ch, ch, 1.0, "steel.dark", "rail_clamp")


def mortar(h):
    """A short fat tube laid back in a cradle."""
    a = math.radians(38.0)
    p0, d = Vector((0.0, 0.2, -2.6)), Vector((0.0, math.cos(a), math.sin(a)))
    for x in (-5.75, 5.75):
        h.loft([(-2.0, rect(x, 2.1, -6.2, 1.0)), (2.0, rect(x, 2.1, -6.2, 3.6)), (7.0, rect(x, 2.1, -6.2, -2.6))], "steel.panel", "mortar_cheek")
    h.box(-6.8, 6.8, -2.0, 8.0, -6.4, -4.6, "steel.dark", "mortar_bed")
    h.tube(p0, p0 + d * 10.6, 4.6, 3.3, 10, "steel.dark", "mortar_tube", floor=5.0)
    h.tube(p0 + d * 8.4, p0 + d * 11.0, 5.4, 3.3, 10, "steel.plate", "mortar_rim")
    h.prism("x", (0.0, 2.2, 0.0), 1.7, 15.2, "steel.plate", "mortar_pin")


def laser(h):
    """A glass rod in a cage of four rails, so its light shows from every side."""
    h.case(-4.0, 4.0, -4.0, 6.6, -4.0, 4.0, 1.2, "steel.panel", "receiver")
    h.box(-1.8, 1.8, -2.4, 4.0, 3.8, 5.3, "livery.livery", "laser_back")
    _rod(h, 6.0, 27.0, 2.3, 3.4)


def _rod(h, y0, y1, r, out):
    mid = (y0 + y1) / 2.0
    h.prism("y", (0.0, mid, 0.0), r, y1 - y0 - 1.0, "glass.glass", "laser_rod", tile=7.0)
    for x, z in _poly(out - 0.7, 4):
        h.beam((x, y0, z), (x, y1 - 1.0, z), 1.4, 1.4, "steel.plate", "laser_rail")
    h.prism("y", (0.0, y0 + 0.9, 0.0), out + 0.3, 1.8, "steel.dark", "laser_collar")
    h.prism("y", (0.0, mid, 0.0), out + 0.2, 1.6, "steel.dark", "laser_collar")
    h.spun("y", (0.0, 0.0, 0.0), [(y1 - 2.6, out + 0.4), (y1 - 0.6, out + 0.4), (y1, out - 0.6)], "steel.plate", "laser_muzzle")
    h.disc((0.0, y1 + 0.1, 0.0), out - 1.2, "glass.glass", "laser_lens", 8)


def flamer(h):
    """A nozzle in a heat shroud, a fuel bottle down each side."""
    h.box(-2.2, 2.2, -4.0, 8.0, -2.8, 2.8, "steel.panel", "receiver")
    for x in (-4.0, 4.0):
        h.spun("y", (x, 0.0, 0.0), [(-4.0, 1.2), (-2.8, 2.3), (6.4, 2.3), (7.8, 1.0)], "livery.livery", "flamer_tank")
    h.box(-6.2, 6.2, 0.4, 2.4, -2.7, 2.7, "steel.dark", "flamer_strap")
    h.prism("y", (0.0, 13.0, 0.0), 1.5, 12.0, "steel.dark", "barrel", 6)
    _nozzle(h, 15.0, 25.0, 3.4)


def _nozzle(h, y0, y1, r):
    h.spun("y", (0.0, 0.0, 0.0), [(y0, r * 0.55), (y0 + 2.0, r * 0.88), (y1 - 1.0, r)], "steel.vent", "flamer_shroud", cap=False)
    h.ring((0.0, y1 - 1.6, 0.0), r + 0.2, r * 0.72, 1.6, "steel.plate", "flamer_lip", 8)
    h.disc((0.0, y1 - 2.4, 0.0), r * 0.86, "amber.exhaust", "flamer_fire", 8)


def claw(h):
    """A bulb of plasma held at the end of a neck by three claws."""
    h.case(-4.0, 4.0, -4.0, 6.0, -4.0, 4.0, 1.2, "steel.panel", "receiver")
    _claw(h, 5.6, 25.4, 1.0)


def _claw(h, y0, y1, w):
    n = y1 - 11.8
    h.spun("y", (0.0, 0.0, 0.0), [(y0, 2.8 * w), (n - 1.6, 2.0 * w), (n, 3.1 * w), (n + 1.4, 3.1 * w)], "steel.dark", "claw_neck")
    h.spun("y", (0.0, y1 - 5.8, 0.0), [(-3.2 * w * math.cos(a), 3.2 * w * math.sin(a)) for a in (math.radians(d) for d in (12, 45, 90, 135, 168))], "glass.glass", "claw_bulb")
    path = [(n + 0.4, 2.5 * w), (y1 - 7.8, 4.1 * w), (y1 - 3.8, 3.9 * w), (y1, 1.6 * w)]
    for c, s in _poly(1.0, 3, math.pi / 2):
        for (ya, r0), (yb, r1), t in zip(path, path[1:], (2.5, 2.3, 1.8)):
            h.beam((c * r0, ya, s * r0), (c * r1, yb, s * r1), t, t, "steel.plate", "claw_talon", taper=0.85)


def rockets(h):
    """Two finned rockets bare on a pylon."""
    h.box(-1.5, 1.5, -2.0, 7.0, -2.2, 4.4, "steel.dark", "rocket_pylon")
    for y in (0.6, 5.0):
        h.box(-5.2, 5.2, y, y + 1.7, 0.2, 2.2, "steel.dark", "rocket_arm")
    for x in (-4.6, 4.6):
        _rocket(h, x, 1.2, -1.8, 11.2, 2.8, 4.8)


def _rocket(h, x, z, y0, y1, r, fin):
    """One rocket: a white body, its nose and fins in the maker's livery."""
    n = y1 - (y1 - y0) * 0.36
    h.spun("y", (x, 0.0, z), [(y0, r * 0.72), (y0 + 1.0, r), (n, r)], "bone.bone", "rocket")
    h.spun("y", (x, 0.0, z), [(n, r), (n + (y1 - n) * 0.5, r * 0.74), (y1, r * 0.14)], "livery.livery", "rocket_nose")
    for c, s in _poly(1.0, 4, math.pi / 4):
        rings = [[(x + c * q - s * t, y, z + s * q + c * t) for q, y in ((r * 0.7, y0 + 4.4), (r * 0.7, y0 + 0.2), (fin, y0 - 0.2), (fin, y0 + 2.0))] for t in (-0.5, 0.5)]
        h.rings(rings, "livery.livery", "rocket_fin")


def coilgun(h):
    """A thin barrel through a row of square coils."""
    h.box(-4.0, 4.0, -4.0, 5.0, -4.0, 4.0, "steel.panel", "receiver")
    _coils(h, 4.5, 30.0, (7.6, 13.4, 19.2, 25.0), 3.7, 1.0)


def _coils(h, y0, y1, at, w, c):
    h.prism("y", (0.0, (y0 + y1) / 2.0, 0.0), 1.6, y1 - y0, "steel.dark", "barrel", 6)
    for y in at:
        h.case(-w, w, y, y + 3.2, -w, w, c, "livery.livery", "coilgun_coil")
    for y in at[:-1]:
        h.prism("y", (0.0, y + 4.5, 0.0), 2.4, 2.0, "amber.corona", "coilgun_gap")


def harpoon(h):
    """A barbed head on a shaft, its cable on a reel."""
    h.box(-3.0, 3.0, -4.0, 6.0, -3.0, 2.2, "steel.panel", "receiver")
    h.prism("x", (0.0, 1.0, 2.2), 3.4, 5.6, "livery.livery", "harpoon_reel", 10)
    for x in (-3.3, 3.3):
        h.prism("x", (x, 1.0, 2.2), 4.0, 1.2, "steel.plate", "harpoon_reel_side", 10)
    _harpoon(h, 5.0, 30.0)


def _harpoon(h, y0, y1):
    """The shaft and its head: a flat diamond, its barbs swept back past its shoulders, on a ridge."""
    h.prism("y", (0.0, (y0 + y1 - 5.0) / 2.0, 0.0), 1.3, y1 - 5.0 - y0, "steel.dark", "harpoon_shaft", 6)
    head = [(0.0, y1), (4.4, y1 - 11.0), (3.0, y1 - 11.6), (1.3, y1 - 7.6), (-1.3, y1 - 7.6), (-3.0, y1 - 11.6), (-4.4, y1 - 11.0)]
    h.rings([[(x, y, z) for x, y in head] for z in (-1.0, 1.0)], "steel.plate", "harpoon_head")
    h.loft([(y1 - 8.6, rect(0.0, 2.4, -2.2, 2.2)), (y1 - 1.2, rect(0.0, 0.6, -1.1, 1.1))], "steel.plate", "harpoon_ridge")


def drum(h):
    """A revolver of six chambers behind one short barrel."""
    h.prism("y", (0.0, -0.4, 0.0), 3.4, 3.2, "steel.dark", "drum_back")
    _revolver(h, 1.3, 8.7, 6.6, 4.2, 1.7)
    h.box(-1.8, 1.8, 0.0, 12.0, 6.0, 7.4, "steel.dark", "drum_strap")
    _stub(h, 8.6, 17.6, 4.2, 2.7, 1.7)


def _revolver(h, y0, y1, r, ring, hole):
    h.prism("y", (0.0, (y0 + y1) / 2.0, 0.0), r, y1 - y0, "steel.panel", "drum_body", 12)
    h.ring((0.0, y0 - 0.3, 0.0), r + 0.4, r * 0.75, 1.8, "steel.plate", "drum_band")
    for x, z in _poly(ring, 6, math.pi / 2):
        h.disc((x, y1 + 0.06, z), hole, "bore.void", "drum_chamber", 8)


def _stub(h, y0, y1, z, r, bore):
    h.tube((0.0, y0, z), (0.0, y1 - 0.6, z), r, bore, 8, "steel.dark", "barrel", floor=1.0)
    h.tube((0.0, y1 - 2.6, z), (0.0, y1, z), r + 0.5, bore, 8, "steel.plate", "muzzle")


# ---------------------------------------------------------------- the port forms

PORT = 0.66        # a head's size on a port's mast: within the port rack's diameter, as the port dish is
PORT_REACH = 17.6  # how far out its front stands: past the port dish's rim, short of the port rack's mouth


def on_mast(head, deep):
    """Equipment through a port: its head on the port dish's sleeve and mast, run out until its
    front (`deep` down the line in its own form) stands at the ports' one reach."""
    y = PORT_REACH - deep * PORT
    def form(h):
        h.prism("y", (0.0, 3.0, 0.0), 1.7, 6.0, "steel.plate", "port_sleeve", 6)
        h.prism("y", (0.0, (5.6 + y) / 2.0, 0.0), 1.25, y - 4.4, "steel.dark", "port_mast", 6)
        head(h.turned(at=(0.0, y, 0.0), k=PORT))
    return form


def _round_receiver(h):
    """The receiver a port's wide gun comes out of (models_low.shape_twin_barrel_round's)."""
    h.prism("y", (0.0, 3.5, 0.0), 4.8, 7.0, "steel.panel", "receiver", 12)
    h.prism("y", (0.0, 7.3, 0.0), 4.55, 0.6, "steel.plate", "receiver_face", 12)


def rotary_port(h):
    _cluster(h, 0.0, 24.0, 2.1, 0.9, 3.3, (7.0, 20.6))


def rails_port(h):
    _round_receiver(h)
    _rails(h, 7.0, 31.0, 1.5, 4.0, 2.2, (12.0, 20.5), 4.6, 2.9)


def mortar_port(h):
    h.tube((0.0, 0.0, 0.0), (0.0, 17.0, 0.0), 4.2, 3.1, 10, "steel.dark", "mortar_tube", floor=9.0)
    h.tube((0.0, 14.4, 0.0), (0.0, 17.6, 0.0), 5.0, 3.1, 10, "steel.plate", "mortar_rim")


def laser_port(h):
    _rod(h, 0.0, 23.6, 2.0, 2.9)


def flamer_port(h):
    _round_receiver(h)
    h.prism("y", (0.0, 13.0, 0.0), 1.6, 12.0, "steel.dark", "barrel", 6)
    _nozzle(h, 14.0, 25.0, 3.6)


def claw_port(h):
    _claw(h, 0.0, 24.0, 0.92)


def rockets_port(h):
    h.prism("y", (0.0, 3.6, 0.0), 1.9, 7.2, "steel.dark", "rocket_pylon", 6)
    _rocket(h, 0.0, 0.0, 5.0, 19.4, 3.1, 5.0)


def coilgun_port(h):
    _coils(h, 0.0, 24.0, (3.4, 8.8, 14.2, 19.6), 2.75, 0.8)


def harpoon_port(h):
    h.prism("y", (0.0, 4.0, 0.0), 2.8, 8.0, "steel.plate", "receiver")
    _harpoon(h, 7.0, 26.0)


def drum_port(h):
    h.prism("y", (0.0, 3.0, 0.0), 3.0, 6.0, "steel.dark", "drum_back")
    _revolver(h, 5.6, 12.4, 4.5, 2.8, 1.2)
    _stub(h, 12.3, 18.6, 2.8, 1.9, 1.2)


# ---------------------------------------------------------------- the round

# Each piece of equipment and how far down the line its front stands in its own form.
BUFFS = {coil: 11.4, bottles: 9.3, hive: 13.0, door: 8.4, jack: 8.6, halo: 10.0, fins: 8.4, shells: 9.2, drone: 11.8, censer: 11.0, panels: 12.6, fork: 8.8}
DEBUFFS = {eye: 11.1, horn: 10.0, aerial: 8.8, flares: 9.0, saucer: 12.0, fan: 8.9, lamp: 10.8, magnet: 11.4}
# Each weapon, the class whose fit it borrows and its form through a port.
WEAPONS = {rotary: ("barrel", rotary_port), rails: ("twin_barrel", rails_port), mortar: ("rack", mortar_port), laser: ("barrel", laser_port), flamer: ("twin_barrel", flamer_port),
           claw: ("barrel", claw_port), rockets: ("rack", rockets_port), coilgun: ("barrel", coilgun_port), harpoon: ("barrel", harpoon_port), drum: ("rack", drum_port)}

KINDS = {"buff": [fn.__name__ for fn in BUFFS], "debuff": [fn.__name__ for fn in DEBUFFS], "weapon": [fn.__name__ for fn in WEAPONS]}
LIKE = dict({fn.__name__: "dish" for fn in {**BUFFS, **DEBUFFS}}, **{fn.__name__: cls for fn, (cls, _) in WEAPONS.items()})


def _forms():
    """Every form by name, each a recipe over a builder."""
    out = {}
    for fn, deep in {**BUFFS, **DEBUFFS}.items():
        out[fn.__name__] = lambda b, fn=fn: fn(Place(b, Matrix.Scale(STAND, 4), b.tile_world * STAND))
        out[fn.__name__ + "_port"] = lambda b, form=on_mast(fn, deep): form(Place(b))
    for fn, (_, port) in WEAPONS.items():
        out[fn.__name__] = lambda b, fn=fn: fn(Place(b))
        out[fn.__name__ + "_port"] = lambda b, port=port: port(Place(b))
    return out


FORMS = _forms()


# Each look's card: the metal it is shown in, the pieces in content it could suit, and what else it
# could be. Suggestions, a session's: a piece's `shape` is content's, and Ryan's. The names not in
# content are the bench's drafts (docs/tier_one_bench_proposal.md).
CARDS = {
    "coil": ("kestrel", ["overcharge_coil", "phase_inducer"], []),
    "bottles": ("wainwright_sutler", [], ["an injector or a coating"]),
    "hive": ("aphelion", ["microbot_swarm"], []),
    "door": ("minerva", ["blast_door"], ["any Barrier"]),
    "jack": ("minerva", ["shoring_jack"], ["any Armoured"]),
    "halo": ("aphelion", ["halo_projector"], []),
    "fins": ("arsenal", ["entropy_condenser"], ["any cooling"]),
    "shells": ("wainwright_sutler", [], ["ammunition", "any Empowered or Primed"]),
    "drone": ("kestrel", [], ["a repair drone", "the Microbot Swarm drawn another way"]),
    "censer": ("arsenal", ["retribution_thurible"], []),
    "panels": ("aphelion", ["aurora_lattice"], []),
    "fork": ("aphelion", ["decoherence_veil", "null_field_emitter"], ["Phonon Emitter"]),
    "eye": ("minerva", ["tomography_laser"], ["Lidar Painter"]),
    "horn": ("minerva", ["proximity_klaxon", "shift_whistle"], []),
    "aerial": ("kestrel", [], ["a jammer", "Inertial Damper"]),
    "flares": ("kestrel", [], ["flares, chaff or smoke"]),
    "saucer": ("aphelion", ["differentiation_probe"], ["an uplink"]),
    "fan": ("wainwright_sutler", [], ["a gas or a blast of cold"]),
    "lamp": ("wainwright_sutler", [], ["a dazzle or a signal"]),
    "magnet": ("aphelion", ["polarity_projector"], []),
    "rotary": ("wainwright_sutler", ["maxigun", "cyclic_cannon", "vulcan_beam"], []),
    "rails": ("kestrel", ["overclocked_railgun", "coriolis_accelerator"], []),
    "mortar": ("wainwright_sutler", ["howitzer", "ankle_mortar", "meteor_artillery"], []),
    "laser": ("kestrel", ["laser_carbine", "positron_refractor", "pulse_vacillator", "thermal_ray"], []),
    "flamer": ("arsenal", ["blazethrower", "stoker"], []),
    "claw": ("arsenal", ["plasma_arquebus", "umbra_inducer"], []),
    "rockets": ("kestrel", ["airburst_rocket"], []),
    "coilgun": ("wainwright_sutler", ["scattershot_coilgun"], []),
    "harpoon": ("minerva", [], ["Grapnel Beacon"]),
    "drum": ("wainwright_sutler", ["incendiary_shells", "flak_cannon"], []),
}

# Machines wearing equipment on every mount, hp_1 on, every piece of it on one of them (the
# Clydesdale's other four mounts lie under its deck until it changes over).
WORN = {
    "clydesdale": ["hive", "door", "saucer", "shells"],
    "musk_ox": ["magnet", "bottles", "horn", "jack"],
    "wild_boar": ["halo", "panels", "censer", "drone", "lamp"],
    "dingo": ["fins", "coil", "eye"],
    "polar_bear": ["lamp", "coil", "fan", "door"],
    "buzzard": ["flares", "aerial", "panels", "drone", "door"],
    "nemesis": ["censer", "horn", "fork", "fins"],
    "stingray": ["hive", "halo", "fork", "saucer", "panels"],
}

# A sheet of looks shows each alone (`form`, given, is the form of it: "_port"). A sheet of machines
# shows a row of them with every mount bare, as a piece with no class leaves it, then the same
# machines wearing WORN.
SHEETS = [
    {"title": "Equipment for a mount, 24 December: three rows of buffs, two of debuffs (look tests, not content)", "out": "docs/looks/mount_equipment.png",
     "looks": KINDS["buff"] + KINDS["debuff"], "cols": 4, "cell": 300, "view": "codex"},
    {"title": "The same from the fight's angle, behind and above", "out": "docs/looks/mount_behind.png",
     "looks": KINDS["buff"] + KINDS["debuff"], "cols": 4, "cell": 300, "view": "skirmish"},
    {"title": "Weapons for a mount, 24 December (look tests, not content)", "out": "docs/looks/mount_weapons.png",
     "looks": KINDS["weapon"], "cols": 5, "cell": 300, "view": "codex"},
    {"title": "The port form each wears where a mount is a round port (look tests, not content)", "out": "docs/looks/mount_ports.png",
     "looks": KINDS["buff"] + KINDS["debuff"] + KINDS["weapon"], "form": "_port", "cols": 10, "cell": 190, "view": "codex"},
    {"title": "Every mount bare, as the Blast Door, the Microbot Swarm and the Shoring Jack leave one today, then the same machines in the looks", "out": "docs/looks/mount_worn.png",
     "machines": list(WORN), "cols": 4, "cell": 380, "view": "codex"},
    {"title": "The same from the fight's angle, near its size on a phone", "out": "docs/looks/mount_fight.png",
     "machines": list(WORN), "cols": 8, "cell": 200, "view": "skirmish"},
]
