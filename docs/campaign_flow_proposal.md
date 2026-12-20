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
15th: "Your leans for holes 1-7 are all good." So each lean below stands as the answer. His
question of the same day, whether modules have blueprints, he settled on 16 December: "No module
blueprints, each one a single item, sold or looted" (the bible's section 7).

## What stands today

The flow is built (17 December, `game/campaign/campaign_screen.gd`), each hole on its lean. The
menu over the staging ground has the five rooms. MISSION is the table, a front's sheet, then its
BRIEFING: the battle's intel, the squad, a wreck's rush, the commander's powers, DEPLOY. HANGAR
lists the roster with the INVENTORY (each piece and Frame with SELL) and the BASICS to read; a
Frame opened stands in the bay, turned by a drag alone, with its stats, codex, slots (the stores
to FIT, another Frame's piece to TAKE, a basic to BUILD) and its upgrade with UNDO, a bill kept
until SAVE and BACK asking to save, discard or stay. A wreck's page changes nothing but by its
rush, which spends at once, as a sale and a purchase do. INTEL reads the party, Anathema, the
run's numbers and the codex. ENGINEERING says it is not built. PROCUREMENT is the showroom as
the shop (20 December): the shelf stood in it, a ware chosen from its row or by a tap on its
display and thrown over the turntable, and BUY. The draft and a win's
choices stay in the bay.

Standing in for what is not built: the briefing is a list under the table as it stands (the
table does not zoom on the city); the hangar's floor is the bay with a Frame on the pad (no
hangar scene of engineers at work); the codex in Intel shows everything (nothing records what a
player has met); a wreck is read-only on the screen alone (the engine's verbs still accept one).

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
- **The commander's powers move to the city zoom.** The bible's powers row (section 8) and the rules say so now. Powers can then be picked for
  each front, against its boss.
- **A hardpoint** shows the stores, the other Frames' pieces and the basics, and no craft:
  nothing is built from a find since 17 December (the bible's section 10, the shelf row), so his
  "craft from blueprints" is a basic built into it (on the bill), and a piece that comes off may
  be sold back from the inventory. The shelf is in PROCUREMENT, not yet at the hardpoint.
- **A module slot** shows the stores, and the shelf once procurement runs. No blueprint makes a
  module (16 December), so the slot has no craft button.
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
  Anathema by domain, and the run's numbers. Lean: battles, wins, kills, salvage earned,
  Frames wrecked.

## The showroom

His words set the tone: a dealer's showroom, holographic displays of components and chassis for
sale, "the tongue in cheek moment". He settled its lean on 17 December (the bible's makers row,
section 1, has his words): the jokes are in the presentation, never the lore. The room is clean
and shiny with catchy elevator music, as if this were the accepted way to buy weapons of war in
the face of the apocalypse, and nothing in it pitches: "So no, no sales pitches. Text, dialogue,
codex entries, flavour text, component names - everything needs to remain straight, grim,
serious." The room is built as the shop (17 December a direction prototype, on his "maybe just
a direction prototype?"; 20 December the shop, on his "can you work on turning the showroom into
a real shop?"; `game/campaign/showroom.gd`, docs/rules.md's The showroom): the dark hall, the
run's shelf stood in it as the visit found it, a Frame on a plinth, a component in a case on the
wall and a module in a glass counter under its maker's column, the ware chosen thrown large over
the turntable, and under it the shelf by maker with VIEW on each ware and BUY. Claude's in
building it, each for his read running (`RIFTGATE_SHOWROOM_DEBUG=1` throws each ware over the
turntable in turn): the counter as the modules' place, which the prototype had none of; the
plinths drawn in about the turntable and the wall's columns about its line, so the eye at the
doors takes them all in; a ware chosen before it is bought, two taps, as a win's choice is
taken; the overhead projectors a ring of lenses rather than a lit disc; the hall taller, so a
Frame thrown large stands under them. No music plays in it yet.

## Bench: what a rule above keeps out

- Buying for the stores from the top menu's lists, spending at once (lean 2: nothing spent but
  at Save and the rush).
- Slogans, banners or a maker's pitch in the showroom (the bible's advertising row).
- Refitting a wreck (his "can be viewed but not modified").
- A bay that turns by itself (his "not rotating").
- The bay at the staging ground's sizes (his "the chassis scales will need to be closer to each
  other").

## What is left

1. The table's zoom on a city for the briefing.
2. The hangar floor as a place of its own.
3. BUY at a slot (his "buy from procurement without leaving the hangar"), on the page's bill.
4. What Intel's codex has met, once progress is kept.

Engineering waits on its own design session (his "Not designed yet, just conceptual"; the
bible's city defences row: wall segment upgrades, how they work open).
