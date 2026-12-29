# Status

How things stand and the order of work, as left; the history is git's (the long form to 2
December: `git show da09387:docs/status.md`; before the trim of 4 December, `git show
3ecc22cd:docs/status.md`). The rules are `docs/rules.md`; the why, and the questions only Ryan can
settle (section 12), the bible (`docs/design-bible.html`, its first row first); the tasks
`docs/todo.md`; every run a decision cites `docs/measurements.md`; the layout, every document's job
and every command `README.md`. A stale line is replaced, never appended to.

## Start here

- Read `CLAUDE.md`, `docs/rules.md`, the bible's first row, this file and `docs/todo.md`. If a
  chat and a file disagree, the chat is newer.
- **The reboot is the rule of the shield and of heat, and no session skips it** (Ryan, 13
  November; his words in `CLAUDE.md`, whole in git: `git show 0031c913:docs/briefs/refit_pass.md`,
  section 22): the rules' The reboot and the bible's reboot row, read before any work on a
  machine, a component, a module or a foe. No chassis regenerates or cools (the validator refuses
  both keys), so what a machine has of either, a passive, a module, a status or a component grants.
- `docs/vocabulary.md` is the vocabulary as it runs. The briefs and the older proposals predate
  parts of it, and `docs/briefs/README.md` says how to read their words.
- **The sizing numbers have one owner** (Ryan, 17 November: "When it comes to the sizing numbers,
  you have authority over the other session"): the foes' line (`docs/briefs/foes_line.md`) sizes
  the foes' blows and hit points and the machines' shield, hull and heat against the reboot. A
  session on another line builds a kit at placeholder numbers and moves no balance number.
- **The battle's enemy side is the graded tide, its direction locked** (Ryan, 25 November: "our
  direction here is locked"; the rules' The battlefield, the brief's section 11): packs rated one
  to three and scaled, never split, strength falling toward the wall's ends and pace rising, every
  mouth sending several at once, the field full from the first turn, each number a dial. Only the
  Meadow has packs written for it; the other domains play it on their patrols and formations, the
  harder for it. A domain's packs go to him as a table first ("I would mark a table"), so no
  session writes a pack's, a leader's or a boss's numbers into content ahead of his marks.
- Sessions run in parallel: `git status` first, stage by path, diff a shared file before staging
  it, never a bare `git add -A`, never kill a bare `godot --path .`; one folder a branch
  (`CLAUDE.md`). A branch takes main as it lands; main, holding all this file describes, takes a
  branch as a fast-forward on Ryan's word. Every GitHub branch but the lines' working branches is
  merged and to delete (`git push origin --delete`, then `git fetch --prune`; not from the cloud).
- The desk machine is a Windows PC (`C:\Users\jam82\Desktop\Code\riftgate`; the README's Running
  section), drawing with the phone's renderer (gl_compatibility). The Mac is out of reach (the
  to-do's Art line): of the foeforge renders only the Augur's are kept, the rest `git show fb45141`.
- Godot: 4.8 stable (published 10 December) since 21 December in the cloud hook, the suite green
  on it and the battle drawn alike; the desk and the phone's templates are still 4.8-beta4 until
  Ryan moves them (the to-do's line), and the project opens in either. Release notes are
  godotengine.org's (blocked from a cloud container's shell: read the godot-website repository's
  article sources on GitHub, or the site through a session's page fetch). The next check for a
  newer build is due 4 January; date this line again after each.
- Tests: 2051 tests, 467,856 checks, green on 4.8 stable (29 December, nothing in the staging
  ground's places going through anything else, with main merged). Read the checks' count, never the
  exit code alone (the runner fails a run whose tests never ran); the one SCRIPT ERROR in every log
  is the runner's own test, raised on purpose. About four minutes in a cloud session (at times past
  400 seconds), ten and a half on the desk.
- A cloud session's setup is the README's Running section. Its hook imports only a checkout with
  no `.godot`: a suite failing on an undeclared class name, or on a function a script plainly
  declares, wants `--import` first. A model build rewrites `tools/lowforge/tiles/` too; restore it.
- Saves: the battle's version is 54, the run's 47 and the Gauntlet's 27 (`sim/save.gd`). A save
  from an older version is set aside, so a change to what a save holds moves its version.

## How things stand

What is built runs as `docs/rules.md` states it (its known gaps at the end). Every number in
content is a placeholder. Most of what was built for Ryan's eye is a first cut with a judge or
play line in the to-do's Ryan list.

- **The skirmish.** Every die rolls, the foes pick and show their moves, the player spends, locks
  and rerolls (two a round), then the foes act; a die dragged onto REBOOT is the one way in (what
  the die deals is `CLAUDE.md`'s Kit words). A status is a Buff or a Debuff; an Ability is a unit's
  own mechanic on a chip no Purge touches. Every weapon is one shape; Every Foe and Every Ally are
  targeting modes, never keywords. One path for each question: an entry's reading in a fight is
  `entry_in_use`, every mark the team lays goes through `Skirmish._lay` (the Ward asked there
  alone), every act of a Sprite's on a Frame through `Skirmish.turned_by`, and the die, the bot and
  the hit share one calculation (`hit_number`, `hit_taken`; `tests/test_pipeline.gd`,
  `tests/test_lays.gd`). The commander's powers ride every fight since 3 December (Ryan: "I'd
  rather have this in play. Go with two slots"): two, chosen in the campaign's hangar and on the
  main menu for a quick battle, an instant skirmish or a Gauntlet, each on a cooldown in rounds and up again as each fight opens, the sixteen in content drafts on placeholder
  cooldowns and values, his rulings of 4 December the bible's section 8's. The greedy and the
  planner spend them since 7 December (his "You can start it"); the balance runner reads them in a
  column beside the bare cells (`--powers`), the foes sized against the squad alone, and every
  other runner brings none. The rules' The skirmish and The commander's powers; the bible's
  sections 5 and 8.
- **The foes.** A move is a short list of steps (`also`) and so is a fall (`on_death`). An attack
  at one machine picks as the round opens, never overkills, may carry an `aim`, and never moves by
  itself; an Exposed machine (the foes' mark, tier two and up) comes first. `Foe.intends()` is the
  read of "does it show a move", never `target != null`. A move lands the round it is announced,
  but a climb (Aloft one turn, the hit the next) and a Countdown run at Round Start. Phased is by
  source: only what is Phased reaches what is Phased. Content: four domains, 138 compositions (19
  the Meadow's packs for the tide) as grids in `content/factions.json`, each a pusher's, a
  flanker's or a hunter's with a threat rating (a patrol 1, a heavy patrol 2, a formation 3, an
  elite and a boss 4) that is also its menace; 132 foes (22 elites, 8 heroes and their 8 promoted
  forms), thirteen bosses, two moves planned (the Warrior's Cover, the Martial Artist's Counter).
  The rules' Foes; the bible's rows on the foes' rule set, targeting, Exposed and Phased.
- **The machines.** Five makers and 29 chassis, 28 dealt (twelve at tier one, eleven at two, five
  at three), the Swallowtail back in design (`"status": "planned"`). 91 components, 10 of them
  planned drafts nothing deals (the slottable shields and vents, and the Backdraft Charge, the
  Suppression Battery and the Null Field Emitter back in design on Ryan's word); 20 modules, 4
  planned. The stock dice, the basics, the move and the tiers, each with its lift and its branch's
  pick, are the rules' Machines (the bible's locked and tiers rows); `tier_lift`'s numbers are
  placeholders the foes' line sizes, and the upgrade is bought on a Frame's page in the bay and
  free in the Gauntlet. Fifteen carry `branches`; `RIFTGATE_TEAM` fields picks in a
  standalone fight, a Frame's kit in the main menu a build. A kit is its bible row's and the rules'; his
  play of every one built passed on 2 December. Newest: the White Rhino's control kit (14 December,
  on his direction that day after his play of 11 December: its Drone attaching as each round starts
  to the Sprite that deals the most, Enforced, the Magnetic Inversion Field, its armour a tier; its
  branches, Peacekeeper and Warden, on his steps of 16 December), the Giant Sloth (tier three), the
  Clydesdale's redesign (2 December), the Wild Boar's kit (3 December) and the Puffin's rework with
  its Heatsink and Afterburner (7 December). The Cassowary's second redesign landed 18 December on his
  texts (the bible's row): Spun Up its one store, a stack every roll, the weapon committed at six
  doubling its base before modifiers; its die stepping but on a Rapid or Instant roll, which lands at
  random; the Negentropy Spinner Rapid and Cleanse; Quickdraw and Deadeye anew, a kill the target's
  alone. Unread in play and unmeasured.
  The Musk Ox and the gunship are unfinished by his own notes. Four tier ones a maker (4-4-2) is
  his lean (the briefs README's Ten a maker): Minerva's and Wainwright & Sutler's four are in
  content, the funnel-web down and the Cottonmouth up since 12 December. The designs still to come
  are briefs (`docs/briefs/README.md`). The basics are twelve since 16 December, his list of 9
  to 15 December, three a maker, and every tier-one stock die is dealt from them on his pass of the
  table (the bible's kit row; the proposal in git, `git show a07af354:docs/basics_proposal.md`); the
  Wild Boar's Penetrate 2 adds to a gun's own. Unread in play: the Slugthrower's 5-5-2 and the
  deal itself. One proposal waits on him: the tier-one bench on his frame of the tiers of 14
  December (`docs/tier_one_bench_proposal.md`).
- **The numbers.** Tier one alone is tuned (Ryan, 11 November), on the baseline: the second
  battle, four tier ones against a tier-one rift, a fight read at its rating. The hull budget is a
  formation's fight a twentieth of a squad's hull, a flanker's a thirtieth, a hunter's a tenth, an
  elite's a quarter and the boss what is left, every domain on it (the brief's section 5). The
  elites and the bosses are sized for a squad without the Barrier basic, which stays on the
  starting dice (his words in the brief). A leader wants a read at sixty fights or more; a rating's
  size at each Convergence is his (sections 4 and 8). The battle whole is the open question
  (section 11): at their ratings a second battle's fights come to three fifths to nine tenths of a
  squad's hull, and a fight met a machine short costs four to six times its price. Tiers two and
  three are unsized, their foes sized against a shield that refilled; the first battle (the
  Meadow's, fought by a trio) is built, its sizing his. The runners' what-ifs are the README's
  Switches; `docs/balance.md` is the matrix of 27 October, older than every rule since. The
  bible's scale row and section 12.
- **The battle and its map.** A battle is the defence of a long wall on a field 20 by 12, the rift
  opposite and the siege under way as it opens: packs push for the band of the wall their rating
  sends them to or hunt one machine, the tide comes on Rift Pressure's beat from the rift and every
  open tear, the Rupture meter's Fractures call the elites and the Rupture unseals the boss, and a
  pip of threat rating strikes the wall for five. The input is waypoints, walked as one move. A
  machine on a cache claims it, a lost machine's wreck holds its hex, and the rift's shell walls
  the seven hexes beside it until the Rupture bursts it. Six map shapes by the seed. The rules' The
  battlefield (Laying a move and The button among it); the bible's section 4.
  What the battlefield is, a display or a view of the place, is open and on trial (21 December,
  `docs/battlefield_view_proposal.md`): a debug build's MAP LOOK draws it as the briefing table's
  projection, for his read on the phone; the game's own look is unchanged. Found beside it and
  not fixed: the ground's tops are wound as back faces, so the sun and every shadow miss the
  ground (the proposal's last section).
  The shell's look is on trial beside it (22 December, `docs/shell_looks_proposal.md`): a debug
  build's TRIALS, BARRIER stands one of five looks in the wall's place (pylons, bramble, dome,
  ground, storm; `game/battle/shell_looks.gd`) and BARRIER DEMO runs it through its Fractures and
  its Rupture; the wall is the game's until his pick, and stands whole beside a gorge (it stood
  on the wrong edges there, the broken shield he kept seeing). The dome was redrawn on 25 December
  as a field of pixels that tears apart as it curves over and ends short of the rift, on his words
  (the proposal has them, and what the session chose where they left it open).
- **The campaign.** Its rules run in `sim/campaign.gd` and its screens show them between its
  battles (`game/campaign/`, the main menu's CAMPAIGN), in three places built in code on Ryan's
  direction of 12 December and his notes of the 13th ("I love the art direction. It's exactly
  what I envisioned. The UI flow needs work but the direction is solid"; the bible's section 1,
  the places row): the staging ground behind the menu, the time between operations in one of
  four settings, each a permanent installation inside its city with the city built to its
  edge past a compound wall of its own and everything in it of the Frames' own future (his reads
  of 15 and 16 December, the same row: the capital's yard, a rail head, a range at the city's
  edge under the city's towering wall, where the Frames fire down their lanes at holograms, and the air station, the flyers' place, where the roster's
  flyers take their turns in the air and CARE's other squadrons fly beside them), a faint scar
  on its sky now and then and never a rift, its hour (on a small clock over the menu's tiles),
  bustle and view changing with each step of the Convergence, busy at the least (his 14 December: the rail head's roof busy at night "is the
  minimum level of activity I want in all scenes") and the person's lens on a work stand's deck
  to see the work spread out: the run's own Frames stood down on sites of
  their own at sizes scaled up by class, the crew's work built about each, one Frame at a time
  taxiing out and back with its way closed and its kit standing clear of where it turns, the
  next one called another than the last, nothing in sight going through anything else or through
  what is built (25 December, the same row: the traffic giving way by footprint, the crew round
  what drives, what stands and each other), the crew coming and going before a person's lens as
  the place is busy, a flyer on a cradle trailer or up on a test flight
  (his second notes of the 13th, the same row), every view holding the first site's Frame
  whole; the briefing room,
  mission select on a projection table seen close with the five cities on it, officers moving
  about it, a plate a city and the chosen front's sheet under it; and the bay, the hangar as a
  mechlab, one Frame on the pad built again as each piece is fitted. The draft and a win's
  choices are taken in the bay, a battle's report and the run's end stand over the staging
  ground, the battle screen is hosted over them and the run saves after every change. The
  Convergence is the player's clock, counting down to the finale on a band over the menu and
  mission select that opens its own sheet, and no shown word says "turn" (the bible's section 3,
  the clock row). A rift deals its battle's seed, its boss and its maker's offer as it opens, so
  a front's sheet names the ground, the boss, the domain's road to its final and what a win
  brings; every win brings the maker's offer, and the economy is item 9's below (one purse of
  salvage, the shop, basics built); modules fit, and the commander's two powers are chosen at
  the briefing from every power the engine runs. The staging ground is a seventh cut
  and the table and the bay a second, each to be judged running (`RIFTGATE_YARD_DEBUG=1`,
  `RIFTGATE_YARD_SCENE`, `RIFTGATE_TABLE_DEBUG=1`; `tools/yard_clip.gd` makes a clip of the
  ground alone at the scene's own pace); the bay still stands its Frame up, playing its own
  acts, at the bay's own smaller sizes (the to-do's call); a busy scene seen from the air draws
  about what the battle's whole map does, three fifths of it the crew, and its frame rate on
  the phone has one reading, 60 on the counter in his screenshot of 22 December (the
  measurements' entries of 13 and 24 December, the first with the remedy not built);
  his take on the flow (14 December) is built and unread (`docs/campaign_flow_proposal.md`
  says what stands in for the table's zoom and the hangar floor), and the screens' words are drafts. Not built:
  a domain's theme for its drops (a content session's: the to-do) and the powers'
  unlocks (every power open until he decides them). The bible's section 12 holds what unlocks a
  power and whether which domain to chase is a plan or the moment's call. The
  first battle is built as he decided it (the rules' The first battle). The runner's plain player,
  fighting alone by the map's defence rule (`--muster` gathers each pack its rating's count), loses
  it in every run as tier one is sized (`docs/campaign_run.md`), so the won branch is the tests';
  with every fight on the budget it wins a quarter of second battles at best, a machine short.
  What a battle should leave a squad with is his, by his play of a second battle.
  The roster, the stores, the fitting and the tiers are one file for both modes
  (`sim/garage.gd`); the code audit of 25 December is `docs/campaign_audit.md`.
- **The screens.** The main menu (`godot --path .`, 19 December, on Ryan's "cleaning up the
  harness into an actual main menu") is the game's title: CAMPAIGN, GAUNTLET (the quick campaign,
  renamed, its code too: `sim/gauntlet.gd`, `game/gauntlet/`, still an experiment on his word of 20
  December), QUICK BATTLE (a battle as a run deals it) and INSTANT SKIRMISH (one fight), each a
  page with its controls and CONTINUE where a save stands, then CODEX (every Frame and Sprite, for
  now) and SETTINGS; the squad, a Frame's kit and the commander's powers are picked on the pages
  that field them. Its pages and the campaign's are laid out for a phone and a thumb since 22
  December (his "they aren't laid out with mobile in mind"; the bible's section 6, the menus'
  row; `game/ui/menu_screen.gd` the base both stand on): BACK and the next thing to do at the
  foot of the glass, tiles in a grid with the chosen one said under them, popups for what is read
  once, nothing scrolling sideways. It is a first pass for him to tweak, tested and drawn at a
  16:9 glass and at his phone's and seen on no phone; the settings pages and the Gauntlet's own
  screens are laid out as they were. A mode, a
  campaign's battle and the return from it, and a Gauntlet's fight open under the loading cover
  (`LoadingScreen`), which lifts once the screen has drawn. The phone's own back is Escape
  (`MainMenu._phone_back`): BACK in a run's places and the pause menu's pages, and it
  opens the pause menu anywhere else in a mode (Ryan, 22 December: "should open the menu, not
  quit"); the app shuts on it from the bare title alone. The skirmish screen, the battle
  screen, the pause menu and its settings are built, and the campaign's screens in their three
  places (The campaign, above).
  In a fight a foe stands
  stacked (2 December): its chips over a gauge across its place, its drawing, its intent's dark
  plate under its feet at its own size, the padding inside two side by side narrowed where they would
  touch (12 December, `_fit_plates`), its lines running to its targets (`ChipLayer`). The rows fit every glass
  from 16:9 up (`_lay_rows`, the bible's rows row): the foes take their stacks' room from the top,
  and on a short glass the gaps round the console give way first, then a foe's second row of chips;
  a foe's drawing keeps its size on every glass but the dense 16:9 (1440 by
  2560), a size down there on his word (7 December). The console's glass is padded and stands clear
  of the front rank, and the floor under it, like Bottom's gap over the machines, keeps the room of
  two rows of the Frames' numbers over the tallest Frame, the Nemesis since the Ammit was brought
  down to it (6 December, his notes on the merge's layout; 11 December, his "make sure you're using
  the tallest possible frame when sizing": a live test holds every runnable chassis under the band). A status chip is a square tile with its number at its corner; a die is spent by dragging a crosshair from it
  (`AimLayer`), a hold shows it whole as the fight has it (its live numbers, a corrupted entry's
  stacks, a jammed one dark), its tether leaving from under the die (5 December), a die glows while a
  condition on its entry is met, in the tray, over a Sprite and in its whole view, and a condition's
  reminder chip has left the die for the readout (16 December, his "it should pulse or glow":
  `Skirmish.condition_met`, the bible's glow row; a first cut for his eye, `RIFTGATE_GLOW_DEBUG=1`), and a double-tap locks, the one tap
  that waits (5 December: every other hold opens a codex, keeping the readout under it, and every
  other tap lands at once). The
  console is one pane of dark glass: the two power slots at the row's ends with Reroll between,
  each aimed by a drag as a die is, Recalibrate by a tap, LOG beside MENU in the header with the
  round and the fight's clock (3 and 4 December, first cuts for his eye: the bible's controls and
  powers' rows, the to-do's line on playing them), and the intent eye at the bottom row's end, past
  a narrowed UNDO and slanted as the row's buttons are (11 December, his "we'll put it in the bottom
  row like you said" and "Same shape as the others"), 66 wide with the row's gaps at 12 (12 December). On the map a fight a machine may engage wears its own red (`Palette.ENGAGE`) and the
  crossed-swords badge (`Hud.engage_badge`); a pack's threat is bare chevrons pointing down over
  its picture's top right, one a machine it is intended for (an elite's one larger, a gem in its
  notch, the chevrons centred on that corner at every zoom), and the warning sits on the picture
  of a pack striking from where it stands; a hold on a pack or the boss opens its formation
  (`FormationBox`, a massive foe taking both slots of its column), on a machine or a cache its codex.
  The readout under the map carries a picture at its right (a machine's model as a still, no model
  turning on the map, its hex a still of the map's own pixels with a cache's model or token, or a
  pack's formation), a pack's lines in his layout; the machines stand on the
  map by class (`Map3D.SIZE_FIT`), the boss's picture smaller (`BattleMapView.BOSS_SPRITE_H`).
  The round shows the wall's strikes, a glide in on each striker as the gate's gauge falls, and a
  team wipe as one strike on the gate. The battle screen audit's work (`git show
  78a42b5:docs/battle_screen_audit.md`; leftovers the to-do's Engine line) is built, and his
  notes of 4 December on the map; first cuts for his eye, the to-do's judge line. A debug build's
  settings hold MAP LOOK and TRIALS; the COLOURS page and EVERY LINE went on 22 December (Ryan: "remove the every line setting. And the colours setting").
  Since 4 December a chip, a die's mark and a term in text wear one colour a role
  (`UnitView.chip_role`, `Terms.group_colour`, Palette's `ROLE_` colours): a buff, a debuff, an
  Ability (the ink's white, an edged pointy-top hexagon), a foe's intent (`#7f3ae6`, one colour on
  its plate, words and lines, each line leaving from under its plate) and Death, the skull, in the
  pure red; heat `#ff6000`, the debuff `#ff2000`, the engage marks `#ff4000`. A foe's HP is the
  hull's colour, and the intent lines draw under the console and the machines. Overheated is one
  chip with the burn it forecasts, and what the round lands joins the chip it lands on
  (`join_coming`, `SkirmishScreen._chipless`). Since 5 December a chip's mark is our own SVG
  (`art/glyphs/`, built by `tools/marks.py`, the folder's README), rasterised smooth and tinted
  (`Glyphs.draw`); the die's grammar and the HUD buttons stay lines. The marks passed on 6
  December after ten rounds ("Let's ship them"); SMOOTH on TRIALS (`Hud.smooth_2d`) shows the
  window's 2D under MSAA 4x. A unit's readout on a tap (his notes of 9 December): each gauge
  with the round's change (a pulsing overlay, the change bracketed after its numbers), armour
  only above nothing and there its total with the codex's number and the fight's sources by
  mark (`EntryReadout.chain_parts`), no attack on a Sprite and no copy of its intent chip, and
  no kind word before a chip's name, each line framed as its chip; the White Rhino's Drone docked a
  chip by its passive's name (an Ability), out its Sprite's Enforced, and a chassis's passive no chip.
  His answers of 9 and 10 December are built: a Sprite's plate reads one strike's blow as it leaves
  it, its hits past one a strikes mark after it, and what its blows take off a Frame's shield and
  hull stands on a plate over that Frame's gauges all the player's turn, at its line's end, line
  drawn or not, left to right as the Sprites stand, a row of up to four and past four a row a rank
  (his "two rows of 4"), laid again once the machines frame their models (a fight set up out of
  the tree had laid them over the whole frame); the die reads its strike's blow with the mark, and held over a Sprite what
  the spend takes off it (Shocked and Barrier in), the mark dropped; the readouts read per hit,
  {blow} ({base} + {modifiers}), their hits a line of their own under it by their mark ("2
  hits", 19 December: the die's, then a Sprite's in its plate's colour); every change a held die makes to a plate pulses, and a line whose
  number it changes shows unasked, pulsing, and a weapon or a debuff held over a Sprite shows all
  its lines (19 December, his "I want to see all its intent lines"); every card says what its move lays and how
  much (19 December, his "Yes, fix the cards that miss their marks": a doom by its own mark, a drain by REROLL's
  at -1, a move with no blow at every Frame by the Every Frame mark), and such a move draws a line to
  each Frame it reaches with no number, so its intent shows on each for the Ambush and the Shroud (20 December, his "it
  should draw to everything, just like an attack all does"); a gauge shows a gain the held die brings that the
  round takes back as both, hatched to the spend's height with the round's loss pulsing down from it (20 December,
  his "The Storm petrel doesn't preview the shield it gains by heating"); the target closes the Sprite's readout; the hangar's
  attack cell gone, each move's cell its factor until the moves carry numbers (the to-do); and a
  die chip wears the colour of what put it there, each rule a mark of its own, the star gone
  (`Face.keyword_from`, `Face.rule_from`, `DieFaceView.RULE_MARKS`), a rule naming a status in
  that status's colour and mark (17 December: Pinned and Sapped red, the Tap's hold Essence
  Flare's), no vent chip beside a reboot, a cooling piece's foot a live blue number, the heat its
  use would take off now (`Face.cools_now`, `Palette.COOL`: the Knuckles' and the Death Ray's), the
  Booster's gear holding its act again while an ally's turn is for sale and its reroll over itself
  or while none is, glowing over the ally it buys, its readout's reroll said for itself alone, the
  Cassowary's box its next step and the reroll's mark while a Rapid or Instant entry of its is held
  over a target (`DieFaceView.next_random`),
  and Spun Up's mark a revolver's cylinder, solid, its spin an arrow (his words). A rule is a
  piece's gameplay text, never its codex (17 December: the Knuckles' Instant during Rage is
  `Face.during` now). The strikes mark and the
  fourteen rule marks are drafts for his eye (the bible's section 12). His other notes of 9 December are built as first
  cuts, each with a switch (the to-do's judge line): the overheat breaking the shield as the heat
  first passes the maximum (the rules' Heat), the Macaque's offhand in its weapons' passive box
  with its numbers (`Skirmish.rider_numbers`), a new round played on the fight's header
  (`RoundCue`), the battle's gauges flashing at every move, a fight's summary over its outcome
  (`FightSummary`, read from `Battle.fight_pay`) and the rift's gauge on the round's overlay
  (`RoundRift`); then a stunned foe's lost action played at its place in the foes' turn
  (`Skirmish.turn_skips`, `UnitView.stall`), a move with no blow wearing the mark of what it lays
  (the Half-Gel's Engulf, its Ablate 1 on the mark) and the Changeover's roll never landing back on
  it (the rules' The folded die). The sequencing (20 December, his "Things all happen
  simultaneously"; his go on the 21st) is in three parts: the turn's end is built, a step a beat
  Frame by Frame before the foes act and a Sprite's own ticks a beat each after its move
  (`Skirmish.turn_end`, `Skirmish.turn_ticks`; the rules' The round and The enemy's turn); a spend's
  own steps are built, its price before it fires and its heat and what the heat stands up after its
  hits (`Skirmish.spend_steps`; the rules' Spending), neither lighting its Frame (21 December, his
  "You don't need those highlight boxes. It's distracting"); and the battlefield's enemy turn shows what it
  did a thing at a time after ROUND N and the walks: each strike, each mouth's sends with the rift's
  first, each new tear, each hunt and each catch, the map on each in turn at ENEMY PACE, the gauges
  and the board held until then (`Battle.last_turn`'s sends and tears, `BattleMapView.play_turn`;
  the rules' The round is shown).
- **The text.** Gameplay text follows `docs/text_standard.md` (45 rules, all settled), every kind
  written to it, drawn or not (a pass over all 2168 slots, 4 December), but the pieces whose rework
  waits (the Swallowtail's Carry and Muster, the Musk Ox's Ammo, the commander's planned entries);
  the Text tab's lints flag only those, the trigger tips' engine ids, two long reference tips and a
  planned city ability's name. Every word the game composes from a piece's numbers is a template
  (`content/templates.json` through `sim/templates.gd`) or the vocabulary's (`Effects.status_name`,
  `Face.reach_word`), the battle log, the map's readout and the HUD's own words (hud.*, in their own
  voice outside the standard) among them. The in-game keywords list holds the shared words alone
  (the vocabulary's `glossary` says why one is left out). The ledger holds four texts he passed and
  none he wrote, so every other shown text is a session's draft; he judges the text in play and
  raises what he finds (1 December: "it doesn't need to be a task").
- **The hangar page.** `tools/hangar.html` over `tools/hangar_data.py`'s files, a tab a kind:
  Chassis (every machine a card, its sheet with its codex, flavour and brief, and the Briefs list
  of the rest), Components, Modules and Foes on its pattern, the Text (every shown text by chunk,
  `tools/hangar_text.py` its one inventory, the Templates view beside the pieces that print each),
  and the models. His writing waits in the page's `text` collection and his notes on the briefs in
  `designs`: a session that touches either folds them in first.
- **Art and models.** Every machine's model is lowforge's with a rig sidecar; a hardpoint wears one
  of four silhouette classes (barrel, twin barrel, rack, dish), and a test holds each model's pins
  to its chassis's hardpoints. Every foe has art (a placeholder stamped "?" where no pick exists),
  and each boss a 48-pixel picture for the map. A lost machine goes down its own way (the bible's
  death row; `tools/death_floor.gd` reads each); his read has passed every death built but the
  Macaque's, which waits with its rework, and the spiders', whose feet slide out along their legs'
  lines since 4 December. Walkers plod, never rolling, save the Nemesis, which swaggers: the feet
  plant as it walks and square up as it stops (`MechRig._planting`, `_square_up`), each leaving and
  meeting the floor moving with it (lowforge's `PLANT_GLIDE`), and a run never steps slower than
  at full speed. Every upright walker stands on turning ankles (the Ammit's at the ball of its
  foot, on a joint of the foot's own under a hock that only hinges: `MechRig._foot_joint`), every
  walker but the Cassowary and the Macaque plans its footfalls for the corner and the turn on the
  spot to come, and the spiders' legs are radial (lowforge's `_radial`), a pad keeping the heading
  it landed with. A biped turning on the spot steps round a foot at a time, the Baboon and the
  Ammit stand up on two to do it, and the Macaque sets off out of its turn and into its dash eased
  and brakes over a time of its own (MovePath's `decel`, a sidecar's). His reads on the hangar
  have passed the Clydesdale, the Nemesis, the Baboon, the Polar Bear, the Cassowary, the spiders
  and the Ammit as they stand (the Ammit on "No, I think it's all good as is", 16 December, read by
  the session as passing it whole). The decisions are the bible's walker rows (the walk, its
  cadence in a turn, the turn on the spot) and its two move rows beside them; the walkers' rig
  proposal is retired into them (`git show d107be4:docs/walker_rig_proposal.md`), and the numbers
  still his to set are section 12's. A new walker is built by the README's recipe (A new walker)
  and read before he judges it: `tools/walk_floor.gd` reads how each walker's feet meet the floor
  over the hangar's Route, seated as the map and the page's Route seat it, and
  `tools/walk_port.js` holds the hangar's port to the rig on the same frames (all nine agree
  within arithmetic).
  The Macaque dashes low on its boosters' plumes, stepping into the dash and out of it (the bible's
  Macaque row): a gait may carry a takeoff, a landing and a turn
  (lowforge's `gait(takeoff=, landing=, turn=)`) and a pivot stance to turn on the spot in (`pivot=`: the Baboon's, its fists off the floor), planting its own feet (`MechRig._plants_feet`). A
  sidecar may name the parts a status its machine lays leaves from (`emitters`, `MechRig.emit`): the
  Echidna's spine beads flare as each needle goes in, the needle drawn on its Sprite a beat after
  the hit. A spend's Chain ping, needles and bolt land after its strikes and fire no shot. The
  README's debug switches show each running. The hangar's live view can be driven headless in a
  cloud session (three.js 0.128.0 from npm, the page served locally, Playwright aiming its camera;
  no script kept). Look tests are stills in `docs/looks/`, their choices in their briefs.
- **Audio.** Three pairs play (Hold The Line, Night Shift, The Far Bank; `Sound.PAIRS`): a battle
  picks one and loops it, the map half on the field and the battle half in a fight; Hold The Line
  plays its thirty-second round (`hold_sketches.ship`). Low Ground, The Crossing and Full Bore play
  nowhere until their pairs pass, in a music session of Ryan's; no domain has a boss theme. Every
  sound plays from a file the forge writes at its mix rate from its master WAV, whose import is
  skipped (the bible's row; the README's Sound). A fresh sample of the battle's effects for both
  sides waits on Ryan's ear (29 December, on his "I want to do an FX pass on battle sounds";
  `tools/soundforge/battle_sketches.py`, its page below): the Frames as hardware, the Sprites as a
  sixteen-bit console's chip, 48 sounds over 38 cues. The game plays none of it and the forge's
  `SHIP` holds none; the bible's sound row stands as it is until he picks.
- **The runners and tools.** `tools/balance.gd` plays the skirmish on `sim/policy.gd`'s ladder,
  `tools/campaign_run.gd` whole runs and `tools/battle_run.gd` one battle by squads;
  `tools/front_model.gd` plays the campaign's own engine with every battle won, the choice of
  front apart from the fights;
  `tools/anchor_read.gd` reads every fight of a tier at its rating on every squad of its pool, the
  measure the sizing stands on. The bot prices every step of a foe's move and fall by one table
  (`Policy.effect_cost`) and reads a purge ahead of a blow; a brace, a summon, a revival, a
  swallow, a purge and a merge it still counts as nothing. It prices each commander's power in the
  same terms (`Policy.power_worth`) and uses one worth half a reroll a round of its cooldown;
  `balance.gd --powers` plays its rungs again with a pair a seed and reads each power's lift. The
  small models apart from content are `tools/budget_model.py`, `basics_model.py`,
  `shapes_model.py`, `cooldown_model.py` and `tide_model.py`; `tools/behaviour_trace.gd` with
  `tools/trace_compare.py` proves a refactor changes no fight.
- **The phone.** A Pixel 9 on a debug build at MSAA 4X (the README's phone commands; `CLAUDE.md`
  says how to work his screenshots). The frame is the CPU's, about 17.2 ms against 60 Hz's 16.7,
  the map's draw pass 5 of it: the map holds 56 to 60 fps cool and 49 to 54 warm, and the phone
  reaches moderate heat in under half an hour; MSAA costs no frame rate and no memory. The map
  draws once a frame, rests unseen under a fight, makes each machine's portrait as a battle opens,
  keeps the packs' walks on a tap that moves nothing, and hands its 3D camera to the renderer at
  once; a model reads its rig sidecar once a game, kept read-only, and lowforge writes them
  compact (5 December: the Macaque's tap and codex). `tools/phone_watch.py` logs a run's memory, heat and frame rate over adb (`--perf` the
  debug build's frame log, split by screen); it reads the kernel's memory count, since `dumpsys
  meminfo` (`--meminfo`, for a leak hunt) makes the game collect its garbage at every read. Six
  frames of about 190 ms in two minutes of a fight are unexplained. The runs:
  `docs/measurements.md`, 3 and 4 December.
- **Designed and not built.** The promoted forms' one move more (`docs/heroes_proposal.md`); the
  bosses' escorts and stat blocks by tier and ramp (`docs/bosses_proposal.md`); the Fracture's
  prize and the economy's verbs (the bible's sections 8, 10 and 12).

## Next, in order

Each a session of its own; Ryan's play runs beside them (the to-do's Ryan list), and his calls on
the two audits of 25 December (`docs/mechanics_audit.md`, the finale's line first, and
`docs/campaign_audit.md`) are built as he makes them.

1. **The foes' line** (`docs/briefs/foes_line.md`). Every domain's kit and sizing stand at the
   baseline, the first battle is built and the bot prices a purge. From here, in this order:
   - His marks on the rest of `docs/domain_statuses_proposal.md`, then its rows built and read (a
     foe's Sapped rider for the Ghost line); his read of the formations that rally.
   - Every tier-one leader read again at sixty fights or more, then any leader moved into its band.
   - The graded tide (the brief's section 11 the order; the formation pass inside it): each value
     as it settles (the sends by the Convergence first) with its dial cut, his marks on the
     Meadow's table, the other domains a table at a time, then the leaders' and the bosses' blocks.
   - His play of a second battle, which says whether the budget's shares stand (section 11).
   - The basics reshaped, landed 16 December (the bible's kit row): a read of the twelve and the
     new stock dice over tier one's second battle (`sim/refit.gd`'s spec), with the bench, then his
     play.
   - The tier-one bench (`docs/tier_one_bench_proposal.md`, 14 December, on his frame of the
     tiers, redrafted 16 December on his word: each trade named by its kind of cost, the tier-one
     chassis's own piece beside a row, a cooldown on the two paints that add to every hit, six
     pairs): his marks on its page, where his three of 15 December stand settled (the Blast Door
     and the Shoring Jack cut, the Slugthrower's name and entry made the twelfth basic) and
     Claude's leans ride their cards, a piece's or a module's; then its survivors to the hangar as
     placeholders, content and a read. It supersedes the bench of 23 November (the brief's section
     6, in git), whose par, two heat a point past the Carbine, is the initial pass's price and not
     his ("That's not my ladder. That's the initial pass as set") and reads uneven on a die
     (`docs/measurements.md`, 14 December, the fifth entry).
   - The scorches on every machine above tier one, then the scaling from the baseline: the first
     battle down, its sizing his ("I'll handle that one"), tiers two and three up.
2. **The design sessions, from the briefs**: each decision a bible row, each brief retired once
   its decisions are rows and content. The locked pieces' footing first (the tier twos and the
   Baboon; the Skua's and the Kite's wait on Kestrel's tier one), then the Swallowtail, the built
   but unfinished (the Swift, the Musk Ox) and the gunship, the tier-one fronts (an Aphelion tier
   one, the White Rhino's numbers, the Giant Sloth's numbers), Claude's first rounds on his
   directions of 5 and 6 November, the rest as its session comes (the to-do's roster grouped to
   match).
3. **The refit pass's tail** (the to-do's refit line; its brief in git, `git show
   0031c913:docs/briefs/refit_pass.md`): his word on the first battle's block, his marks on the
   flanks' second patrols, the stock re-deal as a table in chat first, the component pass, what
   prices a round (parked on his word).
4. **The 200-seed matrix on the desk machine**, the first read of the roster as it stands, on the
   engine's own numbers since the skirmish audit (`git show e0dc187:docs/skirmish_audit.md`; its
   leftover the to-do's Engine line).
5. **The stock pass's tail**: Ryan's name pass; the Lammergeier's stock; the pricing pass's next
   reads (the bible's pricing row); the heat session (the to-do's heat line).
6. **The foes' fresh start and the pacing session**: Ryan's marks (the bible's section 12: the
   elites' numbers, the compositions' partition, the escorts, roles) and the ramp's numbers; then
   his play of the clocks on the phone.
7. **Balancing for real**, once the sizing, the stock pass and the formations are in: the
   runner's rows on the roster, prices and tier ladders, the heat report, and Ryan's play deciding
   feel.
8. **The screens**: the campaign's stand in their places (the staging ground's four settings,
   the briefing room's table, the bay) and a run plays end to end, the art direction his since
   13 December; next his tweaks to the menus' layout for a thumb (22 December, a first pass:
   The screens, above), and his read of the staging ground's seventh cut running (every setting made
   again on his reads of 15 and 16 December: inside its city behind its own compound wall, of the Frames' future,
   the air station for the flyers, no rift, no transport until one is designed) and
   the rounds of tweaks that follow. The flow is built on the proposal's leans
   (`docs/campaign_flow_proposal.md`, What is left), under the economy's engine (a basic built at a
   hardpoint, the inventory's SELL, PROCUREMENT the showroom as the shop since 20 December, the
   shelf stood in it and bought from it), his read of it running next; the showroom plays it
   straight (17 December, the bible's makers row), and a module has no blueprint (his call of 16
   December). A Frame's slot buys off the shelf on its page's bill (21 December).
   Engineering waits on its design session.
9. **The economy** (`docs/economy_pass.md`, its brief; decided 16 to 19 December): the engine's
   side is built (19 December) to the brief's shape and placeholders: one purse of salvage, the
   maker's performance bonus for a win (by the gate standing) and the paid repair of a city
   with no rift (both 21 December, in the damage fee's place), no blueprints and no token, basics built, the shelf with selling, elites' and
   bosses' drops, the capital by quarters, a lost battle a city fallen, the withdrawal from the
   battle's menu, and the runner's spending policy (`docs/campaign_run.md`, which reads none of
   the prices yet: its plain player wins no battle, as before the build, and with a wipe now a
   city fallen its runs end by the fourth turn). Since built: the showroom as the shop (20
   December), the drops as he set them (20 December), and a damaged city's shop costing more and then
   stocking less, a slot buying off the shelf on its page's bill and the drops in a fight's summary (21
   December). Left, content's, each its own session: tier-two basics and each higher chassis's
   stock re-dealt to basics (`docs/rules.md`, Known gaps); then Ryan's play moves the
   placeholders. The proposal it was argued in is retired (git keeps it: the
   brief's head says where).
10. The rest in the standing order: Ryan's text; the domains' last engine (the planned moves, the
    bosses' open calls); the battery plan's rest; audio; art; onboarding before a phone leaves the
    desk.

## Pages

Every page lives in Ryan's account and only his account uses them (25 November), so a publish
check's word of outside invitees or other writers is not raised with him. A page is republished
by its URL, its database with it, on his word; its link goes into this file with its first
publish, its commands are the README's Documents and pages. The service refuses a republish until
the context that publishes has read the live page's saved source whole (a compacted context reads
it, and every file the publish replaces, again); an agent can read and publish in its own context.

- The bible: https://claude.ai/artifact/LnfQcNkQhaDQNsMTTxrjCF, from `docs/design-bible.html`, its
  rows in the summary form its first row gives. Live at v0.777, the page's Version 546, from this
  file at `22b88ee4` (19 December): the next merge's BASE. If another session moved the live page,
  publish `tools/pages/bible_merge.py`'s three-way merge onto it (the README's Documents and pages),
  BASE checked against the live page byte for byte first. After main merges in, check the tables
  script's run before keeping it: a row it reverts belongs to a branch not yet landed. The page is
  about 320,000 tokens to read (v0.715 took about 290,000, in chunks of about 30 KB in the tables
  and 60 KB elsewhere), so the publish goes to an agent whose first act is the read: a context
  compacted partway has no room to read it whole again.
- The hangar: https://claude.ai/artifact/YAswJ7eGJ43ZFMQ6U1yhuH, source `tools/hangar.html`, files
  from `tools/hangar_data.py`'s printed map, which runs whole on the Windows desk.
  Version 450 (19 December, from main at `22b88ee4`: the Cassowary's second redesign, its rig's
  count Spun Up, the die readout's hits a line, and the Echidna's Tether without its Sap) is the
  last publish. Outside viewers do
  not matter (Ryan, 5 December: "Outside viewers don't matter"), so the service's
  warning that people outside the organization cannot open the page needs no action. A
  publish names the page as well (`file_path`: the service refuses supporting files alone): where
  the page has not moved, the live page's saved file from the read, copied byte for byte. The
  service wants the page read whole before it goes (a plain read of the url, then every line of its
  saved copy: about 160,000 tokens; a read by `paths` does not count), so a publish goes to an
  agent. Read `edits`, `designs` and `text` first; a publish sends only the files that moved, each
  checked against the live copy by hash (the files listing's first 32 hex of its sha256; the page
  is stored wrapped in the service's skeleton, so its hash never matches `tools/hangar.html`). A
  file another context published is read by its path before it is replaced: a files listing does
  not count as seeing it. It runs contract 0.2.63 with the `db` and `user` capabilities. The
  `candidates` collection (his names, 106 rows) stays unread; `docs/name_candidates.md` holds them.
  `build/hangar/designs.json` is one line of about 600 KB: write it indented before reading it. It
  and `build/hangar/text.json` carry the commit they were built at, so both move at every commit.
  No tool shows a version's label, so whether another session has published since is told by
  content: the live files' hashes against the repo at the last publish's commit, and that stamp.
- The tide marks: https://claude.ai/artifact/EShv1rffs72iQUqNjBEq7k (Version 3, 15 December),
  built by `tools/pages/tide_marks_page.py` (`db` and `user`) from the foes' brief's sections 2, 3
  and 8 and content: the Meadow's packs, its earlier formations and patrols no battle deals, and
  the tide's ten numbers. His marks are its `marks` collection, a document an item keyed by its
  id (the script's docstring gives the fields): read them before the fold; republish from the
  script when the brief moves, never while he is on the page.
- The tier-one bench: https://claude.ai/artifact/QpHoHbvsicH72G36D3mRH4 (Version 9, 17 December, the stock dice tab),
  built by `tools/pages/tier_one_bench_page.py` (`db` and `user`, contract 0.2.110) from
  `docs/tier_one_bench_proposal.md`: the components by family with each pair of twins side by side,
  the five from tier two, the finds leaving the tier and those settled, the modules, the stock dice
  (the foes' line's re-deal of 17 December, a card a Frame: steady, burst or hot and cold), the frame's
  leans and holes, Claude's leans on their cards, and a tally by maker. No mark stood on
  the page when the redraft replaced the draft of 15 December.
  His marks are its `marks` collection, a document an item keyed by its id (the
  script's docstring gives the fields): read them before the fold; republish from the script when
  the proposal moves, never while he is on the page.
- The rules sweep: https://claude.ai/artifact/LUUwdjFtsqGsVv3NYWzxpN (Version 2, 20 November),
  from `docs/rules_sweep_proposal.md` by `tools/pages/rules_sweep_page.py`, contract 0.2.96. His
  marks are its `marks` collection, a document an item (`{item, mark, note, by, day, updated}`):
  read them before the fold, and republish from the script when the proposal changes.
- The die and its marks, to review: https://claude.ai/artifact/6Msx1NVUTpg44RGm4JqZmN (Version 26, 17
  December; it was the chip marks' page, its ten passed rounds cut): his two rounds of 17 December
  notes on the dice as they draw now, the die's every part with the
  glow, the rule marks drafted on 9 December and every die that uses one (an edge mark in the tray
  on its own Frame, a condition where it fails and where it holds beside its readout), the whole
  mark sheet and the 2D hard and smoothed (`tools/die_sheet.gd`, `tools/mark_sheet.gd`; the dice
  from a scratch render). It retires once he has judged them (the to-do).
- The foe picker: https://claude.ai/artifact/1a2yJbdRMfdpJDYXYQoTei (collection `picks`); the fix
  order that worked is the bible's art row.
- The Melody Desk: https://claude.ai/artifact/PcASpr5ijTdPcx1dNg3UoV
  (`tools/soundforge/melody_desk.html`; collections `parts` and `melodies`), at its version 8.
- The battle effects sample: https://claude.ai/artifact/Wet2KzfhG27RRsuatSspiS
  (`tools/soundforge/out/battle/`, built by `battle_sketches.py` with `battle_page.html`), at its
  version 1 (29 December): each cue plays as the battle would, a stage replaying the screen on the
  game's own beats, beside the sound the game plays for it today.
- The pair page: https://claude.ai/artifact/19BTqzwbJ4q8qoUxCZNtSW (`tools/soundforge/out/pairs/`,
  built by `pair_sketches.py`, `shipped` rebuilding the passed pairs from the live manifest, read
  first), at its version 99 (2 December). A version holds at most 256 MiB of files and a publish 64
  MB, so a round's new files go up with the old round's removals, in two publishes past the limit.

Deleted on his word: the terminology marks page (1 December; its script builds one again), the
vocabulary marks, the targeting scenes, the roster analysis, the effects listening page and the
engagement sandbox (20 November; the README's docs line has the copies).
