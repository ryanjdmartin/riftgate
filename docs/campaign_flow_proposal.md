# The campaign's flow between battles (proposal)

Ryan, 14 December, after the places' first cuts ("The UI flow needs work but the direction is
solid", 13 December):

> This is my take at UI flow right now:
>
> Main downtime menu:
>
> Mission
> Hangar
> Intel
> Engineering
> Procurement
>
> Engineering is the main new one - that's where we upgrade city defenses and such. Not designed
> yet, just conceptual.
>
> Intel is where we can view the complete codex, and where things like Anathema and info on the
> current final bosses and domains can be displayed. Campaign stats too.
>
> Commander powers are in a sub menu in Mission. After picking a city, the map table zooms in on
> that city, where more Intel is shown about that battle. That's also where the commander powers
> and chassis for the battle are selected, before hitting deploy.
>
> The hangar manages one Frame at a time. The top hangar menu is a list of chassis with basic
> info, over a scene of engineers working inside the hangar. There's also buttons that open a list
> of the current inventory, and owned blueprints Picking one opens that chassis in its maintenance
> bay, as you have it, but not rotating. Rotate is controlled by the player with dragging. The
> scale here needs to fit the UI, so the chassis scales will need to be closer to each other and
> not the more realistic scales of the outdoor scenes.
>
> Editing a chassis needs to have the hardpoints and module slots, obviously, and also a
> collapsible stats readout, a codex button, and a button that opens the upgrade information and
> controls.
>
> Selecting a hardpoint or module slot not only should show the current inventory for that slot,
> it should also let you easily craft from blueprints or buy from procurement without leaving the
> hangar. No resources are actually spent on crafting, purchasing, upgrading, or whatever, until
> the save button (or back button, with a prompt) on the chassis is pressed.
>
> A wrecked chassis can be viewed but not modified. However, the rush repair is available, and
> confirming that spends the currency immediately.

And the same day: "I want the procurement scene to look like a dealers showroom, with holographic
displays of components and chassis for sale. It's the tongue in cheek moment."

Nothing here is built. The holes below went to him in chat on 14 December, and he answered on the
15th: "Your leans for holes 1-7 are all good." So each lean below stands as the answer. One
question is open, his of the same day: "We should decide if modules have blueprints. Modules are
a critical part of the build, but we've barely put any work into them, so there's still a lot of
questions. Partly economy, obviously."

## What stands today

The menu over the staging ground offers MISSION SELECT and HANGAR. Mission select is the five
cities on the briefing room's table, a front's sheet under a plate, and STAND DOWN to pass. The
hangar is the bay, one Frame on the pad turning by itself, with FRAME, STORES and COMMAND tabs:
the commander's powers are picked there, the squad is ticked there, and every pick spends at
once. A wreck can be refitted. The draft and a win's choices are taken in the bay, reached from
the battle's report.

## Holes: where his words gave two answers or none, each lean taken (15 December)

1. **A piece crafted, then swapped out before Save.** Is the first still bought into the stores,
   or does it drop off the bill? Lean: it drops. The bill is what the Frame ends up wearing, and
   what was bought for the stores on purpose (2).
2. **The top menu's inventory and blueprint lists have no Save.** Do they only show, or do they
   build spares and buy for the stores, spending at once as the rush does? Lean: they only show.
   Everything is made from a slot, so one rule holds: nothing is spent but at a Frame's Save and
   at the rush.
3. **A piece fitted on another Frame.** Does a slot's inventory list it? Lean: yes, as "on the
   Swift" with a TAKE; taking one changes both Frames, and this Frame's Save commits both.
4. **The draft and a win's choices.** The flow does not place them. Lean: they stay in the bay,
   reached from the battle's report, before the menu.
5. **Engineering and Procurement before they are designed.** On the menu as rooms that say they
   are not built, or off it until they are? Lean: on it, so the flow reads as he drew it. And the
   capital's gate repair (salvage, on the capital's sheet in mission select today): does it move
   to Engineering?
6. **"The complete codex."** The records fill the codex from runs played: a finished run adds its
   chassis and the domains it beat. Does Intel show everything, or what the player has met? Lean:
   what has been met, the rest as locked silhouettes. Nothing saves a player's progress in play
   yet (the tests alone use `sim/profile.gd`), so until it does Intel shows everything.
7. **A wreck at deploy.** The city zoom picks the battle's Frames, and a wreck cannot go. Is the
   rush offered there too, where the player finds they are short? Lean: yes, the same rush,
   spending at once.

## What follows from the flow as he stated it

No questions; each is built with the flow and named in its report.

- **A wreck is neither refitted nor bought up while in the shop.** Today it can be. Its kit sits
  the battle out with it, so a wreck costs more, and the rush buys the Frame and its kit back
  early.
- **The squad is chosen at deploy.** The Frame page loses its squad toggle. Lean: the last
  battle's squad comes ticked.
- **The commander's powers move to the city zoom.** That retires his 12 December "Hangar, was
  already decided as hangar" in the bible's powers row (section 8). Powers can then be picked for
  each front, against its boss.
- **A module slot** shows the stores, and the shelf once procurement runs. No blueprint makes a
  module today; whether one should is open (above), with the modules' own design and the economy
  pass, so the slot's craft button waits on it.
- **The bill.** The Frame page keeps a running total against the purse; a pick the purse cannot
  cover is refused as it is made, so Save never fails; Back asks Save, Discard or Stay, and so
  does the phone's own back; undoing a pending upgrade that added a module slot sends that slot's
  module back to the stores.
- **The bay** turns only when dragged, and its class sizes move closer together. It frames each
  Frame to fit the screen and stops short for the small ones, so a light Frame reads small in
  the UI today.
- **The hangar's top menu needs a place of its own**: the hangar floor, engineers at work about
  the roster's Frames in their bays. A fourth place beside the staging ground, the table and the
  bay.
- **Intel is the party card's home** (not built), and holds each domain's road to its final,
  Anathema by domain, and the run's numbers. Lean: battles, wins, kills, salvage and Favour
  earned, Frames wrecked.

## The showroom

His words set the tone: a dealer's showroom, holographic displays of components and chassis for
sale, "the tongue in cheek moment". He settled its lean on 17 December (the bible's makers row,
section 1, has his words): the jokes are in the presentation, never the lore. The room is clean
and shiny with catchy elevator music, as if this were the accepted way to buy weapons of war in
the face of the apocalypse, and nothing in it pitches: "So no, no sales pitches. Text, dialogue,
codex entries, flavour text, component names - everything needs to remain straight, grim,
serious." A direction prototype stands (`game/campaign/showroom.gd`, 17 December, on his "maybe
just a direction prototype?"): a dark hall of glossy black under lamps, windowless and open down one side between columns onto more of itself (his "Maybe no windows, actually"; "implying a much larger, more grand room"; "dark hall, polished floors, lots of glossy black. Makers livery colours for highlights where they make sense": a plinth's ring and a case's frame are its maker's), each chassis a small figure of
light on a plinth with its name on a card, each component a lit case on the wall, the one looked
at thrown full size over a roped turntable, and brass, benches and plants about it. No screen
shows it yet and it has no music; `RIFTGATE_SHOWROOM_STOCK=16,36` stands it at another count and
`RIFTGATE_SHOWROOM_VIEW=aisle`, `hall` or `wall` moves the eye. Its stock waits on the economy pass
(`docs/economy_pass.md`), its place in the flow on the flow's build.

## Bench: what a rule above keeps out

- Buying for the stores from the top menu's lists, spending at once (lean 2: nothing spent but
  at Save and the rush).
- Slogans, banners or a maker's pitch in the showroom (the bible's advertising row).
- Refitting a wreck (his "can be viewed but not modified").
- A bay that turns by itself (his "not rotating").
- The bay at the staging ground's sizes (his "the chassis scales will need to be closer to each
  other").

## Order, once he answers

1. The menu of five, Engineering and Procurement as rooms not yet built (or off it, on 5).
2. The city zoom on the table: the battle's intel, the powers, the squad, the rush, DEPLOY.
3. The hangar floor and its lists, then the bay's Frame page: slots that show, craft and (later)
   buy, the running bill, Save and Back, the stats readout, the codex, the upgrades, a wreck read
   only with the rush.
4. Intel.
5. The showroom, with procurement after the economy pass.

Engineering waits on its own design session (his "Not designed yet, just conceptual"; the
bible's city defences row: wall segment upgrades, how they work open).
