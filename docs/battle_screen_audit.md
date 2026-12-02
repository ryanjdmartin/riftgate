# Battle screen code audit, 1 December

Ryan's ask, after the skirmish audit's structural pass landed and the bot's reads were routed
through the engine: "Go ahead with the battle screen audit". The question is the skirmish audit's,
in his words of 7 November: "weird mechanical exceptions, redundant code branches, duplications,
unused code, and any other spaghetti nonsense ... weird edge cases hanging around that keep
getting missed, causing reasoning errors, bugs, and general confusion."

Read from main at `9fd1c1e`. Six readers each read one slice, every line of it: the map view
(`game/battle/battle_map_view.gd`), the 3D map (`game/battle/map_3d.gd`), the screen with its
panels (`game/battle/battle_screen.gd`, `orders_board.gd`, `move_path.gd`, `boss_reveal.gd`,
`top_bar.gd`, `bleed.gd`), the battle and its bot (`sim/battle.gd`, `sim/battle_bot.gd`), the
field and the map's generator (`sim/battlefield.gd`, `sim/battle_map.gd`), and the campaign with
the save's battle half (`sim/campaign.gd`, `sim/save.gd`). Claude read every finding marked
*checked* against the code before it landed here; the rest are the readers' readings, each cited
by line, unmeasured. Nothing here was run in Godot beyond the suite, green at `9fd1c1e` (1638
tests, 413,316 checks). The quick campaign's screen is out of scope but where its code copies the
campaign's (Duplicate 1), since the one-code-tree rule is `CLAUDE.md`'s.

Kinds, as the skirmish audit's: **Bug** (the code does something the rules don't say, reached by
today's content), **Latent** (the same, no content reaches it yet), **Question** (the rules give
two answers or none: Ryan's call, with Claude's lean), **Exception** (a mechanic special-cased
off the general path), **Duplicate** (a rule written twice, or worked out again outside the
engine), **Unused**, **Tangle** (hidden state, order-dependence, misleading names), **Text**
(shown text or the records out of step with the code).

It retires once its findings are fixed, struck or turned into rows and tasks.

## Where it stands, 2 December

Ryan answered the eleven questions on 2 December; his calls stand under each below. Built the
same day, each with a test that failed first: Bugs 1, 2 and 5 (the lighting through
`can_target`; the segments and the HOSTILES total gone; the wreck's offset gone, the living
unchanged), Questions 5 (the first tears open on the start row), 6 (a cache on any ground a
walker crosses), 7 and 10 (the rules say what the code does), and 3 (a hunter whose prey falls
holds a turn and turns on a machine as the next opens); then Bugs 3 and 4 (a fight folds the
plan's rule whoever opens it; the pack looked at read off the inspected hex), Question 2 (the chip
as pips), 4 (the refusal's flash) and the wreck, the selector marks and the board's count of his
answer to 11, the wall's strikes shown with the round with the gauges easing (his asks of the
day), Question 8 (the wipe as one strike on a loss display) and the hex's picture at the readout's
title. Left of his answers: nothing. Of the structure passes, 1 and 2 are built (2 December, the
runner's report byte-identical before and after), 3, 7 and 9 in part, and 5 and 8 the same day; left
are the four Dijkstras and the 3D map's geometry (Structure 4), the tie-break schemes (10), the
unused lists and the text out of templates, passes of the kind the skirmish's had, each with no behaviour change and the suite green
after it (the behaviour trace covers the skirmish only, so the battle's proof is its tests,
`tests/test_battle.gd`, `test_battlefield.gd`, `test_battle_screen.gd`, `test_campaign.gd`, and
the campaign runner's whole runs).

## The roots

Most of what follows comes from six habits. Fixing a root clears its findings for good; fixing a
finding alone leaves the habit to grow the next one.

1. **The screen works the map's rules out again.** The engine knows which pack a machine may be
   ordered onto (`Battle.can_target`), how many turns a walk takes (`Walk`, `turn_ends`), who
   hunts whom (`locks`, `prey`), what the gate loses next turn (`enemy_turn`), what a machine can
   still do (`pending`, `can_move`, `still_to_act`), who is in a fight (`next_fight`,
   `engage`), what a cache is, whether a unit is massive; the screens compute each again from
   the field's raw state, differently from one another, and two of them wrongly (Bugs 1 and 2).
   Each is one query on the engine, read by the view, the board and the screen alike.
2. **One row, one distance, one walk, written many ways.** The apron row is spelt four ways,
   "prey within range" four, "not water and not a wall" seven, the wall's rows by arithmetic on
   `height` in five places, a hex-fan triangulation four times, a Dijkstra four times, "spend a
   pack's move along its route" three times, a cache's kind recovered from its tier in three
   places, the eight-corner screen box twice. One definition each, read everywhere.
3. **Dead generality.** Multi-hex footprints, static defence units, a variable attack range,
   the carry (the Swallowtail is planned), the retake machinery, a rider's `joins`, several
   river narrows, the save's back-compat readers that no version can reach: each is code for a
   form the game does not have, and each costs a reader a wrong assumption.
4. **Shown text built in code.** The map's plaques (BLOCKED, NO ROOM, CAUGHT, BOSS), the readout
   frame's headers, the orders board's whole vocabulary, the top bar's labels, the outcome
   titles, the reveal's lines, the cache codex and the shape names in `BattleMap.KINDS` are
   strings in code, none a template, none a slot on the Text tab. The skirmish's lines went to
   templates on 1 December; the battle's did not.
5. **Queries that change things, and state kept twice.** `next_fight()` and `fights_waiting()`
   prune orders and spend actions; `plan_walks()` locks a hunter's prey; a draw path writes the
   peak into the sim; `attack()` drops the plan without the plan's rule. The screen keeps the
   inspected pack in two variables cleared apart, and the group it engages beside the engine's.
6. **Pointers to retired documents and retired forms.** Some thirty comments cite "the long wall
   brief 3.x", a file retired to git; headers describe the opening, the pusher's strike and
   multi-hex units as they were; the rules say four pips where the code shows one.

## Bugs

1. **The engage lighting lights what cannot be engaged.** `battle_map_view.gd:585-608` lights
   every pack whose hex is in `threat` or within the selected machine's range and never asks
   `Battle.can_target` (`battle.gd:1369-1378`): the sealed boss lights (its shell hex is no
   structure, `battle_map.gd:172`, so a destination beside the shell puts its hex in `threat`),
   and while a catch stands every pack but the catching hunters lights though `order()` refuses
   them. Filter by `can_target`. *Checked. Built 2 December* (`BattleMapView.engage_candidates`).
2. **A pack shows a count on the map.** `battle_map_view.gd:678-680, 2443-2455`: an inspected
   pack wears a segment a head (`p.strength`); `docs/rules.md:2015-2016` says a pack shows no
   count on the map, in its readout or its plaque. The orders board's HOSTILES line
   (`orders_board.gd:191-195`) is a count by another door, and for a boss `strength` is the
   escort alone while `Battlefield.heads` counts the commanders. *Checked. Built 2 December*: the
   segments and the total both gone, on Question 1.
3. **The bot fights after a move the player could not.** `battle.gd:1313-1314`: `attack()`
   clears `planned` without `take_plan()`'s rule (a move that plays with no order standing ends
   the action, `rules.md:1972-1974`). The screen calls `take_plan()` first
   (`battle_screen.gd:1619`); `BattleBot` never does, so a bot machine that moved to a cache
   keeps its action after `engage()` and the next loop orders it onto a pack the same turn
   (`battle_bot.gd:107-112`). The runner measures a move-then-fight the player cannot make. Fold
   the rule into `attack()`. *Checked. Built 2 December* (`attack()` calls `take_plan()`; the
   runner's read before and after is `docs/measurements.md`, 2 December).
4. **The readout's dismiss leaves the fight marks.** `battle_screen.gd:331-339, 1288-1292`: the
   dismiss clears `_map.inspected` and the selection but not `_inspect_pack`, so
   `_fight_preview()` keeps the tapped pack's roster and the map draws its fight marks after the
   panel is gone (the comment at 335 says that reads as a bug); `_on_undo` (1159) has the same
   gap. One variable for one state (Tangle, below). *Built 2 December*: the pack looked at is read
   off the inspected hex (`_inspected_pack`), and the variable is gone.
5. **The seat's south offset is dropped for the living.** `map_3d.gd:2170` sets the node to
   `_base[u.id]`, discarding the `south` the seat computed at `:2556-2563`, which `:2249` keeps
   for wrecks; the comment at `:96` and the code disagree. Which is wanted is Ryan's (a living
   machine south by its body's projection, or the split and the comment gone). *Checked* that
   they disagree. *Built 2 December* on Question 11: the wreck's offset gone, the living as they
   were.

## Latent

6. `battle.gd:1544-1546` with `battle_bot.gd:64-74`: `attack()` returning null while a catch stands
   never pops the forced entry; `end_turn()` refuses and the runner spins to MAX_PHASES, reporting
   "stalled" with the wrong cause.
7. `battle.gd:465`: `rupture()` halves `rift_pressure_max` and leaves the count, so a count past
   the new maximum peaks at once and `tick_pressure` (`battlefield.gd:892-898`) subtracts one
   maximum: two peaks on consecutive turns are possible. `rules.md:2135` says the beat halves
   once and nothing of the count in hand. Question-grade.
8. `battle.gd:505`: `_elite_roll` hashes `Vector2i(seed, fractures)`, whose int32 components
   truncate a 64-bit seed; every other stream hashes an Array.
9. `battle.gd:423-428`: `_open_row`'s hunt loop runs only if a hunting composition stands in the
   opening (none does: `graded_packs` skips hunts); if one ever did, `pick_prey` would lock prey
   at setup and the first refresh would declare HUNTED before turn one (`rules.md:1955`).
10. `battlefield.gd:667-683`: a pusher's goal comes from an unbounded walk filtered by what is
    landable; when every reachable apron hex is held by other packs' planned ends it waits
    mid-field under BLOCKED though it could advance (`rules.md:1964` gives BLOCKED to one with
    nowhere beside the wall to land that turn). A crowded apron late in a battle reaches it.
11. `battlefield.gd:684-693`: the hunter-without-prey branch omits the `_land` filter the segment
    branch applies, so it may stand in apron water and strike. `:1356`: `landing()`'s fallback
    ignores `floor_row`, `shut` and `within`, so with no clear hex a spawn could land on a shell
    hex (`rules.md:2147`). `:1484-1487`: two tears may open on one hex. `:1007-1013`: a tear's
    sends are priced as an end's band and its neighbour, though a tear in band 1 draws bands 0 to
    2; the meter is sized through the second peak only, so today's content is barely touched.
12. `battle_screen.gd:240-243, 1331-1342`: `_build()` frees every child but the menu while
    `_cut_block` and `_tuner` keep their references; after a colour rebuild the next cutscene
    touches a freed object. `:1052-1055, 1643-1685`: a colour change during the boss reveal frees
    the reveal, `finished` never fires and `engage()` has already run. `:1807-1831`: a fight that
    earns an elite's Fracture and the Rupture together introduces no elite. `:1222`: END TURN's
    "committed" count reads `moved`, `spent` and `orders` itself where `still_to_act()` exists.
    `bleed.gd:97-108`: the bleed's sources stop silently at 32.
13. `battle_map_view.gd:449, 935`: edge tags and cache dimming read the unit's battle position,
    not where it is drawn under a plan. `:2612-2636, 2783`: queued moves dropped under a
    cutscene; `shown` never cleared on an invalid `done`. `map_3d.gd:2121-2123`: `sync()`
    recomputes the bleed's sources without the view's hidden spawn and flatten source, so a cache
    model's sinking and the view's token can disagree. `:1311-1313`: a mark built at alpha 0
    gets no fill until the hex set changes. `:2156-2157`: a flyer over a chasm flies under
    ground level. `:329-349`: terrain materials cache by tile name alone.
14. `campaign.gd:283, 346`: `tier()` is unclamped, so at Convergence 12 the capital's rift and
    the battle carry tier 3 where `battle.gd:103-106` documents 0 to 2; every consumer clamps,
    the saved tier does not. *Checked.* `:402`: the guest's and the wanderers' menace credit the
    lead domain's anathema (`rules.md:2325`); nothing reads anathema yet. `:333-342`: two
    machines with one uid are accepted. `:355-364, 441-449`: a final rift whose domain has no
    dealt hero is fought as a plain boss yet recorded as the final won. `:610` with
    `battle.gd:299-300`: every domain beaten leaves the finale no boss and fields the lead's first.
15. The whole carry (`battle.gd:576-658, 712-716, 1046-1060, 851-870`, `last_carry`) is reached by
    no content: the Swallowtail is planned. About 130 lines run only in tests. Content slated to
    change, so no proposal; for awareness.

## Questions (Ryan's call)

1. **The board's count.** The orders board sums HOSTILES from `strength` (`orders_board.gd:191-195`)
   and the inspected pack wears segments (Bug 2); the rules say no count on the map. Does the
   board's total stand, or go with the segments? Claude's lean: the formation says it, so both go.
   *Ryan, 2 December: "Both go." Built.*
2. **The threat chip.** `battle_map_view.gd:2903-2919` draws one pip and a number, citing Ryan of
   25 November; `rules.md:1958` says four pips with one filled. The rules or the code is stale;
   the lean is that the rules follow the code and his words. *Ryan, 2 December: pips, "it just
   didn't need the bar with the unfilled one", and "rather than a white hex as the pip, something
   that better represents threat". Built the same day: one pip a machine intended for, a warning
   triangle in the enemy's violet on an ink edge, no bar and no number; the rules line follows.
   His to judge running.*
3. **A hunter's new prey mid-turn.** `battlefield.gd:465-477, 539`: `pick_prey` locks a new prey
   as a side effect of `plan_walks`, which every screen refresh and the bot call, so a hunter
   whose prey was just wrecked turns on a new machine in the middle of the player's turn, its
   walk preview switching at once, while the declaration plays only after the next enemy turn
   (`take_locks`). `rules.md:2182` does not say when the lock happens. The lean: the lock is the
   enemy turn's, and the preview waits for it. *Ryan, 2 December: "getting wrecked, and getting
   advanced on in the same round (regardless of when it is), is a double punishment"; a fresh
   hunter moves no sooner. Built: the hunter holds its ground through that round's enemy turn,
   turns on a machine as the next turn opens, declared then, and walks the turn after
   (`Unit.PREY_FELL`; `docs/rules.md`, Hunters; the bible's hunters row).*
4. **A refused order says nothing.** `battle_screen.gd:1500-1508`: "blocked" falls through with a
   sound and no notice, "no_room" only a sound, and a refusal with no catch keeps the plan in
   hand though the rules say anything out of reach cancels it; `rules.md` "A refused order says
   what stopped it" is unmet for three of five results. `order_onto` could return the reason.
   *Ryan, 2 December: on screen, not in the panel ("It's not the panels job to give error feedback,
   it shows information"): "Red text, with a red box around it but no background, so it's fairly
   subtle, that flashes briefly above the invalid selection." Built the same day for every result
   but an order (`BattleMapView.flash`), the words templates (map.refuse_*, drafts on the Text
   tab), the panel's two notices gone.*
5. **The tear row's first step.** `battlefield.gd:920-926` steps the row toward the wall before the
   first tears open, so at twelve deep the first tears open on row 5 where `rules.md:2130-2132`
   name row 4 as where it starts. Both readings fit the rules' text. *Ryan, 2 December: the
   crawl stays and row 4 opens the first tears. Built: a peak's tears open on the row, then it
   steps.*
6. **A cache's ground.** `battlefield.gd:1192-1198` lays a cache on any ground that costs a step
   (plain, road, rough, ruins); `rules.md:2187` says open ground, which `:1891` defines as plain
   or road. Which is meant? *Ryan, 2 December: "it should be able to spawn on any traversible hex,
   not just open." Built: any ground a walker can cross, never a wall hex.*
7. **The tear's fallback rows.** `battlefield.gd:1462` opens a tear on the rows above and below
   when its row has no fit; `rules.md:2133-2134` say on that row. *Ryan, 2 December: "A tear should
   open, yes - can probably pick anything in a ring around it, not sure if it really matters." The
   rules now say the row before or after.*
8. **The wipe's six phases.** `campaign.gd:391-396` runs `enemy_turn()` six times with the phase
   bumped by hand and never `tick_pressure`, so Rift Pressure freezes and no pack arrives while
   "the horde strikes the gate for up to six phases" (`rules.md:2300`). Does the tide keep coming?
   *Ryan, 2 December: an edge of the campaign, not to be decided now; "the best play for now is to
   just NOT keep the battle running - just like, show a loss display, bring the walls health up on
   screen, and animate the health reducing by some amount that slightly scales with convergence."
   Built, 2 December: the six phases retired for one unopposed strike, a share of the gate and
   more a point of Convergence (`Campaign.wipe_toll`, placeholders), shown on the battle's loss
   display as the gate's gauge falling; the enemy turn's wall strikes made plain and the meters'
   rises animated (his words of the same answer) with it.*
9. **The capital's warning.** `campaign.gd:315-320`: `turns_to_fall` returns none for the capital
   though fallen cities drain it 25 a turn; the runner reads it as the front card's warning.
   *Ryan, 2 December: a screen he has never seen, the campaign's, "purely theoretical for me";
   yes, it should show counts to fall. Left as the campaign's, marked here.*
10. **The boss unsealed.** `battle.gd:322-324`: with no thresholds (no packs, or `fractures_at` 0)
    the boss is never sealed and may be attacked from turn one; `rules.md:2100-2102` has no
    sealless case. The comment calls it intent. *Ryan, 2 December: "It will never happen in game.
    I'd say sure, if there's no packs in the battle, then the boss starts unsealed." The rules say
    so.*
11. **A living machine's seat.** Bug 5: south by its body's projection, as the comment says, or the
    split retired. *Ryan, 2 December: "the machines currently sit pretty well on their hexes right
    now, actually, and the wrecks are aimed badly. So the offset on wrecks is probably wrong and
    should be removed." Built. With it he asked for a wreck selectable on the map as a cache is and
    the selector marks pulsing without the double-tap's twitch, and a small picture of the selected
    hex in the info panel, all three built the same day.*

## Structure (no behaviour change)

1. **One engine query for each thing the screens compute.** `can_target` for the engage lighting
   (Bug 1); a `Walk.turns` and `reaches_prey` for the way line's pips, counted two ways today
   (`battle_screen.gd:902`, `battle_map_view.gd:2277`); `hunters_of(m)` for the board's HUNTED BY
   and the tags (`orders_board.gd:152-158`, `battle_map_view.gd:641-650`); a `strike_preview()` for
   the board's gate loss (`orders_board.gd:201-211` re-derives `enemy_turn`); a `state_of(m)` for
   the board's READY/SPENT/MOVED/ONE MORE ladder (`orders_board.gd:133-148`); the fight's group
   from `engage()` for the handover and the reveal (`battle_screen.gd:1601-1612, 1522-1531`, where
   "committed" is composed three ways and `joins` is dead); `is_multi_hex()` for "Massive"
   (`battle_screen.gd:862`); `ground_ways` taking traits for `_crossing` (`:954-957`); the pack's
   shown name from `foe_profiles` (`:843-846`); `end_turn()` returning what was sent, the walks'
   starts and the gate's strike instead of the screen diffing the field (`:1208-1247`); the threat
   rating clamped once (`:873`, `content_db.gd:1235`, `battlefield.gd:175`). *Built 2 December*:
   `Battlefield.turns_of`, `hunting`, `strikes_of`; `Battle.state_of`, `fight_group` (read by
   `attack()` and the handover), `committed_in`, `last_turn`; `BattleMap.crossing_of`;
   `ContentDB.is_massive` (content's size, since the boss stands on one hex and `is_multi_hex` would
   have said otherwise); the clamp content's alone. The pack's shown name stays content's by id
   (`foe_profiles` holds the same name). The runner's report is byte-identical before and after
   (`docs/measurements.md`, 2 December).
2. **A cache carries its kind.** The engine rolls a kind and stores a tier (`battlefield.gd:1157,
   1170`); the view, the 3D map and `open_cache` recover the kind from the tier
   (`battle_map_view.gd:936, 996`, `map_3d.gd:2371`, `battle.gd:1561-1562`), right only while the
   three kinds' tiers stay distinct. `rules.md:2188, 2238`: a cache is a kind. *Built 2 December*:
   the cache carries `kind` from its seeding and in the save (an older save reads by its tier,
   `Battlefield.cache_kind`, the one fallback), and every reader asks it.
3. **One row, one distance, one walk.** The apron row (`battlefield.gd:611-622` four ways and
   `battle_map.gd:247-248`); the wall's rows and the back row from `height` and `GATE_ROWS`
   (`map_3d.gd:1647, 2072, 2090, 2093`, `battle_map.gd:311, 329, 1509`, `battle_map_view.gd:871-891`
   where `apron_row()` exists); "prey within range" (`battlefield.gd:531, 627, 714`, `battle.gd:1204-
   1213`, `battle_bot.gd:376-380`, with `unit_distance` the one); "not water and not a wall"
   (`battlefield.gd:762-764, 1485`, `battle_map.gd:1368-1370` and six inline tests); the move spent
   along a route (`battlefield.gd:700-709, 742-758, 1297-1313`); four Dijkstras (`battlefield.gd:433-
   458, 770-795`, `battle_map.gd:1697-1741, 1896-1950`); `_lands_on` beside `can_stand`
   (`battle.gd:618-633`); the strike share (`battle.gd:1579-1592` beside `strike_of`); the band
   (`battle.gd:364` beside `band_of`); `finish_skirmish`'s spends beside `_end_action`
   (`battle.gd:1551-1555`); the tide's schedule in `setup` beside `peak()` (`battle.gd:277-291`,
   `battlefield.gd:907-928`); `has_plan` beside `pending`; two `NO_HEX` constants and six
   spelled-out sentinels (`battle_screen.gd:337, 659`, `battle_map_view.gd:104, 114, 910, 2212`).
   *Built in part, 2 December*: the wall's rows and the apron are the map's (`BattleMap.wall_row`,
   `apron_row`, read by the field, the 3D map and the view's frame); land is one test
   (`BattleMap.is_land_terrain`, for a pusher's segment, a tear's hex, a road's bed and the shapes'
   dressing); a catch is one distance (`Battlefield.distance_from`, `catches_at`; `in_ring` and
   `unit_distance` read it, and the walk's catch); one `NO_HEX` (the field's, aliased by the battle,
   the view and the 3D map, and the screen's spelled-out sentinels gone); a fight spends an action
   as `_end_action` does. Left, each a pass of its own with its reason: the four Dijkstras (the
   field's two walk searches and the map's two path searches differ in what they avoid and
   return); the strike share beside the menace's share (two ratios of heads to full strength, one
   for a strike and one for what a worn pack has paid); the band and the opening's layout (the
   layout reads `BAND_RATING` by band, not `band_of`); the tide's schedule in `setup` beside
   `peak()` (the Rupture's sizing walks the beats the peak will send); `has_plan` beside `pending`
   (`pending` adds the state and the played order; the undo reads `has_plan` through snapshots).
4. **One geometry in the 3D map.** Four hex-fan triangulations (`map_3d.gd:1380, 1476, 1494,
   1877`), two inset ribbons (`:1395-1418, 1430-1450`), two eight-corner projections (`:2003-2023,
   2026-2040`), the inverse of `_world` by hand (`:632`), `_lift` recomputed every frame and divided
   back out (`:2125-2126, 2149`), the rift's front hexes twice (`battle_map.gd:635-637, 221-228`),
   `_grow_ground` as `_grow` minus the flood (`battle_map.gd:422-447`).
5. **Queries that only ask.** `_prune_orders` out of `next_fight()` and `fights_waiting()`
   (`battle.gd:1451, 1477`; it mutates orders and spends actions) into the places that change
   state; `pick_prey`'s lock out of `plan_walks` (Question 3); PEAK_DEBUG's write into the sim
   out of `_refresh` (`battle_screen.gd:506-507`) into setup; `attack()` folding `take_plan`'s rule
   (Bug 3); the `_batch`/`_batch_dirty` flags (`battle.gd:88-89, 1296-1300, 1342`) as arguments
   and returns. *Checked* that the two queries prune. *Built 2 December*: `next_fight` and
   `fights_waiting` only ask; `_prune_orders` runs where the state changes (a machine's walk, an
   undo's restore, a fight's end, which already pruned); the debug peak's write is the setup's; the
   batch flags are gone, each step taking `push` and `_order_onto` returning whether anything
   changed. `pick_prey`'s lock stays in `plan_walks`, since the lock is the preview's by his answer
   to Question 3 (a hunter turns on its prey as the turn opens, and the first preview is where that
   happens).
6. **One variable for one state on the screen.** `_inspect_pack` and `_map.inspected` (Bug 4);
   the fight's group (Structure 1); `LOG_Y - 10.0 - INFO_H` five times for `STRIP_Y`
   (`battle_screen.gd:36-41, 246-249, 256, 273, 1413, 1656`); the band offset twice (`:1362, 1826`);
   `Sound.boss_set` three times (`:1645, 1693-1694`); a tap resolving units by shown position and
   a drag by true position (`:652, 771`); the screen built twice at every start (`:108-115, 173-175`);
   `_map._origin` and `_map._clamp_scroll()` reached into (`:1733, 1762`; `base()`/`center()` exist).
7. **The boss's fight as one flag.** `battle.gd:1018-1020, 1091-1101, 1465-1467` read
   `targets.has(boss)` in four places; `roster` and `can_target` are two gates for one rule
   (`:1094, 1250`); the boss returns an empty Walk before any rule and three callers re-exclude it
   (`battlefield.gd:649-650, 831, 1226, 1322`); the boss's survivors are a path of their own
   beside the member path and a legacy head count (`battlefield.gd:1501-1532`). *Built in part, 2
   December*: `roster` asks `can_target`, the one gate, and `attack` reads the roster's `all_in` for
   `boss_fight`, so the boss's fight is the roster's word (`next_fight_is_boss` already read it).
   Left: the field's `is_boss` guards, each a rule of its own (the boss never walks, hunts or pushes),
   and the boss's survivors' path beside the members' (a pass over `apply_skirmish_result`).
8. **The quick campaign's copies.** `quick_run.gd:472-480` is `campaign.gd:580-590` (`draw_boss`),
   `:487-504` is `:596-614` (`finale_line`), `:238-270` mirrors `:822-858` (the upgrade's four),
   `:757-762` repeats `:231-236`; `campaign.gd:394-395` repeats `battle.gd:1527-1528` outside
   Battle. `CLAUDE.md`: one code tree for both modes. *Checked* (`draw_boss`). *Built 2 December*:
   the quick campaign reads `Campaign.draw_boss_from`, `finale_line_of` and `buy_up`; the wipe's
   phases outside Battle went with the wipe's six phases (Question 8). The upgrade's gate and its
   words stay each mode's own (the hangar's state and no salvage against the campaign's PICK and
   its price).
9. **The campaign's spellings.** `history.is_empty()` as the hidden "first battle not fought"
   flag three times (`campaign.gd:387, 718, 804`); the capital's fall by hand beside `_fall`
   (`:755-758, 696`); the dead special cases on `c.capital` (`:346, 441, 447`); `_end_turn`
   before the fresh wrecks' `shop` with no comment (`:462-479`); `_open_rifts` opening rifts the
   finale makes moot (`:768-785`); `campaign_from_dict` running a whole `_init` and overwriting it
   (`save.gd:945`); `_string_keys` and `_int_keys` one function (`save.gd:113-124`). *Built in
   part, 2 December*: `first_battle_pending()` names the empty history; the capital falls by `_fall`;
   `_int_keys` is gone (`_string_keys` was the same function). Left: the `c.capital` cases (two are
   live, the finale's; one guards a case the capital's rift cannot make, by its `final` false), the
   turn's end before the fresh wrecks' shop (a comment), `_open_rifts` under a due finale, and
   `campaign_from_dict`'s `_init`: each a reading, not a structure.
10. **Three tie-break schemes** for "a draw from the turn and the pack" (`battlefield.gd:1234,
    1239, 1478, 941`; `rules.md:2065, 2138`).

## Unused (checked by grep across `sim/`, `game/`, `tests/`, `tools/` and the scenes)

*Cut 2 December*, each re-checked by grep first: the never-called view code (`set_highlight` and
its dict, `RIFT_ON_BEAT`, `_intent_edged` and its environment read, `_contact_effect`'s dead
dimming, the edge marks with `_edge_mesh`, `_line_mark` and `mark_line.gdshader`, which nothing
had set since the hex lines took the grid), the 3D map's `TERRAIN` table, `by_uv` and `_cache_hex`,
the screen's `LOG_H`, `LOG_LINES`, `before`, `_play_plan`'s `pack_moves`, `inspect` and
`cache_lines`' field; `Battle.rng` (seeded, saved, never drawn), `last_carry` (set, read by a
test alone), `joins` (always empty, through the roster, the group and six tests);
`Battlefield.nearest_free`, `defenses`, `passes` (always true, so `can_pass` is the ground's
test and `_walkable` takes no `blocked`); `BattleMap.terrain_at`, `dry_crossing`; the save's
readers no version reaches (`move_used` from the move, `elite`, `slept_stacks`) and
`_report_from`'s `tier` and `squad`; `add_machine`'s `loadout`. *Kept, with the reason*: the retake
machinery is reached whenever a pending order's steps are gone from the undo (a fight clears it),
so `cancel()` needs it; `columns` is the battle's formation width, read by every fight; the
multi-hex footprint and the static unit stay in the engine for later by design (`unit.gd`); the
variable attack range is a unit's own; the river narrows' generality lays one narrow by design;
the tests-only campaign verbs are systems the rules mark as not built; `_landable`'s `blocked`
and `_walk_search`'s `budget` are read.

- Dead generality (root 3): multi-hex footprints (`battle_map_view.gd:589, 597, 2839-2841, 2859-
  2865, 2900`, `unit.gd:165-167`), static units (`is_static()` guards at `battle_map_view.gd:1688,
  1972, 2844`, `map_3d.gd:2165, 2480`, `battle.gd:1072, 1109, 1734`, `battlefield.gd:264, 467`;
  `Unit.defense` has no caller, `defenses()` none), a variable attack range (`battle.gd:1222-1241`
  `attack_hex`, `threat_for`'s depth, `save.gd:327, 379`; `ENGAGE_RANGE` is 1 for everyone,
  `rules.md:2030-2031`), the retake machinery (`battle.gd:843-993`, about 120 lines, reached only
  through `cancel()`'s fallback for a form the 22 November rule rules out), `joins` (`battle.gd:1093,
  1304`, `battle_screen.gd:1607`, `battlefield.gd:852-860`), several river narrows
  (`battle_map.gd:491-518`), the save's back-compat readers no version reaches (`save.gd:185-195,
  288, 290, 380, 463-468` and their comments at 365, 385, 403, 983, 990), `_report_from`'s "tier"
  and "squad" (`save.gd:1029`).
- Never called: `battle_map_view.gd:2483-2489` `_highlight`/`set_highlight` (the screen calls it to
  no effect at `battle_screen.gd:1652, 1702, 1729, 1758`; `_contact_effect`'s `lit` is always
  true so its 0.35 branch and `_at_base` are dead), `:1463` `RIFT_ON_BEAT` false, `:1971-1972`
  `_intent_edged` and `RIFTGATE_INTENT_EDGE` (a retired look of 30 September, read with
  `OS.get_environment` on every draw); `map_3d.gd:38-45` `TERRAIN`, `:1308, 1364-1376, 1395-1418`
  the mark edges and `mark_line.gdshader` (no caller sets edges; `_edges()` at
  `battle_map_view.gd:1917` has none), `:2347, 2380, 2397` `_cache_hex`, `:329-347` `by_uv`;
  `battle_screen.gd:782` `before`, `:1189-1192` `_play_plan`'s `pack_moves`, `:1528` `inspect`,
  `:38, 43` `LOG_H`/`LOG_LINES`, `:1006` `cache_lines`'s field; `battle.gd:37, 186` `Battle.rng`
  (seeded, never drawn, saved and asserted on), `:66` `last_carry`, `:1582` `tallied`;
  `battlefield.gd:349-353` `nearest_free`, `:277-282` `defenses`, `:296-297` `passes()` always
  true since 10 November (so `can_pass` is `_ground_fits` and the occupant tests at 321, 575-577
  are dead), the parameters `blocked`, `budget`, `_blocked` (`:433, 770, 568`);
  `battle_map.gd:1597-1598` `terrain_at` (and `terrain_of` returns a different off-map default),
  `:1801-1802` `dry_crossing`, `:1274` `row < mouth_rows()`; `campaign.gd:248` `add_machine`'s
  `loadout`.
- Only tests call: `battle.gd:1273-1278` `cancel_order`, `:1692` `ground_terrain` from outside;
  `battlefield.gd` `in_ring`, `is_free`, `rating_dealt`, `band_columns`, `soonest_columns`,
  `machine_adjacent`, `battle_map.gd` `mouth_rows`; the campaign's `tokens`, `offers`,
  `anathema`, `sponsorship` (saved at `save.gd:933-942`; `rules.md:2296, 2346` mark the systems
  not built), `forfeit_finale`, `turns_to_fall`, `rush`, `repair_capital`, `fit`, `strip`, and
  the save's campaign and profile (no screen drives the campaign: the runner and the tests do).
  Unused parameters: `battle_map_view.gd:2027` `_phase`, `:2157` `_w`; `save.gd:95` saves
  `columns` nothing writes.

## Text and records

*Built 2 December*: the battle screens' own words are templates (hud.*, a kind of their own on the
Text tab, "Battle screen words", 71 slots), the shape names shape.* (`BattleMap.shape_name`), and
the log says a hex by its column and row (log.hex) where it printed the axial pair raw. Each text
stands as it was written, a draft for Ryan. Left as not shown text: `loot_text`'s joined list (a
separator, not a word), the upgrade refusals (the runner's and the tests' messages, no screen drives
the campaign), a unit's initial where no picture is drawn (its name's first letter), and the
buttons and headings (screen furniture, as the Text tab says). The records' stale lines below are a
reading pass of their own.

- Shown strings built in code (root 4): `battle_map_view.gd:671` BLOCKED, `:715` NO ROOM, `:726`
  CAUGHT, `:1863` BOSS (templates.json has `map.boss`, unused here), `:879-880, 896-897` the
  readout frame's "SEC %02d // %s // RECON" and "CARE // PROJECTOR LINE" with
  `BattleMap.KINDS[kind]["name"]` (RIVER CROSSING, RIVER DELTA, BADLANDS, OPEN STEPPE, RUINED
  CITY, GORGE: shown names in `battle_map.gd:66-73`, no slot), the initials fallbacks (`:1861,
  1894, 2374, 2401, 2866`); `battle_screen.gd:560` the empty log's line, `:1121-1126` the cache
  codex, `:1140-1142` the codex subtitle (BOSS // SEALED, MOVE %d, // WINGED, beside the
  templates `pack_lines` uses), `:1275` ROUND %d, `:1385` HUNTED and "%s TURNS ON %s", `:1401`
  CAUGHT and "%d MACHINE%s HUNTED DOWN // %d FIGHT%s FIRST", `:1591` "%d machines can still move
  or fight. End the turn anyway?", `:1667` ALL UNITS and "%d UNIT%s COMMITTED // ENGAGING", `:1692`
  BACK TO THE FIELD, `:1814, 1825, 1830` the Fracture and Rupture bands, `:1855-1863` the three
  outcome titles and bodies, `:888` a hunt caveat falling back to its raw id; `orders_board.gd:113-
  119, 133-157, 195-213` the board's whole vocabulary; `top_bar.gd:74, 86, 104, 109`;
  `boss_reveal.gd:246, 285`; `battle.gd:1584-1590` `loot_text`'s joined list; `battlefield.gd:919,
  926, 963, 966` a raw axial `Vector2i` as the log's "at"; `campaign.gd:838-845` and
  `content_db.gd:364-370` the upgrade refusals. `tools/hangar_text.py:132` lists the boss's escort
  line, gone since 1 December. `battle_screen.gd:1004` parses a template by its first ": " to
  bold the label, a contract the templates do not state.
- Records out of step: `rules.md:1958` four pips (Question 2); `rules.md:2247-2248` the shell
  cracking stretch by stretch is implemented only as a picture in the view
  (`battle_map_view.gd:1531-1562`) from a Fracture count, the engine's shell whole or gone
  (`battlefield.gd:341-346`); the "long wall brief 3.x" citations (about thirty in `battle.gd`,
  `battlefield.gd:8`, `battle_bot.gd:5, 51, 279`, `map_3d.gd:2043`) point to a file in git; the
  headers of `battle.gd:8-23, 190-192`, `battlefield.gd:4-21` and `battle_map_view.gd:4-12`
  describe the retired opening, the pusher's strike, multi-hex units, the hunter's ring and "a
  view that owns no game logic"; `campaign.gd:3-4, 16, 35-38` describe tokens and a shop in
  battles that are turns; `battle_map.gd:1206-1207` says shores before `_clear_ends` where the
  code runs them after; the orphan and doubled docblocks at `battle_map_view.gd:430-438, 1805-
  1811, 1879-1883, 1898-1902, 2080-2087`, `map_3d.gd:989-992, 1054-1059, 1952-1955, 2432-2436`,
  `save.gd:111-112`; `battle.gd:20` names `take_plan()` for EXECUTE, which runs `execute()`;
  `unit.gd:99` keeps the threat rating in a field called `squad`.

## Order of work, proposed

1. **The two bugs play reaches and the bot's one** (Bugs 1 to 3), each with a test that fails
   first: the engage lighting through `can_target`, the pack's segments and the board's total on
   Question 1, `attack()` folding the plan's rule so the bot plays what the player may. The
   campaign runner's read moves where the bot fought after a move (named, 40 runs before and
   after).
2. **Ryan's questions**, then what his answers build: the board's count, the threat chip's rules
   line, the lock's moment, the refused order's reason, the tear row and the tear's fallback, a
   cache's ground, the wipe's tide, the capital's warning, the sealless boss, the seat.
3. **Structure 1 and 2**: every rule the screens compute asked of the engine as one query, and a
   cache carrying its kind; the screen's own state down to one variable each (Structure 6, Bugs
   4 and 5 with it).
4. **Structure 3, 4, 5, 7**: one row, one distance, one walk; one geometry in the 3D map; queries
   that only ask; the boss's fight as one flag. No behaviour change, the suite green after each.
5. **Structure 8 and 9**: the quick campaign reading the campaign's functions; the campaign's
   spellings; the latent bugs of 14 as their answers fall out (the tier clamped in `tier()`).
6. **Unused and Text**: the dead generality cut after each is read (the carry stays while the
   Swallowtail is planned), the never-called list cut, the tests-only list weighed; the shown
   strings to templates with slots on the Text tab, the KINDS names to content, the records'
   stale lines rewritten in place.
