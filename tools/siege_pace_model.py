#!/usr/bin/env python3
"""A small model of the siege battery's charge and of its barrage, apart from the game's content.

Ryan, 29 November: "every time its die rolls, and every time another machine commits a die on
it, it gains Power (resource). Enough power grants it a Charge. It can hold two Charges ...
each cannon consumes 1 Charge to fire, then goes on cooldown. However, if two Charges are
available, the cannon consume both for a boosted effect."

One battery in a fight of so many rounds. Its die holds the two cannons and its hardpoints,
every entry equally likely, and a reroll lands on any other entry. Power: 1 for every roll of
its die (the round's roll and each team reroll it is unlocked and unspent for) and 1 for every
ally's use aimed at it, which lands before the battery acts and leaves its die where it is. A
Charge for so many Power, two held, Power past the cap lost. A cannon fires on one Charge,
plain, or spends both when two are held, boosted, unasked; then it is dark for the rest of its
round and the rounds its cooldown prints. Each fight starts empty. The player rerolls a cannon
it will not or cannot fire, and rerolls a hardpoint to look for a cannon once it holds the
Charge it fires on. Nothing else of the game is here: no foes, no targets, no heat, no damage.
So it says how often the cannons can fire and how much Power the cap loses, never what a shot
is worth or when one should be fired.

    python3 tools/siege_pace_model.py
    python3 tools/siege_pace_model.py --per-charge 4 --rounds 8 --hardpoints 3 --cooldowns 1/2

What it prints, by how the team feeds it (its round roll alone; a reroll a round and an ally's
use every other round; two rerolls and a use every round) and how the player fires (whenever a
cannon is live, or boosted only): the round of the first shot (the median), plain and boosted
shots a fight, the share of fights with no shot, and the Power the cap loses a fight.

--barrage models the barrage-first battery of Claude's second round of 30 November in its place
(Ryan, that day: "I think the continuous barrage is a cool hook, we should lean into that"). One
gun and its hardpoints on the die. The gun, spent, lays a barrage on the foes it strikes, and it
stands until the gun lights again (--gun-cooldown, the rest of its round and that many after);
while it stands, every roll of the battery's die and every ally's use on it fires a salvo on
them. The player rerolls the battery's unspent die for salvos while a barrage stands, hunts the
gun with rerolls once it is lit and none stands, and lays it whenever it shows lit; an ally's use
lands after the battery's spend. It prints the round of the first barrage, the share of rounds a
barrage stands, and the salvos a fight, never what a salvo is worth.

    python3 tools/siege_pace_model.py --barrage --rounds 8 --hardpoints 5
"""
import argparse
import random
import statistics


def fight(rounds, per_charge, hardpoints, rerolls, commit_chance, boost_only, cooldowns, seed):
    rng = random.Random(seed)
    entries = ["P", "S"] + ["h%d" % i for i in range(hardpoints)]
    state = {"power": 0, "charges": 0, "lost": 0}
    dark_through = {"P": 0, "S": 0}
    shots = []

    def gain():
        if state["charges"] >= 2:
            state["lost"] += 1
            return
        state["power"] += 1
        if state["power"] >= per_charge:
            state["power"] -= per_charge
            state["charges"] += 1

    for rnd in range(1, rounds + 1):
        face = rng.choice(entries)
        gain()
        if rng.random() < commit_chance:
            gain()
        left = rerolls
        while True:
            cannon = face in dark_through
            live = cannon and rnd > dark_through[face] and state["charges"] >= 1
            if live and (not boost_only or state["charges"] == 2):
                boosted = state["charges"] == 2
                state["charges"] -= 2 if boosted else 1
                dark_through[face] = rnd + cooldowns[1 if boosted else 0]
                shots.append((rnd, boosted))
                break
            hunting = not cannon and state["charges"] >= (2 if boost_only else 1)
            if left > 0 and (cannon or hunting):
                left -= 1
                face = rng.choice([e for e in entries if e != face])
                gain()
                continue
            break
    return shots, state["lost"]


def barrage_fight(rounds, hardpoints, rerolls, commit_chance, gun_cooldown, seed):
    rng = random.Random(seed)
    entries = ["G"] + ["h%d" % i for i in range(hardpoints)]
    dark_through = 0
    up = False
    salvos = up_rounds = 0
    first = None
    for rnd in range(1, rounds + 1):
        if up and rnd > dark_through:
            up = False                       # the gun lit at the last END TURN: the barrage lifts
        face = rng.choice(entries)
        if up:
            salvos += 1                      # the round's roll
        left = rerolls
        while True:
            if face == "G" and rnd > dark_through and not up:
                up = True
                dark_through = rnd + gun_cooldown
                first = first or rnd
                break                        # laid, the battery's action
            hunting = not up and rnd > dark_through
            if left > 0 and (up or face == "G" or hunting):
                left -= 1
                face = rng.choice([e for e in entries if e != face])
                if up:
                    salvos += 1
                continue
            break                            # it spends the hardpoint showing
        if up and rng.random() < commit_chance:
            salvos += 1                      # an ally's use on it
        if up:
            up_rounds += 1
    return salvos, up_rounds, first


FEEDS = [
    ("its round roll alone", 0, 0.0),
    ("a reroll a round, a use every other round", 1, 0.5),
    ("two rerolls and a use every round", 2, 1.0),
]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--per-charge", type=int, default=3, help="Power a Charge")
    ap.add_argument("--rounds", type=int, default=6)
    ap.add_argument("--hardpoints", type=int, default=4)
    ap.add_argument("--cooldowns", default="1/2", help="plain/boosted")
    ap.add_argument("--fights", type=int, default=4000)
    ap.add_argument("--barrage", action="store_true", help="the barrage-first battery in place of the charge")
    ap.add_argument("--gun-cooldown", type=int, default=2)
    a = ap.parse_args()
    if a.barrage:
        print("The gun and %d hardpoints, %d rounds, the gun's cooldown %d, %d fights a row\n"
              % (a.hardpoints, a.rounds, a.gun_cooldown, a.fights))
        print("| fed by | first barrage | rounds a barrage stands | salvos a fight | salvos a round it stands |")
        print("|---|---|---|---|---|")
        for name, rerolls, commit in FEEDS:
            first, up, salvos = [], [], []
            for seed in range(a.fights):
                s_, u, f = barrage_fight(a.rounds, a.hardpoints, rerolls, commit, a.gun_cooldown, seed)
                salvos.append(s_)
                up.append(u)
                first.append(f)
            laid = sorted(f for f in first if f is not None)
            med = str(laid[len(laid) // 2]) if laid else "-"
            mu = statistics.mean(up)
            print("| %s | %s | %d%% | %.1f | %.1f |" % (name, med, round(100 * mu / a.rounds),
                  statistics.mean(salvos), statistics.mean(salvos) / mu if mu else 0.0))
        return
    cds = tuple(int(x) for x in a.cooldowns.split("/"))
    print("%d Power a Charge, %d rounds, %d hardpoints, cooldowns %d/%d, %d fights a row\n"
          % (a.per_charge, a.rounds, a.hardpoints, cds[0], cds[1], a.fights))
    print("| fed by | fires | first shot | plain | boosted | no shot | Power lost at the cap |")
    print("|---|---|---|---|---|---|---|")
    for name, rerolls, commit in FEEDS:
        for boost_only in (False, True):
            first, plain, boosted, lost = [], [], [], []
            for seed in range(a.fights):
                shots, l = fight(a.rounds, a.per_charge, a.hardpoints, rerolls, commit,
                                 boost_only, cds, seed)
                first.append(shots[0][0] if shots else None)
                plain.append(sum(not b for _, b in shots))
                boosted.append(sum(b for _, b in shots))
                lost.append(l)
            fired = sorted(f for f in first if f is not None)
            med = str(fired[len(fired) // 2]) if fired else "-"
            none = sum(f is None for f in first) / a.fights
            print("| %s | %s | %s | %.1f | %.1f | %d%% | %.1f |"
                  % (name, "boosted only" if boost_only else "whenever live", med,
                     statistics.mean(plain), statistics.mean(boosted), round(none * 100),
                     statistics.mean(lost)))


if __name__ == "__main__":
    main()
