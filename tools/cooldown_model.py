#!/usr/bin/env python3
"""A small model of a big gun priced in heat and a cooldown, apart from the game's content.

Ryan, 14 December, of the twelfth basic: "The one shape we don't have is a big hitter gated by
cooldown instead of heat. We don't have much cooldown gated anything, really, do we?", then "I
didn't mean no heat, just not as a sole cost", and, of the model's first reading: "It's also not
just about meeting kill thresholds on fodder, bosses and elites and massive foes exist too."
Beside it stands his line of 14 November, kept in the vanilla's bible row: "for basics, the only
cost we should have is Heat".

tools/shapes_model.py fires one gun a machine every round, so a cooldown there is only a rate.
On the game's die it is something else (docs/rules.md, Cooldown): the entry is dark for the rest
of the round it is spent in and that many rounds after, the die may still land on it, and a dark
entry does nothing. So here each machine has a die. Every round each die rolls, its entries
equally likely, and the squad has two rerolls a round; a reroll lands on any other entry, never
the one showing (docs/rules.md, Rerolls), and the player's locks keep it to the one die. A machine
spends what its die shows; one whose die shows an entry it cannot spend (dark, a shot past its
maximum, or a gun that can hurt nothing standing) rerolls while the squad has rerolls, and
failing that reboots if it holds any heat, as a machine that has spent nothing may. A machine with
nothing on its die it could spend reboots at once. A reboot is the machine's turn, and its heat is
nothing from the next round. Steering, where a table asks for it, is the carrier spending the
squad's rerolls to fish for the gun while a copy is lit and within its heat, from any other entry.

The dice. The carrier's die holds the gun and four other entries, the other two machines' five
(--entries sets the count; a die of more entries than its list holds goes round it again).
With --die mixed, the default, they are tier-one basics from the list of 14 December
(the bible's kit row; the proposal in git, git show a07af354:docs/basics_proposal.md), guns of 3, 4 and 5 heat. With --die vanilla they are all the vanilla,
as in the first runs of 14 December: beside vanillas of 4 heat a gun's heat counts in steps of a
vanilla's room in the gauge (at a maximum of 12, 1 to 4 heat read alike, and 5 to 8), so a gun of
4 heat packs three shots to a reboot where one of 5 packs two. Those runs, read off eight
standard 4s alone, where a 7 is wasted, put a 7 for 5 on a cooldown of 1 level with the Carbine
(Ryan, 14 December: "Your comparison doesn't make sense"). The vanilla dice are kept to show the
step, never to price by.

The formations, the aim and the damage are the shapes model's; three of its formations stand
beside tier one's own big bodies and elites as content has them (hit points, armour as plate, and
attack as the blow; no foe's moves, no ward, no enrage). There are no shields, so a reboot costs
only its turn here; in the game it also leaves the machine bare through the foes' turn. No riders,
no equipment (a die's Barrier, Lure or Cleanse is a gun here or nothing), no content read: the
tables say what a price does on a die, never what a fight costs.

The benches (--bench). cooldown, the default: a Direct gun of one strike at a spread of damage, heat
and cooldown, with the initial pass's prices past the Carbine, two heat a point (5 for 7 the
Transonic Rifle's, 6 for 9 the Thermal Ray's, 7 for 11 a step on; Ryan, 14 December: "That's not my
ladder. That's the initial pass as set."). heat: a 4, 5, 6 and 7 at a run of heats and no cooldown,
for what a point of heat costs on a die. It costs the room in the gauge that nothing else on the die
can use beside the shot: beside entries of 3 to 5 heat a shot of 5 to 7 leaves room for any of them,
one of 8 not for a 5, one of 9 for a 3 alone and one of 10 or more for nothing, so at a maximum of
12 heat past 9 prices nothing here. basics: each gun of the list of 14 December in the gun's place,
to show where the basics stand beside the Carbine (the Tomography Laser, the Halo Projector and the
Microbot Swarm are no guns, and no rider is held).

    python3 tools/cooldown_model.py
    python3 tools/cooldown_model.py --bench heat --fights 2000
    python3 tools/cooldown_model.py --die vanilla --fights 2000

What it prints, per formation, the mean blows the squad is offered before the formation is dead
(lower is better) and the mean rounds, over seeded fights; then the mean change against the
vanilla in the gun's place, over the formations, each weighed alike; then how many times a fight
the carrier fired the gun, and how many times its die landed on a dark copy as the dice rolled.
  1. One copy on the carrier's die, plain play: a reroll only off an entry it cannot spend.
  2. One copy, the carrier steering toward it.
  3. Two copies on the carrier's die, plain play.
"""

import argparse
import random

from shapes_model import FORMATIONS, reach, score, fire

# A gun: name, number, strikes, Spread, Penetrate, Indirect (the shapes model's first six), then
# its heat and its cooldown.
# The rows' references are their own entries, apart from the dice's other entries of the same line.
VANILLA = ("the vanilla (Rivet Gun), 3 for 4 heat", 3, 1, 0, 0, False, 4, 0)
CARBINE = ("the Laser Carbine, 4 for 5 heat", 4, 1, 0, 0, False, 5, 0)
RIVET = ("Rivet Gun", 3, 1, 0, 0, False, 4, 0)
LASER = ("Laser Carbine", 4, 1, 0, 0, False, 5, 0)
SCATTERSHOT = ("Scattershot Coilgun", 1, 1, 1, 0, False, 3, 0)
VULCAN = ("Vulcan Beam", 2, 1, 0, 2, False, 4, 0)
TWIN = ("Twin Autoguns", 2, 2, 0, 0, False, 5, 0)
MORTAR = ("Ankle Mortar", 3, 1, 0, 0, True, 5, 0)
AIRBURST = ("Airburst Rocket", 2, 1, 1, 0, True, 5, 0)
POSITRON = ("Positron Refractor", 1, 3, 0, 0, True, 5, 0)

# The other entries: the carrier's four, then the other two machines' five each.
DICE = {
    "mixed": ([RIVET, LASER, SCATTERSHOT, VULCAN],
              [RIVET, LASER, TWIN, MORTAR, AIRBURST],
              [RIVET, SCATTERSHOT, VULCAN, POSITRON, TWIN]),
    "vanilla": ([RIVET] * 4, [RIVET] * 5, [RIVET] * 5),
}


def big(number, heat, cooldown, note=""):
    """A Direct gun of one strike, named by its line."""
    name = "%d, %s, %s%s" % (number, "%d heat" % heat if heat else "no heat",
                             "cooldown %d" % cooldown if cooldown else "no cooldown", note)
    return (name, number, 1, 0, 0, False, heat, cooldown)


GUNS = [
    VANILLA,
    CARBINE,
    big(5, 7, 0, " (two heat a point)"),
    big(6, 9, 0, " (two heat a point)"),
    big(7, 11, 0, " (two heat a point)"),
    big(4, 3, 1),
    big(5, 3, 0),
    big(5, 3, 1),
    big(5, 3, 2),
    big(5, 3, 3),
    big(5, 4, 0),
    big(5, 4, 1),
    big(5, 4, 2),
    big(5, 4, 3),
    big(5, 5, 1),
    big(5, 5, 2),
    big(5, 6, 1),
    big(5, 6, 2),
    big(5, 7, 1),
    big(5, 7, 2),
    big(5, 8, 1),
    big(5, 8, 2),
    big(6, 3, 1),
    big(6, 4, 1),
    big(6, 4, 2),
    big(6, 5, 1),
    big(6, 6, 1),
    big(6, 7, 1),
    big(7, 4, 1),
    big(7, 5, 0),
    big(7, 5, 1),
    big(7, 5, 2),
    big(7, 6, 1),
    big(7, 7, 1),
    big(7, 8, 1),
    big(7, 9, 1),
]

HEAT = ([VANILLA, CARBINE, big(4, 4, 0), big(4, 6, 0)]
        + [big(5, h, 0) for h in range(5, 11)]
        + [big(6, h, 0) for h in range(7, 12)]
        + [big(7, h, 0) for h in range(9, 13)])


def slot(g):
    """A basic in the gun's place, a tuple of its own, so the slot counts its own shots."""
    return (g[0] + " in the gun's place",) + tuple(g[1:])


BASICS = [VANILLA, CARBINE] + [slot(g) for g in
                              (SCATTERSHOT, VULCAN, TWIN, MORTAR, AIRBURST, POSITRON)]
BENCHES = {"cooldown": GUNS, "heat": HEAT, "basics": BASICS}

# Tier one's big bodies and elites as content has them: (hit points, armour, attack).
GOBLIN = NEEDLER = (4, 0, 4)
WOLF, SALAMANDER, MANDRAGORA = (7, 0, 3), (6, 0, 3), (3, 0, 2)
NONE4 = [None] * 4
TIER_ONE = [
    ("the treant grove (14, plate 1)", [(14, 1, 6), GOBLIN, GOBLIN, GOBLIN],
     [None, MANDRAGORA, MANDRAGORA, None]),
    ("the wild hunt (20, 24, 20)", [(20, 0, 8), (24, 0, 10), (20, 0, 8), None], NONE4),
    ("the shaman's warband (28 behind)", [GOBLIN, GOBLIN, WOLF, WOLF], [(28, 0, 12), None, None, None]),
    ("the old man (44, plate 1)", [(44, 1, 11), NEEDLER, NEEDLER, None], NONE4),
    ("the cinder tortoise (50, plate 1)", [(50, 1, 12), SALAMANDER, SALAMANDER, None], NONE4),
    ("the Nob (60)", [(60, 0, 11), None, None, None], NONE4),
    ("the reaper (70)", [(70, 0, 12), None, None, None], NONE4),
]
SHOWN = [FORMATIONS[0], FORMATIONS[3], FORMATIONS[2]] + TIER_ONE


def useful(grid, gun):
    """Whether the gun can hurt anything standing."""
    return any(score(grid, gun, r, c)[1] > 0 for r, c in reach(grid, gun))


def fight(front, back, dice, gun, cap, rng, steer=False, rerolls_a_round=2, cap_rounds=40):
    """One fight; `dice` a machine's list of guns each, the carrier first, `gun` the carrier's gun.
    Returns blows offered, rounds, the carrier's shots of the gun and its dark landings at the
    roll, or None where the squad cannot finish the formation."""
    grid = [[None if f is None else list(f) for f in rank] for rank in (front, back)]
    n = len(dice)
    heat, booting = [0] * n, [False] * n
    lit_at = [[0] * len(d) for d in dice]  # the round each entry is lit again
    steer = steer and gun is not VANILLA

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
            hurts = {}

            def can(k):
                g = die[k]
                if lit_at[i][k] > rounds or heat[i] + g[6] > cap:
                    return False
                if id(g) not in hurts:
                    hurts[id(g)] = useful(grid, g)
                return hurts[id(g)]

            def fish(k):
                return (steer and i == 0 and die[k] is not gun
                        and any(can(j) for j in range(len(die)) if die[j] is gun))

            if not any(can(k) for k in range(len(die))):
                booting[i] = heat[i] > 0
                continue
            k = rng.randrange(len(die))
            if i == 0 and die[k] is gun and lit_at[i][k] > rounds:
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
                if i == 0 and g is gun and gun is not VANILLA:
                    fired += 1
        blows += sum(f[2] for rank in grid for f in rank if f is not None and f[0] > 0)
    return blows, rounds, fired, dark


def mean_blows(results):
    done = [r for r in results if r is not None]
    return sum(r[0] for r in done) / len(done) if len(done) == len(results) else None


def cell(results):
    done = [r for r in results if r is not None]
    if len(done) < len(results):
        return "never (%d of %d)" % (len(results) - len(done), len(results))
    m = len(done)
    return "%d in %.1f" % (round(sum(r[0] for r in done) / m), sum(r[1] for r in done) / m)


def table(title, guns, carrier, die, entries, cap, fights, steer=False, first=0):
    print("\n**%s**\n" % title)
    names = [f[0] for f in SHOWN]
    print("| The gun | " + " | ".join(names)
          + " | change against the vanilla | fired a fight | dark landings a fight |")
    print("|" + "---|" * (len(names) + 4))
    others = [deal(DICE[die][1], entries), deal(DICE[die][2], entries)]
    base = None
    for g in guns:
        dice = [carrier(g, DICE[die][0], entries)] + others
        row, means, fired, dark, count = [], [], 0, 0, 0
        for _, front, back in SHOWN:
            res = [fight(front, back, dice, g, cap, random.Random(seed), steer)
                   for seed in range(first, first + fights)]
            row.append(cell(res))
            means.append(mean_blows(res))
            for r in res:
                if r is not None:
                    fired, dark, count = fired + r[2], dark + r[3], count + 1
        if g is VANILLA:
            base = means
        shifts = [(m - b) / b for m, b in zip(means, base) if m is not None and b]
        change = "%+.1f%%" % (100 * sum(shifts) / len(shifts)) if g is not VANILLA else "-"
        per = lambda x: "%.1f" % (x / count) if count else "-"
        print("| %s | %s | %s | %s | %s |" % (g[0], " | ".join(row), change, per(fired), per(dark)))


def deal(entries, n):
    """A die's n other entries from the list, going round it again where it runs out."""
    return [entries[k % len(entries)] for k in range(n)]


def one_copy(g, others, entries):
    return [g] + deal(others, entries - 1)


def two_copies(g, others, entries):
    return [g, g] + deal(others, entries - 2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bench", choices=sorted(BENCHES), default="cooldown")
    ap.add_argument("--die", choices=sorted(DICE), default="mixed")
    ap.add_argument("--entries", type=int, default=5)
    ap.add_argument("--cap", type=int, default=12)
    ap.add_argument("--fights", type=int, default=1000)
    ap.add_argument("--seed", type=int, default=0, help="the first fight's seed, for a second sample")
    a = ap.parse_args()
    print("Mean blows offered before the formation is dead, and the mean rounds; %d fights a cell, "
          "seeds from %d, "
          "dice of %d entries (%s), a heat maximum of %d, two rerolls a round. The vanilla's row is "
          "the carrier's die with the vanilla in the gun's place."
          % (a.fights, a.seed, a.entries, a.die, a.cap))
    guns = BENCHES[a.bench]
    table("1. One copy on the carrier's die, plain play", guns, one_copy, a.die, a.entries, a.cap,
          a.fights, first=a.seed)
    table("2. One copy, the carrier steering toward it", guns, one_copy, a.die, a.entries, a.cap,
          a.fights, True, a.seed)
    table("3. Two copies on the carrier's die, plain play", guns, two_copies, a.die, a.entries,
          a.cap, a.fights, first=a.seed)


if __name__ == "__main__":
    main()
