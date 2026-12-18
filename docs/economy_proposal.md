# The campaign's economy: a first shape (proposal)

Ryan, 16 December: a first look at the campaign's economy, to "at least form a shape of how it's
going to look"; "our component and module benches and such aren't actually done, so it would be
really rough". This is that look. It moves no number in content or in `sim/campaign.gd`. Two things in it are
settled since, each a bible row: a module has no blueprint (section 6), and nothing is built from
a find, the shelf the core (section 7). The capital loses a quarter of its gate to each fallen city and is never mended (18 December;
the bible's section 3), which sets aside section 5's reads of salvage going into the gate. And
one currency, salvage, Favour retired (18 December; the bible's section 10 and, for its
reason in the world, section 1), which sets aside section 3's two rhythms and every "wins'
Favour" below: read them as shares of a win's pay. The rest decides nothing. Every lean below is Claude's and is marked so; the pricing itself
stays the economy pass's (`docs/economy_pass.md`, its brief), which this hands a shape to cut
prices from.

Its model is `tools/economy_model.py`, apart from content, the benches its parameters; its read
is in `docs/measurements.md` (16 December). Everything is said in one unit, **a win**: what a won
battle pays at its tier, in the currency named.

## 1. What the records already settle

Each with its source. A number here is the engine's placeholder (`sim/campaign.gd`), the bible's
section 10 saying so of all of them ("placeholders until the economy pass").

**The clock.** Twelve points of the Convergence before the finale, a tier every four; a point is
a battle or a stand-down, and a city that falls takes one more. So a run fights twelve battles at
most before the finale, four a tier, and the finale's rift pays neither token nor offer (rules,
The campaign).

**Two currencies, split by what earns them** (bible, section 10, Decided). Salvage, "from kills
and loot, makes things". Favour, "from won battles docked for gate damage, buys services and
stock". "A loot detour earns salvage but risks Favour." No resource a domain.

**The faucets.**

| What | Brings | When | Source |
|---|---|---|---|
| A run's start | 0 salvage, 100 Favour ("enough for one rush"), a blueprint for each of the twelve basics, three machines in stock, four squad slots | once | rules, Start |
| Kills | 18 salvage a pip of menace, the boss's four pips included, tallied at the battle's end | a battle won, or wiped and held; never a fall | rules, Won and Fell; bible 10, "A kill is a kill" |
| Caches on the field | salvage (10 to 40 each), one or two component copies of the battle's tier, the rarest kind a chance at a blueprint; five a battle | claimed by standing on one; banked as the kills are | `content/loot.json`; bible 10, the loot row ("a first cut, unsettled by his own word") |
| The Council's fee | 100 Favour less a point a gate point the city lost | a win alone | rules, Won |
| The boss's token | one blueprint of three the run lacks, the rift's tier | a win | rules, Won; bible 10, the offers row |
| The maker's offer | one taken free of a chassis, a component copy and a module | a win; the first battle's is the fourth machine | the same |
| A won final | "You probably get paid extra for beating a domain final" | a final won | bible 3, the beaten domain's row: the amount "the economy pass's number" |
| A stand-down | nothing | | rules; bible 3 ("skip battling and suffer the consequences") |
| A run's end | a Sponsorship piece for the next run; the pool, never power | between runs | bible 10 |

**The sinks.**

| What | Costs | Built | Source |
|---|---|---|---|
| A copy from a blueprint | salvage: 30, 60, 120 by tier, a basic at tier one's, "without limit" | yes | rules, The hangar; bible 10, "Only a blueprint builds" |
| A machine up a tier | salvage: 60, with its branch's pick, never past the Convergence's tier; "cheap" (Ryan, 10 November) | yes | bible 10, the tiers row |
| The capital's gate | salvage: 5 a point, "the one priced repair, so it weighs survival against the team" | yes | bible 3 |
| A rush | Favour: 100, spent at once | yes | rules; the flow proposal |
| The shelf | Favour: components and chassis, "refreshed each turn, a chassis on the shelf more often than not", a blueprint "rare and dear", the Arsenal's trickle at the capital; a besieged maker's stock "dearer and then rarer", gone at the fall | no | bible 10, the offers row; bible 3, the row on rifts that never close |
| Engineering | city defences, "Not designed yet, just conceptual" | no | the flow proposal; its own session |

**Free, and staying free** (bible 3, "The hangar has no chores"): hull repair, refits, a won
city's gate, a token unpacked, the offer. Module slots are "a chassis number, never bought".
Components are never modified, as the game stands. A chassis is never a blueprint, a locked piece
never, and a bought chassis brings one copy of each piece it stocks and none of their blueprints.
A tier-three component "is only ever found", dealt as a chance.

**A loss.** A wipe: the horde strikes the gate once (a quarter and 5 more a point of the
Convergence); held, the salvage is kept and no Favour is paid; fallen, the battle's salvage goes
with the city, with its maker's "future blueprints, research and stock, never the player's kit".
A wreck sits out one point unless rushed, its kit with it (the flow: a wreck is viewed, never
refitted). Wrecks are recoverable; permadeath is refused.

**The aim** (bible 10): "fifteen to twenty-five real decisions over twelve battles, none a chore".
And the flow (14 December): craft or buy from a slot, nothing spent until the Frame's Save, the
rush at once.

**What the economy pass's brief already asks** and this does not repeat: whether a held battle
pays any Favour, the dock's rate, the shelf's size and refresh, the capital's repair price,
starting stock, what a boss pays, what makes a Sponsorship piece rare.

### Where the records are silent, or give two answers

1. **The decisions' count.** The row aims at fifteen to twenty-five over twelve battles. A run as
   built already holds thirty-six before a thing is priced: twelve fronts, twelve tokens, twelve
   offers. Either the row counted before the picks existed, or it counts only what is spent.
2. **Whether the shelf sells modules.** The offers row has procurement selling "components and
   chassis". The flow has a module slot showing "the shelf once procurement runs". Closed 16
   December by his "sold or looted": it does.
3. **"Cheap"**, of the upgrade: against a build, or against a win. Both fit his words.
4. **Selling or scrapping.** Nothing says a piece or a chassis can be turned back into anything.
   His "do I just buy the chassis to strip it?" needs only the stripping.
5. **Engineering's currency**, and whether the capital's repair moves there (the flow's hole 5
   asked; its lean answered only whether the room shows).
6. **Measured income.** There is none to read. The runner's plain player wins no battle on
   today's foes (`docs/campaign_run.md`, 12 December: 0 of 40 runs, 0 of 299 battles), and the
   economy pass's figures are 7 October's, before the domains. So the model reads the engine's
   arithmetic and a coin, never a played run.

## 2. The system, before any price

**Who earns what.** Salvage is paid for killing, whoever wins the battle. Favour is paid for
winning, less what the gate took. So salvage is the currency a struggling run still has and
Favour the one it lacks, and a detour for a cache is the one place a battle trades one for the
other. That trade is the pair's whole reason, and it bites only if the dock does.

**What a won battle pays** (the model's table 1). The kills are the Rupture's size and the boss:
about 19 pips at tier one, 26 at tier two, 32 at tier three. So a win's salvage already grows by
tier, about 1 to 1.3 to 1.6, before any rate is set on it. His "only salvage needs to scale" has
a start in the meter itself.

**What the placeholders do with that** (tables 2 and 3). A tier-one win buys about thirteen
builds; one win and a bit rebuilds every hardpoint in the squad; a clean run could build about a
hundred pieces for sixteen hardpoints, and the eight upgrades take under a tenth of its salvage.
With the capital whole, which it is until a city falls, salvage has nothing to decide. Favour is
worse off: about eleven wins' worth a run and one thing to spend it on.

**What bounds a build is the blueprint, never the price.** A run holds the basics and one new
blueprint a win. A new blueprint wants one to three copies. So a run *wants* some twenty to
thirty builds whatever they cost, and at the placeholders it can afford several times that. A
price makes a decision only where a win buys about as many builds as the run wants that visit, or
fewer.

**Copies come free faster than they are built.** A battle's caches hold one or two component
copies each; two caches claimed is about three copies, every battle, beside the offer's. That is
the breadth he asked for ("breadth, not quantity", 24 October). It leaves the blueprint one job:
*more of a piece I have chosen*. Loot is what the run happens on; a build is what it commits to.

**Slice and Dice has no currency.** Its run is picks. Ours already has the picks (the token, the
offer, the front). So each currency has to earn its place by a choice the picks cannot hold:
salvage by *how much of what I hold do I make, against the wall*; Favour by *what do I reach for
that the fronts did not bring me, against the rush I may need*. A currency that only says yes is
a chore with a number on it.

## 3. The shape proposed (Claude's leans, each his to turn)

**Salvage is spent at every visit; Favour is saved for.** Two rhythms, so the two never feel like
one purse in two colours.

### Salvage: a win buys two or three things of its tier

A thing is a build, an upgrade or a wall's step. Not thirteen, and not one.

- **A build** (a copy from a found blueprint; section 7 asks whether those stay) at about two
  fifths of a win of its tier. A clean run then makes about twenty-five
  over twelve visits, two a visit, against sixteen hardpoints and a dozen blueprints: enough to
  commit to four or five pieces in depth, never to all of them.
- **An upgrade** stays cheap, as he said: about a quarter of a win of the tier the machine
  leaves, so the four together cost one battle's pay at the step. The eight take about a seventh
  of a run's salvage or less. The reason it must stay cheap is in section 5.
- **The wall** is salvage's third sink: the capital's gate today, Engineering when it is
  designed. A win mends a quarter to two fifths of the capital at today's price.

Two ways to hold "two or three" across the tiers, and the model runs both (table 2):

- *The pay as it is, a gentle ladder*: prices rise as the meter does, about 1, 1.3, 1.6. No rate
  by tier is needed. Last tier's pieces stay nearly as dear as this tier's.
- *A ladder of 1, 2, 4, the pay lifted to match*: a pip pays more by tier (his "only salvage needs
  to scale"). Last tier's pieces fall to half price, so a chassis taken late is dressed cheaply
  in the tier under. Lean: this one. It answers his "Last thing you want is to get a chassis you
  really wanted in the 11th battle and not have the resources to field it properly", and it makes
  a tier's first win feel like a raise.

### Favour: a win is the unit, and most things cost more than one

About eleven wins' worth a run, less what the gates dock and the rushes take.

| Thing | In wins' Favour | Why there |
|---|---|---|
| A rush | 1, as today | the seat's price for a battle |
| A module on the shelf | about a half | Favour's small, steady purchase (section 6) |
| A component copy | a half to one, by tier | a piece the fronts did not bring; a blueprint's copy costs salvage instead |
| A chassis | two to three | the spare, or the swap; several wins' fees, as the pass's brief has it |
| A blueprint | three to four | "rare and dear" |

So a run buys six to ten things with Favour, under one a visit: a chassis and a blueprint and a
few small pieces, or two chassis, or neither and a run of rushes. Buying means going without the
rush in the pocket, and that is its decision.

### What a run buys, and when

| Visit | Free picks | Salvage | Favour |
|---|---|---|---|
| After the first battle | the fourth machine; a blueprint | two builds: copies of the first find, or of a basic the fourth wants | 100 to 200: hold the rush |
| Tier one's rest | a blueprint and an offer each | two or three a visit: depth in a find, or saving for the step | the first small piece, or save toward a chassis |
| The step to a tier | the same, the offer's chassis now arriving at the new tier | the four upgrades, a battle's pay, each with its branch | the chassis at tier against buying an old one up |
| Tiers two and three | the same | builds of the tier, last tier's at half; the wall where a city has fallen | the chassis, the blueprint, the Arsenal's piece |
| After a wipe | none | the capital | the rush, or a stand-down |

About forty priced purchases a run beside the thirty-six picks, twenty-five builds, eight
upgrades and six to ten of Favour's: about three at a visit, none forced but the four upgrades
at each step.

## 4. What each currency decides, and where it does not

| | Has a decision when | Has none when |
|---|---|---|
| Salvage: a build | a win buys fewer builds than the blueprints want | a win buys every copy wanted (the placeholders) |
| Salvage: an upgrade | a fifth machine exists to leave behind; the branch is the choice, never the price | four machines, four upgrades: a tax, so it is kept small |
| Salvage: the wall | a city has fallen, or Engineering gives a standing run something to build | every city stands and Engineering is not built: the capital is whole and takes nothing |
| Favour: the rush | Favour is also wanted on the shelf | nothing else to buy (today) |
| Favour: the shelf | prices sit near the rush's | everything is cheap, or nothing is stocked |
| The pair | a cache costs gate, and the gate costs Favour | the dock never bites |

The thin one is **the wall in a run that is winning**. Until Engineering is designed, a clean
run's salvage has only builds and upgrades, and it is the wall that makes a build a trade. That
is the strongest thing the economy asks of Engineering's session: that it gives a standing run
something worth a build. What it is stays that session's.

## 5. A loss, a fallen city, and whether it spirals

**What one wipe costs** (table 7). The battle's pay and both its picks. A strike on the gate, a
quarter and rising, so a whole gate stands three or four wipes. Four wrecks: four wins' Favour to
rush, which no run holds, so in practice a stand-down, a second point of the Convergence gone
with every open front bleeding twice. **What one fallen city costs**: its maker's offers and
shelf for good, a point off the run, and a drain on the capital that takes about a third of a
tier-one win's salvage, every point, to mend.

**It does spiral, on income alone** (table 6; a full squad's chance at a battle is a coin, and a
squad a machine short pays steeply for it). Against a run that wins all twelve:

| A full squad wins | Wins | Cities fallen | Salvage left for the team | Favour earned |
|---|---|---|---|---|
| nine in ten | 8 to 12 | 0 to 1 | two thirds to all of it | two thirds to all |
| three in four | 5 to 9 | 1 to 2 | a third to two thirds | two fifths to three quarters |
| three in five | 3 to 6 | 2 to 3 | a sixth to a half | a quarter to a half |

A run that loses one battle in four is left about half the clean run's salvage for its team. A
loss costs about twice its own pay: the stand-down after it, the point a fallen city takes, the
salvage the capital then eats (up to a quarter of it at three in four, up to half at three in
five). And where being behind also makes the next battle harder (the model's last rows, a slope
of its own invention), three in five becomes one to four wins and three or four cities gone.

**What already stands against it**, in the records:

- Salvage is paid on a held battle, so a struggling run still earns the currency the wall takes.
- The gate carries: three or four wipes before a whole city falls.
- A hangar larger than the squad (bible 3: "the answer to a battle that goes badly"). In the
  model a fifth and a sixth machine lift the worst quarter of three-in-four runs from about a
  third of the clean run's salvage to two fifths, and cut a nine-in-ten run's rushes from three
  to five down to none to two. Spares turn Favour from repair bills into purchases.
- The rush. With no spare and no rush, a nine-in-ten run keeps a half to two thirds of its
  salvage, where with the rush it keeps two thirds to all. On a roster of four the rush is
  carrying the run, and it takes three to five wins' Favour to do it.

**Leans.**

- **The tier is the floor, the kit is the ceiling.** A front is tuned against machines of its
  tier (bible 10). So the upgrade is what a run that is behind must still afford, and that is why
  it stays cheap: a losing run fields machines at tier in last tier's kit, weaker, never
  outclassed. A dear upgrade would make the spiral the economy's own.
- **Salvage is the loser's currency and the wall its sink**; kit is the winner's. A run in
  trouble spends on the capital and has little left, which is the Into the Breach trade the row
  asks for. Nothing more is needed to punish a loss.
- **The spare machine is the insurance, and it should arrive early.** Both its sources pay on a
  win (the offer's chassis, the shelf's). The first battle already sends the fourth machine win
  or lose, which is the precedent. Whether a second or third battle's loss should still leave a
  way to a fifth machine is his (section 9).
- **A rush is a single wreck's tool.** After a wipe the answer is the stand-down. That reads
  right as it stands and wants no change.

## 6. Whether a module has a blueprint, both ways

**Settled, 16 December.** Ryan: "No module blueprints, each one a single item, sold or looted."
It is the bible's row (section 7) and the rules' line (The campaign, The hangar). So the shelf
sells modules, a cache holds them, and section 1's second silence is closed. What follows stays
as it was weighed.

His question (15 December): "We should decide if modules have blueprints. Modules are a critical
part of the build, but we've barely put any work into them, so there's still a lot of questions.
Partly economy, obviously."

What is settled around it: two module slots a machine, eight in a squad, never bought; modules
"flat, their worth in fit and their count capped by slots"; "no universal must-pick (every
chassis fitting the same module flattens the game)"; a module is kept through a wreck. Today a
module is one item: the offer's third kind, and the loot's once the caches hold them.

**If a module has a blueprint.**

- *Supply.* Eight slots are full from the first blueprint and the salvage for eight copies.
- *The economy.* Salvage gains a sink, eight slots' worth, small beside sixteen hardpoints. The
  blueprints must come from somewhere: in the tokens they take four or five of the twelve from the
  components' (table 5, whatever the benches' sizes), or they need a faucet of their own. The offer's module, one copy of a thing a blueprint makes without
  limit, becomes the pick nobody takes.
- *The decision.* Which blueprint, once; then every machine it suits wears it. The must-pick the
  modules' own row forbids is what a blueprint manufactures: one good find becomes four copies.
  The Ram Frame already measures best on every machine (bible 7, the catalogue's open row).
- *Favour* gains nothing.

**If each module is one item.**

- *Supply.* Bounded by what is found. The offer alone, taken a win in three, fills four slots of
  eight in a run; with a module on the shelf every third visit, eight; at one a battle from all
  sources, twelve for eight slots, which is where choosing begins (table 5).
- *The economy.* Favour gains its small, steady purchase, the thing that makes the shelf worth
  opening every visit and the rush worth weighing. Salvage gains nothing, so the wall carries
  more (section 4). The offer's three kinds stay comparable: a machine, a piece, an item.
- *The decision.* Who wears the one I found. It repeats at every find and every refit, it cannot
  flatten (there is one), and it is Slice and Dice's item layer exactly.
- *The cost.* Module slots stand empty through tier one unless the faucets are generous early. An
  empty module slot is a missing bonus, never a missing entry on the die.

**Lean: no blueprint; each module is one item, and the shelf sells them.** Components are the
layer the player manufactures, modules the layer the player finds and places. It gives each
currency its own half of a Frame in the flow he drew: a hardpoint offers the stores, a craft for
salvage and the shelf; a module slot offers the stores and the shelf. It keeps his open idea of a
rolled stat line alive (bible 10's open row: a blueprint would farm the lucky roll). The sizes it
needs are a modules' bench of about one and a half times what a run finds, so a run holds a third
to a half of it, and a faucet near one a battle by tier two.

**The bench**, a line each:

- A blueprint for every module (above): manufactures the must-pick; starves Favour.
- A blueprint only for a maker's signature module: two rules for one kind of thing, and which is
  the signature is content not yet written.
- No blueprint, but a second copy can be found or bought: this is the lean with repeats allowed
  on the shelf; whether repeats are wanted is the shelf's number.
- Built for salvage straight from the catalogue, no blueprint needed: every module always in
  reach, so nothing is found and the build is solved in the first hangar.
- A rolled stat line on an authored rule (his, 12 October): fits one-item modules only; waits on
  the modules' own design.
- A module slot bought: refused by the slots' row ("a chassis number, never bought"), which an
  upgrade's step already bends for the Clydesdale.

## 7. Whether blueprints stay at all

**Settled, 17 December** ("Record it decided"): no blueprints, every find one item, a chassis
stocking basics alone, tier three found-only, the shelf the core, pieces selling back. The
bible's section 10 has the row and what it leaves open; `docs/rules.md`'s Known gaps says the
engine still runs blueprints. So section 3's builds are the form that lost: its Favour half and
its "a win buys two or three things" stand as a shape, and what salvage buys is the open
question. Below is the discussion as it ran.

Ryan, 16 December, after reading the shape: "part of the original idea of having them was because
we had component destruction. Now that we have basically removed component destruction ... Do we
even want blueprints anymore? I mean, it helps to fill out chassis with multiple of a piece that
might want it, but I wonder if there's just a better way to do that, like have a constructible set
of basics for each tier of component, as opposed to finding these blueprints, which then means
that your build is going to be composed of, I don't know, 3/4 carbon copies of the blueprints that
you found. Or maybe we just don't want constructible components at all." And then: "it might just
be easier to work in selling or scrapping components and modules, and playing up the procurement
store more as a core piece. Capitalism and all that. Then if the pieces you found or chose don't
work with the shiny new chassis you just got, at least you can try and buy some stuff."

Nothing here is decided. It reopens section 3's salvage half: a build there is a copy from a
found blueprint, and three of the four forms below have none.

### What a blueprint still does

Its first reason is gone: nothing destroys a component since 4 December. What is left:

- **A second copy on one die.** A piece twice on a die comes up twice as often. That is the
  player shifting the die, the game's one draw, and worth keeping in some form.
- **The same piece across the squad.** This is the carbon copy, and it is the flattening he ruled
  out for modules the same day.
- **Salvage's main sink.** Section 3's shape spends five sixths of a run's salvage on builds.
- **The token's payload**, and the pool a finished run adds to.

His worry is the model's own read. Section 3's shape makes about twenty-five builds from a dozen
blueprints for sixteen hardpoints: a squad of repeats, by design.

### What the model adds (tables 8 to 10)

- **A run finds far more than it can wear.** With two caches claimed a battle, a token as a piece
  and the offer's piece taken a win in three, a clean run finds about fifty component copies for
  sixteen hardpoints. Three caches a battle, about seventy; one, about thirty-five.
- **Repeats come by luck already.** Of those fifty, about twenty are a second or later copy on a
  bench of fifty pieces, fifteen on seventy-five, thirty on today's twenty-eight. So a double for
  a die needs no blueprint, and the bench's size is the dial on how often one turns up.
- **Without builds, salvage has nowhere to go.** The eight upgrades take about a seventh of it.
  Basics built at each tier take two fifths more if a quarter of the hardpoints wear them, four
  fifths if half do. With no building at all, five sixths of a run's salvage waits on the wall.
- **A trade-in is a second income, and a large one.** Thirty-six spare copies sold at a quarter
  of the shelf's price pay about seven wins' Favour, half again on a run's fees, and buy back
  about nine shelf pieces. At a half it doubles the fees; at an eighth it adds a quarter.

### The four forms

**A. Found blueprints, as built.** Section 3. Its cost is his: carbon copies, and two rewards
that look alike (a piece found that cannot be built beside one that can).

**B. Basics built at every tier, every find one item** (his first idea). Basics are the floor a
run can always make; finds are the identity, single as modules are. The token becomes a choice of
three pieces.

- The step to a tier must not be sixteen forced rebuilds. Lean: the upgrade lifts the basics a
  machine already wears, since he wanted it to lift "the whole machine at once", and a build is
  for a basic where something else sat.
- Salvage keeps a sink, a thinner one, and its size is how many hardpoints wear basics.
- It needs a set of basics at each tier, which is content not yet written.

**C. No building; the shelf is the core, and pieces sell back** (his second). Every piece and
module is found or bought, and what does not suit is traded in toward what does.

- *It is the simplest form.* One way to get a thing, one room to get it in, and the showroom he
  asked for becomes the centre of the hangar rather than a side door.
- *It answers the late chassis directly.* The pieces a new Frame wants are bought with the
  pieces the old one wore.
- *It makes the roster turn over by attraction* if a chassis trades in too (the bible's open row
  on turnover), which no other form offers.
- **Hole: which currency a sale pays.** The shelf takes Favour. A piece scrapped for salvage buys
  nothing there, so his "at least you can try and buy some stuff" needs the sale to pay Favour,
  or the shelf to take salvage. Either bends the split "by what earns them".
- **Hole: salvage.** With nothing built it buys upgrades and the wall. Until Engineering is worth
  spending on, that is a currency with one small tax on it, and one currency is the plain
  alternative.
- **Hole: loot becomes money.** At fifty copies a run, a trade-in near a quarter of the shelf's
  price outweighs half the Council's fees, and every cache is cash. The price of a detour then
  pays in the currency it was meant to risk.
- **Hole: the pick that sells best.** If a sale's price varies by piece, a free pick has a resale
  value and the best offer is the dearest. A flat price by tier closes it.
- **Hole: selling is a chore** at thirty-six spare copies a run, unless one button clears the
  stores or the caches hold fewer copies and more salvage.
- **Hole: a chassis bought, stripped and sold back** is cheap pieces, unless a chassis trades in
  for little or goes back with its stock.
- **Hole: a losing run loses its shop.** A fallen city's maker leaves the shelf and only a win
  pays Favour, so the form leans harder on section 5's spiral. A trade-in is also the one thing
  here that pays a run that is losing.

**D. No blueprint, any piece held copied for salvage at a rising price.** A second copy is cheap
and a fourth is not. It keeps salvage busy with no new content; every find becomes copyable, so
the shelf matters less.

### Lean (Claude's)

**C, with B's floor inside it.** Finds single, nothing built from a find, the shelf the core and
a trade-in on it. And the basics always in stock at each maker's shelf at the tier the
Convergence stands in, cheap: B's constructible floor, bought rather than built. A basic built
for salvage and a basic bought off a shelf that never runs out differ only in the currency, so
the two of his ideas are one design with one open choice in it.

That choice is the currency, and it is his (section 9). Three ways:

- *A trade-in pays Favour, flat by tier, at an eighth to a quarter of the shelf's price.* Lean.
  Salvage stays materials, for upgrades and the wall, and is honest about being thin until
  Engineering is designed.
- *One currency.* The shelf, the rush, the upgrade and the wall from one purse. Simplest, and
  the cache against the gate stops being a trade.
- *The shelf takes salvage for basics and Favour for the rest.* Keeps both busy; two prices in
  one room.

What C asks of the rest: loot's copies come down or its salvage goes up (table 10), the shelf's
stock and refresh become the game's main dial on variety, and a module sells as a piece does.

### What he sees following from it (16 December, later)

"I think what follows from this: higher tier chassis only include things from basics of their
tier or below. So finds and purchases are not found on any chassis"; "we need to determine a
price for basics"; "we should look at all sources where one can spend currency, before we decide
about collapsing."

**A chassis stocks basics alone.** Read against the records:

- It is tier one's rule (15 October: a tier one "shows its identity on basics alone") carried up
  the tiers. A Frame's identity is then its passive and its Integrated pieces, at every tier.
- It closes two holes above: a chassis bought to be stripped yields only what the shelf always
  sells, and one stripped and sold back yields nothing.
- Thirteen of the sixteen tier-two and tier-three chassis the game deals stock a piece that is
  no basic today (the Transonic Rifle, the Shoring Jack, the Plasma Arquebus and others). Their
  stock is re-dealt once a tier's basics exist; that is the stock re-deal's and each chassis's
  own session's, and nothing here proposes a piece.
- **Tier three is found-only** (Ryan, 17 December: "Tier three found-only"). His "their tier or
  below" met the tiers row, a chassis stocking "up to its own tier, a tier three to tier two";
  the row stands. So basics exist at tiers one and two, a tier-three chassis stocks tier two's
  and under, and the shelf's always-in-stock basics stop at tier two.

**A basic's price** has three fences, whatever the number: under a find's price on the shelf, or
nobody buys a find; over what a basic trades in for, or the shelf is a pump (simplest, a basic
trades in for nothing); and low enough that the four hardpoints of a Frame taken late are dressed
for about one battle's pay, his own test. Its currency is the collapse's question.

### Every place a run spends

So the collapse is judged on the whole list.

As it stands since 18 December: blueprints out, the shelf the core, one currency. Earlier
tables are in git.

| | Spend, in salvage | State |
|---|---|---|
| 1 | A machine up a tier, with its branch | built |
| 2 | A basic built, tiers one and two | decided, not built; its price open |
| 3 | A rush | built, in Favour until the engine follows |
| 4 | A component on the shelf, any tier, the Arsenal's among them | not built |
| 5 | A module on the shelf | decided, not built |
| 6 | A chassis on the shelf | not built |

Paid back: a piece or a module sold at the shelf (its price open; whether a chassis sells open).

Off the list, on his words of 17 December: scouting ("just there, like part of the mission
brief"); the Arsenal's trickle as a thing of its own (it is the shelf's Arsenal stock, and he
pictures a gift from the Council between missions beside it); Engineering as a sink ("an
ADDITION that I'm not sure the game NEEDS"). Settled on the 18th: the capital's repair
goes with its drain ("lock in the 25% idea": a fallen city takes a quarter of the capital's
gate, the fourth loses the run), and "no refit cost".

What the records make free or unbought, each a sink only if he says so: hull repair, a refit, a
won city's gate, the token, the offer, a module slot, a branch's pick, the commander's powers
(unlocked between runs by a metric), livery, a Sponsorship piece. Nothing between runs is bought.

What no record names, listed so its absence is a choice: a refresh of the shelf for a price, a
second look at a token or an offer, a wreck's rush priced by its tier, anything spent inside a
battle.

**The run as decided, in the model** (tables 11 and 12; the engine does not play it yet):

- *The rush is now the purse's widest dial.* At a quarter of a tier-one win, every wreck is
  rushed, a wipe's four included: five to ten rushes a run for a squad that wins nine in ten,
  stand-downs all but gone, and a tenth to a sixth of its salvage spent on them. At a whole win
  it is two to six rushes and a fifth to a half of the salvage. For a run winning three in five
  the rush takes a quarter to two thirds at any of the three prices. It has taken the place the
  capital's repair held: what a run in trouble pays.
- *Spares cut it hard.* A fifth and a sixth machine bring a nine-in-ten run to none to three
  rushes, and leave it four fifths or more of the clean run's salvage.
- *The capital by quarters is kinder and flatter.* A run winning three in five reaches the
  finale on a half to three quarters of the gate, and loses the run to a fourth city about one
  time in ten or fewer.
- *The damage fee* at one salvage a gate point takes a twentieth of a tier-one win for a
  scratched gate, a quarter for half a gate and half for a whole one, and makes a cache worth
  about 25 gate points. At two a point a whole gate takes the tier-one win entire. The fee
  bites less at tier three unless it rises as the pay does.

Lean (Claude's): a rush nearer a whole win than a quarter, so a wipe is answered by a
stand-down or a spare and a single wreck by the purse, as it read under Favour.

**His answer, 18 December**, a preference and its conditions, no price: "I would prefer rushes
to bite a lot - as long as the player has options. Ideally, and especially if we introduce
higher difficulties, wrecks should be expected and not a sign of bad gameplay. So they need to
feel like a choice and not a strict punishment." The trap he names: "I don't want to end up in a
game scenario that feels like I REALLY need to avoid my skua dying - so I start fielding only
beefy machines, which then lets more gate damage through on the flanks...its a whole
interconnected thing." And a fence: "if rushing a wreck costs far more than just buying a
chassis in the shop, well, that's a really weird disconnect."

What follows from those, for the pricing pass:

- *A rush is rent and a chassis is the purchase.* A rush buys one battle of a seat that comes
  back free a point later; a chassis buys a seat for the run. So a rush sits well under a
  chassis, and two or three rushes should cost about what a spare does, which points the player
  at the spare.
- *The punishment is the missing spare, never the wreck.* A wreck with a spare behind it costs
  a different Frame for one battle. With none it costs a short squad or a point of the
  Convergence. So "options" is a fifth machine in reach before tier one's wrecks come, and the
  shelf's chassis price is the number that decides it.
- **Decided, 18 December** ("Share of chassis price"; the bible's section 10): a rush priced as
  a share of its own chassis's shelf price, about a third, the third a placeholder.
  The fence then holds by construction, a light Frame is the cheaper to bring back, which
  answers the Skua, and it is his of 7 October ("each wreck its own cost"). It stays under
  buying new even where a wreck could be traded in, while a trade-in pays a quarter or less.
- Touching it and settled elsewhere: a wreck's kit sits the battle out with it (the flow, 14
  December). That is the part of a wreck a spare does not cover, and it stands (18 December:
  "kit sits the battle out. Its implied the kit was wrecked as well").

**The collapse**, 18 December: one purse. What the pair was for survives in it: kills pay
however a battle ends, and a rush is weighed against the shelf.

### Bench

- Found blueprints kept (A): the squad of repeats, his worry.
- Rising-price copies (D): keeps building, and with it the copies.
- Scrapping for salvage alone: pays nothing toward the shelf, so it does not do what he asked of
  it.
- A sale priced by the piece: turns a free pick into a resale choice.
- No selling (section 9's earlier lean): kept the stores from being a currency; his C overrules
  it, and the flat price answers what it was afraid of.

## 8. What cannot be said until the benches exist

- **Any price.** The shape is ratios to a win; a win's own worth waits on the foes' line.
- **How many copies a blueprint wants**, which is the demand every build price is cut against.
  It is one where pieces are situational and three where one is a staple.
- **What a run comes to hold.** Twelve tokens against a bench of fifty is a quarter of it, of
  seventy-five a sixth, of today's twenty-eight over two fifths (table 4). Whether a quarter
  feels like a build path or a lottery is the bench's variety, never its count.
- **Tier three.** Today it holds two blueprints, so half its tokens fall to tier two. "Dealt as a
  chance" has no faucet to measure yet.
- **A build against an upgrade against a module**, in power. The model counts purchases and
  values none.
- **The win rate**, and so the whole of section 5's scale. The bands say how steeply income
  falls with losses, never how often a player loses.
- **The spending policy** for the runner, which the pass's brief puts first. This shape is what
  it would be written to.

## 9. Questions that are his

Put for the bible's section 12, which points here. None repeats what that section or the pass's
brief already holds.

1. ~~Does a module have a blueprint?~~ Settled, 16 December: none (section 6).
2. **What do the fifteen to twenty-five decisions count**, now that a win brings two picks and a
   run holds thirty-six before a price? If they count purchases, the shape's forty is well over it
   and a win should buy one or two things, never two or three.
3. **Is "cheap" a quarter of a win?** The upgrade as a small tax every run can pay, its choice in
   the branch and in the machine left behind (section 5), or a price that makes buying a machine
   up a real spend.
4. **What does a run that is losing still reach for?** The spare machine and the rush are both
   bought with a win's pay. Whether that is the point (a loss should cost) or the hole (the tool
   for a bad battle needs a good one).
5. ~~Do blueprints stay, and is anything sold?~~ Settled, 17 December (section 7), and the
   currency on the 18th: one, salvage. A win pays no fee ("The only true payment then is the offer,
   and the rest of salvage is earned from the field"), and the gate keeps its price as a
   damage fee, a bill that "scales with rift Tier and the gate's damage" and never with the
   salvage found (18 December). A chassis sells, never the last, and everything sells for one
   share of its price. Left: **the fee's rates**; **the chassis's price and the rush's share**;
   **the one sell rate**; **whether the boss's token stays** (his question; lean: no); **a basic's price**; and nothing else of this.
6. ~~Engineering's currency.~~ Off the list: Engineering is no sink to lean on (17 December),
   and the capital's repair is gone (18 December).
7. **What a won final pays.** Lean: a pick, never a sum, since a lump of currency at a moment the
   run is already ahead buys the least. Which pick is content's, proposed in chat with the
   domains' themes.

## Bench: what a lean above keeps out

Section 7 has its own.

Each his to overrule; none is a rule.

- A win that buys one thing (the lean of two or three): fewer, heavier purchases, nearer the
  row's fifteen to twenty-five if it counts them.
- A dear upgrade (the lean that the tier is the floor): investment in a machine felt in the
  purse as well as the branch.
- Favour on a held battle (the records' "only a win pays unless that proves terrible"): softens
  the spiral at its root, and is already the pass's question.
- A rush priced in salvage (the split by what earns them): gives the loser's currency the
  loser's tool, and blurs the two.
- One currency (the bible's two): Slice and Dice's answer, and the pair's one trade, the cache
  against the gate, goes with it.
- Modules built for salvage (section 6).
