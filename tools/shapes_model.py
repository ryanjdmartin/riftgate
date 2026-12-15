#!/usr/bin/env python3
"""A small model of a gun's shape, apart from the game's content.

Ryan, 10 December, of an area basic priced beside the Laser Carbine: "being able to one-shot a
goblin for 4, at 5 heat, and dealing 2 and 1 to neighbours, don't seem like equivalent to me.
Against armour, the 2 with spread 1 is completely useless, the 4 is not ... We need more data."

tools/basics_model.py prices a gun's number and has no ranks, so it cannot price a shape. This
one stands a squad against a formation of two ranks and four columns. Each machine fires one gun
a round; a gun is a number, its strikes, a Spread, a Penetrate, a reach and a heat; a foe is hit
points, plate and a blow, and a foe dead before the foes' turn strikes nobody. Direct reaches
the front rank and a back-rank foe whose front slot is empty; Indirect reaches any. Spread N
gives N to the target's neighbours in its rank, Penetrate N gives N to the other rank of its
column, plate off each. Heat runs under the reboot (docs/rules.md, The reboot): nothing cools,
and a machine whose shot would pass its maximum gives that turn to a reboot and fires again the
round after, its heat nothing. Each shot is aimed for the most kills, then the most damage that
lands. No dice, no shields, no riders, no content: the tables say what a shape does to a
formation at a heat, never what a fight costs.

    python3 tools/shapes_model.py
    python3 tools/shapes_model.py --machines 4 --cap 14

What it prints, per formation, the blows the squad is offered before the formation is dead
(lower is better) and the rounds it took:
  1. One machine of three carrying the gun, the other two the vanilla (3 for 4 heat): a gun as
     one entry among plain ones, at each heat from 3 to 7.
  2. All three carrying it: the shape alone, at each heat.
"""

import argparse

COLS = 4

# A formation: a name, then its front rank and its back rank, each four slots of
# (hit points, plate, blow) or None for an empty one.
S, T, P, K = (4, 0, 4), (3, 0, 3), (4, 1, 3), (6, 0, 4)
BIG = (16, 1, 7)
FORMATIONS = [
    ("eight standard (4)", [S] * 4, [S] * 4),
    ("eight thin (3)", [T] * 4, [T] * 4),
    ("eight plated (4, plate 1)", [P] * 4, [P] * 4),
    ("six thick (6)", [K] * 4, [None, K, K, None]),
    ("a front rank of four standard", [S] * 4, [None] * 4),
    ("two columns of standard", [S, None, None, S], [S, None, None, S]),
    ("four standard, none adjacent", [S, None, S, None], [None, S, None, S]),
    ("a big one (16, plate 1), standard front, thin back", [S, BIG, S, S], [T, None, T, T]),
    ("plated front, thin back", [P] * 4, [T] * 4),
]

# The guns: a name, number, strikes, Spread, Penetrate, Indirect, and the heat it is set at
# today or proposed at (the column the tables mark).
GUNS = [
    ("vanilla 3", 3, 1, 0, 0, False, 4),
    ("cool 2", 2, 1, 0, 0, False, 3),
    ("Carbine 4", 4, 1, 0, 0, False, 5),
    ("Mortar 3, Indirect", 3, 1, 0, 0, True, 5),
    ("split 2 twice", 2, 2, 0, 0, False, 5),
    ("1 three times, Indirect", 1, 3, 0, 0, True, 5),
    ("4, Indirect", 4, 1, 0, 0, True, 6),
    ("5", 5, 1, 0, 0, False, 7),
    ("2, Spread 1", 2, 1, 1, 0, False, 4),
    ("1, Spread 1", 1, 1, 1, 0, False, 3),
    ("2, Spread 1, Indirect", 2, 1, 1, 0, True, 5),
    ("3, Spread 1", 3, 1, 1, 0, False, 5),
    ("2, Penetrate 2", 2, 1, 0, 2, False, 4),
    ("3, Penetrate 2", 3, 1, 0, 2, False, 5),
]
VANILLA = GUNS[0]
HEATS = [3, 4, 5, 6, 7]


def reach(grid, gun):
    """The slots (rank, column) the gun may aim at."""
    out = []
    for r in (0, 1):
        for c in range(COLS):
            f = grid[r][c]
            if f is None or f[0] <= 0:
                continue
            front = grid[0][c]
            if gun[5] or r == 0 or front is None or front[0] <= 0:
                out.append((r, c))
    return out


def hits(grid, gun, r, c):
    """What a shot at (rank, column) lands: a list of (slot, damage offered, strikes)."""
    out = [((r, c), gun[1], gun[2])]
    if gun[3]:
        out += [((r, c + d), gun[3], 1) for d in (-1, 1) if 0 <= c + d < COLS]
    if gun[4]:
        out.append(((1 - r, c), gun[4], 1))
    return out


def score(grid, gun, r, c):
    kills = dealt = 0
    for (rr, cc), dmg, strikes in hits(grid, gun, r, c):
        f = grid[rr][cc]
        if f is None or f[0] <= 0:
            continue
        got = min(f[0], max(dmg - f[1], 0) * strikes)
        dealt += got
        kills += got >= f[0]
    return kills, dealt


def fire(grid, gun):
    """Aim for the most kills, then the most damage landed; False where nothing can be hurt."""
    picks = [(score(grid, gun, r, c), -grid[r][c][0], (r, c)) for r, c in reach(grid, gun)]
    picks = [p for p in picks if p[0][1] > 0]
    if not picks:
        return False
    _, _, (r, c) = max(picks)
    for (rr, cc), dmg, strikes in hits(grid, gun, r, c):
        f = grid[rr][cc]
        if f is not None and f[0] > 0:
            f[0] -= max(dmg - f[1], 0) * strikes
    return True


def fight(front, back, guns, heats, cap, cap_rounds=40):
    """One fight: `guns` a machine's gun each, `heats` its heat. Returns blows offered and rounds,
    or None where the squad cannot finish the formation."""
    grid = [[None if f is None else list(f) for f in rank] for rank in (front, back)]
    n = len(guns)
    heat, booting = [0] * n, [False] * n
    alive = lambda: [f for rank in grid for f in rank if f is not None and f[0] > 0]
    rounds = blows = 0
    while alive():
        if rounds == cap_rounds:
            return None
        rounds += 1
        for i in range(n):
            if booting[i]:
                booting[i], heat[i] = False, 0
            if heat[i] + heats[i] > cap:
                booting[i] = True
            elif alive() and fire(grid, guns[i]):
                heat[i] += heats[i]
        blows += sum(f[2] for f in alive())
    return blows, rounds


def cell(res):
    return "never" if res is None else "%d in %d" % res


def table(title, squad, machines, cap):
    print("\n**%s**\n" % title)
    for name, front, back in FORMATIONS:
        print("\n%s:\n" % name)
        print("| The gun | " + " | ".join("heat %d" % h for h in HEATS) + " |")
        print("|" + "---|" * (len(HEATS) + 1))
        for g in GUNS:
            row = []
            for h in HEATS:
                guns, heats = squad(g, h, machines)
                c = cell(fight(front, back, guns, heats, cap))
                row.append("**%s**" % c if h == g[6] else c)
            print("| %s | %s |" % (g[0], " | ".join(row)))


def one_among_vanilla(g, h, machines):
    return [g] + [VANILLA] * (machines - 1), [h] + [VANILLA[6]] * (machines - 1)


def all_the_gun(g, h, machines):
    return [g] * machines, [h] * machines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--machines", type=int, default=3)
    ap.add_argument("--cap", type=int, default=12)
    a = ap.parse_args()
    print("Blows offered before the formation is dead, and the rounds it took; bold is the gun's "
          "heat today or as proposed. %d machines, a heat maximum of %d." % (a.machines, a.cap))
    table("1. One machine carries the gun, the rest the vanilla", one_among_vanilla, a.machines, a.cap)
    table("2. Every machine carries the gun", all_the_gun, a.machines, a.cap)


if __name__ == "__main__":
    main()
