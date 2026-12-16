#!/usr/bin/env python3
"""A walker through one of the map's corners, apart from the rig: can its feet stay planted?

The model behind planned footfalls (the bible's cadence row; the README's A new walker). One body goes
along the move tools/corner_drive.gd wrote out (three hexes straight, then two 60 degree corners, a frame
at a time as the map drives the rig), stepping at the
walk's own cadence: a cycle to a stride of ground, each foot down for its share of it. A planted foot stays
where it landed, and the model asks how far the body's travel carries it out of the leg's reach before it
lifts. A leg's reach is what its bones allow, or what its own straight walk already uses where that is
more: the foot no further from the hip than the straight leg spans, and no further to a side than the hip's
roll takes it.

Two ways of landing a foot:
  own      where the walk puts it, the middle of its cycle a half stance ahead (a rig that plans nothing);
  chord    the middle of where that middle stands as the foot lands and as it lifts, the path known ahead
           (where MechRig._plan_land starts from), or guessed from the turn it has as it lands;
  planned  the best point there is for the stance to come, the body's path known ahead.

"over" is how far past its reach a stance's worst moment is, in model units (the rig forces a step past
about one); "forced" counts the stances over that. The planned rows say what no landing rule can beat, so a
row still over needs geometry or timing, and the variants say how much: a shorter stance (--duty), a longer
leg (--reach, a factor) or a freer hip (--roll, degrees to each side).

    python3 tools/corner_model.py polar_bear clydesdale ammit
    python3 tools/corner_model.py polar_bear --duty 0.45 --reach 1.25 --roll 45
"""

import argparse
import json
import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DT = 1.0 / 60.0
MISS = 1.0          # units a foot may be out before the rig forces a step (PLANT_MISS of a size near 100)
CORNER = 0.3        # radians a second of turn that makes a stance a cornering one


def to_world(pos, th, l):
    """A body-frame point (x, z) in the world: forward is -z, a left turn positive."""
    c, s = math.cos(th), math.sin(th)
    return (pos[0] + l[0] * c + l[1] * s, pos[1] - l[0] * s + l[1] * c)


def to_body(pos, th, w):
    c, s = math.cos(th), math.sin(th)
    x, z = w[0] - pos[0], w[1] - pos[1]
    return (x * c - z * s, x * s + z * c)


def ride(frames, stride):
    """The body's pose, phase and turn at every frame."""
    pos, th, phase, out = (0.0, 0.0), 0.0, 0.0, []
    for speed, aim, turn in frames:
        th += turn * DT
        h = th + aim
        pos = (pos[0] - math.sin(h) * speed * DT, pos[1] - math.cos(h) * speed * DT)
        phase += max(0.0, speed) * DT / stride
        out.append((pos, th, phase, turn, speed, aim))
    return out


class Leg:
    def __init__(self, d, stride, reach, roll, duty):
        self.name = d["name"]
        hip, knee, ankle = d["hip"], d["knee"], d["ankle"]
        self.side = -1.0 if hip[0] < 0 else 1.0
        self.hip = (hip[0], hip[2])
        self.mid = (d["mid"][0], d["mid"][2])
        drop = hip[1] - ankle[1]
        span = (math.dist(hip, knee) + math.dist(knee, ankle)) * reach
        self.bones = math.sqrt(max(1.0, span * span - drop * drop))
        # A walk that already sweeps further than its straight leg spans (it sinks, and rolls over its foot)
        # has that much reach: the straight stance, a half of it each way from the cycle's middle.
        walk = max(math.hypot(self.mid[0] - self.hip[0], self.mid[1] + k * stride * d["duty"] * 0.5 - self.hip[1]) for k in (-1.0, 1.0))
        self.radius = max(self.bones, walk * reach)
        own = math.atan2(self.side * (ankle[0] - hip[0]), drop)
        most = math.radians(roll if roll is not None else max(abs(d["roll"][0]), abs(d["roll"][1])))
        self.lat = (min(drop * math.tan(own - most), self.side * (self.mid[0] - self.hip[0])), drop * math.tan(min(own + most, 1.5)))
        self.yaw = max(abs(d["yaw"][0]), abs(d["yaw"][1]))
        self.own_duty = d["duty"]
        self.duty = duty if duty is not None else d["duty"]
        self.lands = (d["lift"] + 1.0 - d["duty"]) % 1.0   # the walk's own landing: a shorter stance lifts sooner

    def over(self, l):
        """How far past the leg's reach a body-frame foot point is (negative inside it)."""
        dx, dz = l[0] - self.hip[0], l[1] - self.hip[1]
        out = self.side * dx
        return max(math.hypot(dx, dz) - self.radius, out - self.lat[1], self.lat[0] - out)


def stances(leg, path):
    """The frame spans a leg's foot is down for: (first, last)."""
    spans, start = [], None
    for i, (_, _, phase, _, _, _) in enumerate(path):
        down = (phase - leg.lands) % 1.0 < leg.duty or phase < 1e-6
        if down and start is None:
            start = i
        if not down and start is not None:
            spans.append((start, i - 1))
            start = None
    if start is not None:
        spans.append((start, len(path) - 1))
    return spans


def worst(leg, path, span, foot):
    return max(leg.over(to_body(path[i][0], path[i][1], foot)) for i in range(span[0], span[1] + 1))


def plan(leg, path, span, foot):
    """The landing with the least worst moment over a stance: a compass search, the measure being convex."""
    best, step = worst(leg, path, span, foot), leg.radius * 0.5
    dirs = [(math.cos(k * math.pi / 8.0), math.sin(k * math.pi / 8.0)) for k in range(16)]
    while step > 0.02:
        moved = False
        for dx, dz in dirs:
            trial = (foot[0] + dx * step, foot[1] + dz * step)
            w = worst(leg, path, span, trial)
            if w < best - 1e-6:
                best, foot, moved = w, trial, True
        if not moved:
            step *= 0.5
    return foot, best


def run(data, mode, duty=None, reach=1.0, roll=None):
    path = ride(data["frames"], data["stride"])
    stride, rows = data["stride"], []
    for d in data["legs"]:
        leg = Leg(d, stride, reach, roll, duty)
        last = None
        for span in stances(leg, path):
            pos, th = path[span[0]][0], path[span[0]][1]
            own = to_world(pos, th, (leg.mid[0], leg.mid[1] - stride * leg.duty * 0.5))
            if span[0] == 0:
                own = to_world(pos, th, leg.mid)   # it starts standing
            if mode in ("chord", "guess") and span[0] > 0:
                # The rule the rig runs: the middle of where the cycle's middle stands as the foot lands and as it
                # lifts, which is the walk's own landing going straight. "guess" knows no path: the turn it has as
                # it lands, held for the stance.
                end_pos, end_th = path[span[1]][0], path[span[1]][1]
                if mode == "guess":
                    end_pos, end_th = pos, th
                    for _ in range(span[1] - span[0]):
                        end_th += path[span[0]][3] * DT
                        h = end_th + path[span[0]][5]
                        end_pos = (end_pos[0] - math.sin(h) * path[span[0]][4] * DT, end_pos[1] - math.cos(h) * path[span[0]][4] * DT)
                a, b = to_world(pos, th, leg.mid), to_world(end_pos, end_th, leg.mid)
                own = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5)
            foot, w = plan(leg, path, span, own) if mode == "planned" else (own, worst(leg, path, span, own))
            turn = max(abs(path[i][3]) for i in range(span[0], span[1] + 1))
            swung = math.dist(last, foot) / stride if last is not None else 0.0
            twist = math.degrees(max(path[i][1] for i in range(span[0], span[1] + 1)) - min(path[i][1] for i in range(span[0], span[1] + 1))) * 0.5
            rows.append({"leg": leg.name, "over": w, "corner": turn > CORNER, "swing": swung, "twist": twist, "yaw": leg.yaw,
                "walking": span[0] > 0 and span[1] < len(path) - 1})
            last = foot
    return rows


def line(label, rows):
    walk = [r for r in rows if r["walking"]]
    corner = [r for r in walk if r["corner"]]
    straight = [r for r in walk if not r["corner"]]
    forced = sum(1 for r in corner if r["over"] > MISS)
    return "| %s | %d / %d | %.1f | %.1f | %.2f | %.0f of %.0f |" % (label, forced, len(corner),
        max((r["over"] for r in corner), default=0.0), max((r["over"] for r in straight), default=0.0),
        max((r["swing"] for r in corner), default=0.0), max((r["twist"] for r in corner), default=0.0), corner[0]["yaw"] if corner else 0.0)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("ids", nargs="+")
    ap.add_argument("--dir", default=os.path.join(ROOT, "build", "corner"))
    ap.add_argument("--duty", type=float, help="one more row: every foot's stance share")
    ap.add_argument("--reach", type=float, default=1.0, help="with --duty or --roll: the leg's length, a factor")
    ap.add_argument("--roll", type=float, help="one more row: the hip's roll to each side, degrees")
    args = ap.parse_args()
    for wid in args.ids:
        data = json.load(open(os.path.join(args.dir, wid + ".json")))
        legs = [Leg(d, data["stride"], 1.0, None, None) for d in data["legs"]]
        print("\n%s: fit %.2f, hex %.1f, top speed %.1f, stride %.1f, peak turn %.2f rad/s" % (wid, data["fit"], data["step"],
            data["top"], data["stride"], max(abs(f[2]) for f in data["frames"])))
        for leg in legs:
            print("  %-12s reach %.1f round the hip (bones %.1f), %.1f in to %.1f out, down %.0f%% of a cycle" % (leg.name, leg.radius, leg.bones,
                -leg.lat[0], leg.lat[1], leg.own_duty * 100.0))
        print("| landing | forced / corner stances | worst over, corner | worst over, straight | longest swing, strides | ankle turn, degrees |")
        print("|---|---|---|---|---|---|")
        print(line("own", run(data, "own")))
        print(line("chord, the path known", run(data, "chord")))
        print(line("chord, guessed from its turn", run(data, "guess")))
        print(line("planned", run(data, "planned")))
        for k in (1.1, 1.25):
            print(line("chord, legs x%.2f" % k, run(data, "chord", reach=k)))
            print(line("guess, legs x%.2f" % k, run(data, "guess", reach=k)))
            print(line("planned, legs x%.2f" % k, run(data, "planned", reach=k)))
        for r in (30.0, 45.0):
            print(line("planned, hips roll %d" % r, run(data, "planned", roll=r)))
        print(line("planned, legs x1.25, hips roll 45", run(data, "planned", reach=1.25, roll=45.0)))
        for dty in (0.45, 0.4):
            if dty >= min(leg.own_duty for leg in legs):
                continue
            print(line("planned, down %d%%" % round(dty * 100), run(data, "planned", duty=dty)))
        if args.duty is not None or args.roll is not None or args.reach != 1.0:
            print(line("planned, as asked", run(data, "planned", duty=args.duty, reach=args.reach, roll=args.roll)))


if __name__ == "__main__":
    main()
