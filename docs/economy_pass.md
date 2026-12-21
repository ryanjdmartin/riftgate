# The economy: its brief

The shape was decided over 16 to 18 December and lives in the bible (section 1, CARE supplies
itself; section 3, the capital's row; section 10, the currency, shelf, wrecks and offers rows).
This holds it in one place for the session that builds it, with the placeholders that session
starts from. The engine's side, the shelf and the runner's policy are built (19 December):
`docs/rules.md` states the campaign as the engine runs it and lists what is left under Known gaps. How it was argued is the proposal it came from, retired 20 December
(`git show 0b983a82:docs/economy_proposal.md`); the model is `tools/economy_model.py`, its reads in
`docs/measurements.md` (16 and 18 December).

## The shape

- **One currency: salvage.** It is earned in battle, from kills (by menace) and from loot. The
  Council pays nothing. A win is paid by the host maker: the performance bonus, and its offer,
  one free pick from a chassis, a component and a module. There is no boss token.
- **The performance bonus.** A won battle is paid by the city's maker: a whole amount set by the
  rift's tier, paid in the share of the gate still standing when the battle ends. Damage only
  lowers it, to nothing at worst, and the points a front was left alone count as the battle's
  own damage does. A battle that is not won earns none (Claude's reading).
- **Repair.** A standing city with no rift open and a damaged gate (a beaten domain's reprieve
  leaves one) is repaired to whole for salvage, priced by the gate point on its own scale. A
  city under an open rift is not repaired, nor the capital (Claude's readings).
- **Nothing is built from a find.** Every component and module is a single item: looted, offered
  or bought. A second copy is another one found or bought.
- **Basics are built** for salvage, at tiers one and two. Tier three has no basics; its pieces
  are only found or bought. A chassis's stock loadout is basics only, of its tier or lower.
- **The shop is the core.** Each standing city's maker sells components, modules and chassis; the
  Arsenal sells at the capital. Anything can be sold back for a fixed share of its price, except
  the last chassis. A wreck can be sold too, with everything fitted to it, for less.
- **Elites and bosses drop loot.** It is awarded when their fight ends, with no walking to fetch
  it, shown in the fight's summary, and kept or lost with the rest of the battle's earnings. It
  is the reason to take on an elite.
- **Upgrading a machine a tier** costs the price difference between the two tiers' chassis.
- **A wreck** sits out one point of the Convergence, along with everything fitted to it. A rush
  repair costs a share of that chassis's shop price. Refitting is free.
- **The capital** loses a quarter of its gate each time a city falls, and the fourth fall ends
  the run. Nothing else damages it and nothing repairs it.
- **A won final** pays nothing extra; removing that hero from the finale is the reward.
- **A battle is won, withdrawn from, or lost.** A win keeps its earnings and brings the offer. A
  loss (the squad wiped out, or the gate at zero) means the city falls and the battle's earnings
  are lost. Withdrawing, from the battle's menu, gives up the city but keeps the surviving
  machines and everything earned so far. A city never survives a lost battle.
- **No catch-up.** Nothing softens a loss (his lean: "Slay the Spire doesn't rubberband you").
- **The Arsenal** appears in the shop more often as the Convergence advances. As he pictures it,
  not yet a rule: a backhanded gift from the Council between missions, a bundle to choose from,
  for "failing" to stop the Convergence (which is the player progressing), and perhaps boons
  with triggers still to decide. None of it depends on how well the run is going.

## The placeholders

Ryan, 18 December: "there's no way for me to actually choose it, so I think you just need to set
some placeholders for now. You can do whatever you think ... It's just completely a stab in the
dark until we get something in place and actually try it." So these are Claude's, set to the
shape and to nothing finer, and his play moves them. Every one is a round number on purpose.

What a battle brings is left as the engine has it: 18 salvage a pip. A won battle kills the
Rupture's size and the boss, so it banks about 400, 500 and 600 salvage at tiers one, two and
three with two caches claimed. That is the unit the rest is cut from.

| What | Tier one | Tier two | Tier three | Cut from |
|---|---|---|---|---|
| A chassis at the shelf | 600 | 800 | 1,000 | a win and a half or so: a spare in reach by a run's third or fourth battle |
| A machine up a tier | | 200 | 200 | the difference between the two chassis; the four at a step are two wins of the tier left |
| A rush | 200 | 270 | 330 | a third of the machine's chassis at the tier it stands at; three rushes cost a spare |
| A component at the shelf | 150 | 225 | 300 | a win buys two or three of its tier |
| A module at the shelf | 150 | 150 | 150 | flat, as modules are |
| A basic built | 50 | 100 | none | a Frame's four hardpoints dressed for half a win or less; under any find |
| The performance bonus, at a whole gate | 100 | 150 | 200 | about a quarter of the battle's field salvage again at a whole gate; a front waits its turn while another is fought, so most wins are paid a third to a half of it |
| A repair, a gate point | 1 | 1 | 1 | a gate half gone costs 100, less than the bonus its damage would have cost a win |

| What | Placeholder | Cut from |
|---|---|---|
| What a thing sells for | a quarter of its price | a chassis off the offer sells for a tier-one component's price, no more; a run's spares add some three quarters to its field salvage, which is the design (his: "Selling as income is fine") |
| A wreck sold from the shop | half the sale price of the chassis and all it wears, sold as one lot | his "reduced, and the components sold with it": the last resort |
| A run's starting salvage | 200 | one rush of a tier-one Frame |
| An elite's loot | a Carcass's 20 to 30 salvage, one or two components of the battle's tier and a module one time in two | his "elites drop 1-2", and modules too, in a slot of their own |
| A boss's loot | a Relic's 30 to 40 salvage, two or three components and a module always | his "bosses 2-3", the last fight's prize |
| A cache's module | one in the Relic's place of the blueprint chance, one time in two | the loot row's "modules too" |
| The capital's gate | 300, 75 a fallen city | a quarter |
| A damaged city's shop | prices up by half the share of the gate that is gone (a quarter more at half a gate, half again near nothing), rounded to five; past half the gate, each slot is stocked on a chance falling to none | the bible's row on rifts that never close: neglect costs the maker's stock, "a discrete reason to go fix it"; the capital's shop is exempt |
| The shelf's stock | each standing maker three components, two modules and a chassis the roster lacks, drawn again at every point of the Convergence | enough that a visit has something, few enough that it is not the catalogue |

What these do to a run that wins all twelve (`tools/economy_model.py`, docs/measurements.md, 20
December): about 7,000 salvage from the field, and three quarters of that again from selling
what it finds and cannot wear: some 105 components (forty from the caches, sixty from the drops)
and some 28 modules for a squad's sixteen hardpoints and eight module slots. Buying four Frames
up twice takes 1,600; what is left buys about four tier-two pieces at a visit. Plentiful on purpose: his
of 20 December, "not all components are going to be good for the player's current team or be
what they need ... It's very akin to an ARPG and that's cool, loot is fun".

## What the model says to watch

- **Four lives.** With a wipe felling the city, a squad that wins three battles in five loses
  about three cities and one run in five before the finale; nine in ten barely feels it. The
  first battle, fought by three, is where a life is cheapest to lose.

- **Loot is plentiful, and selling is income.** About 105 components and 28 modules a run that
  wins all twelve, most of them sold, the sales three quarters of the field's salvage again. If the shelf has nothing worth the purse at a visit, the shelf's stock or its prices
  move, never the drops (his: "loot is fun").
- **The rush is what a run in trouble pays.** A fifth machine in reach early is what keeps a
  wreck a choice (his: rushes "bite a lot - as long as the player has options"). The chassis's
  price is the number that decides it.
- **The bonus is rarely whole.** With two to four rifts open, every front but the one fought
  bleeds 50 a point, so most wins start at a damaged gate and are paid a third to a half of the
  bonus: about a tenth of what a run earns. If it should weigh more against a cache, the whole
  amount moves. A cache's salvage is worth about 48 gate points of bonus at tier one, 32 at two
  and 24 at three.
- **A weak squad and its battles.** With a lost battle a city fallen, a squad that wins three
  in five loses fewer cities standing down than fighting, the bleed taking four points to fell
  a gate; conceding keeps its machines, so it fights more and loses more cities (a run in four
  lost before the finale, against one in five fighting to the wipe). The bleed and the stand-
  down's price are the levers if his play finds waiting the better move.

## The build, in order

All built, 19 to 21 December: the engine (one purse, the performance bonus and the repair, the capital by quarters, the
rush by its chassis, the upgrade by the difference, no blueprints and no token, basics built,
the drops, selling, a wipe felling the city and the withdrawal); the shelf, with a damaged city's
shop costing more and then stocking less; the runner's spending policy; the screens (the showroom as the shop, a
slot's shelf on a Frame's bill, the drops in a fight's summary); `docs/rules.md` and the proposal
retired. What is left is content's, each its own session (`docs/rules.md`, Known gaps): the
tier-two basics, and each higher chassis's stock re-dealt to basics. Then his play moves the
placeholders.

## Open

- Whether the fifteen to twenty-five decisions of the loop's row count picks alone (the bible's
  section 12).
- The Council's gift and any boons: what triggers them and what is in them, proposed in chat
  before anything lands.
- A domain's drop of its own, with the domains' themes.
- What a boss is worth in Anathema.
