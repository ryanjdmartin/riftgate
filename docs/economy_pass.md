# The economy: its brief

The shape was decided over 16 to 18 December and lives in the bible (section 1, CARE supplies
itself; section 3, the capital's row; section 10, the currency, shelf, wrecks and offers rows).
This holds it in one place for the session that builds it, with the placeholders that session
starts from. The engine's side, the shelf and the runner's policy are built (19 December):
`docs/rules.md` states the campaign as the engine runs it and lists what is left under Known gaps. How it was argued is the proposal it came from, retired 20 December
(`git show 0b983a82:docs/economy_proposal.md`); the model is `tools/economy_model.py`, its reads in
`docs/measurements.md` (16 and 18 December).

## The shape

- **One currency, salvage.** It comes from the field: kills, by the pip of menace, and loot.
  The Council pays nothing. A win's one payment is the maker's offer, one taken free of a
  chassis, a component and a module. There is no boss's token.
- **The damage fee.** When a won battle restores the gate, the city's maker bills CARE for what
  the gate took, by the rift's tier and the damage. It may take more than the battle banked. It
  never takes the purse into debt (Claude's reading), and a battle not won bills nothing
  (Claude's reading).
- **Nothing is built from a find.** Every component and module found is one item: looted,
  offered or bought. A second of one is another found or bought.
- **Basics are built**, for salvage, at tiers one and two. Tier three is found-only. A chassis
  stocks basics alone, of its tier or under.
- **The shelf is the core.** It sells components, modules and chassis, the Arsenal's among them
  at the capital, and buys any of them back for one share of its price. The last chassis is
  never sold.
- **Elites and bosses drop loot**, earned as the fight ends with no walk to fetch it, tallied in
  the fight's summary beside its salvage, Anathema and meter, and banked with the battle's take,
  lost with a fall. It is the reason to take an elite on.
- **A machine up a tier** costs the difference between the two tiers' chassis at the shelf.
- **A wreck** sits out one point of the Convergence, its kit with it. A rush costs a share of
  its own chassis's price. A refit costs nothing.
- **The capital** loses a quarter of its gate to each city that falls, and the fourth loses the
  run. Nothing drains it between falls and nothing mends it.
- **A won final** pays nothing; the hero gone from the finale's line is its reward.
- **A battle is won, conceded or lost.** Won, it banks its take and its offer. A squad wiped
  or a gate at nothing fells the city and banks nothing. A withdrawal, from the battle's menu,
  concedes the city, keeps the machines standing and banks the take so far. No city is held
  wounded.
- **No catch-up.** Nothing is added to soften a loss (his lean: "Slay the Spire doesn't
  rubberband you"); a run that is behind is poorer for it.
- **The Arsenal** reaches the shelf more often as the Convergence falls. As he pictures it, not
  yet a rule: a gift from the Council between missions, a bundle to choose from, backhanded,
  for "failing" to stop the Convergence, which is the player winning; and perhaps boons, their
  trigger open. None of it reads how the run is going.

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
| The damage fee, a gate point | 2 | 3 | 4 | a whole gate (200 points) costs about a whole win |

| What | Placeholder | Cut from |
|---|---|---|
| What a thing sells for | a quarter of its price | a chassis off the offer sells for a tier-one component's price, no more; meant to add a quarter to a run's take, it adds three quarters with today's drops (the watch list) |
| A wreck sold from the shop | half the sale price of the chassis and all it wears, sold as one lot | his "reduced, and the components sold with it": the last resort |
| A run's starting salvage | 200 | one rush of a tier-one Frame, as the 100 Favour was |
| An elite's loot | as a Carcass: 20 to 30 salvage and two component copies of the battle's tier | better than a field's common cache, for a fight chosen |
| A boss's loot | as a Relic: 30 to 40 salvage and two copies | the last fight's prize; its blueprint chance goes with blueprints |
| A cache's module | one in the Relic's place of the blueprint chance, one time in two | the loot row's "modules too" |
| The capital's gate | 300, 75 a fallen city | a quarter |
| The shelf's stock | each standing maker three components, two modules and a chassis the roster lacks, drawn again at every point of the Convergence | enough that a visit has something, few enough that it is not the catalogue |

What these do to a run that wins all twelve (`tools/economy_model.py`, docs/measurements.md, 20
December): about 7,000 salvage from the field, and another 5,000 from selling what it finds and
cannot wear, since the elites' and the bosses' drops bring some sixty copies on top of the
caches' forty. Buying four Frames up twice takes 1,600. What is left buys three or four
tier-two pieces at every visit, more than the two or three this table was cut for: the drops'
copies, not a price, are what is off (the watch list below).

## What the model says to watch

- **Four lives.** With a wipe felling the city, a squad that wins three battles in five loses
  about three cities and one run in five before the finale; nine in ten barely feels it. The
  first battle, fought by three, is where a life is cheapest to lose.

- **The field is rich, and the drops make it richer.** A run that wins all twelve finds about
  110 component copies for sixteen hardpoints with two caches claimed a battle: some forty from
  the caches, sixty from the elites' and bosses' drops (two copies each), the rest the offers.
  Sold at a quarter, the spares bring about three quarters again of the field's salvage, where
  this brief meant a quarter, and the shelf turns into a place to sell. Claude's lean: the drops
  pay in salvage and one copy where they pay two, so a find stays a find; the sell rate stays
  one number. Not changed in content until he says.
- **The rush is what a run in trouble pays.** A fifth machine in reach early is what keeps a
  wreck a choice (his: rushes "bite a lot - as long as the player has options"). The chassis's
  price is the number that decides it.
- **The fee against a cache.** At two salvage a gate point a field cache's salvage is worth
  about twelve gate points, six at tier three; its copies are worth more sold. If detours never
  cost, the fee rises, never the cache.
- **A weak squad and its battles.** With a lost battle a city fallen, a squad that wins three
  in five loses fewer cities standing down than fighting, the bleed taking four points to fell
  a gate; conceding keeps its machines, so it fights more and loses more cities (a run in four
  lost before the finale, against one in five fighting to the wipe). The bleed and the stand-
  down's price are the levers if his play finds waiting the better move.

## The build, in order

1. `sim/campaign.gd`: one purse; no fee for a win and the damage fee; the capital by quarters,
   no drain, no repair; the rush by its chassis; an upgrade by the difference; no blueprints, no
   token; basics built; a chassis's stock re-dealt to basics (thirteen of the higher chassis
   stock a find today, each its own chassis's session); elites' and bosses' loot; selling; a
   wipe felling the city, and the withdrawal (the battle's menu is the screens').
2. The shelf: its stock, its draw at each point, a fallen city's maker gone from it, a besieged
   maker's stock "dearer and then rarer".
3. The runner's spending policy (`tools/campaign_run.gd`), so the placeholders are read on the
   bands: it buys everything it sees, too cheap; it never affords a spare, too dear; it ends
   every run hoarding, nothing worth buying.
4. The screens, with the flow's rework (`docs/campaign_flow_proposal.md`): a slot shows the
   stores and the shelf, a basic built from it, a sale from it, the bill at Save.
5. `docs/rules.md` rewritten to the build and its Known gaps cleared; the proposal retired.

## Open

- Whether the fifteen to twenty-five decisions of the loop's row count picks alone (the bible's
  section 12).
- The Council's gift and any boons: what triggers them and what is in them, proposed in chat
  before anything lands.
- A domain's drop of its own, with the domains' themes.
- What a boss is worth in Anathema.
