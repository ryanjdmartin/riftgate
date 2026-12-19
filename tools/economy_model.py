#!/usr/bin/env python3
"""The campaign's economy as a shape, apart from content. It decides nothing and prices nothing.

Ryan, 16 December: a first look at the economy, to "at least form a shape of how it's going to
look"; "our component and module benches and such aren't actually done, so it would be really
rough". So the benches are parameters here, and every read is a band or a ratio.

What it holds of the game is the campaign's own arithmetic (docs/rules.md, The campaign;
sim/campaign.gd), every figure a placeholder there:

  - The Convergence: twelve points before the finale, a tier every four, a point a battle or a
    stand-down and one more for each city that falls. Two rifts open at tier one, three at
    tier two, four at tier three; an unfought rift bleeds its city 50 of 200; a fallen city
    drains the capital 25 of 300 a point; a won city is whole and quiet a point.
  - A won battle pays 18 salvage a pip of menace and 100 Favour less a point a gate point
    lost, then a research token (one of three blueprints) and the maker's offer (one of a
    chassis, a component copy and a module). The pips are the Rupture's size and the boss's
    four (docs/measurements.md, 11 November: 13 to 17 at tier one, 20 to 24 at tier two, 28 at
    tier three), so a won battle's kills grow by tier with no rate set on them.
  - A wipe wrecks the squad; the horde strikes the gate once for a quarter and 5 more a point
    of Convergence; held, the kills' salvage is kept and no Favour is paid; fallen, nothing.
    A wreck sits out one point unless rushed for 100 Favour.
  - A blueprint builds a copy for 30, 60 or 120 salvage by tier, a machine is bought up a tier
    for 60, and the capital's gate mends at 5 salvage a point.

What it does not hold: any piece, any chassis, any fight. A battle is a coin of one weight, a
squad one machine short pays for it steeply (the foes' line reads a fight met a machine short
at four to six times its price), and a purchase is counted, never valued. So it says how many
things a run can buy and when, what a loss takes away, and how the benches' size moves both;
never whether a price is right.

    python3 tools/economy_model.py                  # the tables, as markdown
    python3 tools/economy_model.py --trials 8000    # steadier bands
    python3 tools/economy_model.py --components 24,24,12 --modules 12,12,6 --hardpoints 4
    python3 tools/economy_model.py --caches 3       # the caches a battle claims, for tables 8 to 10

Tables 8 to 10 read the run without found blueprints (Ryan, 16 December: "Do we even want
blueprints anymore?"; "selling or scrapping components and modules, and playing up the
procurement store more as a core piece"): what a run finds when every find is one item, where
its salvage goes by what is built, and what a trade-in pays beside the Council's fees.

Tables 11 and 12 read the run as decided on 18 December, which the engine does not yet play:
one currency, salvage, no fee for a win; the city's maker billing the battle's salvage for the
gate's damage; a rush bought with salvage; a fallen city taking a quarter of the capital's
gate, the fourth losing the run, with no drain and no repair. Tables 1 to 10 keep the two
purses and the mended capital they were read on.
"""
import argparse
import random

# The campaign's arithmetic (sim/campaign.gd), placeholders all.
FINALE_AT = 12
TIER_EVERY = 4
CITY_GATE = 200
CAPITAL_GATE = 300
BLEED = 50
DRAIN = 25
SALVAGE_PER_PIP = 18
FAVOUR_PER_WIN = 100
START_FAVOUR = 100
RUSH = 100
REPAIR = 5
BUILD = [30, 60, 120]
UPGRADE = 60
SQUAD = 4
# A won battle's pips by tier: the Rupture's size at the tier's middle and the boss's four.
PIPS = [15 + 4, 22 + 4, 28 + 4]
# What the field's caches add to a battle that claims two of its five (content/loot.json:
# 10 to 40 salvage a cache). A guess at a player's reach, a parameter.
LOOT = 50


def tier_of(c):
    return min(2, c // TIER_EVERY)


def won_salvage(t, rate=None):
    r = rate[t] if rate else SALVAGE_PER_PIP
    return PIPS[t] * r + LOOT


# Three shapes of price, each a build's price by tier and an upgrade's (into tiers two and
# three), in salvage. The first is the engine's. The second keeps the engine's pay and sets a
# build so a won battle at its tier buys about two and a half, and an upgrade at a quarter of a
# win of the tier it leaves ("cheap", the bible's tiers row: the four together one win's pay).
# The third keeps the engine's ladder of 1, 2, 4 and lifts the pay a pip by tier to match.
def shapes():
    ten = lambda x: int(round(x / 10.0) * 10)
    w = [won_salvage(t) for t in range(3)]
    lean = [ten(x / 2.5) for x in w]
    ladder = [lean[0], lean[0] * 2, lean[0] * 4]
    rate = [int(round((ladder[t] * 2.5 - LOOT) / PIPS[t])) for t in range(3)]
    w2 = [won_salvage(t, rate) for t in range(3)]
    return [
        {"name": "the placeholders", "build": BUILD, "upgrade": [0, UPGRADE, UPGRADE], "rate": None},
        {"name": "a win buys two or three, the pay as it is", "build": lean, "upgrade": [0, ten(w[0] / 4), ten(w[1] / 4)], "rate": None},
        {"name": "a win buys two or three, a ladder of 1, 2, 4", "build": ladder, "upgrade": [0, ten(w2[0] / 4), ten(w2[1] / 4)], "rate": rate},
    ]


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
    return (f(lo) if lo == hi else "%s to %s" % (f(lo), f(hi))) + unit


def about(x):
    """A ratio said coarsely."""
    if x >= 10:
        return "%d" % round(x)
    if round(x, 1) >= 3:
        return "%.0f" % x
    return "%.1f" % x


# ---- One run of the Convergence ------------------------------------------------------------

class Run:
    """A run played by a coin. `p` is a full squad's chance at a battle; a squad short of four
    wins p * (ready / 4) ** short_cost. The player fights the front nearest to falling, rushes
    a wreck while Favour lasts (if `rushes`), stands down when fewer than `least` are ready,
    and mends the capital first (if `mends`). `spares` is the machines past four it holds from
    the point given, as offers taken or bought: [(point, count), ...]."""

    def __init__(self, rng, p, shape, spares=(), rushes=True, mends=True, least=3, short_cost=2.0,
                 wreck_on_win=0.1, win_gate_loss=15, held_share=0.5, slope=0.0, clean=None,
                 one=False, fee=1.0, rush_price=RUSH, wipe_falls=False):
        self.wipe_falls = wipe_falls   # 19 December: a wiped squad's city falls outright
        # one: the single purse of 18 December (the module's note on tables 11 and 12).
        self.one, self.fee, self.rush_price = one, fee, rush_price
        self.rush_spent = 0
        self.rng, self.p, self.shape = rng, p, shape
        self.spares, self.rushes, self.mends, self.least = spares, rushes, mends, least
        self.short_cost, self.wreck_on_win, self.win_gate_loss, self.held_share = short_cost, wreck_on_win, win_gate_loss, held_share
        self.slope, self.clean = slope, clean
        self.c = 0
        self.gates = [CITY_GATE] * 4
        self.rift = [False] * 4
        self.quiet = [0] * 4
        self.fallen = [False] * 4
        self.capital = CAPITAL_GATE
        self.salvage = 0
        self.favour = START_FAVOUR
        self.earned = 0          # salvage earned, all of it
        self.free = 0            # salvage left for the team after the capital
        self.favour_earned = 0
        self.picks = 0           # tokens and offers taken
        self.wins = self.battles = self.stands = self.rushed = self.short = 0
        self.shop = []           # points each wreck still sits out
        self.free_by_tier = [0, 0, 0]
        self.wins_by_tier = [0, 0, 0]
        self.lost = False
        self.open_rifts()

    def open_rifts(self):
        want = 2 + tier_of(self.c)
        can = [i for i in range(4) if not self.fallen[i] and not self.rift[i] and self.quiet[i] == 0]
        self.rng.shuffle(can)
        while sum(self.rift) < want and can:
            self.rift[can.pop()] = True

    def roster(self):
        return SQUAD + sum(n for at, n in self.spares if self.c >= at)

    def due(self):
        return self.c >= FINALE_AT - sum(self.fallen)

    def step(self):
        t = tier_of(self.c)
        ready = self.roster() - len(self.shop)
        # A rush is bought only where it fields a full squad: three rushed to fight one short
        # is Favour spent on a battle the short squad mostly loses.
        need = min(SQUAD, self.roster()) - ready
        if self.one and self.rushes and 0 < need <= len(self.shop) and self.salvage >= need * self.rush_price:
            self.salvage -= need * self.rush_price
            self.rush_spent += need * self.rush_price
            self.shop = self.shop[need:]
            self.rushed += need
            ready += need
        elif not self.one and self.rushes and 0 < need <= len(self.shop) and self.favour >= need * RUSH:
            self.favour -= need * RUSH
            self.shop = self.shop[need:]
            self.rushed += need
            ready += need
        fronts = [i for i in range(4) if self.rift[i]]
        fought = -1
        if ready >= self.least and fronts:
            fought = min(fronts, key=lambda i: self.gates[i])
            fielded = min(SQUAD, ready)
            p = self.p
            if self.slope and self.clean:
                # A run behind on what it has earned for the team fights the worse for it.
                behind = 1.0 - min(1.0, (self.free + 1.0) / (self.clean[self.c] + 1.0))
                p = max(0.0, p - self.slope * behind)
            if fielded < SQUAD:
                self.short += 1
                p *= (fielded / SQUAD) ** self.short_cost
            self.battles += 1
            self.shop = [n - 1 for n in self.shop if n > 1]
            if self.rng.random() < p:
                self.wins += 1
                self.wins_by_tier[t] += 1
                pay = won_salvage(t, self.shape["rate"])
                if self.one:
                    pay = max(0, pay - int(self.fee * self.win_gate_loss))
                self.gain(pay, t)
                fee = max(0, FAVOUR_PER_WIN - self.win_gate_loss)
                self.favour += fee
                self.favour_earned += fee
                self.picks += 2
                self.gates[fought] = CITY_GATE
                self.rift[fought] = False
                self.quiet[fought] = 2   # counted down once below, so quiet through the next point
                self.shop += [1] * sum(1 for _ in range(fielded) if self.rng.random() < self.wreck_on_win)
            else:
                self.gates[fought] -= CITY_GATE if self.wipe_falls else CITY_GATE // 4 + 5 * self.c
                self.shop += [1] * fielded
                if self.gates[fought] <= 0:
                    self.fall(fought)
                else:
                    self.gain(int(won_salvage(t, self.shape["rate"]) * self.held_share), t)
        else:
            self.stands += 1
            self.shop = [n - 1 for n in self.shop if n > 1]
        for i in range(4):
            if self.rift[i] and i != fought and not self.fallen[i]:
                self.gates[i] -= BLEED
                if self.gates[i] <= 0:
                    self.fall(i)
        if self.one:
            # A quarter of the capital's gate a fallen city, nothing between, nothing mended;
            # the purse is kept, so a rush can be paid from what earlier battles banked.
            self.capital = CAPITAL_GATE - (CAPITAL_GATE // 4) * sum(self.fallen)
            self.free = self.earned - self.rush_spent
        else:
            self.capital -= DRAIN * sum(self.fallen)
            if self.mends and self.capital < CAPITAL_GATE:
                spend = min(self.salvage, (CAPITAL_GATE - self.capital) * REPAIR)
                self.salvage -= spend
                self.capital += spend // REPAIR
            self.free += self.salvage
            self.free_by_tier[t] += self.salvage
            self.salvage = 0
        if self.capital <= 0:
            self.lost = True
        self.c += 1
        self.quiet = [max(0, q - 1) for q in self.quiet]
        self.open_rifts()

    def gain(self, n, t):
        self.salvage += n
        self.earned += n

    def fall(self, i):
        self.fallen[i] = True
        self.rift[i] = False
        self.gates[i] = 0

    def play(self):
        while not self.due() and not self.lost:
            self.step()
        return self


def runs(trials, seed, **kw):
    rng = random.Random(seed)
    return [Run(rng, **kw).play() for _ in range(trials)]


def clean_curve(shape):
    """What a run that wins everything has earned for the team by each point."""
    r = Run(random.Random(1), 1.0, shape, wreck_on_win=0.0)
    out = [0]
    while not r.due():
        r.step()
        out.append(r.free)
    return out + [out[-1]] * 4


# ---- The tables ----------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trials", type=int, default=4000)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--components", default="", help="the blueprints a tier holds past the basics, as a,b,c; empty for the benches' table")
    ap.add_argument("--modules", default="", help="the modules a tier holds, as a,b,c")
    ap.add_argument("--hardpoints", type=int, default=4, help="the free hardpoints of a machine")
    ap.add_argument("--module-slots", type=int, default=2)
    ap.add_argument("--caches", type=float, default=2.0, help="the caches a battle claims, of its five")
    a = ap.parse_args()
    T = a.trials
    hp, ms = a.hardpoints, a.module_slots
    S = shapes()

    print("The campaign's economy as a shape, apart from content: %d runs a cell, seed %d. Every figure the engine's is a placeholder; read the bands and the ratios." % (T, a.seed))

    # 1. What a won battle pays.
    rows = []
    for t in range(3):
        w = won_salvage(t)
        rows.append(["%d" % (t + 1), "%d and the boss's 4" % (PIPS[t] - 4), "about %d" % (round(w / 10) * 10),
                     about(w / won_salvage(0)), "100 less the gate's loss", "a token and an offer"])
    table("1. What a won battle pays, by tier (the engine's placeholders)",
          ["Tier", "Pips killed", "Salvage, with two caches", "Against tier one's", "Favour", "Picks"], rows)

    # 2. A full kit against a tier's income.
    rows = []
    for s in S:
        for t in range(3):
            w = won_salvage(t, s["rate"])
            kit = SQUAD * hp * s["build"][t] + SQUAD * s["upgrade"][t]
            rows.append([s["name"] if t == 0 else "", "%d" % (t + 1), "%d" % s["build"][t], ("%d" % s["upgrade"][t]) if t else "",
                         about(w / s["build"][t]), about(kit / w),
                         about(w / s["build"][t - 1]) if t > 0 else "",
                         about(w / REPAIR / CAPITAL_GATE * 100) + "%"])
    table("2. A won battle against the prices: a squad of %d, %d free hardpoints a machine" % (SQUAD, hp),
          ["Shape", "Tier", "A build", "An upgrade into it", "Builds a win buys at its tier", "Wins to build every hardpoint anew and buy the four up",
           "Builds of the tier under", "Of the capital's gate a win mends"], rows)

    # 3. Purchases a run that wins everything.
    rows = []
    for s in S:
        r = Run(random.Random(1), 1.0, s, wreck_on_win=0.0).play()
        ups = sum(SQUAD * s["upgrade"][t] for t in (1, 2))
        n = 0
        for t in range(3):
            left = r.free_by_tier[t] - SQUAD * s["upgrade"][t]
            n += left / s["build"][t]
        rows.append([s["name"], "%d" % r.wins, "about %d" % (round(r.free / 100) * 100), about(ups / r.free * 100) + "%",
                     "about %d" % (round(n / 5) * 5), about(n / r.wins), "%d" % (SQUAD * hp), "about %d" % (round(r.favour / 100) * 100)])
    table("3. A run that wins every battle and never mends the capital: what its salvage buys",
          ["Shape", "Wins before the finale", "Salvage", "Share the eight upgrades take", "Builds at the tier it stands in",
           "A hangar visit", "Hardpoints in the squad", "Favour, nothing to spend it on"], rows)

    # 4. The benches: what the tokens reach.
    benches = [("today's content", [16, 10, 2], [6, 8, 3]), ("a bench of forty", [16, 16, 8], [10, 10, 4]),
               ("his fifty", [20, 20, 10], [12, 12, 6]), ("his seventy-five", [30, 30, 15], [16, 16, 8])]
    if a.components:
        benches = [("as asked", [int(x) for x in a.components.split(",")], [int(x) for x in (a.modules or "12,12,6").split(",")])]
    rows = []
    for name, comp, mods in benches:
        held = 12   # a token a win, twelve wins before the finale
        seen = ["%d of %d" % (min(comp[t], 12), comp[t]) for t in range(3)]
        spill = max(0, 4 - comp[2])
        total = sum(comp)
        rows.append([name, "%d, %d, %d" % tuple(comp), ", ".join(seen), about(held / total * 100) + "%",
                     "%d" % spill, "%d" % (SQUAD * hp), about(SQUAD * hp / held)])
    table("4. The benches as parameters: twelve tokens, one of three each, four a tier",
          ["Bench", "Blueprints a tier, past the basics", "Shown by a tier's tokens", "Of the bench a run comes to hold",
           "Tier-three tokens that fall to tier two", "Hardpoints in the squad", "Hardpoints a blueprint held"], rows)

    # 5. Modules both ways.
    rows = []
    slots = SQUAD * ms
    for name, comp, mods in benches:
        m, c = sum(mods), sum(comp)
        # A: a module has a blueprint, dealt by the tokens with the components'.
        share = m / (m + c)
        a_prints = 12 * share
        # B: each module one item: the offer's (taken one win in three), the field's rarest cache, the shelf.
        for found, label in ((4, "the offer alone, taken a win in three"), (8, "and a module on the shelf every third visit"), (12, "and one a battle from all sources")):
            rows.append([name if found == 4 else "", label, "%d of %d" % (min(found, slots), slots),
                         about(found / m * 100) + "%", "%d" % max(0, found - slots)])
        rows.append(["", "a blueprint each, in the tokens", "%d of %d by the first build" % (slots, slots),
                     "%s%% as blueprints (%s tokens of 12, taken from the components')" % (about(a_prints / m * 100), about(a_prints)), "none: a copy is a build"])
    table("5. Modules both ways: %d slots in the squad" % slots,
          ["Bench", "Where a module comes from", "Slots a run fills", "Of the modules' bench a run holds", "Modules past its slots, the choice"], rows)

    # 6. A losing run.
    lean = S[1]
    clean = clean_curve(lean)
    base = runs(1, a.seed, p=1.0, shape=lean, wreck_on_win=0.0)[0]
    rows = []
    for label, kw in (
        ("no spare machine", {}),
        ("a fifth machine from the fifth point", {"spares": ((4, 1),)}),
        ("a fifth from the second, a sixth from the sixth", {"spares": ((1, 1), (5, 1))}),
        ("no spare, and never a rush", {"rushes": False}),
        ("no spare, and the capital never mended", {"mends": False}),
        ("no spare, and behind is weaker (the spiral)", {"slope": 0.4, "clean": clean}),
        ("a fifth and a sixth, and behind is weaker", {"spares": ((1, 1), (5, 1)), "slope": 0.4, "clean": clean}),
    ):
        for p in (0.9, 0.75, 0.6):
            rs = runs(T, a.seed, p=p, shape=lean, **kw)
            rows.append([label if p == 0.9 else "", "%d%%" % round(p * 100),
                         band([r.wins for r in rs]), band([r.stands for r in rs]), band([r.short for r in rs]),
                         band([sum(r.fallen) for r in rs]),
                         band([r.free / base.free * 100 for r in rs], "%"),
                         band([(r.earned - r.free) / max(1, r.earned) * 100 for r in rs], "%"),
                         band([r.favour_earned / base.favour_earned * 100 for r in rs], "%"),
                         band([r.rushed for r in rs]),
                         band([max(0, r.capital) for r in rs])])
    table("6. A run that loses battles, against the run that wins them all (%d wins): the middle half of %d runs" % (base.wins, T),
          ["The roster", "A full squad wins", "Wins", "Stand-downs", "Battles fought short", "Cities fallen",
           "Salvage left for the team, of the clean run's", "Of its salvage, into the capital's gate", "Favour earned, of the clean run's",
           "Rushes", "The capital's gate at the finale, of %d" % CAPITAL_GATE], rows)

    # 7. What one loss costs, in wins' pay.
    rows = []
    for c in (1, 5, 9):
        t = tier_of(c)
        w = won_salvage(t)
        toll = CITY_GATE // 4 + 5 * c
        left = FINALE_AT - c - 2
        drain = DRAIN * max(0, left)
        rows.append(["%d" % (FINALE_AT - c), "%d of %d" % (toll, CITY_GATE), "%d" % (-(-CITY_GATE // toll)),
                     "a win's salvage and Favour, a token, an offer", "4 wins' Favour, or a point of the Convergence",
                     "%d of %d" % (min(CAPITAL_GATE, drain), CAPITAL_GATE), about(DRAIN * REPAIR / w), "1"])
    table("7. What one wipe costs, and one fallen city, by when (the engine's placeholders)",
          ["The Convergence reads", "The horde's strike on the gate", "Wipes a whole gate stands", "The wipe forgoes",
           "Its four wrecks cost", "A city fallen then drains the capital by the finale", "Wins' salvage a point to mend that drain", "Points it takes off the run"], rows)

    # 8 to 10. Without found blueprints (Ryan, 16 December: "Do we even want blueprints
    # anymore?"): what a run finds, where its salvage goes, and what a trade-in pays.
    COPIES = 1.5   # a cache's component copies (content/loot.json: one or two)
    per_tier = lambda caches: 4 * (caches * COPIES + 1 + 1.0 / 3)   # loot, a token as a piece, the offer's piece a win in three
    rows = []
    for name, comp, mods in benches:
        for caches in (1.0, a.caches, 3.0) if a.caches not in (1.0, 3.0) else (1.0, 2.0, 3.0):
            d = per_tier(caches)
            distinct = [n * (1 - (1 - 1.0 / n) ** d) for n in comp]
            found, kinds = 3 * d, sum(distinct)
            rows.append([name if caches == 1.0 else "", "%g" % caches, "about %d" % round(found), "%d" % (SQUAD * hp),
                         "about %d" % round(kinds), "about %d" % round(found - kinds),
                         "about %d" % round(found - SQUAD * hp)])
    table("8. Every find one item, no blueprint: what a run that wins all twelve finds (a token a piece, the offer's piece a win in three)",
          ["Bench", "Caches claimed a battle", "Component copies found", "Hardpoints in the squad", "Different pieces among them",
           "Second and later copies, by luck", "Copies past the hardpoints"], rows)

    lean = S[1]
    r = Run(random.Random(1), 1.0, lean, wreck_on_win=0.0).play()
    ups = sum(SQUAD * lean["upgrade"][t] for t in (1, 2)) / r.free
    def basics(share):
        return sum(share * SQUAD * hp * lean["build"][t] for t in range(3)) / r.free
    rows = [
        ["found blueprints (section 3's shape)", "upgrades, and a build of anything held", "%s%%" % about(ups * 100), "all of the rest, about 25 builds", "none"],
        ["basics built at each tier, a quarter of the hardpoints", "upgrades, and a tier's basics", "%s%%" % about(ups * 100), "%s%%" % about(basics(0.25) * 100), "%s%%" % about((1 - ups - basics(0.25)) * 100)],
        ["basics built at each tier, half the hardpoints", "upgrades, and a tier's basics", "%s%%" % about(ups * 100), "%s%%" % about(basics(0.5) * 100), "%s%%" % about((1 - ups - basics(0.5)) * 100)],
        ["no building, the shelf alone", "upgrades", "%s%%" % about(ups * 100), "none", "%s%%" % about((1 - ups) * 100)],
    ]
    table("9. Where a clean run's salvage goes, by what is built (the prices of the second shape)",
          ["What is built", "Salvage buys", "The eight upgrades", "Builds", "Left for the wall, or for nothing"], rows)

    rows = []
    fees = r.favour_earned / (FAVOUR_PER_WIN - 15.0)   # in wins' Favour
    price = 0.75   # a component on the shelf, in wins' Favour (section 3: a half to one, by tier)
    for caches in (1.0, 2.0, 3.0):
        spare = max(0.0, 3 * per_tier(caches) - SQUAD * hp)
        cells = []
        for frac in (0.125, 0.25, 0.5):
            got = spare * price * frac
            cells.append("%s wins' Favour, %s%% on the fees" % (about(got), about(got / fees * 100)))
        rows.append(["%g" % caches, "about %d" % round(spare)] + cells + [about(spare * price * 0.25 / price)])
    table("10. A trade-in: every copy past the hardpoints sold back, against a run's %d wins of fees (a shelf piece at three quarters of a win)" % round(fees),
          ["Caches claimed a battle", "Copies to sell", "Sold at an eighth of the shelf's price", "At a quarter", "At a half",
           "Shelf pieces the quarter buys back"], rows)

    # 11 and 12. The run as decided on 18 December: one purse, the damage fee, the capital by
    # quarters. The rush at a quarter of a tier-one win's salvage, a placeholder of the model's.
    rush = int(round(won_salvage(0) / 4.0 / 10) * 10)
    one = dict(shape=lean, one=True, rush_price=rush)
    base1 = runs(1, a.seed, p=1.0, wreck_on_win=0.0, win_gate_loss=0, **one)[0]
    rows = []
    w0 = won_salvage(0)
    for label, kw in (("no spare machine, a rush a quarter of a tier-one win", {}),
                      ("no spare, a rush half a win", {"rush_price": int(w0 / 2)}),
                      ("no spare, a rush a whole win", {"rush_price": int(w0)}),
                      ("a fifth from the second, a sixth from the sixth, a rush a quarter", {"spares": ((1, 1), (5, 1))}),
                      ("a fifth and a sixth, a rush a whole win", {"spares": ((1, 1), (5, 1)), "rush_price": int(w0)}),
                      ("no spare, and never a rush", {"rushes": False})):
        for pw in (0.9, 0.75, 0.6):
            rs = runs(T, a.seed, p=pw, **dict(one, **kw))
            out = sum(1 for r in rs if r.lost)
            rows.append([label if pw == 0.9 else "", "%d%%" % round(pw * 100), band([r.wins for r in rs]), band([r.stands for r in rs]),
                         band([sum(r.fallen) for r in rs]), band([r.free / base1.free * 100 for r in rs], "%"),
                         band([r.rushed for r in rs]), band([r.rush_spent / max(1, r.earned) * 100 for r in rs], "%"),
                         band([max(0, r.capital) for r in rs]), "%d in 10" % round(out / len(rs) * 10) if out * 20 >= len(rs) else "under 1 in 20"])
    table("11. One purse (18 December): a run that loses battles against the run that wins all %d" % base1.wins,
          ["The roster", "A full squad wins", "Wins", "Stand-downs", "Cities fallen", "Salvage left after rushes, of the clean run's",
           "Rushes", "Of its salvage, into rushes", "The capital's gate at the finale, of %d" % CAPITAL_GATE, "Runs lost with the fourth city"], rows)

    rows = []
    for rate in (0.5, 1.0, 2.0, 4.0):
        cells = []
        for loss in (15, 50, 100, 200):
            cells.append("%s%% and %s%%" % (about(min(1.0, rate * loss / won_salvage(0)) * 100), about(min(1.0, rate * loss / won_salvage(2)) * 100)))
        rows.append(["%g" % rate] + cells + [about(LOOT / 2.0 / rate)])
    table("12. The damage fee: what a gate's loss takes of a won battle's salvage, at tier one and at tier three",
          ["Salvage a gate point", "15 points lost of %d" % CITY_GATE, "50", "100", "The whole gate", "Gate points one cache is worth (about %d salvage)" % (LOOT // 2)], rows)

    # 13. A wipe fells the city (19 December), beside the graded loss, on the one purse.
    rows = []
    for label, kw in (("the graded loss, no spare", {}), ("a wipe fells the city, no spare", {"wipe_falls": True}),
                      ("a wipe fells the city, a fifth and a sixth", {"wipe_falls": True, "spares": ((1, 1), (5, 1))})):
        for pw in (0.9, 0.75, 0.6):
            rs = runs(T, a.seed, p=pw, **dict(one, rush_price=200, **kw))
            rows.append([label if pw == 0.9 else "", "%d%%" % round(pw * 100), band([r.battles for r in rs]), band([r.wins for r in rs]),
                         band([sum(r.fallen) for r in rs]), "%d%%" % round(sum(1 for r in rs if r.lost) * 100.0 / len(rs))])
    table("13. A wiped squad's city falls outright, beside the graded loss: one purse, a rush at 200",
          ["The rule", "A full squad wins", "Battles fought", "Wins", "Cities fallen", "Runs lost before the finale"], rows)


if __name__ == "__main__":
    main()
