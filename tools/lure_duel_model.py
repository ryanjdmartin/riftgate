#!/usr/bin/env python3
"""The lure tank's drone as a duel: what its lock buys and costs, by how it ends. Apart from content.

Ryan, 25 November: "It has a drone. setting the drone on a target entangles them together.
Only the lure tank can target the entangled target, and the entangled target can only target
the lure tank." The brief is retired (git show c607809a:docs/briefs/minerva_lure_tank.md); the bible's White Rhino row holds the kit.

The reboot is the rule (docs/rules.md, The reboot), so this plays it: a squad of three, a gun
of 3 for 4 heat on a gauge of 12, a shield that takes a hit first and stays Broken until its
Frame gives a turn to a reboot, bare that turn and whole the next. A standard Frame has shield
8 and hull 24; the tank shield 8, hull 36 and armour 2. A Sprite picks its move by weight and
its target level as the round opens, passing a Frame the hits already picked would wreck.

The packs are tier one's as content has them (25 November), riders left out: the Nob alone, the
Fell Rider alone with its hit on every Frame, the Old Man with two Needlers, the Treant's grove
and the Goblin horde.

The drone's lock, by how it ends:
  none    no drone: the tank is its plate alone
  tight   Ryan's words as written: no other Frame may aim at the entangled Sprite; the drone
          comes home when its Sprite is defeated or its tank reboots, and a Sprite let go that
          way picks again
  slip    another Frame may aim at it, which sends the drone home, dark until its tank reboots;
          a Sprite the tank defeats itself leaves the drone ready, and the lock holds through
          its tank's reboot
  free    as slip, with nothing dark: the drone is ready again at once (the bench's free cover)
Set mid-turn, the lock turns its Sprite's pick onto the tank, as a Lure does. A pick is a
commitment: a Sprite another Frame's aim lets go keeps this round's pick, and lands it on a
tank whose edge against it went with the lock.

The tank's edge against its Sprite: front N, N more armour that meets the hit before the
shield does; plate N, the same armour after the shield, as armour stands everywhere else; half,
the hit halved, rounded up; first, the drone taking its Sprite's first hit; barrier, a Barrier
as the drone is set. Sealed keeps the entangled Sprite's hit on every Frame to the tank alone.
The drone's lure: none; set, the Sprites beside its target turn on the tank the round it is
set (Lure and Spread on the piece); hold, every round the lock holds.

Read a pack's cells against each other, never as a number: this squad has no kit, no rerolls
and no riders, and the Sprites none either (tools/budget_model.py says how far such a squad
sits from the bot's read). The tank's policy is plain: the drone onto the biggest hitter when
its entry shows, held; the others open the cage once nothing else stands, or reboot under it.

    python3 tools/lure_duel_model.py                 # the tables
    python3 tools/lure_duel_model.py --trials 4000   # steadier cells
    python3 tools/lure_duel_model.py --shows 1       # a drone no die rolls: there whenever wanted
    python3 tools/lure_duel_model.py --hold          # Ryan's second pass: every hit holds, the reboot breaks it (fight_hold)
    python3 tools/lure_duel_model.py --tether        # the hold priced: a Drone entry, the stun, Hull a round held (fight_tether)
    python3 tools/lure_duel_model.py --ideas         # the ideas past his four, one loop for them all (fight_ideas)
    python3 tools/lure_duel_model.py --split         # his split: the lock a component, the Drone the passive (fight_split)
    python3 tools/lure_duel_model.py --combo         # a weapon, then the Tether, in one round: the odds on the die
"""
import argparse
import random

GAUGE = 12
GUN = 3
GUN_HEAT = 4
SHOWS = 0.67   # the drone's entry on a die of four, two rerolls spent looking for it (--shows)


class Frame:
    def __init__(self, tank=False):
        self.tank = tank
        self.shield_max = 8
        self.hull_max = 36 if tank else 24
        self.armour = 2 if tank else 0
        self.shield = self.shield_max
        self.hull = self.hull_max
        self.heat = 0
        self.rebooting = False
        self.barrier = False


class Sprite:
    def __init__(self, name, hp, moves, plate=0, resist=1):
        self.name = name
        self.hp = hp
        self.plate = plate
        self.moves = moves   # (weight, kind, number): "hit" at one Frame, "all" at every Frame, "idle"
        self.move = None
        self.target = None
        self.resist = resist   # its stun resist: the Numbed it gains as a stun ends (1, 2 massive, 3 elite)
        self.numbed = 0
        self.stunned = False

    def biggest(self):
        return max([n for _, k, n in self.moves if k == "hit"] or [0])


def pack(kind):
    goblin = lambda: Sprite("goblin", 4, [(2, "hit", 4), (1, "idle", 0)])
    mandragora = lambda: Sprite("mandragora", 3, [(2, "hit", 2)])
    needler = lambda: Sprite("needler", 4, [(2, "hit", 4)])
    if kind == "nob":
        return [Sprite("nob", 60, [(2, "hit", 14), (2, "hit", 8)], resist=3)]
    if kind == "fell_rider":
        return [Sprite("fell rider", 48, [(2, "hit", 16), (1, "idle", 0), (2, "all", 6)], resist=3)]
    if kind == "old_man":
        return [Sprite("old man", 44, [(2, "hit", 11), (1, "idle", 0), (2, "all", 7)], plate=1, resist=3), needler(), needler()]
    if kind == "treant":
        return [Sprite("treant", 14, [(2, "hit", 6), (1, "idle", 0)], plate=1, resist=2), goblin(), goblin(), goblin(), mandragora(), mandragora()]
    if kind == "horde":
        return [goblin(), goblin(), goblin(), goblin(), mandragora(), mandragora(), mandragora(), mandragora()]
    raise ValueError(kind)


PACKS = [("nob", "The Nob alone"), ("fell_rider", "The Fell Rider alone"), ("old_man", "The Old Man, two Needlers"),
         ("treant", "The Treant's grove"), ("horde", "The Goblin horde")]


def beside(foes, partner):
    """The Sprites standing next to the drone's: the list is the rank, left to right."""
    i = foes.index(partner)
    return [f for f in (foes[i - 1] if i > 0 else None, foes[i + 1] if i + 1 < len(foes) else None) if f is not None and f.hp > 0]


def fight(kind, squad_kind, lock, duel, sealed, sync, rng, shows=SHOWS, lure="none", cap=40):
    squad = [Frame(tank=(squad_kind == "tank" and i == 0)) for i in range(3)]
    tank = squad[0] if squad_kind == "tank" else None
    foes = pack(kind)
    partner = None        # the Sprite the drone is on
    dark = False          # the drone waits on its tank's reboot
    fresh = False         # the drone has yet to take its Sprite's first hit (--duel first)
    rounds = 0
    idle = 0              # the allies' turns with nothing they may aim at
    while rounds < cap:
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        if partner is not None and (partner.hp <= 0 or tank.hull <= 0):
            partner = None
        # The round opens: a reboot's recovery, then every Sprite picks and shows.
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
                if m.tank:
                    dark = False
            m.barrier = False
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                if f is partner or (lure == "hold" and partner is not None and f in beside(foes, partner)):
                    f.target = tank
                else:
                    open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                    f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        # Your turn. Reboots first, as the player reads them off the intents.
        acting = []
        for m in up:
            aimed = any(f.target is m for f in live)
            must = m.heat + GUN_HEAT > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
            if m.tank and dark and m.shield == 0 and m.heat >= GUN_HEAT:
                must = True   # nothing to hold and nothing to hold it with: fetch the drone
            if not m.tank and sync and partner is not None and m.heat >= 2 * GUN_HEAT \
                    and all(f is partner for f in live):
                must = True   # the squad's safe reboot, under the tank's hold
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
                if m.tank and partner is not None and lock == "tight":
                    # The drone comes home with its tank's reboot, and its Sprite picks again.
                    if partner.move[0] == "hit":
                        partner.target = rng.choice(up)
                    partner = None
            else:
                acting.append(m)

        def shoot(m, pool):
            kills = [f for f in pool if f.hp <= GUN - f.plate]
            t = min(kills or pool, key=lambda f: f.hp)
            t.hp -= max(0, GUN - t.plate)
            m.heat += GUN_HEAT

        # The other Frames fire first, so the tank's lock goes on last.
        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0 and f is not partner]
            if pool:
                shoot(m, pool)
            elif partner is not None and partner.hp > 0 and lock in ("slip", "free"):
                if lock == "slip":
                    dark = True
                partner = None
                shoot(m, [f for f in foes if f.hp > 0])
            elif partner is not None:
                idle += 1
        if tank is not None and tank in acting:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                # The drone goes out when its entry shows: onto the biggest hitter, and held there;
                # among small Sprites it moves to wherever its lure turns the most onto the tank.
                small = partner is None or partner.biggest() < 6
                if lock != "none" and not dark and rng.random() < shows and (partner is None or (lure == "set" and small)):
                    def drawn(f):
                        near = [f] + (beside(foes, f) if lure != "none" else [])
                        return sum(g.move[1] for g in near if g.move[0] == "hit" and g.target is not tank)
                    big = max(pool, key=lambda f: (f.biggest(), f.hp))
                    pick = big if big.biggest() >= 6 else max(pool, key=lambda f: (drawn(f), f.biggest(), f.hp))
                    if pick is not partner:
                        partner = pick
                        fresh = True
                        if partner.move[0] == "hit":
                            partner.target = tank
                        if lure != "none":
                            for f in beside(foes, partner):
                                if f.move[0] == "hit":
                                    f.target = tank
                    if duel == "barrier":
                        tank.barrier = True
                shoot(tank, [partner] if partner is not None and partner.hp > 0 else pool)
        if partner is not None and partner.hp <= 0:
            partner = None
        # The Sprites' turn.
        for f in foes:
            if f.hp <= 0:
                continue
            k, n = f.move
            if k == "idle":
                continue
            held = f is partner and tank is not None and tank.hull > 0
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            else:
                hits = [tank] if (held and sealed) else [m for m in squad if m.hull > 0]
            for m in hits:
                dmg = n
                plate = m.armour
                if m.barrier:
                    m.barrier = False
                    continue
                if held and m is tank:
                    if duel == "half":
                        dmg = (dmg + 1) // 2
                    elif duel.startswith("plate"):
                        plate += int(duel[5:] or 3)
                    elif duel.startswith("front"):
                        # The plate meets its Sprite's hit before the shield does.
                        dmg = max(0, dmg - plate - int(duel[5:] or 4))
                        plate = 0
                    elif duel == "first" and fresh:
                        fresh = False
                        continue
                took = min(m.shield, dmg)
                m.shield -= took
                m.hull -= max(0, dmg - took - plate)
    won = not [f for f in foes if f.hp > 0]
    t_lost = (tank.hull_max - max(0, tank.hull)) if tank is not None else 0
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    wrecks = sum(1 for m in squad if m.hull <= 0)
    return won, rounds, t_lost, a_lost, wrecks, idle


def fight_hold(kind, o, rng, cap=40):
    """Ryan's second pass (25 November): the tank's every use on a Sprite entangles its target,
    its use on itself lets go, the hold costs while it stands, and a reboot breaks it with a stun.

    o: lock (whether the other Frames may aim at the held Sprite: "always" barred, Ryan's words;
    "crowd", barred while another Sprite stands; "none", never barred), tax (Heat the tank gains
    at its turn end while it holds), dot (HP its Sprite loses then),
    stun ("none", "reboot": the reboot's break Suppresses, "every": every break does), letgo (how
    often the tank's die shows a piece it may use on itself: Armoured 2 as it lets go), through
    (the hold outlasts the reboot, no break), plate (armour more against its Sprite, before the
    shield), sealed (its Sprite's hit on every Frame lands on the tank alone), selfbreak (its
    Sprite's move on itself breaks the hold)."""
    squad = [Frame(tank=(i == 0)) for i in range(3)]
    tank = squad[0]
    foes = pack(kind)
    partner = None
    rounds = idle = stuns = reboots = 0
    braced = 0

    def let_go(stun):
        nonlocal partner, stuns
        if partner is not None and partner.hp > 0 and stun:
            if partner.numbed > 0:
                partner.numbed -= 1
            else:
                partner.stunned = True
                stuns += 1
        partner = None

    while rounds < cap:
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        if partner is not None and (partner.hp <= 0 or tank.hull <= 0):
            partner = None
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
            m.barrier = False
        braced = 0
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                if f is partner:
                    f.target = tank
                else:
                    open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                    f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        # Your turn: reboots first, as the player reads them off the intents.
        acting = []
        def barred(f):
            """Whether the other Frames may not aim at f: the hold's lock, by o["lock"] (always;
            crowd, while another Sprite stands; none)."""
            if f is not partner or partner is None:
                return False
            lock = o.get("lock", "always")
            if lock == "none":
                return False
            if lock == "crowd":
                return any(g.hp > 0 and g is not partner for g in foes)
            return True

        only_partner = partner is not None and all(f is partner for f in live) and barred(partner)
        for m in up:
            aimed = any(f.target is m for f in live)
            tax = o.get("tax", 0) if (m.tank and partner is not None) else 0
            must = m.heat + GUN_HEAT + tax > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
            if not m.tank and only_partner and m.heat >= 2 * GUN_HEAT:
                must = True   # the squad's safe reboot, under the tank's hold
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
                if m.tank:
                    reboots += 1
                    if not o.get("through"):
                        let_go(o.get("stun") in ("reboot", "every"))
            else:
                acting.append(m)
        tank_acts = tank in acting
        # The tank lets go by using something on itself, when its Sprite is all there is to aim at.
        if tank_acts and partner is not None and all(f is partner for f in foes if f.hp > 0) and barred(partner) \
                and rng.random() < o.get("letgo", 0):
            let_go(o.get("stun") == "every")
            braced = 2
            tank_acts = False
        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0 and not barred(f)]
            if pool:
                kills = [f for f in pool if f.hp <= GUN - f.plate]
                t = min(kills or pool, key=lambda f: f.hp)
                t.hp -= max(0, GUN - t.plate)
                m.heat += GUN_HEAT
            else:
                idle += 1
        if tank_acts:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                big = max(pool, key=lambda f: (f.biggest(), f.hp))
                t = partner if (partner is not None and partner.hp > 0 and partner.biggest() >= big.biggest()) else big
                t.hp -= max(0, GUN - t.plate)
                tank.heat += GUN_HEAT
                if t.hp > 0 and t is not partner:
                    let_go(o.get("stun") == "every")
                    partner = t
                    if t.move[0] == "hit":
                        t.target = tank
        if partner is not None and partner.hp <= 0:
            partner = None
        # Your turn's end: the hold's price, then the heat past the maximum.
        if partner is not None and tank.hull > 0:
            tank.heat += o.get("tax", 0)
            partner.hp -= o.get("dot", 0)
            if partner.hp <= 0:
                partner = None
        for m in [m for m in squad if m.hull > 0]:
            if m.heat > GAUGE:
                m.hull -= m.heat - GAUGE
                m.shield = 0
        # The Sprites' turn.
        for f in foes:
            if f.hp <= 0:
                continue
            if f.stunned:
                f.stunned = False
                f.numbed = f.resist
                continue
            k, n = f.move
            held = f is partner and tank.hull > 0
            if held and k == "idle" and o.get("selfbreak"):
                partner = None   # its move on itself breaks it free (the other reading of "targeting itself")
                held = False
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            elif k == "all":
                hits = [tank] if (held and o.get("sealed", True)) else [m for m in squad if m.hull > 0]
            else:
                hits = []
            for m in hits:
                dmg = n
                plate = m.armour + (braced if m is tank else 0)
                if held and m is tank and o.get("plate", 0):
                    dmg = max(0, dmg - plate - o["plate"])
                    plate = 0
                took = min(m.shield, dmg)
                m.shield -= took
                m.hull -= max(0, dmg - took - plate)
            if f.numbed > 0:
                f.numbed -= 1
    won = not [f for f in foes if f.hp > 0]
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    wrecks = sum(1 for m in squad if m.hull <= 0)
    return won, rounds, tank.hull_max - max(0, tank.hull), a_lost, wrecks, idle, stuns, reboots


def hold_cell(kind, o, trials, seed):
    rng = random.Random(seed)
    tot = [0.0] * 8
    for _ in range(trials):
        for i, v in enumerate(fight_hold(kind, o, rng)):
            tot[i] += v
    return [v / trials for v in tot]


HOLD_ROWS = [
    ("1 alone: every hit holds, nothing ends it", {"through": True}),
    ("1 and 4: the reboot breaks it and stuns", {"stun": "reboot"}),
    ("The four: 2 Heat, 2 HP, a let-go", {"stun": "reboot", "tax": 2, "dot": 2, "letgo": 0.5}),
    ("1, 2 and 4, 1 HP, no Heat", {"stun": "reboot", "dot": 1, "letgo": 0.5}),
    ("The same, barred only while another Sprite stands", {"stun": "reboot", "dot": 1, "letgo": 0.5, "lock": "crowd"}),
    ("Never barred: 1 and 4, 1 HP", {"stun": "reboot", "dot": 1, "lock": "none"}),
    ("Never barred, no HP", {"stun": "reboot", "lock": "none"}),
    ("Never barred, no stun", {"dot": 1, "lock": "none"}),
    ("Never barred, 4 Armour against its Sprite", {"stun": "reboot", "dot": 1, "lock": "none", "plate": 4}),
    ("Barred, every break stunning", {"stun": "every", "dot": 1, "letgo": 0.5}),
    ("Barred, its move on itself breaking free", {"stun": "reboot", "dot": 1, "letgo": 0.5, "selfbreak": True}),
]


def fight_tether(kind, o, rng, cap=40):
    """The hold priced in the tank's own guns (26 November, on Ryan's "A free, persistent lure
    without a strong tactical downside is very overpowered"): while it holds a Sprite, its
    weapons are disabled. Nothing bars the squad.

    o: set ("drone", an Integrated entry that shows o["shows"] of the time, used when the
    biggest hitter hits for 6 or more; "hit", every use on a Sprite holds its target), off
    (weapons disabled while it holds), stun (its reboot breaks the hold with a Suppress), equip
    (how often its die shows equipment while it holds: 2 off the held Sprite's hit that round,
    a Sap or a brace), shows, break (what its reboot does to the hold: "stun", "repick" (its
    Sprite picks again), "none" (let go, its pick standing), "keep" (the hold outlasts it)),
    burn (Hull the tank loses each round it holds), persist (False: a plain Lure, the round's)."""
    squad = [Frame(tank=(i == 0)) for i in range(3)]
    tank = squad[0]
    foes = pack(kind)
    partner = None
    rounds = stuns = shots = held = 0
    while rounds < cap:
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        if partner is not None and (partner.hp <= 0 or tank.hull <= 0):
            partner = None
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
        sap = 0
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                if f is partner:
                    f.target = tank
                else:
                    open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                    f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        acting = []
        for m in up:
            aimed = any(f.target is m for f in live)
            if m.tank:
                must = m.shield == 0 or m.heat + GUN_HEAT > GAUGE   # the tank's shield is its job
            else:
                must = m.heat + GUN_HEAT > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
                if m.tank and partner is not None:
                    brk = o.get("break", "stun" if o.get("stun") else "none")
                    if brk == "stun" and partner.hp > 0:
                        if partner.numbed > 0:
                            partner.numbed -= 1
                        else:
                            partner.stunned = True
                            stuns += 1
                    elif brk == "repick" and partner.hp > 0 and partner.move[0] == "hit":
                        partner.target = rng.choice([x for x in squad if x.hull > 0])
                    if brk != "keep":
                        partner = None
            else:
                acting.append(m)

        def shoot(m, pool):
            kills = [f for f in pool if f.hp <= GUN - f.plate]
            t = min(kills or pool, key=lambda f: f.hp)
            t.hp -= max(0, GUN - t.plate)
            m.heat += GUN_HEAT
            return t

        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0]
            if pool:
                shoot(m, pool)
        if partner is not None and partner.hp <= 0:
            partner = None   # weapons back the moment it is defeated
        if tank in acting:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                big = max(pool, key=lambda f: (f.biggest(), f.hp))
                if partner is not None and o.get("off", True):
                    if rng.random() < o.get("equip", 0):
                        sap = 2
                        tank.heat += 1
                elif o.get("set") == "drone" and partner is None and big.biggest() >= 6 and tank.shield > 0 \
                        and rng.random() < o.get("shows", SHOWS):
                    partner = big
                    if big.move[0] == "hit":
                        big.target = tank
                    tank.heat += 1
                else:
                    if o.get("set") == "hit":
                        t = partner if partner is not None and partner.hp > 0 else big
                        t.hp -= max(0, GUN - t.plate)
                        tank.heat += GUN_HEAT
                        shots += 1
                        if t.hp > 0 and t is not partner:
                            partner = t
                            if t.move[0] == "hit":
                                t.target = tank
                    else:
                        shoot(tank, pool)
                        shots += 1
        if partner is not None and partner.hp <= 0:
            partner = None
        if partner is not None:
            held += 1
            tank.hull -= o.get("burn", 0)   # the tether's price, past Shield and Armour
        for f in foes:
            if f.hp <= 0:
                continue
            if f.stunned:
                f.stunned = False
                f.numbed = f.resist
                continue
            k, n = f.move
            is_held = f is partner and tank.hull > 0
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            elif k == "all":
                hits = [tank] if is_held else [m for m in squad if m.hull > 0]
            else:
                hits = []
            for m in hits:
                dmg = max(0, n - (sap if is_held else 0))
                took = min(m.shield, dmg)
                m.shield -= took
                m.hull -= max(0, dmg - took - m.armour)
            if f.numbed > 0:
                f.numbed -= 1
        if not o.get("persist", True):
            partner = None   # a plain Lure: the round's pick and no more
    won = not [f for f in foes if f.hp > 0]
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    wrecks = sum(1 for m in squad if m.hull <= 0)
    return won, rounds, tank.hull_max - max(0, tank.hull), a_lost, wrecks, shots, stuns, held


def tether_cell(kind, o, trials, seed):
    rng = random.Random(seed)
    tot = [0.0] * 8
    for _ in range(trials):
        for i, v in enumerate(fight_tether(kind, o, rng)):
            tot[i] += v
    return [v / trials for v in tot]


def fight_ideas(kind, o, rng, cap=40):
    """The ideas past Ryan's four (27 November), one loop for them all. The Drone is an entry on
    the die, set on the biggest hitter when it shows; nothing else sets the hold.

    o: drone (False: the same tank with no Drone), start ("now": the hold takes at once and turns
    its Sprite's pick, as a Lure does; "next": it takes as the next round opens), lure_now (with
    "next": the Drone Lures this round as well), bar (no other Frame may aim at the held Sprite,
    the whole of a round it is held), end ("reboot": the tank's reboot ends it; "never": only its
    Sprite's defeat does), end_at ("now" or "round_end": when a reboot's ending lands), stun (the
    tank's reboot Suppresses the held Sprite), rage (a point more on every hit of the held
    Sprite's for each round it has been held), rage_keep (the points stay once it is let go;
    otherwise they halve each round it is not held), commit_at (the tank sets the Drone only
    once its Sprite stands at this share of its HP or under), plate (armour more against its
    Sprite, before the shield), burn (Hull the tank loses each round it holds), pack (a hold
    needs another Sprite standing: alone on the field the Drone is a plain Lure), toll (Hull the
    tank loses each time another Frame's use hurts the held Sprite), tug (the tug of war: the
    count the hold starts at; the tank's use on its Sprite adds 1, its Sprite's hit that reaches
    the tank's Hull takes 1; at tug_win it is Suppressed and let go, the Drone ready; at 0 it
    breaks free and the Drone is dark until the tank reboots), launch (Hull the tank loses each
    time it sets the Drone), shows."""
    squad = [Frame(tank=(i == 0)) for i in range(3)]
    tank = squad[0]
    foes = pack(kind)
    full = {f: f.hp for f in foes}
    rage = {f: 0 for f in foes}
    partner = queued = None
    leaving = False
    dark = False          # the tug lost: the Drone waits on its tank's reboot
    rope = 0              # the tug of war's count
    rounds = idle = stuns = held = 0
    while rounds < cap:
        if partner is not None and (partner.hp <= 0 or tank.hull <= 0):
            partner = None
        if queued is not None and queued.hp > 0 and tank.hull > 0:
            partner, queued = queued, None
        queued = None
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                if f is partner:
                    f.target = tank
                else:
                    open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                    f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        if o.get("pack") and partner is not None and all(f is partner for f in live):
            partner = None   # the pack rule: alone on the field, nothing holds it (its pick stands)
        barred = partner if (o.get("bar") and partner is not None) else None
        nothing_else = barred is not None and all(f is barred for f in live)
        acting = []
        for m in up:
            aimed = any(f.target is m for f in live)
            if m.tank:
                must = m.shield == 0 or m.heat + GUN_HEAT > GAUGE
                if nothing_else and o.get("end") == "reboot":
                    must = True   # the rest round: its reboot ends the hold
            else:
                must = m.heat + GUN_HEAT > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
                if nothing_else and (m.heat > 0 or m.shield < m.shield_max):
                    must = True   # nothing it may aim at: it rests under the hold
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
                if m.tank:
                    dark = False
                if m.tank and partner is not None:
                    if o.get("stun") and partner.hp > 0:
                        if partner.numbed > 0:
                            partner.numbed -= 1
                        else:
                            partner.stunned = True
                            stuns += 1
                    if o.get("end") == "reboot":
                        if o.get("end_at") == "round_end":
                            leaving = True
                        else:
                            partner = None
            else:
                acting.append(m)

        def shoot(m, pool):
            kills = [f for f in pool if f.hp <= GUN - f.plate]
            t = min(kills or pool, key=lambda f: f.hp)
            t.hp -= max(0, GUN - t.plate)
            m.heat += GUN_HEAT

        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0 and f is not barred]
            if pool:
                before = partner.hp if partner is not None else 0
                shoot(m, pool)
                if partner is not None and partner.hp < before:
                    tank.hull -= o.get("toll", 0)   # shared wounds: its Sprite hurt, the tank pays
            else:
                idle += 1
        if partner is not None and partner.hp <= 0:
            partner = None
        if tank in acting:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                big = max(pool, key=lambda f: (f.biggest(), f.hp))
                if o.get("drone", True) and partner is None and queued is None and big.biggest() >= 6 \
                        and tank.shield > 0 and big.hp <= o.get("commit_at", 1.0) * full[big] and not dark \
                        and rng.random() < o.get("shows", SHOWS):
                    tank.heat += 1
                    tank.hull -= o.get("launch", 0)   # a price printed on the Drone, paid as it is set
                    rope = o.get("tug", 0)
                    if o.get("pack") and len(pool) == 1:
                        if big.move[0] == "hit":
                            big.target = tank   # alone on the field: a plain Lure, the round's pick
                    elif o.get("start", "now") == "now":
                        partner = big
                        if big.move[0] == "hit":
                            big.target = tank
                    else:
                        queued = big
                        if o.get("lure_now") and big.move[0] == "hit":
                            big.target = tank
                shoot(tank, [partner] if partner is not None and partner.hp > 0 else pool)
                if o.get("tug") and partner is not None and partner.hp > 0:
                    rope += 1
                    if rope >= o.get("tug_win", 4):
                        if partner.numbed > 0:
                            partner.numbed -= 1
                        else:
                            partner.stunned = True
                            stuns += 1
                        partner = None   # hauled in: the hold ends, the Drone ready
        if partner is not None and partner.hp <= 0:
            partner = None
        if partner is not None:
            held += 1
            tank.hull -= o.get("burn", 0)
        for m in [m for m in squad if m.hull > 0]:
            if m.heat > GAUGE:
                m.hull -= m.heat - GAUGE
                m.shield = 0
        for f in foes:
            if f.hp <= 0:
                continue
            if f.stunned:
                f.stunned = False
                f.numbed = f.resist
                continue
            k, n = f.move
            is_held = f is partner and tank.hull > 0
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            elif k == "all":
                hits = [m for m in squad if m.hull > 0]
            else:
                hits = []
            for m in hits:
                dmg = n + rage[f]
                plate = m.armour
                if is_held and m is tank and o.get("plate", 0):
                    dmg = max(0, dmg - plate - o["plate"])
                    plate = 0
                took = min(m.shield, dmg)
                m.shield -= took
                through = max(0, dmg - took - plate)
                m.hull -= through
                if o.get("tug") and is_held and m is tank and through > 0:
                    rope -= 1
            if o.get("tug") and f is partner and rope <= 0:
                partner = None   # it breaks free: the Drone dark until its tank reboots
                dark = True
            if f.numbed > 0:
                f.numbed -= 1
        for f in foes:
            if f.hp > 0 and o.get("rage", 0):
                if f is partner:
                    rage[f] += o["rage"]
                elif not o.get("rage_keep"):
                    rage[f] //= 2
        if leaving:
            partner = None
            leaving = False
    won = not [f for f in foes if f.hp > 0]
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    wrecks = sum(1 for m in squad if m.hull <= 0)
    tank_wrecked = 1 if tank.hull <= 0 else 0
    return won, rounds, tank.hull_max - max(0, tank.hull), a_lost, wrecks, idle, stuns, held, tank_wrecked


def ideas_cell(kind, o, trials, seed):
    rng = random.Random(seed)
    tot = [0.0] * 9
    for _ in range(trials):
        for i, v in enumerate(fight_ideas(kind, o, rng)):
            tot[i] += v
    return [v / trials for v in tot]


def fight_split(kind, o, rng, cap=40):
    """Ryan's split (27 November): the entanglement a component, the Drone the passive. A weapon
    the tank uses on a Sprite moves the Drone to its target; the Tether, its Integrated
    equipment, moves nothing. The Drone is primed on a Sprite it has been on since the round
    began. The Tether here is the round's pick and no more, as a Lure is, so what the Drone
    adds reads apart from any hold.

    o: tether (False: none on the die), rapid (the Tether Rapid: the tank fires as well), shows
    (the Tether showing when wanted), lock (0: the Tether the round's pick alone, a Lure; N: his
    lock for N rounds, the round it is set among them: its Sprite targets only the tank, no other
    Frame may aim at it, and nothing ends it early), cooldown (the lock piece dark for the rest of
    its round and so many more), sealed (Ryan, 27 November: "the entanglement shouldn't let
    anything out, just like it doesn't let anything in": its Sprite's hit on every Frame lands on
    the tank alone), half (its Sprite deals half damage, rounded down: his "50% damage reduction
    from the entangled target"), squad (the tank's numbers: a dict of hull, shield, armour), prepared (the tank hooks only the Sprite its
    Drone is primed on, its shield whole, its Sprite's Numbed gone where the Drone stuns), drone:
      "none"
      "hook_stun"    the Tether, wherever it goes, Suppresses the Sprite the Drone is primed on
      "reboot_stun"  the tank's reboot Suppresses the Sprite the Drone is on
      "count"        o["count"] rounds on one Sprite and it is Suppressed, the Drone coming home
      "facing"       o["plate"] more armour against the primed Sprite, before the shield
      "block"        the primed Sprite's first hit on the tank deals nothing, the Drone coming home
      "sap"          a point off its Sprite's every hit for each round it has been there, to o["cap"]
      "beat"         the Drone a helper on its own clock: as each round opens, the Sprite it is on
                     takes the round's beat of o["beats"] ("stun", "sapN", "brittleN" or "none"),
                     in order, or one drawn level when o["random"] is set

    The rework (Ryan, 11 December, after his play test: "It creates awkward scenarios where I'm just
    rebooting my other units to waste time"): open (every Frame may aim at a held Sprite, his idea 1
    and idea 2 alike, the squad's riders being none here), multi (his idea 2: a Sprite held does not
    bar a second, so two may hold at once where the cooldown lets the lock come up while the first
    holds), reboot_breaks (the tank's reboot lets every Sprite it holds go; the round's pick, made
    already, stays on the tank, bare, its blow whole and its storm on every Frame), revert (with
    reboot_breaks, that pick goes back to another Frame instead). His flip (the field the passive,
    the Drone the Integrated piece): lure_on_hit (every weapon the tank uses holds its target the
    round, as a Lure turns it, with the field's seal and half), stun_piece (the piece in place of
    the lock: it Suppresses the biggest hit standing, on its cooldown).
    """
    squad = [Frame(tank=(i == 0)) for i in range(3)]
    tank = squad[0]
    for k, v in (o.get("squad") or {}).items():
        setattr(tank, k, v)
        if k == "shield":
            tank.shield_max = v
        if k == "hull":
            tank.hull_max = v
    foes = pack(kind)
    drone = o.get("drone", "none")
    lit_at = 0            # the round the lock piece lights again (its cooldown)
    on = None             # the Sprite the Drone is on
    since = 0             # the round it got there
    held = {}             # the Sprites in his lock, each with the rounds it has left
    opened = bool(o.get("open"))
    rounds = stuns = shots = hooks = idle = 0

    def stun(f):
        nonlocal stuns
        if f.numbed > 0:
            f.numbed -= 1
            return False
        f.stunned = True
        stuns += 1
        return True

    while rounds < cap:
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        if on is not None and (on.hp <= 0 or tank.hull <= 0):
            on = None
        held = {f: n for f, n in held.items() if f.hp > 0 and tank.hull > 0}
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
        primed = on is not None and since < rounds
        if drone == "count" and on is not None and rounds - since >= o.get("count", 3) - 1:
            stun(on)
            on = None
            primed = False
        sap_now = brittle_now = 0
        beat = "none"
        if drone == "beat":
            beats = o.get("beats", ["none"])
            beat = rng.choice(beats) if o.get("random") else beats[(rounds - 1) % len(beats)]
            if on is not None:
                if beat == "stun":
                    stun(on)
                elif beat.startswith("sap"):
                    sap_now = int(beat[3:])
                elif beat.startswith("brittle"):
                    brittle_now = int(beat[7:])
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                if f in held:
                    f.target = tank
                else:
                    open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                    f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        acting = []
        nothing_else = bool(held) and not opened and all(f in held for f in live)
        for m in up:
            aimed = any(f.target is m for f in live)
            if m.tank:
                must = m.shield == 0 or m.heat + GUN_HEAT > GAUGE
            else:
                must = m.heat + GUN_HEAT > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
                if nothing_else and (m.heat > 0 or m.shield < m.shield_max):
                    if not must:
                        idle += 1   # a turn with nothing to aim at, given to a reboot it did not need
                    must = True   # barred from the one Sprite standing: it rests under the lock
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
                if m.tank and drone == "reboot_stun" and on is not None and on.hp > 0 and not on.stunned:
                    stun(on)
                if m.tank and o.get("reboot_breaks") and held:
                    others = [x for x in up if not x.tank]
                    for f in held:
                        if o.get("revert") and f.move[0] == "hit" and others:
                            f.target = rng.choice(others)
                    held = {}
            else:
                acting.append(m)
        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0 and (opened or f not in held)]
            if pool:
                kills = [f for f in pool if f.hp <= GUN - f.plate]
                t = min(kills or pool, key=lambda f: f.hp)
                if brittle_now and on in pool:
                    t = on   # the Brittle beat: the squad's round to hit it
                t.hp -= max(0, GUN - t.plate + (brittle_now if t is on else 0))
                m.heat += GUN_HEAT
            else:
                idle += 1
        if on is not None and on.hp <= 0:
            on = None
            primed = False
        if tank in acting:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                big = max(pool, key=lambda f: (f.biggest(), f.hp))
                if big.biggest() < 6:
                    big = None
                fire = True
                if o.get("stun_piece") and rounds >= lit_at and rng.random() < o.get("shows", SHOWS):
                    threats = [f for f in pool if f.move[0] != "idle" and not f.stunned and f.numbed == 0 and f.move[1] >= 6]
                    if threats:
                        stun(max(threats, key=lambda f: f.move[1] * (len(up) if f.move[0] == "all" else 1)))
                        hooks += 1
                        tank.heat += 1
                        lit_at = rounds + o.get("cooldown", 1) + 1
                        fire = False
                elif o.get("tether", True) and rounds >= lit_at and rng.random() < o.get("shows", SHOWS):
                    astray = [f for f in pool if f.move[0] == "hit" and f.target is not tank and not f.stunned]
                    worst = max(astray, key=lambda f: f.move[1]) if astray else None
                    hook = None
                    if drone == "hook_stun" and primed and on.numbed == 0 and not on.stunned and on.move[0] != "idle":
                        # The primed Sprite loses its move; the Tether itself goes to the worst hit
                        # aimed at another Frame, the Drone's own Sprite when there is none.
                        stun(on)
                        hook = worst if (worst is not None and worst is not on) else on
                    elif drone == "beat" and o.get("prepared"):
                        # The helper's good rounds: hook its Sprite while it is stunned, or
                        # while its Sap is on and its hit aimed at another Frame.
                        if primed and on.stunned:
                            hook = on
                        elif primed and sap_now and worst is on:
                            hook = on
                    elif worst is not None and worst.move[1] >= 6:
                        hook = worst
                    if hook is not None and o.get("prepared"):
                        # The player who sets up: the hook goes only onto the Sprite the Drone is
                        # primed on, with a whole shield to take its first hit, and for a Drone
                        # that stuns, only once its Sprite's Numbed is gone.
                        ready = primed and hook is on and tank.shield == tank.shield_max
                        if drone in ("reboot_stun", "hook_stun") and on is not None and on.numbed > 0:
                            ready = False
                        if not ready:
                            hook = None
                    if hook is not None and held and o.get("lock", 0) and (not o.get("multi") or hook in held):
                        hook = None   # one lock at a time: it runs its rounds out (multi: one a Sprite)
                    if hook is not None:
                        hooks += 1
                        tank.heat += 1
                        if hook.move[0] == "hit" and not hook.stunned:
                            hook.target = tank
                        if o.get("lock", 0):
                            held[hook] = o["lock"]
                        if o.get("cooldown") is not None:
                            lit_at = rounds + o["cooldown"] + 1
                        fire = bool(o.get("rapid"))
                if fire:
                    kills = [f for f in pool if f.hp <= GUN - f.plate]
                    t = big if big is not None else min(kills or pool, key=lambda f: f.hp)
                    t.hp -= max(0, GUN - t.plate + (brittle_now if t is on else 0))
                    tank.heat += GUN_HEAT
                    shots += 1
                    if o.get("lure_on_hit") and t.hp > 0:
                        if t.move[0] == "hit" and not t.stunned:
                            t.target = tank
                        held[t] = max(held.get(t, 0), 1)
                    if t.hp > 0 and t is not on:
                        on = t
                        since = rounds
        if on is not None and on.hp <= 0:
            on = None
        for m in [m for m in squad if m.hull > 0]:
            if m.heat > GAUGE:
                m.hull -= m.heat - GAUGE
                m.shield = 0
        primed = on is not None and since < rounds
        for f in foes:
            if f.hp <= 0:
                continue
            if f.stunned:
                f.stunned = False
                f.numbed = f.resist
                continue
            k, n = f.move
            is_held = f in held and tank.hull > 0
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            elif k == "all":
                hits = [tank] if (is_held and o.get("sealed")) else [m for m in squad if m.hull > 0]
            else:
                hits = []
            for m in hits:
                dmg = n
                if is_held and o.get("half"):
                    dmg = dmg // 2
                plate = m.armour
                if f is on:
                    if sap_now:
                        dmg = max(0, dmg - sap_now)
                    if drone == "sap":
                        dmg = max(0, dmg - min(o.get("cap", 3), rounds - since))
                    if primed and m is tank and drone == "facing":
                        dmg = max(0, dmg - plate - o.get("plate", 4))
                        plate = 0
                    if primed and m is tank and drone == "block":
                        on = None
                        primed = False
                        continue
                took = min(m.shield, dmg)
                m.shield -= took
                m.hull -= max(0, dmg - took - plate)
            if f.numbed > 0:
                f.numbed -= 1
        held = {f: n - 1 for f, n in held.items() if n > 1}
    won = not [f for f in foes if f.hp > 0]
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    wrecks = sum(1 for m in squad if m.hull <= 0)
    return won, rounds, tank.hull_max - max(0, tank.hull), a_lost, wrecks, (1 if tank.hull <= 0 else 0), shots, stuns, hooks, idle


def split_cell(kind, o, trials, seed):
    rng = random.Random(seed)
    tot = [0.0] * 10
    for _ in range(trials):
        for i, v in enumerate(fight_split(kind, o, rng)):
            tot[i] += v
    return [v / trials for v in tot]


SPLIT_ROWS = [
    ("No Tether, no Drone", {"tether": False}),
    ("The lock alone, hooked whenever it shows", {"lock": 2}),
    ("Lock, the hook firing the Drone's Suppress", {"lock": 2, "drone": "hook_stun", "prepared": True}),
    ("The same, hooked whenever it shows", {"lock": 2, "drone": "hook_stun"}),
    ("Lock, 4 Armour against the Drone's Sprite", {"lock": 2, "drone": "facing", "plate": 4, "prepared": True}),
    ("Lock, the Drone's Sap to 3", {"lock": 2, "drone": "sap", "cap": 3, "prepared": True}),
    ("Lock, the Drone taking a hit", {"lock": 2, "drone": "block", "prepared": True}),
    ("Lock, the reboot firing the Drone's Suppress", {"lock": 2, "drone": "reboot_stun", "prepared": True}),
    ("No Tether: the reboot's Suppress alone", {"tether": False, "drone": "reboot_stun"}),
    ("No Tether: the Sap alone", {"tether": False, "drone": "sap", "cap": 3}),
    ("No Tether: the Armour alone", {"tether": False, "drone": "facing", "plate": 4}),
    # The White Rhino as settled (27 November): the lock two rounds on Cooldown 1, sealed both
    # ways, its Sprite dealing half damage, the hook firing the Drone's Suppress.
    ("The White Rhino as settled", {"lock": 2, "drone": "hook_stun", "prepared": True, "cooldown": 1, "sealed": True, "half": True, "squad": {"armour": 1}}),
    ("The same, hooked whenever the lock shows", {"lock": 2, "drone": "hook_stun", "cooldown": 1, "sealed": True, "half": True, "squad": {"armour": 1}}),
    ("The same tank, no lock and no Drone", {"tether": False, "squad": {"armour": 1}}),
    # The Drone on its own clock (Ryan, 27 November: "the drone suppresses every X rounds, not
    # triggered", "a random or rotating debuff at the start of round to whatever it's on").
    ("Lock, a Suppress every 3 rounds", {"lock": 2, "drone": "beat", "beats": ["none", "none", "stun"], "prepared": True}),
    ("No Tether: a Suppress every 3 rounds", {"tether": False, "drone": "beat", "beats": ["none", "none", "stun"]}),
    ("Lock, a Suppress every 4 rounds", {"lock": 2, "drone": "beat", "beats": ["none", "none", "none", "stun"], "prepared": True}),
    ("No Tether: a Suppress every 4 rounds", {"tether": False, "drone": "beat", "beats": ["none", "none", "none", "stun"]}),
    ("Lock, the rotation: Sap 2, Brittle 2, Suppress", {"lock": 2, "drone": "beat", "beats": ["sap2", "brittle2", "stun"], "prepared": True}),
    ("No Tether: the rotation", {"tether": False, "drone": "beat", "beats": ["sap2", "brittle2", "stun"]}),
    ("Lock, one of the three drawn each round", {"lock": 2, "drone": "beat", "beats": ["sap2", "brittle2", "stun"], "random": True, "prepared": True}),
    ("No Tether: one of the three drawn each round", {"tether": False, "drone": "beat", "beats": ["sap2", "brittle2", "stun"], "random": True}),
]


# The rework (Ryan, 11 December): every row the built field's numbers (two rounds, sealed, half,
# Armour 1, the hook firing the Drone's Suppress) unless it says otherwise, hooked whenever the lock
# shows, so the rows part on the rule alone.
BUILT = {"lock": 2, "drone": "hook_stun", "cooldown": 1, "sealed": True, "half": True, "squad": {"armour": 1}}
IDEA_2 = dict(BUILT, open=True, multi=True, cooldown=0)
REWORK_ROWS = [
    ("As built: the squad barred", BUILT),
    ("His idea 1: the squad's damage gets in", dict(BUILT, open=True)),
    ("Idea 1, the reboot breaking it", dict(BUILT, open=True, reboot_breaks=True)),
    ("His idea 2: open, no cooldown, two at once", IDEA_2),
    ("Idea 2, the reboot breaking them", dict(IDEA_2, reboot_breaks=True)),
    ("Idea 2, the reboot breaking them, the pick back on the squad", dict(IDEA_2, reboot_breaks=True, revert=True)),
    ("Idea 2 without the half", dict(IDEA_2, half=False)),
    ("Idea 2 without the half, the reboot breaking them", dict(IDEA_2, half=False, reboot_breaks=True)),
    ("Idea 2 as Invert 3 on Cooldown 1", dict(IDEA_2, lock=3, cooldown=1)),
    ("Idea 2, the Drone's stun on the reboot, the field held through it", dict(IDEA_2, drone="reboot_stun")),
    ("Idea 2, the reboot breaking them, the Drone's stun on the reboot", dict(IDEA_2, reboot_breaks=True, drone="reboot_stun")),
    ("The flip: the Drone's lure, held until the reboot", {"lock": 99, "cooldown": 0, "sealed": True, "half": True, "open": True, "reboot_breaks": True, "squad": {"armour": 1}}),
    ("The flip: every weapon's target held its round, no piece", {"tether": False, "lure_on_hit": True, "sealed": True, "half": True, "open": True, "multi": True, "squad": {"armour": 1}}),
    ("The flip, the piece a Suppress on Cooldown 1", {"tether": False, "stun_piece": True, "cooldown": 1, "lure_on_hit": True, "sealed": True, "half": True, "open": True, "multi": True, "squad": {"armour": 1}}),
    ("The same tank, no lock and no Drone", {"tether": False, "squad": {"armour": 1}}),
]


def fight_enforcer(kind, o, rng, cap=40):
    """Ryan's new direction (14 December: "The rhino is the premier control tank in the game ... the
    player wants it when they really need reliable target redirection or suppression"). As the
    round opens, the Drone goes to the Sprite with the highest damage intent, which is Enforced
    while it stays (its hits deal o["enforced"] less). Every weapon or debuff the tank lands on an
    Enforced Sprite Lures it (o["passive_lure"]). The field, the Integrated debuff on its Cooldown
    (o["cooldown"]) and Heat (o["heat"]): Lure, Sapped o["sap"], and Suppressed where its target is
    Enforced (o["field_stun"]). Sapped goes at the end of the Sprite's next turn, a stunned one's
    included (Effects.foe_turn_end), so a stun that lands spends the Sap with it.

    o["read"]: how the Drone reads intent, "total" (a hit at every Frame counts on every Frame) or
    "hit" (one hit's number). The tank fields the Enforced Sprite when its stun would land; when it
    would not, its gun lures that Sprite, and the field goes to the worst hit aimed elsewhere when
    the Enforced one cannot be turned (a hit at every Frame, or already on the tank).
    """
    squad = [Frame(tank=(i == 0)) for i in range(3)]
    tank = squad[0]
    for k, v in (o.get("squad") or {}).items():
        setattr(tank, k, v)
    foes = pack(kind)
    drone = None
    sapped = {}
    lit_at = 0
    rounds = stuns = lures = fields = idle = 0
    enforced = o.get("enforced", 1)

    def stun(f):
        nonlocal stuns
        if f.numbed > 0:
            f.numbed -= 1
            return False
        f.stunned = True
        stuns += 1
        return True

    def intent(f):
        k, n = f.move
        if k == "hit":
            return n
        if k == "all":
            return n * (len([m for m in squad if m.hull > 0]) if o.get("read", "total") == "total" else 1)
        return 0

    def lure(f):
        nonlocal lures
        if f.move[0] == "hit" and not f.stunned and f.target is not tank:
            f.target = tank
            lures += 1

    while rounds < cap:
        live = [f for f in foes if f.hp > 0]
        up = [m for m in squad if m.hull > 0]
        if not live or not up:
            break
        rounds += 1
        for m in up:
            if m.rebooting:
                m.rebooting = False
                m.shield = m.shield_max
        doomed = {}
        for f in live:
            total = sum(w for w, _, _ in f.moves)
            r = rng.random() * total
            for w, k, n in f.moves:
                r -= w
                if r < 0:
                    f.move = (k, n)
                    break
            f.target = None
            if f.move[0] == "hit":
                open_to = [m for m in up if doomed.get(m, 0) < m.shield + m.hull] or up
                f.target = rng.choice(open_to)
                doomed[f.target] = doomed.get(f.target, 0) + f.move[1]
        # Round Start: the Drone to the highest damage intent, staying on its Sprite on a tie.
        if tank.hull > 0 and o.get("drone", True):
            best = max([intent(f) for f in live] or [0])
            if best > 0 and not (drone is not None and drone.hp > 0 and intent(drone) == best):
                drone = next(f for f in live if intent(f) == best)
        else:
            drone = None
        if drone is not None and drone.hp <= 0:
            drone = None
        acting = []
        for m in up:
            aimed = any(f.target is m for f in live)
            if m.tank:
                must = m.shield == 0 or m.heat + GUN_HEAT > GAUGE
            else:
                must = m.heat + GUN_HEAT > GAUGE or (m.shield == 0 and aimed and m.heat >= GUN_HEAT)
            if must:
                m.rebooting = True
                m.shield = 0
                m.heat = 0
            else:
                acting.append(m)
        for m in acting:
            if m.tank:
                continue
            pool = [f for f in foes if f.hp > 0]
            if pool:
                kills = [f for f in pool if f.hp <= GUN - f.plate]
                t = min(kills or pool, key=lambda f: f.hp)
                t.hp -= max(0, GUN - t.plate)
                m.heat += GUN_HEAT
            else:
                idle += 1
        if tank in acting:
            pool = [f for f in foes if f.hp > 0]
            if pool:
                used = False
                if o.get("field", True) and rounds >= lit_at and rng.random() < o.get("shows", SHOWS):
                    pick = None
                    d = drone if drone is not None and drone.hp > 0 else None
                    if d is not None and d.move[0] != "idle" and (d.numbed == 0 or o.get("field_always")) and o.get("field_stun", True):
                        pick = d   # its stun lands (field_always: or Numbed takes a stack and the Lure and Sap land)
                    elif d is None or d.move[0] != "hit" or d.target is tank or d.stunned:
                        astray = [f for f in pool if f.move[0] == "hit" and f.target is not tank and not f.stunned and f.move[1] >= 6]
                        pick = max(astray, key=lambda f: f.move[1]) if astray else None
                    if pick is not None:
                        used = True
                        fields += 1
                        tank.heat += o.get("heat", 3)
                        lit_at = rounds + o.get("cooldown", 1) + 1
                        lure(pick)
                        if o.get("sap", 2):
                            sapped[pick] = o.get("sap", 2)
                        if pick is d and o.get("field_stun", True):
                            stun(pick)
                if not used:
                    d = drone if drone is not None and drone.hp > 0 else None
                    if d is not None and o.get("passive_lure", True) and d.move[0] == "hit" and d.target is not tank and not d.stunned:
                        t = d
                    else:
                        kills = [f for f in pool if f.hp <= GUN - f.plate]
                        t = min(kills or pool, key=lambda f: f.hp)
                    t.hp -= max(0, GUN - t.plate)
                    tank.heat += GUN_HEAT
                    if t.hp > 0 and t is d and o.get("passive_lure", True):
                        lure(t)
        for m in [m for m in squad if m.hull > 0]:
            if m.heat > GAUGE:
                m.hull -= m.heat - GAUGE
                m.shield = 0
        for f in foes:
            if f.hp <= 0:
                continue
            if f.stunned:
                f.stunned = False
                f.numbed = f.resist
                sapped.pop(f, None)
                continue
            k, n = f.move
            if k == "hit":
                t = f.target if f.target is not None and f.target.hull > 0 else next((m for m in squad if m.hull > 0), None)
                hits = [t] if t is not None else []
            elif k == "all":
                hits = [m for m in squad if m.hull > 0]
            else:
                hits = []
            for m in hits:
                dmg = max(0, n - (enforced if f is drone else 0) - sapped.get(f, 0))
                took = min(m.shield, dmg)
                m.shield -= took
                m.hull -= max(0, dmg - took - m.armour)
            sapped.pop(f, None)
            if f.numbed > 0:
                f.numbed -= 1
    won = not [f for f in foes if f.hp > 0]
    a_lost = sum(m.hull_max - max(0, m.hull) for m in squad if m is not tank)
    return won, rounds, tank.hull_max - max(0, tank.hull), a_lost, (1 if tank.hull <= 0 else 0), stuns, lures, fields, idle


def enforcer_cell(kind, o, trials, seed):
    rng = random.Random(seed)
    tot = [0.0] * 9
    for _ in range(trials):
        for i, v in enumerate(fight_enforcer(kind, o, rng)):
            tot[i] += v
    return [v / trials for v in tot]


# His kit of 14 December as he wrote it, then one number moved a row.
HIS = {"enforced": 1, "sap": 2, "cooldown": 1, "heat": 3, "squad": {"armour": 1}}
ENFORCER_ROWS = [
    ("His kit as written", HIS),
    ("The Drone reading one hit, not every Frame's", dict(HIS, read="hit")),
    ("Enforced 2", dict(HIS, enforced=2)),
    ("Sapped 1", dict(HIS, sap=1)),
    ("Sapped 3", dict(HIS, sap=3)),
    ("The field Heat 1", dict(HIS, heat=1)),
    ("The field Cooldown 2", dict(HIS, cooldown=2)),
    ("No Suppress on the field", dict(HIS, field_stun=False)),
    ("No lure from the passive", dict(HIS, passive_lure=False)),
    ("Armour 2 (a tier's lift)", dict(HIS, squad={"armour": 2})),
    ("Armour 3 (two tiers')", dict(HIS, squad={"armour": 3})),
    ("No Drone (no Enforced, no passive lure, no stun)", dict(HIS, drone=False)),
    ("The same tank, no kit", dict(HIS, drone=False, field=False)),
    # The field cast on the Enforced Sprite whenever it is up, Numbed or not: a stack stripped,
    # the Lure and the Sap landing, where the rows above save it for the stun.
    ("His kit, the field whenever it is up", dict(HIS, field_always=True)),
    ("The same, Sapped 1", dict(HIS, field_always=True, sap=1)),
    ("The same, Sapped 3", dict(HIS, field_always=True, sap=3)),
    ("The same, Enforced 2", dict(HIS, field_always=True, enforced=2)),
    ("The same, Enforced 2 and Armour 2", dict(HIS, field_always=True, enforced=2, squad={"armour": 2})),
]


def combo_odds(trials=200000, seed=5):
    """A weapon, then the Tether, in one round: the odds on the die (Ryan, 27 November, of the
    Tether's Suppress with no round's wait: "a combo of rapid weapon into lure+suppress"). The
    rules as written: a reroll lands on any other entry, never the one showing; a dark entry
    can be rolled and not used; Rapid rerolls for nothing, never onto its own entry, and goes
    dark. The player uses a Rapid weapon when it shows, the Tether when it shows, and spends a
    reroll on anything else."""
    rng = random.Random(seed)

    def one(die, rerolls):
        n = len(die)
        show = rng.randrange(n)
        dark = set()
        fired = False
        left = rerolls
        while True:
            e = die[show]
            if show not in dark and e == "T":
                return fired
            if show not in dark and e == "R":
                fired = True
                dark.add(show)
                show = rng.choice([i for i in range(n) if i != show])
                continue
            if left <= 0:
                return False
            left -= 1
            show = rng.choice([i for i in range(n) if i != show])

    def alone(n, rerolls):
        show = rng.randrange(n)
        left = rerolls
        while show != 0:
            if left <= 0:
                return False
            left -= 1
            show = rng.choice([i for i in range(n) if i != show])
        return True

    print("| The die | No reroll | One | Both |")
    print("|---|---|---|---|")
    for name, die in (("The Tether, one Rapid weapon, two guns", "TRWW"), ("The Tether, two Rapid weapons, a gun", "TRRW"),
                      ("The Tether, three Rapid weapons", "TRRR")):
        cells = ["%.0f%%" % (100.0 * sum(1 for _ in range(trials) if one(die, r)) / trials) for r in (0, 1, 2)]
        print("| %s: a weapon, then the Tether | %s |" % (name, " | ".join(cells)))
    cells = ["%.0f%%" % (100.0 * sum(1 for _ in range(trials) if alone(4, r)) / trials) for r in (0, 1, 2)]
    print("| The Tether alone showing, a die of four | %s |" % " | ".join(cells))


IDEAS_ROWS = [
    ("No Drone, the same tank", {"drone": False}),
    ("The free one: held at once, the reboot ending it with a stun", {"start": "now", "end": "reboot", "stun": True}),
    ("A. Between rounds: his bar whole, the hold taking and leaving as a round ends", {"start": "next", "lure_now": True, "bar": True, "end": "reboot", "end_at": "round_end", "stun": True}),
    ("A without the Lure the round it is set", {"start": "next", "bar": True, "end": "reboot", "end_at": "round_end", "stun": True}),
    ("A without the stun", {"start": "next", "lure_now": True, "bar": True, "end": "reboot", "end_at": "round_end"}),
    ("B. No letting go, set at once", {"start": "now", "end": "never"}),
    ("B set at half its HP", {"start": "now", "end": "never", "commit_at": 0.5}),
    ("B set at once, the reboot stunning", {"start": "now", "end": "never", "stun": True}),
    ("C. Angrier: 1 a round held, kept", {"start": "now", "end": "reboot", "stun": True, "rage": 1, "rage_keep": True}),
    ("C. Angrier: 2 a round held, fading", {"start": "now", "end": "reboot", "stun": True, "rage": 2}),
    ("D. 3 Hull as the Drone is set", {"start": "now", "end": "reboot", "stun": True, "launch": 3}),
    ("E. The tug of war, 2 to 4", {"start": "now", "end": "never", "tug": 2, "tug_win": 4}),
    ("E with 2 Armour against its Sprite", {"start": "now", "end": "never", "tug": 2, "tug_win": 4, "plate": 2}),
    ("Set aside: alone on the field, a plain Lure", {"start": "now", "bar": True, "pack": True, "end": "reboot", "stun": True}),
    ("Set aside: 2 Hull when another Frame hurts it", {"start": "now", "end": "reboot", "stun": True, "toll": 2}),
]


TETHER_ROWS = [
    ("No drone, the same tank", {"set": "none"}),
    ("A plain Lure entry: the round's pick", {"set": "drone", "off": False, "break": "none", "persist": False}),
    ("Drone hold, the reboot lets its Sprite pick again", {"set": "drone", "off": False, "break": "repick"}),
    ("Drone hold, the reboot stuns", {"set": "drone", "off": False, "break": "stun"}),
    ("Drone hold, stun, 1 Hull a round held", {"set": "drone", "off": False, "break": "stun", "burn": 1}),
    ("Drone hold, stun, 2 Hull a round held", {"set": "drone", "off": False, "break": "stun", "burn": 2}),
    ("Drone hold, stun, weapons off while held", {"set": "drone", "off": True, "break": "stun"}),
    ("Every hit holds, stun: the free one", {"set": "hit", "off": False, "break": "stun"}),
]


def cell(kind, squad_kind, lock, duel, sealed, sync, trials, seed, shows=SHOWS, lure="none"):
    rng = random.Random(seed)
    tot = [0.0] * 6
    for _ in range(trials):
        r = fight(kind, squad_kind, lock, duel, sealed, sync, rng, shows, lure)
        for i, v in enumerate(r):
            tot[i] += v
    return [v / trials for v in tot]


ROWS = [
    # label, squad, lock, edge, sealed, the squad reboots under the hold, lure
    ("Three standard Frames", "std", "none", "none", False, False, "none"),
    ("The tank, no drone", "tank", "none", "none", False, False, "none"),
    ("Tight, as written", "tank", "tight", "front4", True, False, "set"),
    ("Slip, the lean", "tank", "slip", "front4", True, True, "set"),
    ("Slip, its storms on every Frame", "tank", "slip", "front4", False, True, "set"),
    ("Slip, no lure", "tank", "slip", "front4", True, True, "none"),
    ("Slip, the lure held", "tank", "slip", "front4", True, True, "hold"),
    ("Slip, plate after the shield", "tank", "slip", "plate4", True, True, "set"),
    ("Slip, hits halved", "tank", "slip", "half", True, True, "set"),
    ("Slip, the drone takes the first hit", "tank", "slip", "first", True, True, "set"),
    ("Free, nothing dark", "tank", "free", "front4", True, True, "set"),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trials", type=int, default=2000)
    ap.add_argument("--shows", type=float, default=SHOWS, help="how often the drone is there to set when wanted (1 for a drone no die rolls)")
    ap.add_argument("--hold", action="store_true", help="Ryan's second pass: every hit holds, a reboot breaks it")
    ap.add_argument("--tether", action="store_true", help="the hold priced: a Drone entry, the reboot's stun, Hull a round held")
    ap.add_argument("--ideas", action="store_true", help="the ideas past his four: between rounds, no letting go, angrier, a price as set, the tug of war")
    ap.add_argument("--split", action="store_true", help="his split: the lock a component, the Drone the passive, by what the Drone does")
    ap.add_argument("--combo", action="store_true", help="the odds of a weapon, then the Tether, in one round on the die")
    ap.add_argument("--rework", action="store_true", help="Ryan's two ideas of 11 December beside the built field, with and without a reboot that breaks it")
    ap.add_argument("--enforcer", action="store_true", help="his new direction of 14 December: the Drone on the biggest intent, Enforced, the passive's lure and the field")
    a = ap.parse_args()
    if a.combo:
        combo_odds()
        return
    if a.enforcer:
        for kind, title in PACKS:
            print("\n### %s\n" % title)
            print("| The kit | Won | Rounds | Hull lost, the tank | Hull lost, the others | The squad's whole | The tank wrecked | Stuns | Lures | Fields |")
            print("|---|---|---|---|---|---|---|---|---|---|")
            for label, o in [("As built (the barred field)", BUILT), ("Last round's lean (open, the reboot's stun)", dict(IDEA_2, reboot_breaks=True, drone="reboot_stun"))]:
                c = split_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f | | |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], 100 * c[5], c[7]))
            for label, o in ENFORCER_ROWS:
                c = enforcer_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], 100 * c[4], c[5], c[6], c[7]))
        return
    if a.rework:
        for kind, title in PACKS:
            print("\n### %s\n" % title)
            print("| The field | Won | Rounds | Hull lost, the tank | Hull lost, the others | The squad's whole | The tank wrecked | Stuns | Hooks | Turns with nothing to aim at |")
            print("|---|---|---|---|---|---|---|---|---|---|")
            for label, o in REWORK_ROWS:
                c = split_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], 100 * c[5], c[7], c[8], c[9]))
        return
    for kind, title in PACKS:
        print("\n### %s\n" % title)
        print("| The squad | Won | Rounds | Hull lost, the tank | Hull lost, the others | Wrecks | Turns with nothing to aim at |")
        print("|---|---|---|---|---|---|---|")
        for label, sk, lock, duel, sealed, sync, lure in ROWS:
            if a.hold and lock not in ("none",) and label != "Slip, the lean":
                continue
            c = cell(kind, sk, lock, duel, sealed, sync, a.trials, 11, a.shows, lure)
            print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.2f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[4], c[5]))
        if a.tether:
            print("\nThe hold priced (26 November): a tank that reboots whenever its shield is down and holds only while it stands.\n")
            print("| The hold | Won | Rounds | Hull lost, the tank | Hull lost, the others | The squad's whole | Wrecks | Stuns | Rounds held |")
            print("|---|---|---|---|---|---|---|---|---|")
            for label, o in TETHER_ROWS:
                c = tether_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.2f | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], c[4], c[6], c[7]))
        if a.split:
            print("\nHis split (27 November): the lock a component for two rounds, the Drone moved by the tank's weapons.\n")
            print("| The kit | Won | Rounds | Hull lost, the tank | Hull lost, the others | The squad's whole | The tank wrecked | Weapons the tank used | Stuns | Hooks |")
            print("|---|---|---|---|---|---|---|---|---|---|")
            for label, o in SPLIT_ROWS:
                c = split_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], 100 * c[5], c[6], c[7], c[8]))
        if a.ideas:
            print("\nThe ideas past his four (27 November): the Drone an entry, its Sprite's storms on every Frame.\n")
            print("| The idea | Won | Rounds | Hull lost, the tank | Hull lost, the others | The squad's whole | The tank wrecked | Turns with nothing to aim at | Stuns |")
            print("|---|---|---|---|---|---|---|---|---|")
            for label, o in IDEAS_ROWS:
                c = ideas_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[2] + c[3], 100 * c[8], c[5], c[6]))
        if a.hold:
            print("\nThe hold (Ryan's second pass): its stuns and its tank's reboots a fight.\n")
            print("| The hold | Won | Rounds | Hull lost, the tank | Hull lost, the others | Wrecks | Turns with nothing to aim at | Stuns | Reboots, the tank |")
            print("|---|---|---|---|---|---|---|---|---|")
            for label, o in HOLD_ROWS:
                c = hold_cell(kind, o, a.trials, 11)
                print("| %s | %.0f%% | %.1f | %.1f | %.1f | %.2f | %.1f | %.1f | %.1f |" % (label, 100 * c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7]))


if __name__ == "__main__":
    main()
