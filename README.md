# Riftgate (working title)

Portrait-mode tactical hex battler for Android. A few customizable war machines hold the last
city gate against a whole genre invading, the JRPG world's wildlife and its heroes pouring
through rifts, in a roguelike campaign.

The game's rules as they stand are in `docs/rules.md`. The design bible,
`docs/design-bible.html`, records every decision, recommendation and open question, and why;
its section 12 holds the questions only Ryan can settle, and the order of work is
`docs/status.md`'s.

## Layout

- `sim/`: the pure simulation. No scene dependencies, a seeded RNG, everything runs headless.
  - `hex.gd` axial and cube hex math, pointy-top pixel conversion
  - `battle_map.gd` the terrain grid, the gate and the rift, and the seeded generator with a
    guaranteed ground path (six shapes, `KINDS`)
  - `unit.gd` machines, packs and city defences on the battlefield
  - `battlefield.gd` the turn's rules on the map: every pack's walk, the fights hunters
    force, who joins a fight, the wall struck, Rift Pressure's peaks
  - `ramp.gd` one table of placeholders by the Convergence and the tier: the compositions on
    the field, the timer, the tears and the seam's creep, the Fractures and their elites
  - `face.gd`, `die.gd` die entries and dice; `foe.gd` an enemy inside a skirmish
  - `skirmish.gd` the dice skirmish: two ranks of foes fed from a pool, reach, keywords, heat,
    shields, the reboot, the outcome. A fight reads an entry through `entry_in_use` alone (the
    use, the die, the screen and the bot; `tests/test_pipeline.gd` holds them to it), and a use
    runs in the text standard's events: `_commit`, `_take_effect` (its hits in `hit_order`, the
    marks each lays in `hit_marks`, queued in `RIDER_ORDER`), `_resolve`, `_after_use`. Every mark
    the team lays on a Sprite lands through `_lay` (the Ward asked there alone), every act of a
    Sprite's on a Frame asks `turned_by`, a hit's number and what a Sprite takes of it are
    `hit_number` and `hit_taken` (`plain_hit` for a hit no use makes), and the bot reads ahead
    through the same: `lay_gain` and `use_gains` (`tests/test_lays.gd` holds them to what lands)
  - `effects.gd` the one pipeline every number is read through: base plus every live modifier
    with a scope and a source, and the passive triggers and effects the engine runs
  - `content_db.gd` loads and validates `content/*.json`, builds dice, machines and foes
  - `commander.gd` the commander's powers: the effects the engine runs and whom each is aimed
    at, the slots, the picks made legal and built into a fight's own records (the skirmish runs
    them, `Skirmish.use_power`)
  - `refit.gd` the numbers pass's what-ifs, laid over a loaded ContentDB and never the files
    (the runners' `--refit`, the game's `RIFTGATE_REFIT`)
  - `policy.gd` a player for the headless skirmish: a ladder of skill (random, blind, greedy,
    a two-round planner) with personas on top
  - `menu_setup.gd` what the main menu launches, kept between launches in `user://menu_setup.json`
  - `battle.gd` one battle end to end: the two turns, the Rupture meter and its Fractures,
    the boss's seal
  - `battle_bot.gd` plays a whole battle headless (the map's defence rule, every fight by
    `policy.gd`), for the campaign runner
  - `garage.gd` a run's machines and the stores they are fitted from, with the hangar's verbs:
    what the campaign and the Gauntlet are both built on
  - `campaign.gd` the run: five cities and their gates, rifts rolled as fronts, the shop,
    salvage, the between-battle rules, the finale
  - `gauntlet.gd` the Gauntlet: battles without the map, each its fights back to back
    and then its boss, with the loot between
  - `profile.gd` what outlives a run: the pool, the codex, the tier, a sponsor's piece
  - `save.gd` the battle to `user://battle.json` and back, the run to `user://campaign.json`,
    the Gauntlet to `user://gauntlet.json`, the profile to `user://profile.json`
- `content/`: game data. `vocabulary.json` (every mechanic term; `codex` is the rule as the
  player reads it), `factions.json`, `foes.json`, `chassis.json`, `components.json`,
  `modules.json`, `loot.json` (the field's caches), `commander.json` (the commander's powers and
  how many a squad brings), `templates.json` (the words the game composes
  from a piece's numbers: the die's readout and the codex's rows, a component's own rules, the
  compact line, the hold's lines in a fight, a foe move's words; a brace a value the game fills,
  read by `sim/templates.gd`, edited on the hangar's Text tab). Placeholder numbers. `reserved_names.json`
  is every machine name in BattleTech, Heavy Gear, Warhammer 40k and Halo: a chassis nickname
  or id on it fails the validator unless the entry records the clash under `design.name_clash`.
- `game/`: scenes and presentation.
  - `main_menu.tscn` the main scene (`main_menu.gd`): the title, with the four modes, the
    codex and the settings. Each mode is a page of its own that starts it, with CONTINUE where a
    save stands: CAMPAIGN (its draft on the page's seed), GAUNTLET (the commander's powers
    brought to every fight), QUICK BATTLE (a battle as a run deals it: the squad, the powers,
    the domain, boss and guest, the tier and the Convergence, the seed and the map shape) and
    INSTANT SKIRMISH (a composition fought alone, or a fight built by hand). Their SQUAD page
    picks who deploys and opens each Frame's KIT (its hardpoints, modules and upgrade build);
    CODEX lists the Frames, the Sprites and the keywords; SETTINGS is the pause menu's page. A
    mode opens under the loading cover.
  - `settings.gd` the player's settings in `user://settings.cfg`, and a debug build's trial
    dials (below)
  - `battle/` the battle screen (`battle_screen.gd`: the map with the turn around it, the
    panel that sets up a fight, the skirmish screen hosted over it), `battle_map_view.gd`
    (draws the field and reads the gestures), `map_3d.gd` and `painted_map.gd` (the 3D field
    and the painted other world, composited by `bleed.gd`), `map_orient.gd` (MAP VIEW),
    `shell_looks.gd` (the rift's shell's five trial looks, a debug build's BARRIER:
    `docs/shell_looks_proposal.md`),
    `orders_board.gd`, `top_bar.gd`, `boss_reveal.gd`, `map_tuner.gd`
  - `skirmish/skirmish_screen.gd` the skirmish screen, built in code
  - `gauntlet/gauntlet_screen.gd` the Gauntlet's screens: the draft, the hangar, the track
    between fights, the rewards and the run's end
  - `campaign/campaign_screen.gd` the campaign between its battles, over four places built in
    code: the staging ground behind the menu (`staging_ground.gd` conducts a scene of a
    setting, an hour, a bustle and a view: the setting is a `staging_set.gd`, the capital's
    yard in `staging_yard.gd`, the rail head in `staging_rail.gd`, the firing range in
    `staging_range.gd`, the air station in `staging_airfield.gd`; the run's Frames stand in it stood down, each a `frame_actor.gd` on a
    site of its own with the crew's work about it built by `staging_works.gd` from
    `tech.gd`'s helmeted techs, and `yard_wheels.gd` is what drives and rolls through it),
    mission select on the briefing room's projection table (`holo_table.gd` and its light,
    `holo.gdshader`; `mission_map.gd` lays the cities' plates and reads the taps) with the
    Convergence's band over it (`convergence_band.gd`), and the bay, the hangar as a mechlab
    (`mech_bay.gd`), where the draft and a win's choices are taken too, and Procurement's
    showroom (`showroom.gd`); `run_place.gd` is the eye those three share, and `yard_kit.gd` what
    the places are built from. A battle's report and the run's end stand over the yard, and
    the battle screen is hosted over them all; `ui/run_cards.gd` holds the tiles, what each
    says and the codex's lists that both runs' screens and the main menu share
  - `ui/menu_screen.gd` a page laid out for a phone and a thumb, which the main menu and the
    campaign's screens are built on: a head, a panel at the foot of the glass, and in it what
    there is to tap (`hud_tile.gd`, or `hud_card.gd` for a choice that is read), what the chosen
    one says (`hud_callout.gd`) and the page's foot with BACK and the next thing to do
    (`foot_bar.gd`); `hud_sheet.gd` the popup over it
  - `ui/` the HUD kit (bars, glyphs, palette, buttons), the die's view, the codex box, what the
    battle's two screens open over themselves (`ask_box.gd` a question, `log_box.gd` the log,
    `outcome_box.gd` how it ended), the pause menu and the loading cover (`loading_screen.gd`: it stands before a heavy screen is
    built and lifts once that screen has drawn); `mech_view_3d.gd`, `mech_rig.gd` and `mech_weld.gd` (a machine's model, its
    joints and acts from the model's sidecar, its parts welded at load); `terms.gd` (the one table of every term, its icon and colour group) and `keyword_tip.gd`
    (a term's entry, opened by a tap); the feed's effects, the predator sense and the
    skirmish's field (`hud_backdrop.gd`, `battle_backdrop.gd`, `floor_plane.gdshader`)
  - `audio/sound.gd` every sound by name; `audio/voice_lines.gd` Jenny's lines
- `tests/`: headless tests. `run_tests.gd` finds every `test_*.gd` and runs every `test_`
  method, the content validator and a headless drive of the screens among them. A run whose
  tests never ran fails. A `live_test_` method runs on the first frame, for a test that
  routes input as the engine does.
- `tools/`: each script carries its own usage notes at its head; the commands are below.
  - Generated documents: `export_vocabulary.gd`, `pages/bible_tables.py`,
    `pages/bible_merge.py`, `pages/rules_sweep_page.py`, `pages/terminology_marks_page.py`,
    `pages/tide_marks_page.py`, `pages/tier_one_bench_page.py`, `pages/mount_looks_page.py`,
    `synergy_map.py`
  - Runners: `balance.gd`, `anchor_read.gd`, `campaign_run.gd`, `battle_run.gd`, `gauntlet_run.gd`,
    `map_survey.gd`, `siege_charge_sim.gd` (the Giant Sloth's Charge tuning), `front_model.gd` (the
    choice of front on the campaign's own engine, every battle won)
  - Probes: `special_probe.gd` and `chain_probe.gd` (each with a `_read.py`),
    `reboot_probe.gd`, `behaviour_trace.gd` with `trace_compare.py`, `death_floor.gd` (where each lost machine lies),
    `walk_floor.gd` (how a walker's feet meet the floor) with `walk_port.js` (the hangar's port against the game's rig)
  - Drivers over the balance runner: `stock_loop.py`, `endgame_fours.py`, `pricing_run.py`
  - Models apart from content: `turn_loop.py`, `basics_model.py`, `shapes_model.py`, `cooldown_model.py`, `budget_model.py`, `tide_model.py`, `economy_model.py`,
    `lure_duel_model.py`, `corner_model.py` (fed by `corner_drive.gd`)
  - Pictures: `screenshot.gd`, `portraits.gd` (the Frames' stills the menus' tiles show), `die_sheet.gd`, `mark_sheet.gd`, `hero_shot.gd`, `act_shot.gd`, `gait_clip.gd`, `skirmish_clip.gd`, `yard_clip.gd`,
    `fit_sheet.gd`, `tileset_shot.gd`, `backdrop_shot.gd`, `perf_probe.gd`, `sound_smoke.gd`
  - Art: `lowforge/` builds the machines, the gate, the wall and the caches by code
    (`models_low.py`, one function a chassis; a chassis without one draws the Badger's);
    `sheet_export.py`, `foeforge/`, `placeholder_art.py`, `recolour.py`, `loot_tokens.py`;
    `marks.py` the chip marks, every SVG in `art/glyphs/` (its README the standard)
  - Sound: `soundforge/` builds every sound and the six music tracks from written recipes
  - The phone: `phone.sh` and `android.sh`, with `.cmd` launchers on Windows; `phone_watch.py`,
    a run's memory, heat and frame rate read over adb
  - The hangar page: `hangar.html`, one artifact with six tabs: Chassis, Components, Modules
    and Foes, each a tight codex-ish list whose entry opens its sheet (the raw every-field
    editor behind its toggle), with the kind's briefs and its own waiting edits beside it (a
    machine's brief is on its sheet; the Foes' formations come first: every pack a domain
    deals by tier, its grid as the fight stands it and every unit's moves at that tier, the
    scaled ones at each tier they come at, a composition edited where it is read, then the
    units and the sprites); Text, every shown text, a card an entity in reading order; and
    Models. Its motion script is `hangar_motion.js`, and the scripts that write its files are
    `hangar_data.py` (the files map, the models as glTF JSON into `build/hangar/models`, and
    the engine's rules for a pack read out of sim/ into `build/hangar/foe_rules.json`: the
    boss tiers, the threat rating by size, the ramp's span, a move's condition and aim words),
    `hangar_designs.py` (the briefs) and `hangar_text.py` (every shown text). Ryan's saved
    edits live in its database: `edits` (the sheets and the raw editor), `designs` (his notes
    on the briefs and his ideas) and `text` (his texts, marks and notes, the sheets' codex,
    flavour and lines among them).
  - Names: `check_name.py` checks a name against every machine in `content/reserved_names.json`
    and the names in content; `docs/naming.md` is the kinds of names each maker wants.
  - `spriter/.venv` is the Python the art and sound tools run with.
- `art/`: `glyphs/` every chip mark as an SVG, built by `tools/marks.py`; `models/` every glTF the engine draws, with a `<id>.rig.json` sidecar beside each
  machine (written by lowforge, read by `mech_rig.gd` and `mech_view_3d.gd`);
  `models/shapes/` the silhouette classes in each maker's metal with `muzzles.json`; `portraits/` every
  Frame's still for a menu's tile, taken off its model by `tools/portraits.gd`; `foes/`
  the combat sprites, the 16-pixel map tokens and each boss's 48-pixel picture; `loot/`,
  `terrain/`, `fonts/`; `audio/` every sound by name and `audio/voice/` Jenny's lines with
  `lines.json`. A missing foe sprite falls back to a placeholder shape; a missing sound is
  silence.
- `docs/`: one job each.
  - `rules.md` the rules as they stand; `design-bible.html` the decisions and why, with the
    questions only Ryan can settle in its section 12; `status.md` how things stand and the
    order of work; `todo.md` the tasks, one line each by who moves it; `measurements.md`
    every run a decision cites; `naming.md` the kinds of names each maker wants, a reference
    and never a list; `text_standard.md` how gameplay text is written (Ryan's standard: read
    before drafting a tip, a readout, a move line, a passive or a module's text); `name_candidates.md` the names floated on the hangar's old Names tab,
    kept as a record.
  - Generated: `vocabulary.md` (from the vocabulary), `voice.md` (every shown text Ryan has
    signed as his own, read before a session drafts shown text), `synergy_map.md` (who sets
    and who reads every status and resource), `balance.md`, `campaign_run.md`, `battle_run.md`,
    `gauntlet_run.md` and `map_survey.md` (the runners').
  - Proposals and briefs, each a design's one home until its decisions are rows and content,
    then retired to git: `briefs/` (its README says what each waits on), among them
    `briefs/foes_line.md` (the foes' line, the battle's enemy side: Ryan's direction, locked on
    25 November, the built numbers that are placeholders, the Meadow's packs and the tier-one
    bench as tables for his marks, tier one sized against the reboot, the leaders and the
    bosses as fixed entries, what is open and the order; the refit pass and the numbers pass
    it folded are in git, its head says where); `economy_pass.md` (the economy's brief: its shape as decided 16 to 18 December, Claude's
    placeholders and the order of its build) (how it was argued is the retired proposal, in git: the brief's
    head says where);
    `locked_pieces_proposal.md`;
    `tier_one_bench_proposal.md` (the tier-one components and modules on his frame of the tiers);
    `battlefield_view_proposal.md` (what the battlefield is, a display or a view of the place, on
    trial) and `shell_looks_proposal.md` (the rift's shell's five trial looks), both for his read
    running;
    `rules_sweep_proposal.md` (the
    rules sweep's limits on design space, for his marks); `bosses_proposal.md` (the
    bosses' and elites' slate); `heroes_proposal.md`; `domain_statuses_proposal.md` (the
    domains' buffs and debuffs, the purging leaders, Phased by source); `mechanics_audit.md`;
    the skirmish code audit (7 November, its order of work done 30 November), retired to git: `git show e0dc187:docs/skirmish_audit.md`;
    the battle screen audit (1 December, its bugs, Ryan's eleven calls, its structure passes, its unused list and its text done 2 December), retired to git: `git show 78a42b5:docs/battle_screen_audit.md`;
    `campaign_audit.md` (the campaign's code, 25 December) and, of the same day, `mechanics_audit.md`
    (the rules and the gameplay text against the engine, its second sweep): what was wrong, the
    questions for him and what is left.
  - Retired, in git: the vocabulary pass's proposal and its table of marks
    (`git show 07f01fb:docs/vocabulary_pass_proposal.md`,
    `git show 07f01fb:docs/vocabulary_table.md`), which is what "the proposal's section N" in
    a bible row or a code comment points at, and his marks and notes on the table, copied from
    its page (`git show a0fafbc1:docs/vocabulary_marks.json`); the targeting page
    (`git show d657a206:docs/targeting_proposal.md`) and its scenes as published
    (`git show a0fafbc1:docs/targeting_in_context.html`); the roster analysis of 14 October,
    background to some briefs (`git show a95e0a1f:docs/roster_analysis.md`); the terminology
    pass's proposal, its counts, its calls (every one settled) and his marks, whose standard is
    `text_standard.md` (`git show 0a5b913:docs/terminology_proposal.md`).
  - `sprites-enemies.html` is the sheet the map tokens are exported from; `hangar/` holds
    the hangar page's renders, pins and the text ledger (`text.json`); `looks/` look tests;
    `canvas/` design canvases.

## Running

Open the folder in Godot 4.8, or run from a
terminal. The screens are laid out for 720 by 1280 and the window expands its height to the
phone's (stretch aspect `expand`); the project draws with `gl_compatibility`, the phone's
renderer. How each screen plays is in `docs/rules.md`.

The desk machine is a Windows PC. Every command below runs as written from Git Bash in the
repo folder (`cd ~/Desktop/Code/riftgate` first); from PowerShell, wrap one as
`& 'C:\Program Files\Git\bin\bash.exe' -lc '<command>'`, and the phone scripts have
launchers, `tools\android` and `tools\phone`. Set up there: in `~/bin`, `godot` as a link to
the engine (Godot 4.8 self-contained under `%LOCALAPPDATA%\Programs\Godot`, its
settings, export templates and debug keystore in `editor_data` beside it; the watchdog
paragraph below says why a link), `godot.cmd` for PowerShell, cmd and the Python tools (the
console build by its file name, so a new build changes it too; Windows Python cannot start the
link, so a tool finds `godot.cmd` through `shutil.which`, and `GODOT` overrides it) and
`python3` as a shim (Python 3.13); a `bin` junction in each venv, so `.venv/bin/python`
resolves; `BPY_PYTHON` at `.bpy` (Python 3.11 with `bpy==5.0.1`); `PYTHONUTF8=1`;
`core.autocrlf=input`. The tests take about ten minutes
there. foeforge's `generate` and `fix` cannot run there (the to-do's Art line). The Claude
desktop app is a packaged Windows app: what its sessions write under `AppData`
(`AppData\Local\Programs` excepted) lands in a private copy Ryan's shells never see, so
shared tools live elsewhere and an install is checked from a terminal tab.

A cloud session sets nothing up by hand: the session-start hook
(`.claude/hooks/session-start.sh`, registered in `.claude/settings.json`) fetches Godot
4.8 stable's Linux build into `~/bin` and runs the first import, once in a container. Anything
that needs a window runs under `xvfb-run -a` with `--rendering-method gl_compatibility`
there. A model's textures ride in its `.glb`, and the import copies each out beside it
(`art/models/<id>_<texture>.png`, its fingerprint in the `.import`) as the file the game
draws, on any machine: a model is committed with the copies the import then writes, and a
texture a fresh import rewrites is one a model left behind, to commit and never to restore
(`tests/test_model_textures.gd` fails the build until it is committed, and on a copy whose
model no longer has its texture).

If a headless tool script errors before it calls `quit()`, Godot keeps running, so every
headless run sits in a watchdog: `perl -e 'alarm N; exec @ARGV'`. A run it stops ends in
`Alarm clock` (exit 142): a hang, or a run that outgrew its N, which is then raised. On the
desk it reaches Godot because `~/bin/godot` is a link, never a script: perl's alarm is lost
when perl execs an MSYS program such as `sh`, while MSYS starts a linked engine itself, from
its own folder, so it still finds its `._sc_`. A new build is linked with
`MSYS=winsymlinks:sys ln -sfn "$(cygpath -u "$LOCALAPPDATA")/Programs/Godot/<its .exe>" ~/bin/godot`:
the engine, never its `_console` wrapper (the alarm would stop the wrapper and leave the engine
running); a plain `ln -s` there makes a copy, which finds no `._sc_`.

A windowed run on the desk (the frame probe, the screenshots, a timing script) plays the game's
sound: `--audio-driver Dummy` keeps it silent (Ryan, 4 December), and a headless run is silent
already. A timing run writes to a file, read once it ends: from Git Bash, a Windows program
writing into a pipe stalls each frame it prints in, by 20 ms and more on the desk.

```sh
# first run, and after adding PNGs or a class_name: the import and the script class cache
perl -e 'alarm 600; exec @ARGV' godot --headless --path . --import

# the test suite (about four minutes in a cloud session, ten on the desk); read the checks'
# count, never the exit code alone
perl -e 'alarm 1200; exec @ARGV' godot --headless --path . -s tests/run_tests.gd
perl -e 'alarm 1200; exec @ARGV' godot --headless --path . -s tests/run_tests.gd -- loot rig   # only the files whose names hold one of those words

# the main menu: the campaign, the Gauntlet, a quick battle and an instant skirmish
godot --path .
```

### Documents and pages

```sh
# docs/vocabulary.md from content/vocabulary.json, after a vocabulary change
perl -e 'alarm 300; exec @ARGV' godot --headless --path . -s tools/export_vocabulary.gd
# the bible's two vocabulary tables (buffs and debuffs; keywords and their counts), after any content change
python3 tools/pages/bible_tables.py
python3 tools/marks.py                 # the chip marks: every SVG in art/glyphs/ from its shapes (needs shapely; --check fails on a stale file), then --import
# the bible republished when another session moved the live page, or a branch's bible merged with
# main's (git's line merge conflicts on every row beside one either side rewrote): a three-way merge
# row by row. BASE is the last publish both started from (for a branch, the merge base's file),
# THEIRS the saved live source with the tool's wrapper line, its trailing newline and </body></html>
# stripped (or the other branch's file); a row either side changed is never dropped, and a row it
# cannot settle keeps conflict markers and is named on stderr
python3 tools/pages/bible_merge.py BASE.html docs/design-bible.html THEIRS.html > merged.html
python3 tools/pages/bible_merge.py --self-test   # its cases, after any change to it
# who sets and who reads every status and resource, from content (--write rewrites docs/synergy_map.md)
python3 tools/synergy_map.py --write
# the roster analysis as its page (status has the link)
python3 tools/pages/roster_analysis_page.py > /tmp/roster_analysis.html
# the terminology pass's rules as a page Ryan marks on (deleted 1 December, every rule settled: build it again when a session
# has rules for his marks), from docs/text_standard.md's section 2 (and a docs/terminology_proposal.md's section 4, its calls, when one stands again); publish
# with capabilities {"db": {}, "user": {}}, his marks in its collection `marks`
python3 tools/pages/terminology_marks_page.py > build/terminology_marks.html
# the graded tide's numbers and the Meadow's packs as the page Ryan marks on (status has the link),
# from docs/briefs/foes_line.md's sections 2, 3 and 8 and content; publish
# with capabilities {"db": {}, "user": {}}, his marks in its collection `marks`
python3 tools/pages/tide_marks_page.py > build/tide_marks.html
# the tier-one bench as the page Ryan marks on (status has the link), from docs/tier_one_bench_proposal.md alone, failing
# when its tables and its counts part; publish, then declare capabilities {"db": {}, "user": {}}, his marks in its collection `marks`
python3 tools/pages/tier_one_bench_page.py > build/tier_one_bench.html
# the looks a mount could wear as the page Ryan hangs on any machine in 3D and marks (status has the link), from
# tools/lowforge/looks/mount_looks.py, content and the machines' models, into build/mount_looks/ in about a minute (--project
# as the look sheets'); publish every file there at its own path, then declare capabilities {"db": {}, "user": {}}, his marks in
# its collection `marks`
$BPY_PYTHON tools/pages/mount_looks_page.py
python3 tools/pages/rules_sweep_page.py > /tmp/rules_sweep.html   # the rules sweep's page for his marks, from docs/rules_sweep_proposal.md

# the hangar page (https://claude.ai/artifact/YAswJ7eGJ43ZFMQ6U1yhuH)
python3 tools/hangar_data.py              # writes docs/hangar/pins.json, build/hangar/designs.json, build/hangar/text.json and build/hangar/foe_rules.json (failing when ContentDB's scaling moves under the formations), and build/hangar/readouts.json (what every piece does as the game's codex prints it, the pieces each template prints on, and the codex's look: the terms as the game marks them, their colours and the codex's, which the page draws a passive, a step, a module's rule and a term's entry with, run through Godot headless, so Godot on the PATH or named by GODOT, and the project imported), checks the renders manifest, prints the files map tools/hangar.html is published with
python3 tools/hangar_designs.py --check   # every brief's hangar header, alone
python3 tools/hangar_text.py              # the Text tab's inventory into build/hangar/text.json, and its counts
python3 tools/hangar_text.py --check      # every string key in content classified, the ledger sound, and the texts the standard's lints flag
# after Ryan writes on the Text tab or a sheet's codex and flavour: save the `text` collection with ArtifactData's list (out_dir build/hangar/text_inbox), then
python3 tools/hangar_text.py --fold build/hangar/text_inbox --dry   # what it would change; without --dry it writes his texts into content, his marks into docs/hangar/text.json and docs/voice.md, and prints his notes
# a design session's first step: save the `designs` collection (his notes on the briefs, from a tab's Briefs or a machine's sheet, and his ideas) the same way (out_dir build/hangar/inbox), then
python3 tools/hangar_designs.py --fold build/hangar/inbox --dry     # what it would fold; without --dry it writes the briefs and prints the batch that clears them
# a render round: pictures into docs/hangar/renders/<chassis>/, the entry in docs/hangar/renders.json, republish.
# After Ryan edits on a sheet or the raw editor (each tab's Waiting lists them): pull `edits`, apply by hand, test, commit, republish, clear the documents.
python3 tools/check_name.py "Storm Kite" Aurochs        # a name against the reserved machines and the names in content (docs/naming.md)
```

### The runners

```sh
# the anchor read: every fight of a tier at its rating (a lone flanker one machine, a hunter's
# pack two, a formation three, an elite and a boss four), by the greedy bot, hull lost as a
# share of a squad of four's: the measure the numbers pass sizes against. It prints markdown
# and writes no file. About a second a fight; split the kinds across cores with only= or kinds=.
# Under each kind's mean it says who paid: each machine's own hull lost a fight, and its wrecks.
# Every squad of the pool is the draw (squads=0, the default): a count of them is uneven by
# machine, and five of the fifteen fours had the Honey Badger in four and the Cottonmouth in two
perl -e 'alarm 3400; exec @ARGV' godot --headless --path . -s tools/anchor_read.gd -- pool=badger,skua,storm_petrel,prairie_dog,cassowary,cottonmouth seeds=5 kinds=patrol
perl -e 'alarm 3400; exec @ARGV' godot --headless --path . -s tools/anchor_read.gd -- pool=badger,skua,storm_petrel,prairie_dog,cassowary,cottonmouth seeds=2 kinds=formation
perl -e 'alarm 3400; exec @ARGV' godot --headless --path . -s tools/anchor_read.gd -- pool=badger,skua,storm_petrel,prairie_dog,cassowary,cottonmouth seeds=2 kinds=elite,boss
#   machines=3 reads every fight with that many machines whatever it is rated: the first battle's trio against a true four
#   refit=finds=2 reads a squad a few battles into its tier (two basic guns a die swapped for tier-one finds); life=150 and blows=115 a leader's hit points and attack at that share of content's: the block a leader would stand at a Convergence on
#   refit=face=<id>:power=2:strikes=2:heat=5 rewrites one piece's entry for the run (its numbers, a keyword's, its tier), a part a piece: the tier-one bench's spec is docs/briefs/foes_line.md, section 6
#   "packs=goblin*2;goblin*3+mandragora@2;treant*2@3" reads hand-made packs, a rating after @ (machines=1: each met by one machine), to size a pack before it is content; "foe=treant:hp=9:armour=0" lays one foe's numbers for the run
#   only=id,id reads those compositions or bosses alone; tier=, ramp=; refit=<spec> lays a
#   what-if over content for the run (refit=barrier=none, the Barrier basic off the stock dice);
#   blows=80 sets every elite's and boss's attack to that share of content's, in hundredths

# the balance report into docs/balance.md: every chassis alone, the starting team and each
# maker's team against every pack, each domain's formation at each tier and the party, random
# and greedy over 200 seeds a cell (on the desk at 33 rows by 101 packs, about a hundred hours
# on one core and twenty-seven in four parts)
perl -e 'alarm 518400; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --seeds 200
# on several cores: --part i/n runs every n-th cell into its --json (i counts from 0: 0/4 to 3/4,
# and one out of range is refused), and --merge writes the report from the parts (the same
# options on every part and the merge; a part may itself be split, 0/16, 4/16, 8/16 and 12/16 being 0/4)
for i in 0 1 2 3; do perl -e 'alarm 129600; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --seeds 200 --part $i/4 --json /tmp/part$i.json & done; wait
perl -e 'alarm 600; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --seeds 200 --merge /tmp/part0.json,/tmp/part1.json,/tmp/part2.json,/tmp/part3.json
# its options (the script's head has each in full):
#   --seeds N, --policies random,greedy (blind and planner too; the planner costs about four
#     greedy fights a fight, so run it on the team rows), --out path, --json path
#   --rows badger,team     only those rows; --team badger,kite adds a row of exactly those machines,
#     an id with its branch picks after an @ as a Frame's kit in the main menu fields them (--team mole@glacial, row team:mole@glacial)
#     and a tier after a # (--team nemesis#3: the tier's lift with no pick, to read a branch's row beside);
#     one of each chassis, so a team naming one twice is refused unless --repeat-chassis asks the what-if
#   --packs big | rank_and_file | elites | "treant x1,finale"   only those packs, by the JSON's ids;
#     --pack goblin:4+mandragora:2 adds a composed pack; --boss-tiers the bosses by tier; --noparty
#   --trace "kite|goblin x4|greedy|3"   plays that one fight and prints its log
#   --module tactical_databank          every row beside its twin with that module fitted
#   --powers   the greedy and the planner play every cell again with two of the commander's powers,
#     each seed its pair, dealt in blocks of as many seeds as content runs powers (sixteen now),
#     every power twice a block, so run whole blocks (192 seeds, not 200): the win rates gain those
#     rungs with powers, and a section reads each power's lift over the same seeds bare and the
#     bot's uses of it a fight
#   --fit badger=ram_frame,tactical_databank   those modules on every machine of that chassis
#   --set components/arc_fault_cannon/face/keywords=[]   one content value replaced for the run,
#     under components/, chassis/, modules/ or foes/; never validated
#   --bump armour:5 (more of a stat on every machine), --damage F (every blow scaled), --nopassive
#   personas: --cool-above 50 (heat kept under half the maximum), --shield-ahead (a standing
#     shield valued by the blows it turns next round), --guard 0.05 (a block at a twentieth of its worth)
#   what-ifs: --overheat 2 (hull burnt a point past the maximum), --overheat-corrupt 1,
#     --pilot whip_scorpion=1 (heat gained as each round opens)
#   --refit SPEC   the numbers pass's what-ifs over the run's content (sim/refit.gd), comma-separated:
#     hotter=N (every weapon N heat more, negative for cooler), top=N (the basic guns that deal
#     more than the plainest make N more heat), foehp=N (every foe a tier-one formation fields
#     that is no massive has N more hit points), barrier=cooldownN (the Barrier basic sits out N
#     rounds once spent), barrier=heatN (it costs N heat), barrier=none (it leaves the stock
#     dice, the Armoured basic in its slot)
# two reads in the matrix's place, printed, and written to --out when one is given:
#   --packs promise   every patrol, formation and elite composition at each tier, fought by the
#     default four cut to its threat rating, one short and one over (forty minutes at 30 seeds)
#   --packs curve     the same against the four cut to every size from one to four: each cell's
#     band (free, a decision, a wall), hull lost, rounds and stalls (two minutes a seed); --team
#     reads another team in that cut order, and --tiers, --sizes, --domains and --ids narrow it
#   --packs rating    every patrol, formation and elite composition and every boss with its escort
#     at the --tiers given (one by default), each fought by squads of exactly its rating, every run
#     of that many in the --team pool's order; each cell won, rounds and hull lost as a share of a
#     four's hull beside the budget for its rating (about a minute a domain at 5 seeds, greedy)
perl -e 'alarm 7200; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --packs promise --seeds 30 --policies greedy --out /tmp/promise.md
perl -e 'alarm 7200; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --packs curve --seeds 30 --out /tmp/curve.md
perl -e 'alarm 3600; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --packs rating --seeds 5 --policies greedy --out /tmp/rating.md

# the campaign runner into docs/campaign_run.md: whole runs played headless by a plain player
# (the front nearest to falling, the map's defence rule, the greedy rung). --runs N, --seed S,
# --policy random, --shape KIND, --out path, --refit and --guard as above; --trace SEED prints one run;
# --muster plays the map by the player that gathers instead (BattleBot.Rule.MUSTER): each pack, in the
# order it reaches the wall, its threat rating's count of the nearest machines, the unsealed boss first
perl -e 'alarm 3600; exec @ARGV' godot --headless --path . -s tools/campaign_run.gd -- --runs 40

# the battle runner into docs/battle_run.md: one battle of a run (--convergence 1, the second, by
# default; --tier 1) played whole by squads (--squad a,b,c,d, repeatable), --seeds a domain and squad,
# the map by the player that gathers (--rule muster, or defence), --domains to narrow; each cell won,
# the gate fallen, wiped, the Rupture reached, the hull and the wrecks, and a ledger of every fight
# (about twelve minutes on one core). The field's trial dials are read from the environment as
# the game reads them (RIFTGATE_STRIKE=10 before the command, say), and --whole is a what-if on
# the map's player: it never fights a pack one short at the wall. The report names either.
perl -e 'alarm 3600; exec @ARGV' godot --headless --path . -s tools/battle_run.gd -- --seeds 20

# the Gauntlet's runner into docs/gauntlet_run.md: whole Gauntlet runs played headless
# by a plain player. --runs N, --seed S, --policy random|planner, --team a,b,c, --out path;
# --trace SEED prints one run. In four parts, then the merge:
for i in 0 1 2 3; do perl -e 'alarm 7200; exec @ARGV' godot --headless --path . -s tools/gauntlet_run.gd -- --runs 40 --part $i/4 --json build/gauntlet_$i.json & done; wait
perl -e 'alarm 600; exec @ARGV' godot --headless --path . -s tools/gauntlet_run.gd -- --merge build/gauntlet_0.json,build/gauntlet_1.json,build/gauntlet_2.json,build/gauntlet_3.json

# the map survey into docs/map_survey.md: generated maps measured (each ground's share, the
# water, the horde's narrowest crossing, the phases each way of moving takes, the relief), then
# every shape compared (about fifteen minutes). It defaults to a 9 by 20 field: pass
# --width 20 --height 12 for a battle's own, with --out to keep docs/map_survey.md.
# --type KIND (steppe, river, delta, badlands, city, gorge), --seeds N, --move M; --show SEED prints one map as text
perl -e 'alarm 2400; exec @ARGV' godot --headless --path . -s tools/map_survey.gd -- --seeds 200
```

### Loops, models and probes

```sh
# a balance loop: a copy of the project under build/loops/<name> with one lever moved in its
# content (`levers` lists them), the balance runner on the team rows at 30 seeds in four
# processes, the campaign report unless --no-campaign, and a summary; `compare` lays loops side
# by side. --policies, --packs, --rows, --team, --set, --fit and --alone pass through. Half an
# hour on four cores; a direction, never a band. GODOT names the binary if needed
python3 tools/stock_loop.py run blows --lever blows_by:rf=1.5,massive=1.33,hero=2 --policies random,greedy
python3 tools/stock_loop.py run fours --packs big --rows team:badger+clydesdale+kite+dingo --team badger,clydesdale,kite,dingo
python3 tools/stock_loop.py run built --packs big --set 'chassis/badger/loadout/0="polarity_projector"'
python3 tools/stock_loop.py compare base blows
# the endgame fours: five squads of four fitted up to tier two, through the loop driver
# (random and greedy at 30 seeds; --campaign adds the campaign)
python3 tools/endgame_fours.py endgame30
python3 tools/endgame_fours.py --json > build/endgame_fours.json   # the squads, for chain_probe's --squads
# the pricing run: every stocked piece knocked out of its team row, every slottable component
# and module through the same hardpoint of the benches (BENCHES in the script), every attack a
# heat class up, each variant one balance-runner process, greedy at 30 seeds. `plan` prints the
# variants, `run` is resumable, `summarise` writes build/pricing/<name>/summary.md. --parts
# knockouts,ladders,modules,heat, --benches, --tiers, --packs all|tiers|tier2|tier3, --knock
# basic, --pieces, --modules, --numbers, --shapes, --bench-stocks, --set path=json
python3 tools/pricing_run.py plan
python3 tools/pricing_run.py run prices
python3 tools/pricing_run.py summarise prices
# the vanilla ladder: a flat heatless gun of each shape across numbers and heat on a cold bench and a hot one
python3 tools/pricing_run.py run vanilla --parts vanilla,vanillaheat,ladders --benches prairie_dog,buzzard --pieces flak_cannon,stoker

# models apart from content, seconds each
python3 tools/turn_loop.py --seeds 2000            # the campaign's turn loop from sim/campaign.gd's constants, every battle won: the pressure the fronts put on the cities
python3 tools/turn_loop.py --seeds 2000 --widen 3  # with a rift that steps a tier up once it has bled its city three times
perl -e 'alarm 2700; exec @ARGV' godot --headless --path . -s tools/front_model.gd -- --seeds 200   # the choice of front on the campaign's own engine, every battle won: the fronts a gate chooses, the cities fallen and the domains beaten, by the player's guard and pick, and a domain aimed at against a front picked at random (about twenty minutes; --trace SEED --guard N --pick any|oldest|chase|<domain> prints one run)
python3 tools/basics_model.py                      # the stock guns against rank and file: shots to kill, the gun that deals one more by its heat, the rider ladder, a bench of guns by its spends to kill five marks
python3 tools/shapes_model.py                      # a gun's shape against a formation of two ranks: Spread, Penetrate, a split and Indirect beside the vanilla, by its heat
python3 tools/cooldown_model.py                    # a big gun on a die among tier-one basics, priced in heat and a cooldown, against tier one's elites and big bodies: plain play, rerolls fishing for it, two copies (--bench heat: what a point of heat costs on a die; --bench basics: the list's guns in the gun's place; --seed: a second sample; --die vanilla: the vanillas the first runs had)
python3 tools/tide_model.py                        # what the tide asks of four machines on the long wall: packs sent, packs that struck and gate lost by the count, the pace, the depth, the mouths and the graded tide, fights for free (the coverage behind docs/tide_proposal.md)
python3 tools/budget_model.py                      # what a fight costs a squad under the reboot, as the hull budget counts it: a horde, a massive in front, a lone flanker, a pack and an elite by blow and hit points, and how far it tracks the bot
python3 tools/economy_model.py                     # the campaign's economy as decided, apart from content: what a won battle brings, the shelf's prices in wins, a clean run's purse, what a run finds by the bench's size, a losing run's bands, the performance bonus (--caches, --hardpoints)
python3 tools/lure_duel_model.py                   # the lure tank's drone under the reboot (the bible's White Rhino row; its brief in git: git show c607809a:docs/briefs/minerva_lure_tank.md): a squad of three against five of tier one's packs, the cage as Ryan wrote it, opened by another Frame's aim, or free, with the tank's edge, its lure and its seal by turns; --rework sets Ryan's two ideas of 11 December beside the built field, --enforcer the control kit of 14 December (docs/measurements.md)
perl -e 'alarm 300; exec @ARGV' godot --headless --path . -s tools/corner_drive.gd -- polar_bear,clydesdale,ammit   # a walker's legs and one of the map's cornering moves into build/corner/ (--fit for another hex size)
python3 tools/corner_model.py polar_bear clydesdale ammit   # can a walker's feet stay planted through that corner at its own cadence: the walk's own landing against a planned one, and what longer legs, a freer hip or a shorter stance buy (A new walker, step 6)
perl -e 'alarm 3600; exec @ARGV' godot --headless --path . -s tools/siege_charge_sim.gd -- --seeds 10   # the Giant Sloth's Charge tuning (Ryan, 1 December): the bot's tier-three fights record its rolls, buffs and gun uses, replayed under each Power a buff (--buffs 1,2) and Power a Charge (--steps 2,3,4,5,6): the first Charge, the first lights, the gun's uses by level (--squads plain,support, --out)

# how often each foe special fires: every third starter trio against each domain's formation,
# each boss and each hero alone, as built or with a condition named in OPENED read as true;
# --heat N scales the foes' heat stacks, --only peak,magma keeps the cells named; four parts, then the reader
perl -e 'alarm 3000; exec @ARGV' godot --headless --path . -s tools/special_probe.gd -- --out build/special_0.json --part 0/4 --seeds 10 --step 3
python3 tools/special_probe_read.py build
# the machines the reboot reaches, one at a time (its first read, the reboot machines proposal, in git: `git show 302d6a4c:docs/reboot_machines_proposal.md`): each
# chassis first in a squad beside the Honey Badger, the Prairie Dog and the Cassowary, against
# tier one's formations and elites, or its bosses with --bosses; --only narrows the roster,
# --whatif kite_bot|kite_mends lays a lean over the fight, --branches defence,striker fields the
# machine with those upgrade picks; about seven minutes in four parts of the roster
perl -e 'alarm 3000; exec @ARGV' godot --headless --path . -s tools/reboot_probe.gd -- --seeds 8 --only polar_bear,storm_petrel,kite
perl -e 'alarm 3000; exec @ARGV' godot --headless --path . -s tools/reboot_probe.gd -- --bosses --seeds 6 --only storm_petrel --branches striker,striker
perl -e 'alarm 3000; exec @ARGV' godot --headless --path . -s tools/reboot_probe.gd -- --bosses --seeds 6 --only kite --whatif kite_mends
# formations back to back: every starter trio (--squads fours, or a JSON file of squads) against
# one domain's formation up to nine times in a row, hull and wrecks carried, the shield full as
# each fight opens; --density F scales the formation; four parts, then the reader
perl -e 'alarm 5400; exec @ARGV' godot --headless --path . -s tools/chain_probe.gd -- --squads trios --seeds 2 --out build/chain_0.json --part 0/4
python3 tools/chain_probe_read.py "starter trios" build/chain_0.json build/chain_1.json build/chain_2.json build/chain_3.json
# the behaviour trace, for a change that must change nothing: stock and fitted teams against
# every composition, boss and spawn at each tier, an md5 a line. Run it on the tree before (a
# worktree) and on the change, four parts each (the random fights' two parts in about five
# minutes, the greedy's two in about eighteen), then compare: every fight's log the same and every
# fight's event count the same means nothing the engine or the bot plays moved; records that part
# at their first event mean the saved state's shape changed (a key cut, a status's tag added), so
# read one fight whole on both trees (--fight) and strip the keys you cut or added; a log that differs names
# the fights where the play moved, to be read and named in docs/measurements.md. Trace the two
# trees one after the other: on 7 December a --fight run on each tree, started together, stalled
# twice in three tries (one process spinning, its memory climbing; the cause unread), where each
# alone, or two on one tree, ran in seconds.
for i in 0 1 2 3; do perl -e 'alarm 3000; exec @ARGV' godot --headless --path . -s tools/behaviour_trace.gd -- --out build/trace_$i --part $i/4 & done; wait
cat build/trace_{0,1,2,3}.hash > build/trace.hash; cat build/trace_{0,1,2,3}.log > build/trace.log
python3 tools/trace_compare.py build/trace_before build/trace           # logs, event counts, records by policy
godot --headless --path . -s tools/behaviour_trace.gd -- --out build/fight --fight "<id from a .log's ### line>"   # one fight whole
python3 tools/trace_compare.py --records build/fight_before.hash build/fight.hash --strip locked,allies   # the keys cut or added, accounted for
```

### Screenshots

```sh
# a scene to a PNG at 720x1280 (needs a window); a third argument poses the screen first
godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/skirmish/skirmish_screen.tscn shot.png codex
godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/battle/battle_screen.tscn shot.png route
godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/gauntlet/gauntlet_screen.tscn shot.png hangar
godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/main_menu.tscn shot.png squad
RIFTGATE_SHOT_H=1616 RIFTGATE_SAFE=80,48 RIFTGATE_SHOT_SCALE=1.5 godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/battle/battle_screen.tscn phone.png
# Skirmish poses: codex, mechcodex, dieview, termtip, hold (the second die's readout), mechhold, foehold,
# mechtap, foetap (a machine's and a foe's readout, as a tap opens them),
# confirm, lock, touch, pair, pair_spread (RIFTGATE_FOES=gel:2,goblin:3), swaphome, acquire,
# strike, enemyturn, plaque, lure_all, rage, repick (RIFTGATE_FOES=wolf:3), columns
# (RIFTGATE_FOES=goblin:4,mandragora:4), chips, essence (RIFTGATE_TEAM=ammit,badger), stores
# (RIFTGATE_TEAM=badger,nemesis,cassowary,swallowtail), heat, foeheat, rhino (RIFTGATE_TEAM=white_rhino,badger; RIFTGATE_RHINO_TAP=mech or foe opens the Rhino's
# readout or its Sprite's), swallowed, undo, reboot,
# rebootdrag, rounds, logfull, killed, keywords, menu, settings, trials, quit, colours,
# groundtear, and the feed's feed_scanbox, feed_databox, feed_readout,
# feed_levels, feed_recalc, feed_wobble, feed_tear, feed_signal; the commander's powers: powers
# (RIFTGATE_POWERS=lock_in,feint: a die locked in, the ranks traded and both slots dark), poweraim (a
# power in hand), powerfoe (RIFTGATE_POWERS=paint_target: one aimed at a Sprite in hand), powerwait
# (RIFTGATE_POWERS=decoy: a Decoy waiting on its Frame), powerpick (RIFTGATE_POWERS=direct_order: its
# chooser), powerread.
# Battle poses: select, route, hold, boss, ground, plan_play, execute, endask, inspect, hunter,
# hunted, draft, carry, north, queue, attack, predict, caught, flyer, caches, cachesflat, zoom,
# zoomlast, codex, formation, foecodex, resolve, rift, shell, tear, peak, fracture, elite, foe, wallpack, bosstap, cachetap,
# onprops, logfull, engage, contact, bosscontact, menu, settings, trials, tune.
# Gauntlet poses: draft, picked, hangar (RIFTGATE_SHOT_H=3000 shows the stores at its
# foot), chooser, fight, track, rewards, over.
# Main menu poses: the title (no pose), a page by its name (campaign, gauntlet, battle, skirmish,
# squad, codex), kit (the first Frame fielded), fit (what its first hardpoint may take), sprites and
# keywords (the codex's other tabs), chooser (the quick battle's domains), seed (its keys),
# compositions (the instant skirmish's), settings, loading (the cover held up over the title).
# Campaign poses (res://game/campaign/campaign_screen.tscn; RIFTGATE_SEED picks the run,
# RIFTGATE_TEAM its three Frames): draft, picked, hub (the menu over the yard), map, convergence
# (the band's sheet), chosen, briefing, battle, report, offer, hangar, frame (a Frame's page), stores
# (the inventory), basics, shelf (procurement, the showroom; RIFTGATE_SHOT_ITEM=chassis, component or
# module chooses the first of that kind), intel, engineering, chooser (a hardpoint's pieces), upgrade,
# standdown, lateoffer (a later maker's three kinds), late (a city fallen, a final set), capital,
# latehub, over.
# From any main menu or campaign pose RIFTGATE_SHOT_TAP="HANGAR,INVENTORY,#2" goes on by tapping each
# in turn: a button, a tile or a card by its word, or the page's nth tile.
# The tool's switches: RIFTGATE_SHOT_FRAME=<n> picks the capture frame, to catch an animation
# mid-flight; RIFTGATE_SHOT_H=<design height> renders a taller glass (a 1080x2424 phone is 1616)
# and RIFTGATE_SHOT_SCALE=1.5 at its pixel density (the PNG comes out 1080 wide);
# RIFTGATE_SHOT_WINDOW=1 puts the scene in the window itself, through the project's own stretch
# (with --resolution 1080x1920 for a 1080 phone's density);
# RIFTGATE_SHOT_ZOOM=<z> zooms a battle pose on its first machine; RIFTGATE_HOLD_ENTRY=<place>
# picks the entry the hold pose shows; RIFTGATE_PEAKS=<n> gives the tear pose more peaks;
# RIFTGATE_REVEAL_T=<seconds> pins the boss reveal's frame (bosscontact). The shell pose stands
# the rift's shell as RIFTGATE_SHOT_CRACKS says: a count of Fractures landed long since (two when
# unset), a count and "f" for the last one caught landing ("1f"), or "burst" for the Rupture, each
# caught RIFTGATE_SHOT_AGE seconds in (0.3); RIFTGATE_SHOT_NEED is the Fractures the Rupture takes
# (three), and RIFTGATE_SHELL_LOOK the look (below).

godot --path . --rendering-method gl_compatibility -s tools/die_sheet.gd -- build/die_sheet.png   # the die's iconography on one sheet, at the phone's density (a second argument sets another)
xvfb-run -a godot --rendering-method gl_compatibility --path . -s tools/mark_sheet.gd -- build/mark_sheet.png   # every chip mark on its chip at the phone's density, large beside it, with its terms
perl -e 'alarm 120; exec @ARGV' godot --headless --path . -s tools/backdrop_shot.gd -- build/backdrops 540 330 86   # the skirmish's backdrops, every domain on every ground (size and horizon in art pixels)
xvfb-run -a godot --rendering-method gl_compatibility --path . -s tools/tileset_shot.gd -- tilesets.png [frame]   # every domain's tileset side by side with a joined range of each look of wall, in the view RIFTGATE_MAP_VIEW names
godot --path . --audio-driver Dummy --resolution 360x640 --rendering-method gl_compatibility --disable-vsync -s tools/perf_probe.gd              # the battle map's ms per frame and draw calls, at zoom 1 and full zoom, panned, gliding as a cutscene glides it, a machine in hand, let go, the squad past the edge with its tags up and a fight open over it, each split by the frame log (PerfLog) with its pose's longest settling frame, after the screen's opening time
godot --path . --audio-driver Dummy --resolution 360x640 --rendering-method gl_compatibility --disable-vsync -s tools/perf_probe.gd -- skirmish  # the skirmish's, with each machine's view
```

### Switches

Each is an environment variable read as a run starts. "Standalone" is a scene run by itself
(the screenshot tool, or `godot --path . <scene>`), not from the main menu.

```sh
# What a standalone run fields
#   RIFTGATE_TEAM=badger,clydesdale,kite,baboon   the team (the standalone skirmish and battle screens); in a skirmish an id may carry its branch picks, macaque@duelist+duelist
#   RIFTGATE_FOES=warrior,goblin:3,cleric         the skirmish's foes by id and count, heroes included
#   RIFTGATE_BOSS=1                               adds the faction's boss to the skirmish
#   RIFTGATE_POWERS=recalibrate,retask            the commander's powers a scene run alone brings (skirmish, battle, Gauntlet), none for none; content's first two by default
#   RIFTGATE_COLUMNS=4                            the width of the skirmish's formation
#   RIFTGATE_TERRAIN=<ground>                     dresses the skirmish's field for that ground
#   RIFTGATE_PAINT=badger:ff8800/223344,kite:ffffff   repaints machines in the skirmish (primary/secondary)
#   RIFTGATE_FACTION=meadow|waste|marsh|peak      the battle's enemy domain
#   RIFTGATE_MAP_KIND=gorge, RIFTGATE_SEED=<n>    the battle's map shape (none draws one by the seed) and its seed (7)
#   RIFTGATE_TUNE=1                               the battle screen's development knob panel
# What any run looks like
#   RIFTGATE_SKIRMISH_CONTROLS=bottom|middle      the skirmish's controls, over the saved setting
#   RIFTGATE_MAP_VIEW=left|bottom                 the battle map's turn, over the saved MAP VIEW (the wall at the left, or at the bottom)
#   RIFTGATE_MAP_LOOK=terrain|projection          what the battlefield is made of, over a debug build's saved MAP LOOK (the trial: docs/battlefield_view_proposal.md)
#   RIFTGATE_SHELL_LOOK=wall|pylons|bramble|dome|ground|storm   the rift's shell, over a debug build's saved BARRIER (the trial: docs/shell_looks_proposal.md)
#   RIFTGATE_HUD=green|amber|blue                 the HUD colour
#   RIFTGATE_AA=off|fxaa|msaa2|msaa4              the AA mode (the player's SETTINGS, AA MODE; MSAA 4X by default)
#   RIFTGATE_SAFE=<top>,<bottom>                  keeps a phone's safe bands clear
# Numbers on trial (a what-if over content, never a decision)
#   RIFTGATE_SENDS=3                              the packs every mouth sends at a peak, the rift and each open tear, 1 to 4, 2 the game's
#   RIFTGATE_STRIKE=10                            what a pip of threat rating strikes the wall for, 5 the game's
#   RIFTGATE_PACK_BONUS=100                       what a pack pays the Rupture meter as it falls, on top of its rating, in hundredths of a pip, 50 the game's
#   RIFTGATE_FIELD_DEPTH=14                       the field's rows from the rift to the wall, 10 to 24, 12 the game's
#   RIFTGATE_PHASED=at_once                       a machine's Phased at once until the round ends, round_end the game's (Phased as the round ends, through the next)
# The same on the phone, a debug build's SETTINGS, TRIALS, each read as the next battle starts,
# with no relaunch. The page holds what is tried in person and nothing else:
#   SENDS (1, 2, 3), STRIKE (10, 5, 3), PACK BONUS (NONE, +½, +1),
#   FIELD DEPTH (12, 14, 16), PHASED (ROUND END, AT ONCE), with the Phase Inducer, a tier-two
#   component, to set it for testing
# and over them SET: GAME'S OWN sets each of those five back to the game's own. Under them, three
# looks read at once and set on their own rows alone: SMOOTH (the 2D's edges hard, or under MSAA 4X),
# BARRIER (the rift's shell: WALL, the game's, or PYLONS, BRAMBLE, DOME, GROUND, STORM) and
# BARRIER DEMO (the shell run through its Fractures and its Rupture over and over, whatever the
# battle's own stands at, to judge a look running)
# The runners' what-ifs, with no dial on the phone
#   RIFTGATE_REFIT=hotter=-1                      any spec the runners' --refit takes, read as the game starts
#   RIFTGATE_OVERHEAT=2                           the hull an overheat burns a point of heat past the maximum, 1 the game's
#   RIFTGATE_OPENING=1                            how many more of their own moves from the wall the first packs stand, 0 to 3
#   RIFTGATE_BEATS=3                              the Rupture meter's size in beats of the tide, 1 to 6, 2 the game's
#   RIFTGATE_LEADERS=20                           an elite's and a boss's hit points that many hundredths more for each Convergence past its tier's first, three steps at most, 0 the game's
# A thing fired constantly, to judge it running (=1 unless a value is shown)
#   RIFTGATE_FEED_DEBUG       the skirmish feed's analysis events and the ground tears (any run)
#   RIFTGATE_PULSE_DEBUG      END TURN pulsing, on the map and in a fight (any run)
#   RIFTGATE_SEAL_DEBUG       a model's form held and let go in turn: the Polar Bear's seal, the Clydesdale's batteries, the Macaque's stances one at a time (any run; =<seconds> past 1 holds each that long)
#   RIFTGATE_ACT_DEBUG        one foe after another lit as the acting foe (skirmish)
#   RIFTGATE_DRONE_DEBUG      every White Rhino's Enforcer kept busy: out of the bay, round one Sprite after another with a zap each lap, home every fourth hop (skirmish)
#   RIFTGATE_FIELD_DEBUG      the first White Rhino's field fired at one Sprite after another, its turret turned onto each as a use turns it, the beam reaching from its prongs, its ring held a beat and let go (skirmish)
#   RIFTGATE_RAGE_DEBUG       every machine with a rage form (the Nemesis) opens each turn at its heat maximum, so it rages every turn (skirmish)
#   RIFTGATE_PREY_DEBUG       the predator sense kept on (skirmish)
#   RIFTGATE_PLAQUE_DEBUG     the plaque with one move name after another (skirmish)
#   RIFTGATE_ALOFT_DEBUG      every foe drawn as out of the dice's reach; RIFTGATE_FOES=roc:1 is the real thing (skirmish)
#   RIFTGATE_DRAIN_DEBUG      a drain announced on the REROLL button and flashed; RIFTGATE_FOES=mandragora:2 is the real thing (skirmish)
#   RIFTGATE_PREVIEW_DEBUG    a rally's pulsing preview chip on every foe showing a blow; RIFTGATE_FOES=wolf:4 is the real thing (skirmish)
#   RIFTGATE_HIT_DEBUG        a blow on a machine every second and a half: hull, shield, armour, a loss (skirmish)
#   RIFTGATE_DEATH_DEBUG      the team lost a machine at a time, each lying a beat and a half once down, then stood up again (skirmish)
#   RIFTGATE_NEEDLE_DEBUG     one Sprite after another struck and the Echidna's Sonic Needle laid in it a beat later (SkirmishScreen.NEEDLE_AFTER), its beads flaring in turn, every fourth time its whole bristle firing the bolt at all of them; RIFTGATE_TEAM=echidna,badger brings one (skirmish)
#   RIFTGATE_ABILITY_DEBUG    an ability's chip on every unit that has none (skirmish)
#   RIFTGATE_MINE_DEBUG       a Mine of 3 on every foe as the fight opens (skirmish)
#   RIFTGATE_ESSENCE_DEBUG=12 that much Essence on every machine that banks it (skirmish)
#   RIFTGATE_PEAK_DEBUG       Rift Pressure peaking every enemy turn (battle)
#   RIFTGATE_ROUND_DEBUG      the enemy's turn's view over and over while the map rests: the glide out to the whole field, ROUND N with the rift's gauge a tick from where it stands, the seam growing a round's worth, then a strike on the wall, each mouth's nearest packs bursting in, the newest tear opening, a hunt and a catch, each in its turn at ENEMY PACE, and the glide home; nothing in the battle moves (battle)
#   RIFTGATE_OVERHEAT_DEBUG   every machine whose shield stands wears the pulsing Broken an overheat would bring, its shield shattering every 2.5 s (skirmish)
#   RIFTGATE_GLOW_DEBUG       every die glowing as it does when a condition on it is met, on the tray and in the whole die's view (skirmish)
#   RIFTGATE_FULL_GLOW_DEBUG  every store whose bar glows while full (the Cassowary's Spun Up) held full, glowing and pulsing (skirmish)
#   RIFTGATE_ROUND_CUE_DEBUG  the round's turn on the fight's header every three seconds: the tag swelling white, its rings, the sweep along the bar's foot (skirmish)
#   RIFTGATE_STALL_DEBUG      one foe after another losing its action to a stun every two seconds: the lurch caught short, its Suppressed chip flaring, the name rising, the refusal (skirmish)
#   RIFTGATE_TURN_END_DEBUG   a made-up turn's end on the next machine every eight seconds, a step a beat (Ablate, Regenerating, Coolant, a Knell's stack and its strike, a seal's heat, a burn), then a foe's Ablate and Regenerating (skirmish)
#   RIFTGATE_SPEND_DEBUG      a made-up spend's own steps on the next machine every five seconds, a beat each, a pause for its fire between its price and its heat: a Corrupted bite then the heat and the shield it stands up; a shield cost then heat past the maximum; a hull cost then its heat (skirmish)
#   RIFTGATE_GAUGE_DEBUG      the top bar's gauges moved in turn every 2.2 s, each flashing as a change does, the gate's as a loss (battle)
#   RIFTGATE_SUMMARY_DEBUG    a fight's summary over its outcome played again every four seconds, a formation's fall standing in where the fight paid nothing and the boss's drop where it dropped nothing (battle)
#   RIFTGATE_CACHE_DEBUG      a cache of every kind beside the team and by the rift (a new battle)
#   RIFTGATE_WRECK_DEBUG      a wreck of each of the team's chassis beside it, let go every four seconds (a new battle)
#   RIFTGATE_SHELL_DEBUG      the rift's shell cracking a stretch every 1.2 s through all seven, then bursting; a trial look (RIFTGATE_SHELL_LOOK) a Fracture every 2.4 s, then its Rupture (battle; a debug build's BARRIER DEMO does the same)
#   RIFTGATE_BLEED_DEBUG      the whole field given to the painted world (any run)
#   RIFTGATE_ACTS_DEBUG       every act of a model back to back (=<act name> loops one)
#   RIFTGATE_MOVE_DEBUG       every machine driven constantly: walks, wheels, treads, held poses
#   RIFTGATE_MOVE_DEBUG=stop  every machine through a move of the map's own, stood two seconds and again: a walker pulling away and squaring up as it stops, a takeoff and a landing
#   RIFTGATE_COUNT_DEBUG      every count display (the Cassowary's capacitor) counting up a part a second from none lit to all, then falling
#   RIFTGATE_SPIN_DEBUG       every status's spin held in turn, then let go
#   RIFTGATE_HEAT_GLOW_DEBUG  every heat glow (the Puffin's shield-lit parts) run from no heat to past its maximum and back, every 12 s
#   RIFTGATE_YARD_DEBUG       the campaign's staging ground with no waiting: a Frame called out or back the moment the last has stood down, the pad's flyer kept flying, and its wheels, crane and trains never held (the campaign's menu)
#   RIFTGATE_YARD_SCENE=rail,night,busy,foot   the staging ground's scene by its parts, any of them in any order: yard, rail, range or airfield; dawn, day, dusk or night; busy or rush; foot, mast, roof or air (unnamed, a part is the run's step's own)
#   RIFTGATE_SHOWROOM_DEBUG   the campaign's showroom showing each item on its shelf over the turntable in turn, nine seconds apart
#   RIFTGATE_TABLE_DEBUG      the campaign's projection table showing every state at once: a rift of each tier, one of them a final, a gate half down, a city fallen and its horde on the road (mission select)
#   RIFTGATE_LOADING_DEBUG    the loading cover held up, its ring turning, six seconds past each build it stands over (a mode opened from the main menu, the campaign's battle and the return from it, a Gauntlet's fight)
# A look compared
#   RIFTGATE_HALO=off|all     no halo round the lit parts, or one round every lit part
#   RIFTGATE_PLUME=off        a booster's ring in place of its plume
#   RIFTGATE_WELD=off         every part of a machine drawn as authored
#   RIFTGATE_OUTLINE=<n>      the battle map's machine outline width in design pixels
#   RIFTGATE_INK=dark|light|pulse   the map's trace lines' mode (the map tuner switches it live)
#   RIFTGATE_INTENT_EDGE=1    a pack's intent line with its edge put back
#   RIFTGATE_MECH3D=off|clean the machines as 2D sprites; clean draws the models even headless
#   RIFTGATE_MECH3D_MODEL=<id>      another exported model in every slot, to preview it
#   RIFTGATE_MECH3D_FLAT=1, RIFTGATE_MECH3D_WIRE=1   no outline pass; wireframe
# Measured
#   RIFTGATE_PERF=1           a debug build's frame log (PerfLog): every five seconds a line on where a frame's time went; on the phone, the file files/perf_log (phone_watch.py --perf)
```

### Models and sprites

```sh
# the machines from their code (tools/lowforge/models_low.py), then the import
tools/spriter/.venv/bin/python tools/lowforge/forge.py build badger kite clydesdale baboon polar_bear wild_boar prairie_dog dingo buzzard nemesis ammit stingray puffin funnel_web skua swift storm_petrel giant_petrel musk_ox cassowary cottonmouth swallowtail whip_scorpion mole macaque echidna white_rhino white_rhino_drone giant_sloth
tools/spriter/.venv/bin/python tools/lowforge/forge.py build gate wall
tools/spriter/.venv/bin/python tools/lowforge/forge.py build cache_derelict cache_carcass cache_relic
tools/spriter/.venv/bin/python tools/lowforge/forge.py shapes   # the silhouette classes a swapped component wears, in every maker's metal
perl -e 'alarm 600; exec @ARGV' godot --headless --path . --import
# commit the model with the texture copies the import wrote beside it (art/models/<id>_*.png and
# their .import), and delete a copy of a texture the model no longer has; tests/test_model_textures.gd checks both
xvfb-run -a godot --path . --resolution 360x640 -s tools/portraits.gd -- badger   # then the still the menus' tiles show it by (every Frame's with no id; no xvfb-run where there is a window), again after its stock loadout changes, then --import
# with no Blender installed (a cloud session): a python3.11 venv with `pip install bpy==5.0.1`, then
BPY_PYTHON=.bpy/bin/python tools/spriter/.venv/bin/python tools/lowforge/forge.py build badger
tools/spriter/.venv/bin/python tools/lowforge/glbcmp.py art/models/badger.glb /tmp/badger.glb   # a rebuild's geometry against the committed file
# Joints, acts, gaits, counts, spins, hidden mounts and launches are code in models_low.py
# (`b.joint`, `b.act`, `b.gait`, `b.count`, `b.spin`, `b.pin`, `b.launch`); all of it lands in
# art/models/<id>.rig.json. `b.beams` names lit parts made of light (the Macaque's blades and
# kites of light): unseen at rest, shown while an act or a form lights them over their rest.
# A machine's own way down is `b.death(seconds, tracks, body=, glow=, ease=, hang=, plant=, impact=)` at the
# end of its recipe, in place of the slump (the bible's death row; act_shot's "lose 3" shows it);
# `form=` gives a form its own (the Macaque's stances), `buried=True` lays one in the ground (the burrowed Mole's).
# Where each lost machine lies and whether it rests; --slide how far its standing feet move along the
# floor, --clip the parts that cross as it lies, --try pose variants over its death without a rebuild
perl -e 'alarm 600; exec @ARGV' godot --headless --path . -s tools/death_floor.gd -- [badger,nemesis] [--joints] [--slide] [--clip] [--try variants.json]
# How a walker's feet meet the floor over the hangar's Route, driven as the map drives a machine (every chassis on legs, about
# half a minute): a line a foot (how far a footfall strays, how far its sole turns on the ground, its leg's twist, a joint that
# jumps, a foot stepped out of its gait or lifted early) and one for the machine (thin, or off its feet). No reading is a pass
# or a failure: a new walker is read beside the ones Ryan has passed, seated as the map and the hangar's Route seat it (--seat skirmish for the skirmish's), before he
# judges it running. --stretch reads by stretch of the Route, --list N names the worst footfalls and snaps with their frames
perl -e 'alarm 900; exec @ARGV' godot --headless --path . -s tools/walk_floor.gd -- [nemesis,polar_bear] [--seat skirmish] [--stretch] [--list 5] [--log]
# The hangar's port of the rig (tools/hangar_motion.js) driven by the logs --log wrote (build/walk), a frame at a time: where a
# joint, a sole or a foot's planting parts from the game's rig, and the page's Route from the tool's; exit 0 when every walker
# agrees. Run both after any change to the rig's walk or its port. Needs node; three is fetched once into build/walk (npm), or
# THREE_DIR names a copy
node tools/walk_port.js [nemesis polar_bear] [--list 5]

godot --path . --resolution 360x640 --position 2000,2000 -s tools/hero_shot.gd -- badger minerva hero.png front 480 480   # one unit large: front, rear, or a yaw in degrees
RIFTGATE_FIT="1:photosphere_lance,4:blazethrower" godot --path . --resolution 360x640 --position 2000,2000 -s tools/hero_shot.gd -- badger minerva fit.png front 480 480   # wearing swapped components on its mounts ("2:" bares one); RIFTGATE_FORM=<form> holds a form the model has
godot --path . --resolution 360x640 --position 2000,2000 -s tools/act_shot.gd -- badger minerva test_claw 1.4 claw.png front   # one act frozen 1.4 s in; "gait 0.5" a stride, "lose 3" its slump, "fire:spotting_flare 2.9" that weapon after it fires; RIFTGATE_HEAT=1 its heat glow at its maximum
godot --path . --resolution 360x640 -s tools/gait_clip.gd -- clydesdale wainwright_sutler clip/clydesdale 8 front 480x400 trot   # a machine walking at its map pace, every frame a PNG; then ffmpeg -framerate 30 -i clip/clydesdale_%04d.png -pix_fmt yuv420p clydesdale.mp4
RIFTGATE_TEAM=white_rhino,badger RIFTGATE_DRONE_DEBUG=1 xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 30 --resolution 360x640 -s tools/skirmish_clip.gd -- clip/drone 12 0,60,720,900   # the skirmish screen played, every frame a JPG (cropped to a design rect); then ffmpeg -framerate 30 -i clip/drone_%04d.jpg -pix_fmt yuv420p drone.mp4 (what breathes on the wall clock, the gauges' pulse, runs fast in it on a slow box: the tool's header)
RIFTGATE_YARD_SCENE=rail,dusk,busy,foot RIFTGATE_SHOT_SCALE=0.75 xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 30 --resolution 270x480 -s tools/yard_clip.gd -- clip/rail 36 61 giant_sloth,stingray,cassowary,lammergeier,macaque 7   # the campaign's staging ground alone, 36 s of it from 61 s in, every frame a JPG (those Frames, that seed; with no seconds one still, clip/rail.png); then ffmpeg -framerate 30 -i clip/rail_%04d.jpg -pix_fmt yuv420p rail.mp4
godot --path . --resolution 360x640 --position 2000,2000 -s tools/fit_sheet.gd -- fit_sheet.png [polar_bear buzzard] [--cell 220]   # every machine's stock, then each class on all its mounts; run it after a model's mounts change
# a proposal's look test (tools/lowforge/looks/, never content): built like a unit, rendered at a
# set yaw and pitch, then its art/models/ files deleted again
$BPY_PYTHON tools/lowforge/looks/build_look.py -- --model wslook_deck --out art/models/wslook_deck.glb --tiles /tmp/tiles
godot --path . --resolution 360x640 -s tools/lowforge/looks/look_shot.gd -- wslook_deck wainwright_sutler deck.png 180 75 520 520   # a joint and degrees after the size shoot it with that joint aimed to its left (a turret traversed)
# a look round's sheet in one command (15 November): each model a look module's SHEET names is built, imported and rendered at
# each view it lists, laid out under its labels into the module's sheet under docs/looks/, and the built models deleted again; a
# new round is a new file in that folder (its LOOKS and its SHEET), found by build_look.py itself. --project <a copy of the
# project> builds, imports and renders there, so several rounds built side by side never meet in one import; a view written
# (label, yaw, pitch, {joint: degrees}) is shot with that joint turned, as the game aims a turret
$BPY_PYTHON tools/lowforge/looks/sheet.py siege_looks
# the looks a mount could wear (24 December): thirty shapes in five metals, each alone, in its round-port form and worn on
# machines, into docs/looks/mount_*.png in one Godot run (about a minute); --project as above
$BPY_PYTHON tools/lowforge/looks/mount_sheet.py

# the map tokens and the contact sheet from the grids in docs/sprites-enemies.html into art/foes, then the import
tools/spriter/.venv/bin/python tools/sheet_export.py
# each cache's flat map token, from the grids typed in the script
tools/spriter/.venv/bin/python tools/loot_tokens.py [sheet.png]
# a recolour's sprites from its base's: a hue shift on the saturated pixels, the outline, the
# whites and the alpha kept; --all rewrites every recolour in its table. Then the import
tools/spriter/.venv/bin/python tools/recolour.py goblin goblin_guard --hue 240 --light 0.8 --tint 0.45
tools/spriter/.venv/bin/python tools/recolour.py --all
# placeholder sprites stamped "?" for the foes with no art (ids or --force for others). Then the import
python3 tools/placeholder_art.py

# foe sprites from an image model (tools/foeforge/README.md). Rendering (`generate`, `fix`) has
# no machine today; `cut`, `boss`, `prompts` and `phone` run anywhere. Ryan's picks and notes
# live in the picker page's `picks` collection (https://claude.ai/artifact/1a2yJbdRMfdpJDYXYQoTei).
# Cut each pick with the options it needs (--tol, --glow, --height 42 on every chibi, --holes 0,
# --keep-glow X0 Y0 X1 Y1) and record it in picks.json; rebuild the page for a round with
# `phone --tags <tags> --only` and republish out/phone/index.html to that URL
tools/foeforge/.venv/bin/python tools/foeforge/forge.py generate revenant --n 4
tools/foeforge/.venv/bin/python tools/foeforge/forge.py generate warrior --chibi --variants --tag takesF   # a hero's chibi from its takes
tools/foeforge/.venv/bin/python tools/foeforge/forge.py fix tools/foeforge/picks/sandworm.png sandworm "its head has no eyes at all"   # one fix, four candidates
tools/foeforge/.venv/bin/python tools/foeforge/forge.py cut tools/foeforge/out/revenant/revenant_3.png revenant
tools/foeforge/.venv/bin/python tools/foeforge/forge.py phone --only --tags heroart16 chibi_heroart16 --keys augur_heroart16 augur_chibi_heroart16   # the Augur's sets, where her next pass starts
tools/foeforge/.venv/bin/python tools/foeforge/forge.py prompts   # every foe's prompt into tools/foeforge/prompts.md, no model needed
python3 tools/foeforge/forge.py boss                              # each boss's 48-pixel picture for the map from its combat sprite (ids after it for some); Pillow and numpy alone
tools/foeforge/.venv/bin/python tools/foeforge/forge.py rift --n 4                                   # the rift's vortex
tools/foeforge/.venv/bin/python tools/foeforge/forge.py cut-rift tools/foeforge/out/rift/rift_3.png  # three frames into art/terrain/rift.png
```

### A new walker

Nine chassis stand on legs, and Ryan's reads have passed all nine as they stand (17 December, the
Macaque's rework with them: "macaque is fine"). What they taught lives in the rig
(`game/ui/mech_rig.gd`), its port (`tools/hangar_motion.js`) and the forge; neither the rig nor the
port names a chassis, so a new walker gets all of it from what its recipe in
`tools/lowforge/models_low.py` writes. The decisions and his words are the bible's walker rows
(section 7, Motion). Every number below is a session's lean on a walker he has passed, and the
recipe a session's account of how those were built: a guide, never a limit, and a walker whose
fantasy wants otherwise says so in chat first.

1. **Name the limbs it stands on.** A leg is `hip_<x>`, `knee_<x>` and `ankle_<x>`; an arm it walks
   on is `shoulder_<x>`, `elbow_<x>` and `wrist_<x>` or `hand_<x>` (the Baboon's fists, the Ammit's
   low hands). The rig plants every such limb whose end carries something on the floor
   (`MechRig._planted_limbs`).
2. **Give each foot a turn and a tilt.** The ankle's `limits` name `pitch`, `yaw` (the turn) and
   `roll` (the tilt). A foot down then keeps the heading it landed with while the body turns over
   it, lands turned into the turn, and is stepped where a joint of its limb would pass its limit.
   The passed walkers, turn and tilt: the Nemesis ±55° and ±30°, the Polar Bear ±45° and ±30°, the
   Ammit ±45° and ±35° (its hands ±40° and ±30°), the Macaque ±45° and ±20°, the Clydesdale ±40° and
   ±10°, the Baboon ±30° and ±20°, the Cassowary ±30° and ±15°. A wider turn stands a foot through
   more of a corner: at ±25° the Nemesis's and the Ammit's feet were stepped again in the middle of
   a sharp one.
3. **Put the foot's pivot low and near the middle of its sole.** A turned foot swings its pivot
   aside, and the whole leg leans to follow: by the angle whose tangent is the pivot's distance from
   the sole's middle, times the sine of the turn, over the drop from the hip to the pivot. The
   passed walkers ask 14° at the most (the Baboon's feet). The Ammit's hock, 12 units up and 19
   behind its sole's middle under a hip 34 up, asked 31°, which Ryan read as "the whole leg twists
   into the turn". Where the last hinge of a leg is that high, leave it a hinge (pitch alone) and
   give the foot a joint of its own under it, `foot_<x>`, with the turn and the tilt there
   (`MechRig._foot_joint`).
4. **Lay a splayed leg radially.** A leg that reaches out to the side has every joint in one upright
   plane through its root, the joints given that plane's `heading=`, and its root's yaw swings the
   whole leg (`_radial`). Its end is keyed about every axis and needs no limits of its own: its pad
   keeps the heading it landed with, lands turned into the turn and is picked up to turn square as
   the machine stops.
5. **Work the gait out foot by foot.** `_plant` builds a walk from the limbs, a sweep and a duty,
   and `b.gait(stride=, tracks=, body=, ease="linear")` takes what it returns. A run is a gait with
   a flight (`_gallop`, the Cassowary's own lope); the rig reads the flight from the gait and keeps
   a run's cadence up as it slows. A gait may set off and pull up in another (`gait_option`,
   `start=`: the Clydesdale's trot under its gallop).
6. **Plan its footfalls.** `b.move(plan=True, accel=, heft=)` lands each foot for the corner to
   come, the cadence unchanged. Every walk takes it; a run does not (the Cassowary was measured and
   left). `turn=` holds a quick machine's sharp corners to a turn rate of its own (the Clydesdale's
   1.9 radians a second). Where a planned foot is still stepped out of its gait in corners,
   `tools/corner_drive.gd` and `tools/corner_model.py` say whether longer legs, a shorter stance or
   a freer hip would hold it.
7. **Say how it turns on the spot, where the rig's own answer is not it.** Two feet on turning
   ankles step round a foot at a time, and four or six planned legs walk their gait in place: both
   need nothing. A walker on four that can rear names a pivot stance, `b.gait(pivot={joint: (pitch,
   yaw, roll), "body": ...})`: the limbs it lifts stand on nothing and it steps round on the rest
   (the Baboon, the Ammit). A gait that steps no foot names a gait option to turn in (`turn=`: the
   Macaque's walk under its dash).
8. **Plant its feet through its acts and its death.** `_planted` moves the body over standing feet,
   `_steps` and `_footwork` step some of them (a limb with a `foot_<x>` joint names it, `"ball"`),
   and `b.death(..., plant=)` holds the feet it falls on; `tools/death_floor.gd --slide` reads how
   far they move.
9. **Read it before he does.** Build and import, then:

   ```sh
   perl -e 'alarm 900; exec @ARGV' godot --headless --path . -s tools/walk_floor.gd -- --stretch --list 5 --log
   node tools/walk_port.js
   ```

   The first reads every walker over the hangar's Route, seated as the map seats a machine and the
   hangar's Route with it (the point it turns about, which its feet step round). No reading
   is a pass or a failure; read the new walker beside the passed ones and look where it stands
   apart. `step` (a foot stepped out of its gait) says a leg's reach or a joint's limit ran out: an
   ankle's turn too small, a hip or a knee at its limit, legs short for the corner. `turned` says a
   foot's pivot does not hold its heading. `twist` is the knee's swing against the body, not the
   lean of step 3. `aloft` on a walk is a foot still up as the stride lifts the next. `snap` is a
   joint thrown in one frame. The second command holds the port to the rig on the logs `--log`
   wrote. The suite walks every chassis in content whose model is built (`tests/test_mech_rig.gd`),
   so the rig's own guarantees (a planted foot holds, a hinge over a foot's joint stays on its
   axle, no planned walker is stepped out of its gait on the Route's first move) cover it with no
   list to add it to.
10. **Then the hangar.** Republish it and Ryan judges the walk running on its Chassis sheet (Show:
    Walk and Route), never from a still or a number.

### Sound

```sh
# every sound and the six music tracks into art/audio, then the import. A build writes each sound's
# master WAV (the tools' copy, its import skipped) and the files the game plays, one a mix rate
# (44.1 kHz for the phone, 48 kHz for the desk): an effect's PCM WAV, a loop's Ogg Vorbis. It
# needs ffmpeg, with libvorbis for the loops
tools/spriter/.venv/bin/python tools/soundforge/forge.py build          # or: build effects (all but the loops), or: build ui_tap kill music_far_bank
tools/spriter/.venv/bin/python tools/soundforge/forge.py encode         # the game's files at every rate again from the masters, Jenny's lines too, no render (or: encode effects, encode voice, encode ui_tap)
tools/spriter/.venv/bin/python tools/soundforge/voice_lines.py ship     # Jenny's lines into art/audio/voice with lines.json: each a 24 kHz master and its files at every rate
perl -e 'alarm 600; exec @ARGV' godot --headless --path . --import
perl -e 'alarm 300; exec @ARGV' godot --path . --resolution 360x640 -s tools/sound_smoke.gd   # every sound hook run with a window, muted: a SCRIPT ERROR in the log is a broken hook
tools/spriter/.venv/bin/python tools/soundforge/forge.py measure        # each file's loudness, peak and share under 150 Hz
tools/spriter/.venv/bin/python tools/soundforge/forge.py sections       # every section of every track, with timestamps
tools/spriter/.venv/bin/python tools/soundforge/forge.py sketch map_88  # eight-bar sketches and variants into tools/soundforge/out (not shipped)
# sketches for Ryan's ear, each as AAC with a page (index.html) to publish
tools/spriter/.venv/bin/python tools/soundforge/pair_sketches.py [all]      # every track as a pair, a map half and a battle half, into out/pairs/
tools/spriter/.venv/bin/python tools/soundforge/pair_sketches.py shipped    # the passed pairs' entries and the run from the shipped files, into the live manifest copied to out/pairs/
tools/spriter/.venv/bin/python tools/soundforge/hold_sketches.py [set ...]  # Hold The Line's pair and its A/B sets
tools/spriter/.venv/bin/python tools/soundforge/night_sketches.py [set ...] # Night Shift's
tools/spriter/.venv/bin/python tools/soundforge/far_sketches.py             # The Far Bank's map half
tools/spriter/.venv/bin/python tools/soundforge/fx_sketches.py [singles|sequences]   # every effect beside the shipped one, into out/fx/ with its listening page (`fx_page.html`), unpublished
tools/spriter/.venv/bin/python tools/soundforge/phone_sketches.py [set]     # A/B sketches of one change for the phone's speaker, into out/phone/
tools/spriter/.venv/bin/python tools/soundforge/desk_parts.py [track]       # every track's melodic parts as notes into out/desk/, for the Melody Desk page's `parts`
```

### The phone

```sh
# a Web build served over the LAN (https, with a certificate the script makes: accept the
# browser's warning once); open the printed address in the phone's browser on the same Wi-Fi.
# Needs the 4.8 stable export templates once (Godot_v4.8-stable_export_templates.tpz from
# github.com/godotengine/godot-builds/releases/tag/4.8-stable, its `templates` folder at
# editor_data\export_templates\4.8.stable beside the Godot executable). The first serve asks
# Windows Firewall to let Python take connections: allow it on private networks
tools/phone.sh          # export then serve; `tools/phone.sh serve` serves the last export

# the real thing: a debug APK exported, installed over USB and launched (USB debugging on the
# phone). Beyond the templates it needs the Android SDK at ~/Android/Sdk (Google's command-line
# tools under cmdline-tools\latest, then `android sdk install platform-tools build-tools/36.1.0
# platforms/android-36`, with --no-metrics), Temurin's JDK 17 under
# %LOCALAPPDATA%\Programs\Eclipse Adoptium, and the debug keystore in Godot's
# editor_data\keystores. The export needs no NDK. A phone holding a build signed on another
# machine refuses this one's until that build is uninstalled
tools/android.sh        # export, install, launch; `tools/android.sh log` tails the phone
# after a crash: the abort and its backtrace, and the app's memory while it runs (Native Heap
# and EGL/GL mtrack climb when something leaks; each count makes the game collect its garbage,
# a long frame and a pop in its music)
~/Android/Sdk/platform-tools/adb logcat -d -b crash | grep -A 12 "Abort message"
~/Android/Sdk/platform-tools/adb shell dumpsys meminfo com.publabs.riftgate

# the phone watched while a test is played on it, plugged in with USB debugging on and nothing on
# it changed: the game's memory (the kernel's count, which the game runs no code for), its frame
# rate, its CPU, the heat and the throttles every ten seconds into build/phone_watch/<stamp>.csv
# with the game's log beside it (ctrl-c stops it), then a run's summary split at the times each
# part began
python3 tools/phone_watch.py --minutes 30
python3 tools/phone_watch.py summary build/phone_watch/<stamp>.csv --marks "09:26=battle,09:38=skirmish"
# --perf turns the debug build's frame log on for the watch (launch the game after the watch
# begins), and the summary splits each stretch's frame by it and its frames by what the screen
# showed (the battle map, a finger on it, a machine in hand, a fight), so a run needs no marks
python3 tools/phone_watch.py --minutes 30 --perf
# --meminfo adds Android's own count every sample (the native heap, EGL and GL mtrack, the PSS),
# for a leak hunt alone: each read makes the game collect its garbage, on the Pixel a frame of 70
# to 110 ms and a pop in the music
python3 tools/phone_watch.py --minutes 30 --meminfo
```
