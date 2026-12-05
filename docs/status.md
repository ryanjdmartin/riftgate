# Status

How things stand and the order of work, as left; the history is git's (the long form to 2
December: `git show da09387:docs/status.md`). The rules are `docs/rules.md`; the why, and the
questions only Ryan can settle (section 12), the bible (`docs/design-bible.html`, its first row
first); the tasks `docs/todo.md`; every run a decision cites `docs/measurements.md`; the layout,
every document's job and every command `README.md`. A stale line is replaced, never appended to.

## Start here

- Read `CLAUDE.md`, `docs/rules.md`, the bible's first row, this file and `docs/todo.md`. If a
  chat and a file disagree, the chat is newer.
- **The reboot is the rule of the shield and of heat, and no session skips it** (Ryan, 13
  November: "This is fundamental, I don't want it to get skipped by other sessions"): the rules'
  The reboot, the bible's reboot row, his words whole in git (`git show
  0031c913:docs/briefs/refit_pass.md`, section 22). Nothing regenerates or cools by itself: no
  chassis carries a regen or a cooling (the validator refuses both keys), so what a machine has of
  either, a passive, a module, a status or a component grants. A reboot's heat goes as its shield
  drops: it vents at once, the shield is back as the next round opens, and heat laid after the
  vent stays. Read both before any work on a machine, a component, a module or a foe.
- `docs/vocabulary.md` is the vocabulary as it runs. The briefs and the older proposals predate
  parts of it, and `docs/briefs/README.md` says how to read their words.
- **The sizing numbers have one owner** (Ryan, 17 November: "When it comes to the sizing
  numbers, you have authority over the other session"): the foes' blows and hit points and the
  machines' shield, hull and heat are sized against the reboot by the foes' line, whose one brief
  is `docs/briefs/foes_line.md`; whichever session carries it owns them. A session on another line
  builds a kit at placeholder numbers and moves no balance number.
- **The battle's enemy side is the graded tide, its direction locked** (Ryan, 25 November: "our
  direction here is locked"): packs rated one to three and scaled, never split, strength falling
  toward the wall's ends and pace rising, every mouth sending several at once, the field full from
  the first turn. It is the engine's one tide, at the numbers he played it at, each a dial: two
  packs a mouth a peak, five a pip at the wall, half a pip a fallen pack. Only the Meadow has packs
  written for it; the other domains play it on their patrols and formations as they stand, and are
  the harder for it until their tables are written. A domain's packs go to him as a table first
  ("I would mark a table"), so no session writes a pack's, a leader's or a boss's numbers into
  content ahead of his marks. The brief has the direction in his words, what is pinned and the
  order; the rules' The battlefield says how it runs.
- Sessions run in parallel on this repo: `git status` first, stage by path, diff a shared file
  before staging it, never a bare `git add -A`, never kill a bare `godot --path .`. One folder a
  branch (`CLAUDE.md`, Session handoff). A branch takes main as it lands, and main takes a branch
  as a fast-forward on Ryan's word. Main holds everything this file describes. Every other branch
  on GitHub but the lines' working branches is merged and to delete (`git push origin --delete`,
  then `git fetch --prune`), which a cloud session may not do.
- The desk machine is a Windows PC (`C:\Users\jam82\Desktop\Code\riftgate`; the README's Running
  section says what is set up there). It draws with the phone's renderer (gl_compatibility). The
  Mac is out of reach (the to-do's Art line): of the foeforge renders only the Augur's are kept,
  the rest `git show fb45141`.
- Godot: 4.8-beta4 (published 18 November) since 21 November, in the cloud hook and on the desk
  (`%LOCALAPPDATA%\Programs\Godot`, its export templates, and `~/bin/godot` a link to it since 2
  December: the shim before it dropped perl's alarm, so no watchdog had fired on the desk, and
  `~/bin/godot.cmd`, PowerShell's `godot`, named beta2 until then); a scene saved on it
  may not open on beta2, so the desk moves with the repo. Release notes are godotengine.org's
  (the RC2 article read through a fetch on 5 December). Checked 5 December: 4.8-beta5 (24
  November), rc1 (27 November) and rc2 (4 December) are out, no stable yet; rc2 is regression fixes
  alone, none named for the Compatibility renderer, Android export or GDScript, and it reverts
  PackedScene metadata support (scenes using it must drop it first). The next check is due 19
  December; date this line again after each.
- Tests: 1759 tests, 420,867 checks, green on 4.8-beta4 (5 December: a hold for the codex
  everywhere, the die's double-tap lock, the readout's hex a still of the map's own pixels). Read the checks' count, never the exit code
  alone (the runner fails a run whose tests never ran); the one SCRIPT ERROR in every log is the
  runner's own test, raised on purpose. About four minutes in a cloud session (at times past 400
  seconds) and ten and a half on the desk, under a 1200-second watchdog; words after `--` run only
  the files whose names hold one.
- A cloud session's setup is the README's Running section (the session-start hook, the texture
  copies a model's import writes). The hook imports only a checkout with no `.godot`: a suite
  failing on an undeclared class name, or on a function a script plainly declares, wants
  `--import` first. A model build rewrites `tools/lowforge/tiles/` too, and those are restored.
- Saves: the battle's version is 52, the run's 42 and the quick run's 25 (`sim/save.gd`). A save
  from an older version is set aside, so a change to what a save holds moves its version.

## How things stand

What is built runs as `docs/rules.md` states it (its known gaps at the end). Every number in
content is a placeholder. Most of what was built for Ryan's eye is a first cut with a judge or
play line in the to-do's Ryan list.

- **The skirmish.** Every die rolls, the foes pick and show their moves, the player spends,
  locks and rerolls (two a round), then the foes act. A dealt component is a weapon or equipment;
  shields and vents are off the die (their slottable pieces planned drafts), and the engine still
  runs the four kinds for the Integrated pieces that are one. A die dragged onto REBOOT is the one
  way in. A status is a Buff or a Debuff; an Ability is a unit's own mechanic on a chip no Purge
  touches. Every weapon is one shape; Every Foe and Every Ally are targeting modes, never
  keywords. One path for each question: an entry's reading in a fight is `entry_in_use`, every
  mark the team lays goes through `Skirmish._lay` (the Ward asked there alone), every act of a
  Sprite's on a Frame through `Skirmish.turned_by`, and the die, the bot and the hit share one
  calculation (`hit_number`, `hit_taken`; `tests/test_pipeline.gd`, `tests/test_lays.gd`). The
  commander's powers ride every fight since 3 December (Ryan: "I'd rather have this in play. Go
  with two slots"): two from the harness's Team page, each on a cooldown in rounds, up again as
  each fight opens, the sixteen in content drafts on placeholder cooldowns and values (4 December:
  Lock In, locking a die used or not, before its use or after, and Retask's flip on his word, nine
  more from his list, a Resource bar's fill planned until the bars are known; then Feint, his rank
  flip in Claude's one-turn form, the ranks trading back at END TURN, Foresight cut, the hull repair
  tabled, Paint Target at Exposed 1, and a Decoy's turn its Frame's, so a Phased Sprite turns onto a
  Phased Frame alone); no policy spends them, so the runners bring none. The rules' The skirmish and The commander's powers; the bible's
  sections 5 and 8.
- **The foes.** A move is a short list of steps (`also`) and so is a fall (`on_death`). An attack
  at one machine picks as the round opens, never overkills, may carry an `aim` on the move, and
  never moves by itself; an Exposed machine (the foes' mark, tier two and up) comes first.
  `Foe.intends()` is the read of "does it show a move", never `target != null`. A move lands the
  round it is announced, but a climb (Aloft one turn, the hit the next) and a Countdown run at
  Round Start (the Obsidian Tyrant's Firestorm, the Balloon's Self-Destruct). Phased is by
  source: only what is Phased reaches what is Phased. Content: four domains, 138 compositions (19
  of them the Meadow's packs for the tide) as grids in `content/factions.json`, each a pusher's, a
  flanker's or a hunter's with a threat rating (a patrol 1, a heavy patrol 2, a formation 3, an
  elite and a boss 4) that is also its menace; 132 foes, 22 of them elites, 8 heroes and 8 the
  heroes' promoted forms; thirteen bosses; two moves planned (the Warrior's Cover, the Martial
  Artist's Counter). The rules' Foes; the bible's rows on the foes' rule set, targeting, Exposed
  and Phased.
- **The machines.** Five makers and 29 chassis, 28 dealt (twelve at tier one, eleven at two,
  five at three); the Swallowtail is back in design (`"status": "planned"`). 87 components, 10 of
  them planned drafts nothing deals (the slottable shields and vents among them, and since 2
  December on Ryan's word the Backdraft Charge, the Suppression Battery and the Null Field
  Emitter, back in design); 20 modules, 3 planned (the Phase Conjugator with them). A stock die is basics beside its locked pieces at tier one, and a piece that grants a
  Barrier sits out a round after. A basic is a tier-one piece with a flag, its blueprint a run's
  from the start, never a find. A machine moves 3 to 6 hexes and holds a tier, bought up between
  battles once the Convergence opens the next (the campaign for `UPGRADE_PRICE` salvage, the quick
  campaign free; no screen buys one yet): a standard lift of its stat lines (`tier_lift`,
  placeholders the foes' line sizes; no locked piece's number rises with the tier, Ryan: "they
  scale with either the upgrades, or with the kit") and its branch's pick, a passive scoped to a
  locked piece or a step that may tweak as many pieces as it needs (the rules' Branches; the
  bible's locked and tiers rows). Fourteen carry `branches`; an upgraded piece wears a chevron a step
  and takes its step's name; `RIFTGATE_TEAM` fields picks in a standalone fight, the harness's UPG
  line a build. A machine's kit is its bible row's and the rules'; each built at placeholder
  numbers; his play of every one built passed on 2 December, the numbers still placeholders. The newest are Minerva's: the White Rhino (tier
  one, its Enforcer drone and Invert's seal; its branches' numbers to come) and the Giant Sloth
  (tier three, Power into Charges its Palladium Hammers spend, cold fusion its power; its passive
  the Cold Fusion Accumulator, its shots the Neutron Flash, the Tritium Slug and the Gamma Burst,
  every name his). The Clydesdale took his redesign of 2 December: two Carriages, Alpha and Bravo,
  its Changeover Instant, Changed Over always on it as an A or a B, two module slots, and his
  branches, Workhorse (a swap's buffs, then the first plain use a round swapping and acting again)
  and Versatile (a module slot each, and a team reroll a turn). The Wild Boar took his kit of 3
  December: Juggernaut while it has a Barrier or Armoured (its weapons ignoring armour), its weapons
  Direct with Penetrate 2, its Plow a Rapid Armoured 2 on itself, its stock's Ankle Mortar Twin
  Autoguns, and his branches, Unstoppable (a cleanse as Juggernaut is gained and Debuff immunity,
  then Penetrate's Suppress) and Unbreakable (Armoured kept to a third, then its Armour on every
  hit); the Nemesis's Rage cleanses once as it is gained, the same rule. The Musk Ox and the gunship
  are unfinished by his own notes. Four tier ones a
  maker (4-4-2) is his lean (the briefs README's Ten a maker); Minerva's and Wainwright & Sutler's
  four are in content, the Wild Boar and the Clydesdale at their tier two's numbers (the Boar's
  armour 1). The designs still to come are briefs (`docs/briefs/README.md`).
- **The numbers.** Tier one alone is tuned (Ryan, 11 November), on the baseline: the second
  battle, four tier ones against a tier-one rift, a fight read at its rating. The hull budget is a
  formation's fight a twentieth of a squad's hull, a flanker's a thirtieth, a hunter's a tenth, an
  elite's a quarter and the boss what is left. Every domain is on it (the brief's section 5), read
  on every squad of the six certain tier ones, every fight won: a lone flanker 3.4% of a four's
  hull, a hunter's pack 8.9%, a formation 5.5%, an elite 24.4% and a boss 29.5%. The elites and
  the bosses are sized for a squad without the Barrier basic, on his word ("if it does prove toxic
  after all, in my play, then it's relatively easy to remove"); the basic stays on the starting
  dice ("barrier basic yes, for now at least"), and with it a squad pays an elite 15.9% and a boss
  20.4%. The shaman's warband reads 33% at sixty fights against its sizing's 24.6% at thirty, so a
  leader wants a read at sixty or more. A rating's size at each Convergence is his target to set
  (the brief's sections 4 and 8). The battle whole is the open question (section 11): at their
  ratings a second battle's fights come to three fifths to nine tenths of a squad's hull, and a
  fight met a machine short costs four to six times its price. Tiers two and three are unsized,
  their foes still sized against a shield that refilled; the first battle (the Meadow's, fought by
  a trio) is built and its sizing his. A debug build's SETTINGS, TRIALS holds what is tried in
  person; the runners keep three what-ifs with no dial (the README's Switches) and lay the kit's
  with `--refit`. `docs/balance.md` is the matrix of 27 October, older than every rule since. The
  bible's scale row and section 12.
- **The battle and its map.** A battle is the defence of a long wall: a field 20 by 12, the wall
  along one edge and the rift opposite, the siege under way as it opens (MAP VIEW turns it; a pinch
  zooms out to the whole field). A pack pushes for the band of the wall its rating sends it to,
  ones to the ends and threes down the middle, or hunts one machine; a pack is one fight, a
  hunter's catch first; nobody blocks a move or ends on another's hex. The tide comes on a beat, a
  peak of Rift Pressure sending from the rift and every open tear; the Rupture meter is two beats,
  filled by menace, its Fractures calling the elites, and the boss holds its hex before the rift,
  sealed until the Rupture. A pip of threat rating strikes the wall for five. The input is
  waypoints (the rules' Laying a move, The button and UNDO; not yet played on a device), and a
  move walks through them as one since 3 December (his "continuous to the final destination"),
  at rest only where its route turns straight back or a leg waits on another machine's move (passed
  running the same day). A machine
  on a cache claims it; a lost machine's wreck holds its hex for the battle; the rift's shell
  walls the seven hexes beside it, cracking at each Fracture and bursting at the Rupture, a cache
  behind it. Six map shapes by the seed. The rules' The battlefield; the bible's section 4.
- **The campaign.** Its rules run headless only (`sim/campaign.gd`); no screen shows them. The
  first battle is built as he decided it (the rules' The first battle): every rift is the Meadow's
  until it is fought; won, one of three of the host maker's machines is taken; lost, the machine
  left on the tender comes. The runner's plain player loses it in every run as tier one is sized
  (`docs/campaign_run.md`), so the won branch is the tests'. That player fights alone by the map's
  defence rule, the floor the reads stand on (`--muster` gathers each pack its rating's count);
  with every fight on the budget it wins a quarter of second battles at best, fighting a machine
  short. What a battle should leave a squad with is his, by his play of a second battle.
- **The screens.** The harness (`godot --path .`) launches a battle as a run deals it, a lone
  fight, a saved battle and the quick campaign, and picks a machine's upgrade build. The skirmish
  screen, the battle screen, the pause menu and its settings are built; the hangar, the mission
  map and the draft are not. In a fight a foe's intent is a dark plate above it, its lines running
  to its targets (`ChipLayer`); a status chip is a square tile with its number at its corner; a die
  is spent by dragging a crosshair from it (`AimLayer`), a hold shows it whole at its live
  numbers, and a double-tap locks, the one tap that waits (5 December: every other hold opens a
  codex and every other tap lands at once). On the map a fight to engage wears heat's red
  (`Palette.engage`) and the queue's crossed-swords badge (`Hud.engage_badge`); a hold on a
  pack or the boss opens its formation (`FormationBox`), on a machine or a cache its codex. A debug build's
  settings hold TRIALS and COLOURS (`ColourTuner`: he
  tunes there and sends its COPY text). Since 3 December a spend never waits on Jenny's line, nor a machine
  lost on the enemy's turn (the fight moves on as its death has played, her line over what comes next), the
  scan band sweeps less often, and the feed's events and the
  ground tear come a little less often (his minor things of that day, passed running the same day).
  The skirmish screen's commander's powers stand in two slots where the log strip stood, at the
  row's two ends with Reroll between them, aimed by a drag as a die is (at a die, a Frame, the team
  on any Frame, a Sprite, the field on any Sprite, or a Sprite and then the Frame a Decoy turns it
  on), Recalibrate used by a tap; the header the round and the fight's clock, LOG beside MENU, the
  controls moved by the setting alone, and the intent eye floating at the right between the fields
  (his words of that day); each slot as tall as the row, the row a gap over the dice on any glass,
  the console on one pane of dark glass with no line across it; in the middle the console keeps its
  size on a taller glass, the room it adds going half to the field (for the chip layout's session to
  use as it decides) and half between the dice and the machines (his words of 3 and 4 December,
  first cuts for his eye: the to-do's line on playing them).
  The battle screen audit (1 December; retired to git on 2 December with its work done, `git show 78a42b5:docs/battle_screen_audit.md`, its leftovers one
  to-do line under Engine) carried Ryan's answers of 2 December under its eleven questions, and his calls are
  built where they were engine or rule: the engage light asks the engine which packs may be fought,
  the inspected pack's segments and the board's HOSTILES total are gone, a wreck sits on its hex's
  centre, a cache lies on any ground a walker crosses, the first tears open on the tears' start
  row and the row steps after, and a hunter whose prey falls holds a turn and turns on a machine
  as the next opens ("getting wrecked, and getting advanced on in the same round ... is a double
  punishment"). The screen work his answers asked for is built the same day, first cuts for his
  eye (the to-do's judge line): the threat chip as pips (since 4 December bare chevrons pointing
  down over the picture's top right, stacked, an elite's one larger chevron with a gem in its
  notch, and the warning centred on the picture of a pack striking from where it stands, the
  chevrons centred on that corner at every zoom since 5 December); a refused
  order's flash over the pack tapped (red words, a red outline, no fill; the panel's notices gone);
  the selector's corner marks breathing with no twitch on a waiting tap; a tap on a wreck reading
  it; the wall's strikes shown with the round, a glide in on each striker and the hit bursting on
  the wall hex while the gate's gauge falls by it; the three gauges easing with a highlight on what
  they gained or lost. The audit's Bugs 3 and 4 are built with them (a fight folds the plan's rule
  whoever opens it, so the bot fights after a move only where the player may; the pack looked at
  read off the inspected hex). A team wipe is one unopposed strike on the gate, a share of it and
  more a point of Convergence (placeholders), shown on the battle's loss display as the gate's
  gauge falling, in place of the six phases the horde walked against the empty field. Since 4
  December the readout carries a picture at its right, its lines narrowed beside it: a machine's
  model turning as the codex's does, its hex much bigger (a wreck's machine dimmed, a cache's token
  under its tier's chest as the map stands them), or a pack's formation in the map's tokens; a
  pack's lines are his layout (its name and its chevrons, Move, Wall damage, Target, the time to
  it), no line says Massive, and the ground's say what a hex costs (Move cost 1, Move cost 2,
  Impassable). The same day the machines
  came down on the map by class (light 0.72 of a hex, medium 0.8, heavy 0.88, assault 0.96), the
  boss's picture to 104, a tap on the boss marks no hex, and a pusher whose stretch lies past this
  turn's walk turns to the free one in reach nearest it. The audit's Unused list is cut (the never-called
  code, each re-checked by grep; what is kept has its reason in the audit) and the battle screens'
  own words are templates (hud.*, the Text tab's "Battle screen words", 71 slots, every text as it
  was written: his drafts), with the shape names and the log's hex word. The audit's structure passes followed the same
  day, each with no behaviour change (the suite green, the campaign runner's report byte-identical:
  `docs/measurements.md`): the engine answers what the screens computed (Structure 1), a cache
  carries its kind (2), one row, one land test, one distance and one sentinel (3, in part), the
  fight queries only ask (5), the boss's fight the roster's word (7, in part), the quick campaign
  reading the campaign's rules (8), the campaign's spellings named (9, in part). Left, each its own
  pass: the 3D map's geometry (4), the four Dijkstras, the tie-break schemes (10, a behaviour
  change), the unused lists and the battle screens' strings as templates.
- **The text.** Gameplay text follows `docs/text_standard.md` (45 rules, all settled), every kind
  written to it, drawn or not (4 December: a pass over all 2168 slots, his passed texts included,
  none of which needed a change), but the pieces whose rework waits (the Swallowtail's Carry and
  Muster, the Musk Ox's Ammo, the commander's planned entries); the Text tab's lints, run on every
  slot, flag only those, the trigger tips' engine ids, two long reference tips and a planned city
  ability's name. Every word
  the game composes from a piece's numbers is a template (`content/templates.json`, read through
  `sim/templates.gd`) or the vocabulary's (a status's and a reach's name through
  `Effects.status_name` and `Face.reach_word`), the battle log and the map's readout among them.
  The HUD's own words (ROUND N, HUNTED, CAUGHT, BLOCKED, the orders board's) keep their own voice
  outside the standard and are templates too since 2 December (hud.*, the Text tab's "Battle screen
  words"). The
  in-game keywords list holds the shared words alone (the vocabulary's `glossary` says why one is
  left out). Codex and flavour are in Ryan's voice; a maker's voice (its `design.voice`) is for
  its own messages alone. The ledger holds eight texts he passed and none he wrote, so every other
  shown text is a session's draft; he
  judges the text in play and raises what he finds (1 December: "it doesn't need to be a task").
- **The hangar page.** `tools/hangar.html` over `tools/hangar_data.py`'s files, a tab a kind:
  Chassis (every machine a card, its sheet with its codex, flavour and brief, and the Briefs list
  of the rest), Components, Modules and Foes on its pattern, the Text (every shown text by chunk,
  `tools/hangar_text.py` its one inventory, the Templates view beside the pieces that print each),
  and the models. His writing waits in the page's `text` collection and his notes on the briefs in
  `designs`: a session that touches either folds them in first.
- **Art and models.** Every machine's model is lowforge's with a rig sidecar; a hardpoint wears
  one of four silhouette classes (barrel, twin barrel, rack, dish), and a test holds each model's
  pins to its chassis's hardpoints. Every foe has art (a placeholder stamped "?" where no pick
  exists), and each boss a 48-pixel picture for the map. A lost machine goes down its own way (a
  death in its sidecar, `b.death`, a form's own where it holds one, or the slump; the bible's death
  row, `tools/death_floor.gd` reads each): Ryan has passed the Nemesis's, the Clydesdale's, the
  Funnel-web's, the Cassowary's, the Whip Scorpion's and the Ammit's, and his notes of 2 December
  are built and passed ("everything else is ok"): twelve landings four times as hard (a death's
  `impact`, a form's own death its own), a flyer's or a hover's fall timed to land with its pose
  (`MechView3D.lose`), the Lammergeier slower, a death of its own for the Puffin, and the Giant
  Sloth's slower turrets, real vents and flush rear treads; `RIFTGATE_DEATH_DEBUG=1` loses a team
  in turn. The Mole's two, reworked on his one tweak, passed on 3 December ("they look good"):
  out of the burrow its nose drops into the dirt, the tail thrown up and slammed down at four
  times the landing, and burrowed it dies in the ground (a death's `buried`: no floor holds it,
  so it settles deeper and lands no hop).
  Walkers plod, never rolling, save the Nemesis, which swaggers since 2 December (the bible's
  walker row, his read of it the same day). Since 3 December a walker's stride counts its travel,
  never the smoothed speed that dragged a foot down as it pulled away; it squares up as it stops
  (`MechRig._square_up`: its feet down hold where they stand, and each steps home in its gait's
  order within about a second), which he read on the hangar's Version 399 ("they look good"); and
  its feet are planted as it walks (`MechRig._planting`, the hangar's motion port with both): it
  sets off from the moment of its walk where its feet are nearest where they stand, and a foot
  down holds where it stands, carried with the ground, through a set-off, a turn on the spot and a
  corner, one its limb cannot keep there stepping on. Where a leg's hip rolls to keep its foot
  planted, its ankle turns the foot back flat (`MechRig._end_kept`, on his note of the same day),
  and a limb's root swings to a new turn, never thrown across (`SQUARE_SWAY`); the Ammit walks at
  move 3 on his offer ("considering it's a carry piece"). On his notes of 4 December (the spiders'
  legs jittering as they turn, the Polar Bear's corners sliding, the Cassowary hopping as it sets
  off straight) the root's turn that holds a planted foot is solved exactly, a foot steps before
  its limb lets it slide and a short step is held in the body's axes (`bb201bf`: the spiders'
  steps halved, the Polar Bear's corner slide 58 to 17), and a run, a gait with a flight and no
  gait to start in (the Cassowary's lope), never steps slower than three quarters of its cadence,
  its stride shortening with its speed as it sets off and as it stops (`MechRig.RUN_CADENCE`).
  Those and the Whip Scorpion's, the Funnel-web's and the Ammit's new gaits wait on his read (the
  to-do). The Macaque dashes low on
  its boosters' plumes since 2 December, on his notes (the bible's Macaque row), its walk passed
  on the hangar on 3 December and its move a step up then for its pace, and off the field its
  armaments stay stowed (3 December).
  It steps into the dash and out of it since 3 December, on his ask, his to judge running (the
  to-do): a gait may carry a takeoff and a landing, strides of the whole machine keyed to the
  travel from standing and to the travel left (the map's drivers tell the rig it), and a turn
  option it steps round in on the spot (lowforge's `gait(takeoff=, landing=, turn=)`,
  `RIFTGATE_MOVE_DEBUG=stop`); the Macaque's are the first, and such a gait plants its feet by its
  own strides, so the walkers' planting and squaring leave it be (`MechRig._plants_feet`). Its
  takeoff is one step since 4 December, on his "two little rushed steps ... the rear foot flicks
  back" (the left knee driving into the dash, the right pushing off last and trailing), its keys
  spaced by its time from rest (`_mq_stride`'s pace); its landing he passed ("landing is good").
  A sidecar may name the parts a status its machine lays leaves from (`emitters`, `MechRig.emit`):
  the Echidna's next spine bead flares as each needle goes in and its bolt leaves the whole bristle, in a spend and in the enemy's turn
  (`RIFTGATE_NEEDLE_DEBUG=1`), in electric blue, the beads glowing at rest; the needle is drawn
  loud on its Sprite alone a beat after the hit (`NEEDLE_AFTER`), never crossing the field. His
  reads of 2 and 3 December shaped it, and he passed it running on 3 December ("looks good").
  A spend's Chain ping, needles and bolt land after its strikes and fire no shot (a Chain weapon
  fired one past its strikes from 24 November to 2 December). The
  hangar's live view can be driven headless in a cloud session (three.js 0.128.0 from npm, the
  page served locally, Playwright aiming its camera; no script kept). Look tests are stills in
  `docs/looks/`, their choices in their briefs.
- **Audio.** Three pairs play (Hold The Line, Night Shift, The Far Bank; `Sound.PAIRS`): a battle
  picks one and loops it, the map half on the field and the battle half in a fight. Low Ground,
  The Crossing and Full Bore play nowhere until their pairs pass, in a music session of Ryan's.
  Hold The Line plays its thirty-second round (`hold_sketches.ship`), on his notes and picks of 2
  December, passed that day.
  No domain has a boss theme. Every sound plays from a file at its mix rate (44.1 kHz for
  Android, 48 kHz for the desk) written by the forge from its master WAV, whose import is skipped:
  an effect as PCM, a loop as Ogg Vorbis at quality 10 (the bible's row; the README's Sound).
- **The runners and tools.** `tools/balance.gd` plays the skirmish on `sim/policy.gd`'s ladder,
  `tools/campaign_run.gd` whole runs and `tools/battle_run.gd` one battle by squads;
  `tools/anchor_read.gd` reads every fight of a tier at its rating on every squad of its pool, the
  measure the sizing stands on. The bot prices every step of a foe's move and fall by one table
  (`Policy.effect_cost`) and reads a purge ahead of a blow; a brace, a summon, a revival, a
  swallow, a purge and a merge it still counts as nothing. The small models apart from content are
  `tools/budget_model.py`, `basics_model.py` and `tide_model.py`; `tools/behaviour_trace.gd` with
  `tools/trace_compare.py` proves a refactor changes no fight.
- **The phone.** A Pixel on a debug build (the README's phone commands). Ryan's reads arrive as
  screenshots (`CLAUDE.md` says how to work one); what waits on his read is the to-do's Ryan list.
  MSAA 4X holds there (3 December, `docs/measurements.md`): forty minutes with no crash, no climb
  in memory and no frame rate lost to it; the frame is the CPU's, and the phone reaches moderate
  heat in under half an hour. The frame-rate pass (3 December) changed nothing on screen: the map
  drew twice a frame as it panned, ran unseen under a fight, and kept every portrait it had shown
  rendering. On the Pixel (4 December, Ryan's battle) the map holds 59.6 fps, a machine in hand
  57.7 and the map under a finger 56.5 (57, 51 and 46 the day before), and a fight 59 to 60 with
  six frames of about 190 ms in two minutes, not explained; only the whole map in view dips under
  60, its 3D views about 2 ms slower there, and more as the phone warms. A frame costs the phone's
  CPU about 17.2 ms against the 16.7 of 60 Hz, the map's draw pass 5 of it at every zoom. Every
  machine's portrait is made as a battle opens, so the first pan no longer stalls, and each is a
  still picture (Ryan's word). A tap that moves nothing (a machine taken in hand or let go, a hex
  asked about) keeps every pack's walk as planned; laying a move plans them all again, in about
  7 ms on the desk since the search keeps a bucket queue (about 40 before), and on the Pixel no
  window of planning held a frame of 60 ms or more, where 17 of 75 had held one of 62 to 146 ms.
  Every cutscene's glide (and the dive into a fight) drew the map twice a frame, and its 3D ground
  reached the screen a frame behind the rings, the painting and the marks (Ryan's "afterimage", 4
  December); both are mended, a glide's frame 19.5 ms to 13.3 on the desk, the glides his to judge
  on the phone (the to-do). The weld takes 2.4 to 3.8 ms off the map's frame on the desk. The music's pops were the
  watcher's, not the game's: Android's memory count (`dumpsys meminfo`) made the game collect its
  garbage at every read, stalling a frame 70 to 110 ms. `tools/phone_watch.py` now reads the
  kernel's count (Android's behind `--meminfo`, for a leak hunt) and copies the game's log a sample
  at a time, so the copy outlasts adb restarting; on the Pixel it forced no collection and stalled
  no frame in twenty minutes (`docs/measurements.md`, 4 December). It logs a run's memory, heat
  and frame rate over adb, and with `--perf` the debug build's frame log (`game/perf_log.gd`),
  split by what the screen shows.
- **Designed and not built.** The promoted forms' one move more (`docs/heroes_proposal.md`); the
  bosses' escorts and stat blocks by tier and ramp (`docs/bosses_proposal.md`); the Fracture's
  prize and the economy's verbs (the bible's sections 8, 10 and 12).

## Next, in order

Each a session of its own; Ryan's play runs beside them (the to-do's Ryan list).

1. **The foes' line** (`docs/briefs/foes_line.md`). Every domain's kit and sizing stand at the
   baseline, the first battle is built and the bot prices a purge. From here, in this order:
   - His marks on the rest of `docs/domain_statuses_proposal.md`, then its rows built and read (a
     foe's Sapped rider for the Ghost line); his read of the formations that rally.
   - Every tier-one leader read again at sixty fights or more, then any leader moved into its band.
   - The graded tide (the brief's section 11 the order; the formation pass inside it): each value
     as it settles (the sends by the Convergence first) with its dial cut, his marks on the
     Meadow's table, the other domains a table at a time, then the leaders' and the bosses' blocks.
   - His play of a second battle, which says whether the budget's shares stand (section 11).
   - The tier-one bench (section 6): his marks on its grid, its survivors to the hangar as
     placeholders, then content, bringing tier one's slottable numbers down to the basics'.
   - The scorches on every machine above tier one, then the scaling from the baseline: the first
     battle down, its sizing his ("I'll handle that one"), tiers two and three up.
2. **The design sessions, from the briefs**: each decision a bible row, each brief retired once
   its decisions are rows and content. The locked pieces' footing first (the tier twos and the
   Baboon; the Skua's and the Kite's wait on Kestrel's tier one), then the Swallowtail, the built but unfinished
   (the Swift, the Musk Ox) and the gunship, the tier-one fronts (an Aphelion tier one, the
   White Rhino's numbers, the Giant Sloth's numbers), Claude's first rounds on
   his directions of 5 and 6 November, the rest as its session comes. The to-do's roster is
   grouped to match.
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
   elites' numbers (their names as they stand, his "fine" of 2 December), the compositions' partition, the escorts, roles) and the ramp's
   numbers; then his play of the clocks on the phone.
7. **Balancing for real**, once the sizing, the stock pass and the formations are in: the
   runner's rows on the roster, prices and tier ladders, the heat report, and Ryan's play deciding
   feel.
8. **The screens**: a prototype hangar, the mission map and the draft, a run he can play.
9. **The economy pass** (`docs/economy_pass.md`): the spending policy, then every price.
10. The rest in the standing order: Ryan's text; the domains' last engine (the planned moves, the
    bosses' open calls); the battery plan's rest; audio; art; a policy that spends the
    commander's powers, so the runner reads them; onboarding before a phone leaves the desk.

## Pages

Every page lives in Ryan's account and only his account uses them (25 November), so a publish
check's word of outside invitees or other writers is not raised with him. A page is republished
by its URL, its database with it, on his word; its link goes into this file with its first
publish, its commands are the README's Documents and pages. The service refuses a republish until
the context that publishes has read the live page's saved source whole (a compacted context reads
it, and every file the publish replaces, again); an agent can read and publish in its own context.

- The bible: https://claude.ai/artifact/LnfQcNkQhaDQNsMTTxrjCF, from `docs/design-bible.html`, its
  rows in the summary form its first row gives. Live at v0.715, the page's Version 544, from this
  file at `4f296cb` (2 December): the next merge's BASE. The file is at v0.736 since, unpublished:
  the Macaque's offhand on weapons alone, with no term, its stances' change, its kneel, its dash,
  its move a step up for the dash's pace, its armaments stowed off the field, the sword's set like a
  sprinter's and its step into the dash and out of it, Hold The Line's thirty-second round in the
  tracks table, and the Echidna's needles and the Nemesis's swagger; and on 2 December the stun
  row's and the Purge row's pieces back in design, section 12's elites' names settled, and the death
  row's death in the ground (the burrowed Mole's); and on 3 December the motion row's `=stop`
  (main's `=stops` folded into it on 4 December, the version then 0.726) and the walker row's foot
  kept flat, and the Jenny row (neither a spend nor a machine lost waits on her) and the waypoint
  row (a move walks through its waypoints), those two passed running, the battery plan's row (the
  weld timed on the desk, the phone's WELD toggle retired), and section 8's commander layer designed
  from a clean slate (powers from the hangar on skirmish cooldowns, the command die and the
  one-shots retired) and built the same day (two slots, where the log stood; Claude's three built
  calls a Lean); and on 4 December the map's marks row (a machine's portrait a still picture), Lock
  In, Retask's flip and the second bench (section 8), then his answers to section 12's four
  commander questions: Feint's row, Foresight's cut, the hull repair tabled and the Phased ruling,
  and the powers' slots as tall as the row's buttons, a gap over the dice on one pane of dark glass,
  and a taller glass's room split around the console; then Reroll between the powers, Recalibrate by
  a tap, LOG in the header, the quick switch retired, the eye floating between the fields and the
  header the round and its clock (the controls row and the powers' row); the commander's rows merged
  with main's on 4 December, the version then 0.734; and the same day the wall row's pusher turning
  to a stretch in reach and the map marks row's threat as bare chevrons pointing down, an elite's
  own and the warning on the picture, merged with main's, the version then 0.735; on 5 December
  the Tap, hold, drag row's hold for the codex everywhere and the die's double-tap lock, with the
  formation, codex and powers rows, the version then 0.736.
  If another session moved the live page, publish a three-way merge onto it row by row
  (`tools/pages/bible_merge.py`, BASE checked against the live page byte for byte first, with the
  wrapper the service adds stripped: its first line and its closing tags). After
  main merges in, check the tables script's run before keeping it: a row it reverts belongs to a
  branch not yet landed. The page is about 200,000 tokens to read (about 30 KB a chunk in the
  tables, 60 KB elsewhere), so a session near its end leaves the publish to a fresh one.
- The hangar: https://claude.ai/artifact/YAswJ7eGJ43ZFMQ6U1yhuH, source `tools/hangar.html`, files
  from `tools/hangar_data.py`'s printed map, which runs whole on the Windows desk. Version 407
  (4 December, from main at `fe1f19d`) is the last publish: `motion.js` with the walkers' exact
  root turn, early release and a run's cadence, the Macaque's rig with its one-step takeoff, and
  main's content after the text pass and the Wild Boar's kit, with the `readouts.json`,
  `text.json` and `designs.json` built from it; the page is 406's (`b7c7174`, every title on a
  line of its own), and every other file was live already. A publish names the page as well
  (`file_path`: the service refuses supporting files alone): where the page has not moved, the
  live page's saved file from the read, copied byte for byte. The service wants the page read
  whole before it goes (a plain read of the url, then every line of its saved copy: about 160,000
  tokens; a read by `paths` does not count), so a publish goes to an agent. Read `edits`, `designs` and `text` first; a publish sends only the files that moved, each
  checked against the live copy by hash (the files listing's first 32 hex of its sha256; the page
  is stored wrapped in the service's skeleton, so its hash never matches `tools/hangar.html`). A
  file another context published is read by its path before it is replaced: a files listing does
  not count as seeing it, and the publish is refused until then. It runs contract 0.2.63 with the
  `db` and `user` capabilities. The `candidates` collection (his names, 106 rows) stays unread;
  `docs/name_candidates.md` holds them. `build/hangar/designs.json` is one line of about 600 KB:
  write it indented before reading it.
- The tide and bench marks: https://claude.ai/artifact/EShv1rffs72iQUqNjBEq7k (Version 2, 30
  November), from `docs/briefs/foes_line.md`'s sections 2, 3, 6 and 8 and content by
  `tools/pages/tide_bench_marks_page.py` (`db` and `user`): the Meadow's packs, its earlier
  formations and patrols no battle deals, the tide's ten numbers and the bench's fourteen finds.
  His marks are its collection `marks`, a document an item keyed by its id (`title`, `group`,
  `mark`, `note`, `at`, and his `rating`, `pace` and `from`): read them with ArtifactData before
  the fold; republish from the script when the brief moves, never while he is on the page.
- The rules sweep: https://claude.ai/artifact/LUUwdjFtsqGsVv3NYWzxpN (Version 2, 20 November),
  from `docs/rules_sweep_proposal.md` by `tools/pages/rules_sweep_page.py`, contract 0.2.96. His
  marks are its `marks` collection, a document an item (`{item, mark, note, by, day, updated}`):
  read them before the fold, and republish from the script when the proposal changes.
- The foe picker: https://claude.ai/artifact/1a2yJbdRMfdpJDYXYQoTei (collection `picks`); the fix
  order that worked is the bible's art row.
- The Melody Desk: https://claude.ai/artifact/PcASpr5ijTdPcx1dNg3UoV
  (`tools/soundforge/melody_desk.html`; collections `parts` and `melodies`), at its version 8.
- The pair page: https://claude.ai/artifact/19BTqzwbJ4q8qoUxCZNtSW (`tools/soundforge/out/pairs/`,
  built by `pair_sketches.py`, `shipped` rebuilding the passed pairs from the live manifest, read
  first), at its version 99 (2 December: Hold The Line passed at its thirty-second round, the run
  on its shipped halves again). A version holds at most 256 MiB of files and a publish 64 MB, so a
  round's new files go up with the old round's removals, in two publishes past the limit.

Deleted on his word: the terminology marks page (1 December; its script builds one again), the
vocabulary marks, the targeting scenes, the roster analysis, the effects listening page and the
engagement sandbox (20 November; the README's docs line has the copies).
