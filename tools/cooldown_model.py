#!/usr/bin/env python3
"""A small model of a big gun priced in heat or in a cooldown, apart from the game's content.

Ryan, 14 December, of the twelfth basic: "The one shape we don't have is a big hitter gated by
cooldown instead of heat. We don't have much cooldown gated anything, really, do we?" Beside it
stands his line of 14 November, kept in the vanilla's bible row: "for basics, the only cost we
should have is Heat".

tools/shapes_model.py fires one gun a machine every round, so a cooldown there is only a rate.
On the game's die it is something else (docs/rules.md, Cooldown): the entry is dark for the rest
of the round it is spent in and that many rounds after, the die may still land on it, and a dark
entry does nothing. So here each machine has a die. Every round each die rolls, its entries
equally likely, and the squad has two rerolls a round; a reroll lands on any other entry, never
the one showing (docs/rules.md, Rerolls), and the player's locks keep it to the one die. A machine
spends what its die shows; one whose die shows an entry it cannot spend (dark, or a shot past its
maximum) rerolls while the squad has rerolls, and failing that reboots if it holds any heat, as a
machine that has spent nothing may. A machine with nothing on its die it could spend reboots at
once. A reboot is the machine's turn, and its heat is nothing from the next round. Steering,
where a table asks for it, is the carrier spending the squad's rerolls to fish for the gun while
the gun is lit, within its heat, and the die shows a vanilla.

The formations, the aim and the damage are the shapes model's. There are no shields, so a reboot
costs only its turn here; in the game it also leaves the machine bare through the foes' turn.
No riders, no content, and the other entries are vanillas: the tables say what a price does on a
die beside plain guns, never what a fight costs. Beside vanillas of 4 heat a gun's heat counts in
steps of a vanilla's room in the gauge (at a maximum of 12, 1 to 4 heat read alike, and 5 to 8),
so two guns read most fairly against each other at one heat.

    python3 tools/cooldown_model.py
    python3 tools/cooldown_model.py --entries 4 --fights 2000

What it prints, per formation, the mean blows the squad is offered before the formation is dead
(lower is better) and the mean rounds, over seeded fights. One machine's die holds the gun among
vanillas (3 for 4 heat); the other two dice are all vanilla.
  1. Plain play: a reroll only off an entry that cannot be spent.
  2. Steered: the carrier also rerolls toward the gun.
  3. Two copies of the gun on the carrier's die, plain play.
Under each, how many times a fight the carrier fired the gun, and how many times its die landed on
a dark copy as the round's dice rolled.
"""

import argparse
import random

from shapes_model import FORMATIONS, fire

# A gun: name, number, strikes, Spread, Penetrate, Indirect (the shapes model's first six), then
# its heat and its cooldown.
VANILLA = ("the vanilla, 3 for 4 heat", 3, 1, 0, 0, False, 4, 0)
GUNS = [
    VANILLA,
    ("Carbine, 4 for 5 heat", 4, 1, 0, 0, False, 5, 0),
    ("5 for 7 heat (the ladder)", 5, 1, 0, 0, False, 7, 0),
    ("6 for 9 heat (the ladder)", 6, 1, 0, 0, False, 9, 0),
    ("6, no heat, cooldown 1", 6, 1, 0, 0, False, 0, 1),
    ("6, no heat, cooldown 2", 6, 1, 0, 0, False, 0, 2),
    ("6, no heat, cooldown 3", 6, 1, 0, 0, False, 0, 3),
    ("6, 4 heat, cooldown 2", 6, 1, 0, 0, False, 4, 2),
    ("6, 4 heat, no cooldown", 6, 1, 0, 0, False, 4, 0),
    ("6, 3 heat, cooldown 1", 6, 1, 0, 0, False, 3, 1),
    ("6, 4 heat, cooldown 1", 6, 1, 0, 0, False, 4, 1),
    ("6, 5 heat, cooldown 1", 6, 1, 0, 0, False, 5, 1),
    ("6, 5 heat, no cooldown", 6, 1, 0, 0, False, 5, 0),
    ("7, 4 heat, cooldown 1", 7, 1, 0, 0, False, 4, 1),
    ("7, 5 heat, cooldown 1", 7, 1, 0, 0, False, 5, 1),
    ("7, 6 heat, cooldown 1", 7, 1, 0, 0, False, 6, 1),
    ("8, 6 heat, cooldown 1", 8, 1, 0, 0, False, 6, 1),
]
SHOWN = [0, 1, 2, 3, 7, 8]  # the formations the tables print, by their place in the shapes model's


def fight(front, back, dice, cap, rng, steer=False, rerolls_a_round=2, cap_rounds=40):
    """One fight; `dice` a machine's list of guns each, the carrier first. Returns blows offered,
    rounds, the carrier's shots of anything not vanilla and its dark landings at the roll, or None
    where the squad cannot finish the formation."""
    grid = [[None if f is None else list(f) for f in rank] for rank in (front, back)]
    n = len(dice)
    heat, booting = [0] * n, [False] * n
    lit_at = [[0] * len(d) for d in dice]  # the round each entry is lit again

    def alive():
        return any(f is not None and f[0] > 0 for rank in grid for f in rank)

    rounds = blows = fired = dark = 0
    while alive():
        if rounds == cap_rounds:
            return None
        rounds += 1
        rerolls = rerolls_a_round
        for i in range(n):
            if not alive():
                break
            if booting[i]:
                booting[i], heat[i] = False, 0
            die = dice[i]

            def can(k):
                return lit_at[i][k] <= rounds and heat[i] + die[k][6] <= cap

            def fish(k):
                return (steer and i == 0 and die[k] is VANILLA
                        and any(can(j) and die[j] is not VANILLA for j in range(len(die))))

            if not any(can(k) for k in range(len(die))):
                booting[i] = heat[i] > 0
                continue
            k = rng.randrange(len(die))
            if i == 0 and lit_at[i][k] > rounds:
                dark += 1
            while rerolls > 0 and (not can(k) or fish(k)):
                rerolls -= 1
                k = rng.choice([j for j in range(len(die)) if j != k])
            if not can(k):
                booting[i] = heat[i] > 0
                continue
            g = die[k]
            if fire(grid, g):
                heat[i] += g[6]
                if g[7]:
                    lit_at[i][k] = rounds + g[7] + 1
                if i == 0 and g is not VANILLA:
                    fired += 1
        blows += sum(f[2] for rank in grid for f in rank if f is not None and f[0] > 0)
    return blows, rounds, fired, dark


def cell(results):
    done = [r for r in results if r is not None]
    if len(done) < len(results):
        return "never (%d of %d)" % (len(results) - len(done), len(results))
    m = len(done)
    return "%d in %.1f" % (round(sum(r[0] for r in done) / m), sum(r[1] for r in done) / m)


def table(title, carrier, entries, cap, fights, steer=False):
    print("\n**%s**\n" % title)
    names = [FORMATIONS[f][0] for f in SHOWN]
    print("| The gun | " + " | ".join(names) + " | fired a fight | dark landings a fight |")
    print("|" + "---|" * (len(names) + 3))
    for g in GUNS:
        die = carrier(g, entries)
        dice = [die] + [[VANILLA] * entries] * 2
        row, fired, dark, count = [], 0, 0, 0
        for f in SHOWN:
            _, front, back = FORMATIONS[f]
            res = [fight(front, back, dice, cap, random.Random(seed), steer) for seed in range(fights)]
            row.append(cell(res))
            for r in res:
                if r is not None:
                    fired, dark, count = fired + r[2], dark + r[3], count + 1
        per = lambda x: "%.1f" % (x / count) if count else "-"
        print("| %s | %s | %s | %s |" % (g[0], " | ".join(row), per(fired), per(dark)))


def one_copy(g, entries):
    return [g] + [VANILLA] * (entries - 1)


def two_copies(g, entries):
    return [g, g] + [VANILLA] * (entries - 2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--entries", type=int, default=5)
    ap.add_argument("--cap", type=int, default=12)
    ap.add_argument("--fights", type=int, default=1000)
    a = ap.parse_args()
    print("Mean blows offered before the formation is dead, and the mean rounds; %d fights a cell, "
          "dice of %d entries, a heat maximum of %d, two rerolls a round. The vanilla's row is the "
          "carrier's die all vanilla." % (a.fights, a.entries, a.cap))
    table("1. One copy on the carrier's die, plain play", one_copy, a.entries, a.cap, a.fights)
    table("2. One copy, the carrier steering toward it", one_copy, a.entries, a.cap, a.fights, True)
    table("3. Two copies on the carrier's die, plain play", two_copies, a.entries, a.cap, a.fights)


if __name__ == "__main__":
    main()
