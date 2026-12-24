#!/usr/bin/env python3
"""The campaign's economy as decided, apart from content. It prices nothing: it reads bands.

The shape is Ryan's of 16 to 19 December (docs/economy_pass.md, the brief; the bible's sections
1, 3, 4 and 10), built into sim/campaign.gd on 19 December:

  - One currency, salvage, earned on the field: 18 a pip of menace killed, the caches claimed,
    and the loot an elite (a Carcass) and a boss (a Relic) drop as their fight ends. The
    Council pays nothing. A won battle banks its take; a battle lost (a squad wiped or a gate at
    nothing) is a city fallen and banks none of it; a withdrawal concedes the city, keeps the
    machines standing and banks the take so far.
  - A won battle restores the gate, and the city's maker bills for all it restores: 1, 2 or 2
    salvage a gate point by the rift's tier, never into debt.
  - Every find is one item. The shelf sells a chassis (600, 800, 1,000 by tier), a component
    (150, 225, 300) and a module (150); a basic is built (50, 100); everything sells back for a
    quarter of its price, a wreck with its kit for half that. A machine up a tier costs the
    difference between the chassis (200); a rush a third of its chassis (200, 270, 330).
  - A fallen city takes a quarter of the capital's gate; the fourth fall loses the run. An
    unfought rift bleeds its city 50 a point.

What it holds of the game is that arithmetic and nothing else: a battle is a coin of one weight,
a squad a machine short pays steeply for it, and a purchase is counted, never valued. So it says
what a run earns and when, what a loss takes away, and how the benches' size moves what a run
finds; never whether a price is right. Every figure is the engine's placeholder or a guess of
this model's, each a constant below.

The tables of 16 to 19 December, read while the economy was argued (two purses, blueprints, a
mended capital, a graded wipe), are in git: `git show 0b983a82:tools/economy_model.py`. Their
reads stand in docs/measurements.md under those dates.

    python3 tools/economy_model.py                  # the tables, as markdown
    python3 tools/economy_model.py --trials 8000    # steadier bands
    python3 tools/economy_model.py --caches 3 --hardpoints 5
"""
import argparse
import random

# The campaign's arithmetic (sim/campaign.gd), placeholders all.
FINALE_AT = 12
TIER_EVERY = 4
CITY_GATE = 200
CAPITAL_GATE = 300
BLEED = 50
SQUAD = 4
SALVAGE_PER_PIP = 18
START_SALVAGE = 200
CHASSIS = [600, 800, 1000]
COMPONENT = [150, 225, 300]
MODULE = 150
BASIC = [50, 100, 0]
WIN_BONUS = [100, 150, 200]   # the performance bonus at a whole gate, by the rift's tier
REPAIR = 1                    # salvage a gate point, a city with no rift open
SELL = 4            # a sale fetches a price over this
WRECK_SELL = 2      # and a wreck's lot its sale over this again
FALL = 4            # a fallen city takes the capital's gate over this

# What a won battle brings, by tier: the Rupture's size at the tier's middle and the boss's four
# (docs/measurements.md, 11 November), the elites its Fractures call (sim/ramp.gd), and the
# caches and the drops (content/loot.json): a field cache taken at the middle of its band's
# weights, an elite's drop and a boss's at the middle of their ranges.
PIPS = [15 + 4, 22 + 4, 28 + 4]
ELITES = [1, 2, 3]
CACHE = {"salvage": 24, "copies": 1.6, "module": 0.14}    # a field cache, the mix at mid depth
ELITE_DROP = {"salvage": 25, "copies": 1.5, "module": 0.5}   # a Carcass's salvage, one or two components, a module one time in two
BOSS_DROP = {"salvage": 35, "copies": 2.5, "module": 1.0}    # a Relic's salvage, two or three components, a module always

# The model's own guesses, each a parameter.
WIN_GATE_LOSS = 30     # gate points a won battle has let through; the bonus is paid in the share of the gate standing after these and what it had bled before
WRECK_ON_WIN = 0.1     # each fielded machine's chance of a wreck in a won battle
SHORT_COST = 2.0       # a squad of n wins p * (n / 4) ** this
WITHDRAWN_TAKE = 0.5   # the share of a win's take a battle conceded has banked by then


def tier_of(c):
    return min(2, c // TIER_EVERY)


def rush_price(t):
    return int(round(CHASSIS[t] / 3.0 / 10.0)) * 10


def upgrade_price(t):
    """A machine up into tier t (1 or 2, counting from 0)."""
    return CHASSIS[t] - CHASSIS[t - 1]


def take(t, caches):
    """What a won battle at tier t banks, by kind: its salvage, component copies and modules."""
    salvage = PIPS[t] * SALVAGE_PER_PIP + caches * CACHE["salvage"] + ELITES[t] * ELITE_DROP["salvage"] + BOSS_DROP["salvage"]
    copies = caches * CACHE["copies"] + ELITES[t] * ELITE_DROP["copies"] + BOSS_DROP["copies"]
    modules = caches * CACHE["module"] + ELITES[t] * ELITE_DROP["module"] + BOSS_DROP["module"]
    return salvage, copies, modules


def table(title, heads, rows):
    print("\n**%s**\n" % title)
    print("| " + " | ".join(heads) + " |")
    print("|" + "---|" * len(heads))
    for row in rows:
        print("| " + " | ".join(str(x) for x in row) + " |")


def band(xs, unit=""):
    """The middle half of a list, coarse: a band, never a decimal."""
    s = sorted(xs)
    lo, hi = s[len(s) // 4], s[(3 * len(s)) // 4]
    f = lambda v: "%d" % round(v)
    return (f(lo) if f(lo) == f(hi) else "%s to %s" % (f(lo), f(hi))) + unit


def about(x):
    """A ratio said coarsely."""
    if x >= 10:
        return "%d" % round(x)
    if round(x, 1) >= 3:
        return "%.0f" % x
    return "%.1f" % x


def tens(x):
    return "about %d" % (round(x / 10.0) * 10) if x < 1000 else "about %d" % (round(x / 100.0) * 100)


# ---- One run of the Convergence ------------------------------------------------------------

class Run:
    """A run played by a coin. `p` is a full squad's chance at a battle; a squad of n wins
    p * (n / 4) ** SHORT_COST. The player fights the front nearest to falling with every ready
    machine, stands down when fewer than `least` are ready, and, when the coin goes against it,
    withdraws with the chance `withdraws` rather than fighting to the wipe. Its purse: a rush
    when that fields a full squad (if `rushes`), a spare machine when it holds a chassis's price
    and a rush beside it and the roster is under `roster_cap` (if `spares`), every machine up a
    tier as the Convergence opens it."""

    def __init__(self, rng, p, caches=2.0, rushes=True, spares=False, roster_cap=6, withdraws=0.0, least=3):
        self.rng, self.p, self.caches = rng, p, caches
        self.rushes, self.spares, self.roster_cap, self.withdraws, self.least = rushes, spares, roster_cap, withdraws, least
        self.c = 0
        self.gates = [CITY_GATE] * 4
        self.rift = [False] * 4
        self.quiet = [0] * 4
        self.fallen = [False] * 4
        self.capital = CAPITAL_GATE
        self.purse = START_SALVAGE
        self.earned = 0
        self.spent = {"rush": 0, "chassis": 0, "upgrade": 0}
        self.bonus = 0
        self.roster = SQUAD
        self.tier_paid = 0          # the tiers every machine has been bought up to
        self.shop = []              # points each wreck still sits out
        self.wins = self.battles = self.stands = self.rushed = self.withdrew = self.bought = 0
        self.lost = False
        self.open_rifts()

    def open_rifts(self):
        want = 2 + tier_of(self.c)
        can = [i for i in range(4) if not self.fallen[i] and not self.rift[i] and self.quiet[i] == 0]
        self.rng.shuffle(can)
        while sum(self.rift) < want and can:
            self.rift[can.pop()] = True

    def due(self):
        return self.c >= FINALE_AT - sum(self.fallen)

    def spend(self, n, kind):
        self.purse -= n
        self.spent[kind] += n

    def shop_visit(self):
        t = tier_of(self.c)
        while self.tier_paid < t and self.purse >= self.roster * upgrade_price(self.tier_paid + 1):
            self.tier_paid += 1
            self.spend(self.roster * upgrade_price(self.tier_paid), "upgrade")
        ready = self.roster - len(self.shop)
        need = min(SQUAD, self.roster) - ready
        if self.rushes and 0 < need <= len(self.shop) and self.purse >= need * rush_price(t):
            self.spend(need * rush_price(t), "rush")
            self.shop = self.shop[need:]
            self.rushed += need
        if self.spares and self.roster < self.roster_cap and self.purse >= CHASSIS[t] + rush_price(t):
            self.spend(CHASSIS[t], "chassis")
            self.roster += 1
            self.bought += 1

    def step(self):
        t = tier_of(self.c)
        self.shop_visit()
        ready = self.roster - len(self.shop)
        fronts = [i for i in range(4) if self.rift[i]]
        fought = -1
        self.shop = [n - 1 for n in self.shop if n > 1]
        if ready >= self.least and fronts:
            fought = min(fronts, key=lambda i: self.gates[i])
            fielded = min(SQUAD, ready)
            p = self.p * (fielded / SQUAD) ** SHORT_COST
            self.battles += 1
            salvage = take(t, self.caches)[0]
            if self.rng.random() < p:
                self.wins += 1
                self.earned += salvage
                self.purse += salvage
                bonus = WIN_BONUS[t] * max(0, self.gates[fought] - WIN_GATE_LOSS) // CITY_GATE   # the share of the gate standing at the end
                self.earned += bonus
                self.bonus += bonus
                self.purse += bonus
                self.gates[fought] = CITY_GATE
                self.rift[fought] = False
                self.quiet[fought] = 2   # counted down once below, so quiet through the next point
                self.shop += [1] * sum(1 for _ in range(fielded) if self.rng.random() < WRECK_ON_WIN)
            elif self.rng.random() < self.withdraws:
                self.withdrew += 1
                banked = int(salvage * WITHDRAWN_TAKE)
                self.earned += banked
                self.purse += banked
                self.fall(fought)
            else:
                self.shop += [1] * fielded
                self.fall(fought)
        else:
            self.stands += 1
        for i in range(4):
            if self.rift[i] and i != fought and not self.fallen[i]:
                self.gates[i] -= BLEED
                if self.gates[i] <= 0:
                    self.fall(i)
        self.capital = CAPITAL_GATE - (CAPITAL_GATE // FALL) * sum(self.fallen)
        if self.capital <= 0:
            self.lost = True
        self.c += 1
        self.quiet = [max(0, q - 1) for q in self.quiet]
        self.open_rifts()

    def fall(self, i):
        self.fallen[i] = True
        self.rift[i] = False
        self.gates[i] = 0

    def play(self):
        while not self.due() and not self.lost:
            self.step()
        return self


def runs(trials, seed, p, **kw):
    rng = random.Random(seed)
    return [Run(rng, p, **kw).play() for _ in range(trials)]


# ---- The tables ----------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trials", type=int, default=4000)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--caches", type=float, default=2.0, help="the caches a won battle claims, of its five")
    ap.add_argument("--hardpoints", type=int, default=4, help="the free hardpoints of a machine")
    ap.add_argument("--module-slots", type=int, default=2)
    a = ap.parse_args()
    T, k, hp = a.trials, a.caches, a.hardpoints
    W = [take(t, k)[0] for t in range(3)]

    print("The campaign's economy as decided, apart from content: %d runs a cell, seed %d, %g caches a won battle. Every figure is a placeholder; read the bands and the ratios." % (T, a.seed, k))

    # 1. What a won battle brings.
    rows = []
    for t in range(3):
        s, copies, mods = take(t, k)
        rows.append(["%d" % (t + 1), "%d" % (PIPS[t] * SALVAGE_PER_PIP), "%d" % round(k * CACHE["salvage"]),
                     "%d" % (ELITES[t] * ELITE_DROP["salvage"] + BOSS_DROP["salvage"]), tens(s), about(s / W[0]),
                     about(copies), about(mods), "%d to %d" % (WIN_BONUS[t] * 50 // CITY_GATE, WIN_BONUS[t] * (CITY_GATE - 15) // CITY_GATE)])
    table("1. What a won battle brings, by tier, and what its maker pays",
          ["Tier", "The kills' salvage", "The caches'", "The elites' and the boss's drops", "Salvage in all", "Against tier one's",
           "Component copies", "Modules", "The bonus, a gate at a third to a scratched one"], rows)

    # 2. The prices in wins.
    rows = []
    for t in range(3):
        rows.append(["%d" % (t + 1), about(CHASSIS[t] / W[t]), about(SQUAD * upgrade_price(t) / W[t - 1]) if t else "",
                     about(rush_price(t) / W[t]), about(COMPONENT[t] / W[t]), about(MODULE / W[t]),
                     about(BASIC[t] / W[t]) if BASIC[t] else "none", about(W[t] / COMPONENT[t]),
                     tens(take(t, k)[1] * COMPONENT[t] / SELL)])
    table("2. The shelf's prices as shares of a won battle's salvage at their tier",
          ["Tier", "A chassis", "Four machines up into it, in wins of the tier left", "A rush", "A component", "A module", "A basic",
           "Shelf components a win buys", "A win's copies sold, in salvage"], rows)

    # 3. A clean run: every battle won, nothing let through.
    rows = []
    field = sum(W[tier_of(c)] for c in range(FINALE_AT))
    copies = sum(take(tier_of(c), k)[1] for c in range(FINALE_AT))
    bonus = sum(WIN_BONUS[tier_of(c)] for c in range(FINALE_AT))
    for roster in (4, 5, 6):
        spare_cost = sum(CHASSIS[min(2, n)] for n in range(roster - SQUAD))   # a spare at tier one, the next at two
        ups = roster * (upgrade_price(1) + upgrade_price(2))
        worn = roster * hp
        sold = max(0.0, copies - worn) * COMPONENT[1] / SELL
        left = START_SALVAGE + field + bonus + sold - ups - spare_cost
        rows.append(["%d" % roster, tens(field), "%d" % bonus, tens(sold), "%d" % ups, "%d" % spare_cost, tens(left),
                     about(left / (FINALE_AT * COMPONENT[1])), "%d of %d" % (min(worn, round(copies)), worn)])
    table("3. A run that wins all twelve with no gate lost: its purse, by the roster it keeps",
          ["Roster", "Salvage from the field", "The bonus, every one whole", "From the spare copies sold", "Upgrades", "The spares", "Left for the shelf",
           "Tier-two pieces a visit it buys", "Hardpoints the finds alone fill"], rows)

    # 4. The benches: what a run finds when every find is one item.
    benches = [("today's content", [16, 10, 2]), ("a bench of forty", [16, 16, 8]), ("fifty", [20, 20, 10]), ("seventy-five", [30, 30, 15])]
    rows = []
    for name, comp in benches:
        for caches in (1.0, 2.0, 3.0):
            per_tier = [4 * (take(t, caches)[1] + 1.0 / 3.0) for t in range(3)]   # and the offer's piece a win in three
            found = sum(per_tier)
            kinds = sum(n * (1 - (1 - 1.0 / n) ** d) for n, d in zip(comp, per_tier))
            rows.append([name if caches == 1.0 else "", "%g" % caches, "about %d" % round(found), "about %d" % round(kinds),
                         "about %d" % round(found - kinds), "%d" % (SQUAD * hp)])
    table("4. What a run that wins all twelve finds, every find one item (a cache's, a drop's, the offer's piece a win in three)",
          ["Bench, blueprints a tier past the basics", "Caches a battle", "Component copies", "Different pieces", "Second and later copies, by luck",
           "Hardpoints in a squad of four"], rows)

    # 5. A losing run.
    rows = []
    for label, kw in (("no spare, a rush to field four", {}),
                      ("spares bought when the purse allows", {"spares": True}),
                      ("spares, and a lost battle conceded one time in two", {"spares": True, "withdraws": 0.5}),
                      ("no spare and never a rush", {"rushes": False})):
        for p in (0.9, 0.75, 0.6):
            rs = runs(T, a.seed, p, caches=k, **kw)
            rows.append([label if p == 0.9 else "", "%d%%" % round(p * 100), band([r.battles for r in rs]), band([r.wins for r in rs]),
                         band([sum(r.fallen) for r in rs]), "%d%%" % round(sum(1 for r in rs if r.lost) * 100.0 / len(rs)),
                         band([r.earned for r in rs]), band([r.bonus for r in rs]), band([r.rushed for r in rs]), band([r.bought for r in rs]),
                         band([r.spent["upgrade"] for r in rs]), band([r.purse for r in rs])])
    table("5. A run that loses battles: the middle half of %d runs" % T,
          ["The player", "A full squad wins", "Battles", "Wins", "Cities fallen", "Runs lost before the finale", "Salvage earned", "Of it, the bonus",
           "Rushes", "Spares bought", "Spent on upgrades", "Left at the end"], rows)

    # 6. The performance bonus against a win's field salvage, and a repair.
    rows = []
    for points in (0, 15, 50, 100, 150):
        rows.append(["%d of %d" % (points, CITY_GATE)] + ["%d (%s%%)" % (WIN_BONUS[t] * (CITY_GATE - points) // CITY_GATE, about(WIN_BONUS[t] * (CITY_GATE - points) / CITY_GATE / W[t] * 100)) for t in range(3)])
    rows.append(["a cache's salvage is worth"] + ["%d gate points of bonus" % round(CACHE["salvage"] * CITY_GATE / WIN_BONUS[t]) for t in range(3)])
    rows.append(["repairing that much with no rift open"] + ["%d salvage a point" % REPAIR] * 3)
    table("6. The performance bonus by the gate lost at the battle's end (and as a share of the battle's field salvage), by tier", ["Gate lost", "Tier one", "Tier two", "Tier three"], rows)


if __name__ == "__main__":
    main()
