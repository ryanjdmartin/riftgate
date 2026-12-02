# Status

How things stand, for the next session, and the order of work. Facts and the state as left;
history lives in git (the long form of this file to 17 November: `git show 07f01fb:docs/status.md`,
and the deaths' branch's to 18 November, as it landed: `git show e0dd995:docs/status.md`;
to 4 November: `git show 1fa1155:docs/status.md`; its changelog to 23 October:
`git show 9bec2ba:docs/status.md`). The rules are `docs/rules.md`; the why and the questions
only Ryan can settle are the bible (`docs/design-bible.html`, its first row first); the tasks
are `docs/todo.md`; every run a decision cites is `docs/measurements.md`; the layout, every
document's job and every command are in `README.md`.

## Start here

- Read `CLAUDE.md`, `docs/rules.md`, the bible's first row, this file and `docs/todo.md`. If a
  chat and a file disagree, the chat is newer.
- **The reboot is the rule of the shield and of heat, and no session skips it** (Ryan, 13
  November: "This is fundamental, I don't want it to get skipped by other sessions").
  `docs/rules.md` has the rule (The reboot) and the bible's reboot row his rulings; his words
  whole are in git (the refit brief's section 22, `git show 0031c913:docs/briefs/refit_pass.md`). Nothing regenerates or cools by itself: no chassis carries
  a regen or a cooling (the validator refuses both keys), and what a machine has of either is
  what a passive, a module, a status or a component grants it. Read both before any work on a
  machine, a component, a module or a foe.
- **A reboot's heat goes as its shield drops.** It vents at once, its turn has nothing to
  burn, the shield is back as the next round opens, and heat laid on the machine after the
  vent stays. The ruling it replaced, that the reboot's turn burns all the same, came in on
  `ccr-c1cf6f73-ql6n4q` and was dropped as that branch landed, main's side kept.
- **The vocabulary moved on 15 and 16 November.** Burn is Ablate; Flak and Crushed are
  Brittle; Breach, Splash, Silence, Overshield, Retaliate and Rallied are cut; every status
  ends on one of four clocks (the rules' When a status ends). `docs/vocabulary.md` is the
  vocabulary as it runs. The briefs and the older proposals predate it, and
  `docs/briefs/README.md` says how to read their words.
- **The sizing numbers have one owner** (Ryan, 17 November, to the foes' line's session, then
  on `ccr-722ca9f0-yj8na3`: "When it comes to the sizing numbers, you have
  authority over the other session ... it's not actually going to change any balance-related
  numbers there, since you have the context ... You can adjust content if you feel like it's
  ready to do so"): the foes' blows and hit points and the machines' shield, hull and heat
  numbers are sized against the reboot by the foes' line, whose one brief is
  `docs/briefs/foes_line.md` since 30 November (the numbers pass and the graded tide folded
  into it): whichever session carries that brief owns them (the to-do's Engine list). A session
  on another line builds a kit at placeholder numbers and moves no balance number.
- Sessions run in parallel on this repo: `git status` first, stage by path, diff a shared file
  before staging it, never a bare `git add -A`, never kill a bare `godot --path .`. One folder
  a branch: the desk machine's folder stays on `main`, and a session that needs another branch
  works in a worktree under `.claude/worktrees/` (`CLAUDE.md`, Session handoff). A branch
  takes main as it lands and main takes the branch as a fast-forward on Ryan's word.
- **The battle's enemy side is the graded tide, its direction locked** (Ryan, 25 November:
  "our direction here is locked"): packs rated one to three and scaled, never split, strength
  falling toward the wall's ends and pace rising, every mouth sending several at once, more
  packs each striking the wall for less, the field full from the first turn.
  `docs/briefs/foes_line.md` has the direction in his words, which built numbers are
  placeholders, the Meadow's packs, what is his to settle and the order; the rules' The
  battlefield says how it runs. It is the engine's one tide since the same day (his "Go ahead
  with the switch-over"; the cycle of formations and patrols is cut), at the numbers he had
  played it at, his pick: two packs a mouth a peak, five a pip at the wall, half a pip a
  fallen pack, each still a dial. Only the Meadow has packs written for it: the other domains
  play it on their patrols and formations as they stand, a duelist wherever a pack for one or
  two is dealt, and are the harder for it until their tables are written (the bot's floor
  player is wiped in the Marsh and the Waste: `docs/measurements.md`, 25 November); the
  Meadow's earlier formations and patrols stay in content, dealt by no battle, until his
  marks on its table. A domain's
  packs go to him as a table first ("I would mark a table"), so no session writes a pack, a
  leader's or a boss's numbers into content ahead of his marks; the hunters are pinned and
  the treant waits on him.
- Branches. Main holds everything this file describes. `claude/cassowary-recoil` (the Cassowary's
  redesign, Ryan's of 26 November, and the Clydesdale at tier one) landed the same day on his
  "republish the hangar, then merge into main, this all looks fine", and its capacitor's cell
  ahead on the 27th on his "land it on main and republish the hangar". `claude/game-ui-animation-tweaks-xiex10`
  landed a third time on 25 November on Ryan's "yes republish the union, then merge into main"
  (the Cassowary setting off from standing straight into its lope, its body swelling once a step
  with no jolt at a landing), before that the same day on his "merge into main and update the
  hangar" (his list of the day: the Cassowary's lope, the engage corners on the ordered pack alone, a machine drawn over a
  pack in front of it, the threat chip at the picture's corner, the portrait tags, the shell on the
  ledge, the dressing pressed flat), and first on 24 November on his "merge into main" (his two lists of the day: the Cassowary's size
  and run, the Macaque's size, UNDO's count gone, the aim's reticle and tether, the intent lines
  under the chips, the stack chips merged and unsigned, the formation's single tap, a machine's
  move under the player's hands, the shell behind what stands before it, the gorges deep and their
  water, the engage marks in heat's red and the fight's crossed-swords badge on the map and the
  board, no FIGHT label). `claude/formation-pass-feedback-rlvx5x`
  (the field's view and seam, the graded tide on its dial, the tier-one bench as a grid) landed
  on 24 November on his "Make sure main is updated" and again on the 25th on his "Land on
  main"; its line resumed on 30 November as `ccr-25e31cbb-o14q4e` (the bible republished at
  v0.687, the tide and bench marks page), landed the same day on his "Yes", and again on 1
  December with the briefs fold (five briefs to the foes' line's one and git) on his "Yes, go
  ahead". The terminology pass's branch
  (`claude/gameplay-terminology-tooltips-rug879`) landed again the same day on his "land this on
  main": gameplay text follows `docs/text_standard.md` (CLAUDE.md says so), every glossary tip is
  written to it, and a reach over every Sprite targets the field. The Mole's new tips followed it
  the same day, Burrowed's and Momentum's numbers on the statuses since (his "Move the effects on
  the mole's passive to the status chip"), and damage lands three ways in the text, the standard's
  rule 39: "hit for N", "suffer N damage", "lose N Hull" (his of 24 November). On 25 November a
  Ricochet's hit became the machine's alone (his "yes-no-no-yes": buffs, Targeted, nothing of the
  weapon), and rule 40 says what an extra hit brings, so a line names only what differs. The
  keywords list opens on a Damage heading (Hit for N, Suffer N damage, Lose N), his yes of 25
  November; the passives, the upgrades and the module rules are the next kind, once he has marked.
  His list of 26 November is in: rule 41 (Hit By Weapon and On Weapon Hit where only a weapon's hit
  reads it, "Weapons Gain:", a rider naming each unit hit), Phased's tip his line and its sources
  "Round End: Gain Phased", Retaliate gone, the Text tab a card a term with a filter drawing its
  matches alone. The same day a grant became a block (his Sapped of 26 November): "Attacks Gain:"
  or "Weapons Gain:" over lines indented two spaces, their events bare ("Hit:", "Resolve:"), drawn
  in the game beside a bar; "On Hit" and "On Weapon Hit" are gone. Then Empowered became one term
  on both sides (his "There should be only one"), and one status since 1 December (his "Fold the
  Empowered": the foes' kindled folded into overcharged), a Sprite's Cleanse lifts Suppressed (his "Change the cleanse to remove suppress, I never
  approved that": a cleanser acting before a stunned ally frees it, which gains no Numbed), and
  Cleanse and Purge stay two effects (his "Keep cleanse and purge seperate"). Then a heal, a
  cleanse and a revive an ally pick their foe as the round opens and move only in the player's
  turn (his "Intents pick their target at round start"; a second caster passes over what the
  first covers, an empty pick stays, and a line runs from the caster to its pick), so a stunned
  pick a cleanser ahead of it will free shows its intent, which the Funnel-Web's Ambush reads.
  On 27 November a roster holds one of each chassis (his "I want to lock in only ever having one
  of a chassis"), so every piece names its Frame with `{self}` (his "Use self everywhere, it's
  more future proof"): "the Nemesis" wherever a Frame is open, "this Frame" where none is, "this
  Sprite" on a Sprite; the standard's rule 3, settled. The harness drops a repeated chassis, and
  the balance runner fields one only with `--repeat-chassis`. The same day no status grows itself
  (his, of Paradox: "I don't think stacks should be able to multiply themselves, so it should be
  the baboon applying it, as the source"; the standard's rule 37): Paradox's, Essence's,
  Enraged's and Sonic Needle's growth lines left their tips for what lays them, the Nob's Enrage a
  template ("When any Frame uses equipment", his words). On his A the payoffs stay on the statuses
  and their numbers moved onto them: Paradox's count, the needle's count and Chain, Essence's step,
  each its status's own in `Effects.STATUS`, the validator refusing them on a passive.
  On 29 November the composed text took the standard's settled builds: a Sprite move's target,
  condition and once lines in Sprite and Frame (rule 6), a single-target Last Gasp aimed at its
  killer; a component's readout saying Buff, its grant under its target whom first, and its
  keywords as their chips (rules 18, 19); the chips' stacks as plain numbers (rule 17, his eye on
  the phone the to-do's); and every dealt move's line cut to its rule (rule 27), a blow's prose
  gone whole since its composed lines say it, so the Text tab shows 180 move lines empty by design;
  and the component rule and hold words lost their retired words ("the Sprite in front of the target
  gains 2 Sapped", "Armoured 2 on itself", "another Frame whose die is used acts again"). On 30
  November Every Sprite took a Sprite move's entry beside the reach's (his "Yes to all" to the
  session's A), and the line landed on main on the same word; then every Sprite's page was cut to
  rule 28, its lore kept, its advice gone (the stale shield lines with it), how it fights in the
  standard's words, landed on main on his "Yes to both" the same day. Then, on the line's resumed
  branch (`claude/ccr-aa68b885-oc44id-continue-77a49a`), the passives, the upgrade steps and the
  module rules were written to the standard, drafts for his marks: their timed lines in rule 10's
  labels, a use's event in the block of what gains it on a passive, a step, a module or a status
  (his word the same day: "Remember 'weapons gain' and not just resolve on a chassis or buff";
  rule 41, with Corrupted's, Aloft's and the Approach's tips moved to it), a status they grant
  named and left to its tip, his own unsigned lines changed only where a settled rule forced it
  (rule 42, the session's lean, says the rest of the forms); a module's rule with a block draws
  on lines of its own in the codex; a module's stat words
  are the game's nouns ("Hull +8", "Max Heat -4") and its `{self}` reads "this Frame" in the
  stores; `tests/test_terms.gd` holds them to the standard's shape. On the hangar since Version 364, landed on main on his "yes please". The
  Cottonmouth's line (`claude/wns-tier-swap`: its drum, its branches and Volatile Gas, with the
  pipeline's cleanup, one reading of an entry, one path for every mark, one calculation of a hit
  and the bot on the engine's reads) landed on main on 30 November on his "yes land it on main and
  republish the hangar". The Phase Conjugator's rule, which fires on a shield no die is dealt,
  stands as it was (the to-do). Then the component rules' form, on
  his "yes carry on" and his word of 30 November ("Those things you listed should ALL be unique
  effects"): a rule one piece carries is that piece's own, a line of the standard written whole on
  it with no term ("Commit: Reduce Heat to 0. +1 damage per 2 Heat vented."), fourteen terms out of
  the glossary, the Combat Translocator's swap mark kept on the die in the
  glyphs' own colour; a rule more than one piece carries keeps its term; a self-grant a line a
  grant, number first; the
  compact line names reaches and keywords by their terms and sets each rule off by a dot; the
  hold and state words to the standard ("Corrupted 2: Suffer 6 damage when used."); rule 43 the
  session's lean for the forms; Ablates its firer the Stoker's own rule in line, no term (his word),
  every use's lay on its own Frame "Gain N X"; the Cottonmouth's drum to the standard by its own line on his word, once it landed. On the hangar since Version 369.
  Then the keywords list trimmed to the shared words on his word of 30 November ("The glossary
  should be the place for holistic learning ... It also spoils hidden or undiscovered content";
  the bible's row): 47 entries from 119, each keyword that lays a status renamed for it and merged into its entry (his "merge the 'one thing listed twice'", "rename them all": Corrupted, Exposed, Jammed, Sapped, Scorched, Shocked, Suppressed; Invert and Swallow keep theirs, his word), the die's keyword names read from the vocabulary;
  a machine's own term, a boss's, a family's, a spoiler and what nothing does yet out with its tip
  kept (the vocabulary's `glossary`, its reason under `design`); Supercooled kept on his word. On
  the hangar since Version 376. The Macaque's chips and text wait for his play (the to-do). Then the retired
  texts swept on his "find anything else hanging around that's been retired" (30 November): the
  Immune tip gone, Sealed's Cooling line out, the Ammit's kept codex row reading its tip, the Muzzle
  Velocity Booster and the Tactical Databank back in design (`status: planned`), the engine's own
  status descriptions out of the code and the Text tab (a status's one text is its tip), the bible's
  status table tracing passives, branches and the engine, the old reach names out of rules.md and
  the bible, and the hangar page's summary in the game's words. The follow-up stays, a pattern to
  learn (his word, the bible's boss row). The engine's own concepts no tip showed (Merge, Aim, Grudge,
  Sprite move, Menace, Elite, Seal) left the vocabulary on his 1 December word: a help guide's, not tips.
  The hold's chip lines the screen wrote in code (a Sprite's abilities, a Frame's counts, the reboot's
  states, the Buff and Debuff heads, the round's previews) are templates since, a group of their own
  on the Text tab, drafts to the standard. On the hangar since Version 377. Then the map's info panel
  and the battle log, on his forms of 1 December (the standard's rule 45, his word): the panel a
  technical readout ("Threat Level: 3", "Target: Gate · Strike 15", "Estimated time to target: 3
  turns", "Contact: Imminent", the ground's crossings a line each for Frames and packs together, the
  claim line gone), the log present tense in his shape ("Kite hits Gel: 8 damage, -7 HP (Armour)",
  "Kite gains 1 Ablate", "Honey Badger: -1 Shield (Ablate)", "Mandragora's Last Gasp: Honey Badger
  gains 2 Brittle"), an entry named by its component, a broken Shield told after the hit that broke
  it. Every line is a template, the Map readout and Battle log groups on the Text tab. The boss's
  escort line left the panel on his word ("I don't think the boss needs an escort line - can't we
  just open its formation like any pack?"): a double-tap on the boss opens its formation, the grid
  its fight deals (`Skirmish.dealt_cells`, the fight's own deal, read for any unit with no grid).
  A unit's name keeps its capitals on his "Capitalize them, yes" ("Goblin Pack", "Floraison",
  "The Party", templates `unit.pack` and `unit.party`), where the engine had lowered them. Then the
  cleanup pass on his "yes go ahead with that cleanup pass": a status's name and a reach's are the
  vocabulary's (`Effects.status_name`, a Frame's twin by its Sprite twin's entry; `Face.reach_word`),
  the engine's table rid of its 70 copies, the engine's own Swallowing alone named in code; a
  Frame's three forecast warnings are templates (`preview.burn`, `preview.wrecked`,
  `preview.component_risk`). The behaviour trace read it against main at a seed: 108,749 records
  and every fight's log byte for byte the same. The charged forms' compact lines wait on the
  Swallowtail's and the gunship's sessions. Then the Text tab's lints on his "yes go ahead with the
  lints": every shown gameplay text is read against the standard (`tools/hangar_text.py`'s
  `standard_lints`: the retired words, a bare "until its next turn", ×N after a status, "Apply …
  on hit", a rate's "a", a semicolon, a capital after an event label, a term in lower case, a long
  tip), flags on the tab's Flagged filter, no text changed by them. Today's own drafts and five
  older ones put to the rules they broke, and the Cottonmouth's on his "Fix the cottonmouth
  entries if they need fixing": its drum fires "as the drum" (rule 21; his passed line), Stalker
  II "as 3 ×3", Spitter II "hits Every Sprite" (rule 2) and Gassed a "Debuff" (rule 38). Then the
  last four on his "Fix all those, then land": the Split-cycle Breech's "Base Weapon damage" (his
  line, rule 38), the Phase Conjugator's "When {self} gives Shield to another Frame: The target
  gains 1 Armoured." (its mechanic still the to-do's), the charged forms' "Shield to its maximum"
  and their cost "1 Muster" (rules 15 and 25). No flag stands. One voice since his word of 1
  December ("Codex entries and flavour are in my voice"): a maker's voice is for its own messages
  to the player alone (the Sponsorship notice, an acknowledgement, an offer), so the Text tab
  shows no maker's voice over a group, `docs/voice.md` is by kind, and CLAUDE.md, the bible's
  makers and shown-text rows and `docs/naming.md` say so; a maker's style and voice are internal,
  under its `design`.
  `ccr-bd73687d-w8qox1` (the deaths, the wrecks, the rift's shell, the muster) landed on 18
  November on Ryan's "You're good to clean up and merge into main", and `ccr-c1cf6f73-ql6n4q`
  (the look tests, Minerva under 4-4-2 and its vent, the Mole) the same day on his "looks
  great. Lets land it", and `ccr-178e0404-ptuh2m` (the Buzzard) on his "ok, merge into
  main", then the Needletail on 19 November on his "I think what we've got can merge into main",
  and `claude/laughing-gates-p2633f` (the summon texts with no pool, the Text tab's target
  words) the same day on his "Ok merge in", and `ccr-64b5deec-lunnff` (the Macaque, the line
  frame until its naming: its model, its kit and the offhand's engines, the strike order, the
  upgrade chevrons, the models' texture copies' test) the same day on his "Send it to Main", and
  `claude/locked-footing` (a basic a flag on tier one, a machine's tier and the upgrade verb, the
  Honey Badger's Ore and the Prairie Dog's Spreader with their branches) on 20 November on his
  "make sure we're cleaned up and merged in", and `ccr-64b5deec-lunnff` again on 21 November (the
  rules sweep's list for his marks, the Mole's kit and its move to tier two, the Echidna's kit,
  Chain's arcs flat, Godot 4.8-beta4) on his "The model is not finalized but the kit is good to
  test, so we can merge in now". A session's hangar publish runs
  ahead of main (Pages). `ccr-64b5deec-lunnff` (the White Rhino: its kit's rounds from 25 November,
  its sixteen look rounds, its build of 30 November) landed on main on 30 November on his "Lets ship it".
  `claude/affectionate-sagan-usrjhe` (the skirmish audit's structural pass of 30 November, its
  step 5: every status naming its clock and the lists it joins, the Face in three stages, the dead
  code cut, the comments rewritten; nothing the engine plays changed, by the trace) landed on main
  the same day on his "land it on main and retire the audit", and the audit retired to git with
  its order of work done (`git show e0dc187:docs/skirmish_audit.md`), its leftover the to-do's Engine
  line (the effect-less statuses). The branch runs on past that landing with five more passes of
  the same kind, each with no behaviour change by the trace (`docs/measurements.md`, 30 November):
  the dealt foes' queue reading nothing after `begin` and the withdrawal's remains gone, with the
  battle save's step to 48; one rule of what lands on a foe for the die, the resolver and the bot;
  the fields the fight recorded and nobody read cut; the strike's footprint walked once for the
  riders, the blow and the shapes; a spend's legality one list. The branch took main's Pocket
  Paradox commits (`35b1292`) on 30 November, and the merged tree traced against main reads the
  same, every log line and every event, the records parting only by the fight's eight cut keys;
  it took main's briefs fold (`4d8326b`) on 1 December, comments alone on the engine's side, and
  the Pocket Paradox's count of one a status a use lands (`0fdec2f`) the same day, main's own
  change merged clean, the suite green on the merged tree; and the terminology line's sweep
  with the hangar at 377 (`e319c52`), the status lines leaving the code, the same day.
  On 1 December, on his word: Empowered one status (the foes' kindled folded into overcharged), the
  Nob's rage fed by a Buff or Debuff alone with its lines saying so (the text standard's rule 44),
  both by the trace (`docs/measurements.md`, 1 December); the trace's proof as `tools/trace_compare.py`;
  and the screens' eleven uncalled functions cut. Landed on main on 1 December on his "Then yes,
  merge to main, and carry on"; the save's step sets his saved battle aside. Then the bot's own
  reads, read against the engine's: two rule mirrors routed through it, the web's stun and the
  tick projection's clock, the trace unmoved (`docs/measurements.md`, 1 December). Then the
  battle screen audit on his "Go ahead" (`docs/battle_screen_audit.md`, 1 December): six readers
  over the battle's screens and its engine, five bugs, eleven questions for him, the structure,
  the unused and the text out of templates, with a proposed order of work; nothing of it built.
  Every other branch on GitHub but the lines' own working branches is merged and to delete
  (`git push origin --delete`, then `git fetch --prune`); a cloud session may not delete one.
- The desk machine is a Windows PC (`C:\Users\jam82\Desktop\Code\riftgate`; the README's
  Running section says what is set up there). It draws with the phone's renderer
  (gl_compatibility), so a lit part's colour there is the phone's. The Mac is out of reach:
  of the foeforge renders only the Augur's survive (`tools/foeforge/out/`; the rest
  `git show fb45141`), and its `generate` and `fix` have no machine (the to-do's Art line).
- Godot: the project runs 4.8-beta4 (published 18 November) since 21 November, on Ryan's "Go
  ahead with the Godot update": the cloud hook installs it, the suite passes on it as on beta2,
  the import rewrote nothing, and the skirmish draws under gl_compatibility. The desk runs it
  since 22 November (Godot_v4.8-beta4_win64 under `%LOCALAPPDATA%\Programs\Godot`, the `~/bin`
  shim on it, the beta4 templates at `editor_data\export_templates\4.8.beta4`): the import
  rewrote nothing there, the suite is green, and `tools/android.sh` put a beta4 build on the phone.
  Beta4 over beta2: the Android SDK Manager's setup fixed on Windows (the desk's export), an
  invalid dynamic font's import failed where it passed (ours import clean), and the text format
  of saved scenes with metadata or embedded scenes bumped (a scene saved on it may not open on
  beta2, so the desk moves with the repo). The notes are godotengine.org's (blocked here; read from
  the godot-website repository's article sources on GitHub). The next check is due 5 December
  (`CLAUDE.md`, Session handoff); date this line again after each.
- Tests: 1656 tests, 414,091 checks, green on Godot 4.8-beta4 (2 December, the Megatherium's shots and passive named). The runner fails a run
  whose tests never ran, so read the checks' count, never the exit code alone. One SCRIPT
  ERROR in every run's log is the runner's own test, raised on purpose. About four minutes in a
  cloud session, six and a half on 1 December, when one run outlasted the 400-second watchdog;
  words after `--` run only the files whose names hold one (`-- loot rig`).
- A cloud session gets Godot and the first import from the session-start hook
  (`.claude/hooks/session-start.sh`); without it, fetch `Godot_v4.8-beta4_linux.x86_64.zip`
  from `godotengine/godot-builds` in one command and unpack and run it in another. The hook
  imports only a checkout with no `.godot`: a suite failing on a class name not declared, or on
  a static function a script plainly declares ("Nonexistent function '_foe_chip_colour'", 30
  November), means run `--import` first. A model's textures ride in its `.glb` and the import copies each out
  beside it as the PNG the game draws, so a model is committed with the copies the import then
  writes, and a texture a fresh import rewrites is one a model left behind: commit it, never
  restore it (`tests/test_model_textures.gd`). A model build rewrites the maker's review tiles
  (`tools/lowforge/tiles/`) too: restore those. Screenshots there need `xvfb-run -a` and
  `--rendering-method gl_compatibility`; models build with `BPY_PYTHON` set to a python3.11
  venv holding `bpy==5.0.1`.
- Saves: the battle's version is 48, the run's 38 and the quick run's 21 (`sim/save.gd`). A
  save from an older version is set aside, so a change to what a save holds moves its version.

## How things stand

What is built runs as `docs/rules.md` states it (its known gaps at the end), and the bible's
section 12 lists what waits on Ryan. Every number in content is a placeholder. Most of what
was built for his eye is a first cut with a judge or play line in the to-do's Ryan list.

- **The map's input is waypoints** (Ryan, 22 November, on `claude/map-movement-input-ygl9gr`, for
  his play on the phone): a tap on a lit hex lays a waypoint and the reach is drawn again from it
  with the move left; a tap on the latest waypoint or the ordered pack executes that machine at
  once; an earlier waypoint cuts back; the machine itself, anything out of reach or another
  machine cancels the plan in hand, its steps off the undo; the button is EXECUTE only with a
  machine in hand; UNDO takes the machine it undoes in hand. The rules' Laying a move, The
  button and UNDO; the bible's row. Not yet played on a device.
- **The skirmish.** Every die rolls, the foes pick and show their moves, the player spends,
  locks and rerolls (two rerolls a round), then the foes act. A dealt component is a weapon or
  equipment; shields and vents are off the die, their slottable pieces planned drafts, and
  the engine still runs the four kinds for the locked pieces that are one. REBOOT is a drop's
  target in the middle of the bottom row, and a die dragged onto it is the one way in. No
  blow destroys a component by its size: Destroy is a rider on a foe's blow, in the engine and
  on no foe. A printed cooldown counts the rounds after its spend; Rapid darkens its own
  entry for the round; Instant rolls its die again. A status is a Buff or a Debuff; an
  Ability is a unit's own mechanic on a chip no Purge touches. Every weapon is one shape
  (Sweep is gone), and Every Foe and Every Ally are targeting modes, never keywords. Detail:
  the rules' The skirmish; the bible's section 5.
- **The foes.** A move is a short list of steps (`also`) and so is a fall (`on_death`); what
  a fall aims at one machine lands on the machine that made the kill. An attack at one
  machine picks anyone as the round opens, never overkills, and may carry a word for whom it
  goes for (`aim` on the move, never on a foe: the strongest, the weakest, the hottest, and
  the most buffed for the one purge); an Exposed machine comes first; a pick never moves by
  itself. A move at every machine or at nobody holds no pick, so `Foe.intends()` is the read
  of "does it show a move", never `target != null`. Exposed on a machine is the foes' mark,
  tier two and up among the rank and file, one machine at a time: the Goblin Warchief, the
  Basilisk, the Alpha Warg, the Lich, the Wild Huntsman and the Piercing Eye lay it.
  No move winds up in reach (29 November): a move lands the round it is announced, but a climb
  (the Rocs' Stoop, the Lancer's Jump: Aloft one turn, the hit the next, nothing reaching it while
  it is up), and the Obsidian Tyrant's Firestorm and the Balloon's Self-Destruct come by a Countdown
  run at Round Start while their Sprite fights on, its tip his line. The Spectre and the Wraith
  fade after their Hex Bolt, Phased through the next round and still acting, reached by a
  Phased machine alone (Phased is by source since 27 November, his rule of the 19th: only what
  is Phased reaches what is Phased, and what a Phased unit carries, its heat among it, is its
  own and acts on it); the Pilgrim is
  immune to Suppressed and its knife purges before it lands, the one move with a step ahead of
  its blow, and the Obsidian Tyrant and the Ruby Colossus to Disrupt while Firestorm
  and Ultima are their moves. Four falls do more than strike: the root line's scream, the Gorgon's
  gaze, the Salamander's embers, the Lich's. The Red Dragon keeps its Crush on Ryan's word, so
  the Peak has no foe that lays Exposed. Content: four domains, 138 compositions (19 of them the Meadow's packs for the graded tide) as grids in
  `content/factions.json`, each a pusher's, a flanker's or a hunter's with a threat rating (a
  patrol 1, a heavy patrol 2, a formation 3, an elite and a boss 4) that is also its menace;
  129 foes, 21 of them elites and 8 heroes; thirteen bosses; two moves planned (the Warrior's
  Cover, the Martial Artist's Counter). The names of the newest moves and falls, the words
  for an aim (the sturdiest and the flimsiest) and the term Immune are Ryan's picks of 28
  November on the terminology page. Tier one's foes are sized for the reboot and the higher tiers' are not (The numbers,
  below). Detail: the rules' Foes;
  the bible's rows on the foes' rule set, targeting, Exposed and Phased.
- **The machines.** Five makers and 27 chassis, 26 of them dealt (eleven at tier one, eleven at
  two, four at three); the Swallowtail is back in design, undealt (`"status": "planned"`), its
  brief open. 85 components, 7 of them planned drafts nothing deals (the slottable shields and
  vents, the Gravity Knuckles and the Tesla Gauntlets, the Retribution Thurible, the Solar Flare
  Array); 20 modules. A stock die is basics beside its
  locked pieces, at tier one on every die (the Wild Boar, the Echidna, the Skua, the Storm
  Petrel and the Cottonmouth went back to basics on 23 November, on his "just basic pieces"
  and, of the Cottonmouth's shell, "Send the cottonmouth to some kind of stock pieces and I'll
  fix it in another session", and the Clydesdale on 26 November as it moved to tier one, three
  Twin Autoguns and its Shoring Jack on one battery and four Ankle Mortars on the other; the
  sizing's reads of 17 to 20 November were on their old dice): the basic guns deal 3 for 4 heat and the Laser Carbine 4 for 5, the Halo
  Projector lays a Barrier and the Shoring Jack Armoured 2, and every piece that grants a
  Barrier sits out a round after. A machine moves 3 to 6 hexes. A basic is a tier-one piece with
  a flag (its blueprint a run's from the start), never a find. A machine holds a tier, its
  chassis's as it arrives, bought up between battles once the Convergence opens the next (the
  campaign for `UPGRADE_PRICE` salvage, a placeholder; the quick campaign free): each tier one
  standard lift of its stat lines for every chassis for now (`tier_lift`, hull 4 and shield 2,
  placeholders the foes' line sizes; no locked piece's number rises with the tier, Ryan: "they
  scale with either the upgrades, or with the kit"), a passive sourced "tier", its branch's pick
  with it. No
  screen buys one yet; the campaign runner's plain player buys each as it opens. An
  upgrade branch is a passive scoped to a locked piece, or a step on the passive where its
  numbers warrant one (the rules' Branches; `docs/locked_pieces_proposal.md`; the bible's
  locked and tiers rows): the Storm Petrel carries the first two, the Buzzard two more, the
  Honey Badger (Miner, Smelter) and the Prairie Dog (Flakker, Harrier) theirs from Ryan's kits of
  20 November (the Badger's Ore, the Spreader; a grant held once a round, a piece remade whole and
  a strike counting Brittle twice the engine they brought), the Cassowary (Quickdraw, Deadeye)
  from his redesign of 26 November (every weapon hit a Sustained Recoil, the hit that finds five
  doubled; its Negentropy Spinner moving the cylinder by the count, at least one, Instant stepping
  a stepping die, Spun Up 1; `RIFTGATE_RECOIL_DEBUG=1` holds the bar full to judge its glow), the
  harness's UPG line fields a build at the tier its picks make. A step may tweak as many pieces as
  it needs (Ryan, 19 November); the Macaque's second steps touch its offhand and its Aile
  Booster. An upgraded piece wears a chevron a step under its place, on the die and down the
  codex, and takes the name its step gives it (the Aile Blitzer); `RIFTGATE_TEAM` fields picks
  in a standalone fight (`macaque@duelist+duelist`). The machines the reboot broke
  are read and settled, the proposal that read them retired on 24 November (`git show 302d6a4c:docs/reboot_machines_proposal.md`; read
  with `tools/reboot_probe.gd`): the Storm Petrel landed from it on 17 November and took Ryan's
  shape of the 18th (no shield armour on its passive; its Hardlight Pulse lays Hardened Light,
  up to 3, every stack gone when the shield breaks, the reboot included); the Buzzard landed
  on the 18th in his carrion form (every foe that falls in its fight gives it shield, every
  weapon it fires pays a zap of shield for a flat add, its Shield-burner Cannon fires the whole
  shield; Sustain on its passive and Burst on its cannon its branches); the Needletail the
  same day on his two calls (its Designator at no heat, and its reboot its second action) and
  his rewrite of its Relay (a kind spent goes on cooldown for the round; its die flips to the
  other kind, rolls land anywhere; a Rapid or Instant spend leaves its kind lit; it reboots
  after one action whatever its die shows, the one machine that may after a Rapid spend; its branches, one on
  the spotter and one turning the Designator into a weapon, wait on Kestrel's tier one); the Skua, the Kite, the Cottonmouth and the Polar Bear stand as built (19 November, his
  "Leave it"); the Puffin landed on the 19th at tier two on his calls (equipment it spends on an
  ally takes up to 4 of that ally's heat onto it; its lock passes its whole heat to an ally for
  Empowered 1 for every 2; its kit named on the 20th, the Downwash Exchanger and the Overdrive
  Injector; its shield-lit parts carry its heat, blue to red-orange, `RIFTGATE_HEAT_GLOW_DEBUG=1`), its strength his play's in
  a team that leverages heat, since the bot reads only its Empowered (20 November); its first
  round on the Swallowtail, the team's pit crew, waits on Ryan's marks in its brief. Built on placeholder numbers and waiting on his play, a to-do line each:
  the Kite, the Skua, the Needletail, the Ammit, the Clydesdale, the Nemesis (its Rage, rebuilt
  on Ryan's design of 23 November; since the 24th a heat for every hit it takes, its other heats
  and a keyword on its Knuckles its two branches, Breaker and Berserker, the Berserker the stronger
  on every pack alone at 200 seeds), the Polar Bear (a reboot
  opens its seal), the Whip Scorpion (rebuilt the same day: its damage by its heat, its reboot
  firing its Death Ray, its hits doubled past half its heat; since the 24th its heat maximum 12
  and its Obliterator and Incinerator built on Ryan's design, the Halo Projector in its stock in
  the Thermal Ray's place, and no heat on its Ray; since the 25th the bot banks its heat for the Ray,
  and of its two the Obliterator reads the stronger), the
  Lammergeier, the Wild Boar, the Baboon (its Pocket Paradox counting applications since 30
  November, his words its text: a Paradox for each debuff other than Paradox or Suppressed a use
  gains a Sprite, however many hits or stacks, at Paradox's count of 5, a placeholder for the
  numbers pass),
  the Stingray, and the Macaque, landed 19 November
  on `ccr-64b5deec-lunnff` from Ryan's kit (Aphelion's agile duelist at tier one: its offhand
  cycles the Beam Rifle, the Beam Sword and the Beam Shield after every spend at a foe, a rider
  on what it aims at foes, its Aile Booster a Rapid lunge to Indirect; Duelist and Valkyrie its
  directions, the Parry the Duelist's capstone, its return on the next strike alone; its
  name and designation Ryan's, the Macaque "for now", Capuchin held for a gentler walker), and the
  White Rhino, built 30 November on his "Let's build it, animate it, and ship it" and landed on main
  the same day on his "Lets ship it" (Minerva's tier-one tank: its Drone, a passive, moves its
  Enforcer onto every Sprite its weapons are used on; its Integrated Polarity Inversion Field lays
  Invert 2, sealing a Sprite to it both ways at half its blows, a complete isolation that breaks when
  its Frame leaves the fight or their Phased parts, and lays Suppressed on the Sprite the Enforcer is on; the
  Enforcer flies over the field and the seal is light from the prongs under the dice, the turret held
  on its Sprite, `game/skirmish/enforcer_layer.gd`), and the Megatherium, built 30 November on his
  "I think we're good to build this" and landed on main 1 December on his "Lets clean up and merge
  into main" (Minerva's tier-three H-tank: Power from every roll of its die and every buff it
  gains, a Power a roll, two a buff and five a Charge, his pick of 1 December on the sim's
  ballpark, two Charges; its Integrated Siege Hammers a
  different gun at each level, every Charge spent as it fires: the Penetrate shot, Disrupt and Sap,
  and the lights, a wave over the slots that bursts as the round ends and lays his Aftershock;
  the lights drawn over the slots, `game/skirmish/lights_layer.gd`, RIFTGATE_LIGHTS_DEBUG=1 to
  judge them running; named the Megatherium on 1 December, its SP-150H Superheavy Siege Platform and Siege Hammers his picks, the gun an energy weapon on his word, its passive the Cold Fusion Accumulator and its shots the Neutron Flash, the Tritium Slug and the Gamma Burst (2 December: cold fusion and its byproducts), the cannons' name still his; on his
  rulings of 1 December the burst brings the battery as it fired and its lights burst from a wreck). The Musk Ox
  and the gunship are unfinished by his own notes (the Giant Petrel is done on his word of 29 November). Four tier ones a maker (4-4-2) is his lean
  (the briefs README's Ten a maker); the six certain ones are the Honey Badger, the Skua, the
  Storm Petrel, the Prairie Dog, the Cassowary and the Cottonmouth, and Minerva's four are his
  (16 November: the Honey Badger, the Wild Boar, the Mole and the lure tank; on 20 November the
  Echidna took the Mole's place and the Mole went to tier two), so the Polar Bear is tier two in
  content and the Wild Boar tier one, its numbers still its tier two's but its armour 1 (Ryan, 20
  November: "the Boar at tier 1 needs base armour 1, not 2"); Wainwright & Sutler's four since
  26 November, the Clydesdale his move down ("Either the Clydesdale or Dingo need to go down to
  t1"; "clyde"), its numbers still its tier two's. The designs still to come
  are briefs: `docs/briefs/README.md` says what each waits on.
- **The numbers.** Tier one alone is tuned (Ryan, 11 November), on the baseline: the second
  battle, four tier ones against a tier-one rift, a fight read at its rating (a flanker one
  machine, a hunter's pack two, a formation three, an elite and a boss four). The hull budget
  is a formation's fight a twentieth of a squad's hull, a flanker's a thirtieth, a hunter's a
  tenth, an elite's a quarter and the boss what is left. Every domain is on it since 19
  November (`docs/briefs/foes_line.md`, section 5; the reads
  `docs/measurements.md`), read on every squad of the six certain tier ones: a lone flanker
  3.4% of a four's hull, a hunter's pack 8.9%, a formation 5.5% (3.3% to 6.9%), every fight
  won. The elites and the bosses are sized for a squad without the Barrier, on his word
  ("sizing it without means that if it does prove toxic after all, in my play, then it's
  relatively easy to remove"): an elite 24.4% (20.3% to 27.7%), a boss 29.5% (25.1% to
  36.1%). The Barrier basic stays on the starting dice ("one of the two sides of the
  defensive coin"; 23 November, after his play of its dial: "barrier basic yes, for now at
  least"); the squad with it pays an elite 15.9% and a boss 20.4%, and whether that proves
  toxic is still his play's to say. Each domain's kit without Breach
  landed with its sizing (the bible's levers row): the Waste's purge ahead of the blow, a
  move's own order and no rule of Purge; the Peak's Bomb as its hard hit on a telegraph; the
  Marsh's knight and its Serpent's fangs; the Meadow's as it was. How the leaders strike is
  his lean (the bible's section 9): whole blows the norm, slightly towards strikes. His
  answers of 19 November landed the same day: the numbers pass's leans (no piece grants a
  cooling or a shield regen now; Cryo 1; the Ankle Mortar 3 for 5; the Overcharge Coil tier
  two; the slottable shields and vents of tiers zero and one retired, a vent's shield half
  leaving the engine with them), the Cassowary's Laser Carbine and the Cottonmouth's
  Incendiary Shells, and a foe's jam waiting for its machine's reboot; read, the baseline
  moved by a point or two. His second answers of 19 November: the roots scream Brittle 2,
  the Mandragora on its killer and the higher two on every machine (a fall takes no reroll
  since, a drain a move's alone), which costs the Meadow's formations about a point of a
  four's hull; a pin with nothing to hold goes as its foe's turn ends. His marks of 20
  November: the roots' lash corrupts, the Emperor Scorpion's Paralytail leaves Ablating
  (its blow lightened to pay for it), the Fell Rider's Shriek lays Sapped on every machine, and the
  alpha pack is one alpha and three wargs. His second round that day: every gel's Engulf a
  rider in place of a blow, the gel wall three gels and two roots since (a machine's Ablating
  grows while stacks come faster than one a turn, so the wall costs the square of its length:
  four gels read 17.5%, three 4.1%), the King Gel's Dissolve in Body Slam's place at Ablating 2
  (27.9% without the Barrier, 23.6% with it, its Purge taking the Barrier), the goblins' wall
  over their neighbours and their knife only with a buff on them or coming, the Tyrant's Roar
  Brittle 2 on every machine (a point), and the goblin horde as built at 7.4%, its four roots
  its cost. The shaman's warband reads 33% at sixty fights at every commit back to its sizing,
  whose thirty read 24.6%, so the leaders want a read at sixty or more (the to-do's defence line). His to pick: the pickets' count, and the rest of
  `docs/domain_statuses_proposal.md` (its section 8 holds this round's open items). Inside a tier nothing steps by the
  Convergence but the opening's count and a graded pack's gate: a rating's size at each
  Convergence is a target for him to set, and the packs' forms, the leaders' and the bosses'
  blocks and the component tiers are filled to it (`docs/briefs/foes_line.md`, sections 4
  and 8). The
  battle whole is the open question (the brief's section 11): at their ratings a second
  battle's fights come to three fifths to nine tenths of a squad's hull, and a fight met a
  machine short costs four to six times its price. Tiers two and three are unsized, their
  foes still the ones sized against a shield that refilled; the first battle, the Meadow's
  alone and the one a trio fights, is built and its sizing his. On a debug
  build's SETTINGS, TRIALS, what is tried in person and nothing else: SENDS, STRIKE, PACK BONUS,
  FIELD DEPTH and PHASED, each read as the next battle starts, under SET (GAME'S OWN).
  A dial leaves the page with its question. The runners keep three what-ifs with no dial
  (`RIFTGATE_OPENING`, `RIFTGATE_BEATS`, `RIFTGATE_LEADERS`) and lay the kit's with `--refit`
  (`sim/refit.gd`). `docs/balance.md` is the matrix of 27
  October, older than every rule since, and still prints the old aims' cells and a
  comparison section the next run drops. Detail: `docs/briefs/foes_line.md`; the bible's
  scale row and section 12.
- **The battle and its map.** A battle is the defence of a long wall: a field 20 by 12, the
  wall along one edge and the rift opposite, the siege under way as it opens; MAP VIEW turns
  it (the wall at the left, the default, or at the bottom), and a pinch zooms out to the whole
  field. A pack pushes for the band of the wall its rating sends it to, ones to the ends and
  threes down the middle, or hunts one machine;
  a pack is one fight, a hunter's catch first; nobody blocks a move and nobody ends on
  another's hex. The tide comes on a beat, a peak of Rift Pressure sending from the rift and
  every open tear and opening tears on a row of their own that steps a row toward the wall and
  stops four rows short of it; a pack the rift sends lands outside its shell, on the side it
  is headed; the seam is a circle about the rift that grows a round,
  a picture alone, and a tear paints its own ground. As a turn ends the map glides out to the
  whole field, ROUND N over it while the packs walk and the seam grows, then back, then the
  tears open one by one. The Rupture meter is two beats of the tide, filled by menace,
  its Fractures calling the elites; the boss holds its hex before the rift's five, sealed
  until the Rupture. A pip of threat rating strikes the wall for five. A move that plays ends
  its machine's action unless an order stands, and UNDO gives it back. Six shapes by the
  seed: the river, the river delta, the gorge, the ruined city, the badlands and the steppe;
  the painted world stands at the 3D map's heights, each domain in its own tileset and rock.
  A machine standing on a cache claims it. A lost machine's wreck holds its hex for the
  battle: walks pass it and none ends on it, its model dark and slumped where it fell. The
  rift's shell walls the seven hexes beside it, closed to the machines while the seal stands,
  a stretch cracking at each Fracture and the whole bursting at the Rupture, a cache behind
  it. Detail: the rules' The battlefield; the bible's section 4.
- **The campaign.** Its rules run headless only (`sim/campaign.gd`); no screen shows them.
  The first battle is built as he decided it (the bible's squad row; the rules' The first
  battle): every rift is the Meadow's until it is fought, by content's mark (a domain's
  `opening`); won, one of three of the host maker's machines is taken before anything else;
  lost, the machine left on the tender comes. The quick campaign's first battle follows it.
  Today's makers field two tier ones or three, so the choice is of one or two until 4-4-2
  lands, and the runner's plain player loses that battle in every run as tier one is sized
  (`docs/campaign_run.md`), so the won branch is the tests'.
  The campaign runner's player fights alone by the map's defence rule, the floor the reads
  stand on; `--muster` plays the player that gathers (`BattleBot.Rule.MUSTER`: each pack its
  rating's count of the nearest machines, the unsealed boss first). With every fight on the
  budget it still wins a quarter of second battles at best in any domain: it fights a
  machine short, a formation then costing four to six times its price, and no dial read
  moves it past a third (`docs/measurements.md`, 19 November; `docs/briefs/foes_line.md`, section
  8). What a battle should leave a squad with is his, by his play of a second battle. The quick campaign is an experiment (Ryan,
  28 October): no decision reads its runs, and it follows the main content and code on one
  tree, its fights built by the battle's own builders.
- **The screens.** The harness (`godot --path .`) launches a battle as a run deals it, a lone
  fight, a saved battle and the quick campaign, and picks a machine's upgrade build. The
  skirmish screen, the battle screen, the pause menu and its settings are built; the hangar,
  the mission map and the draft are not. In a fight (22 November) a foe's intent is a dark plate above
  it, level with its gauge, its lines (24 November) running from the foe's feet under its chips
  (`ChipLayer`) to the top of a machine's gauges, dashes crawling; a status chip is a square tile
  with its number at its corner, unsigned, and stacks on their way pulse on the chip the unit
  wears; a die is spent by dragging a large crosshair in the HUD colour from it (`AimLayer`), the
  tether over the die, the die staying in its tray. Settings on a debug build compare the chip's
  forms (CHIPS) until Ryan picks. A machine's executed move on the map plays under the player's
  hands (`BattleMapView.is_blocking`); a fight's moves and the enemy's turn still hold them. On the
  map (24 November) a fight to engage wears heat's red (`Palette.engage`, #ff4000, on a dark edge or a
  plate): the packs a machine in hand could engage, the next fight's pulse (kept through ENGAGE's
  own moves), and the queue's badge, crossed swords with the fight's place over their crossing
  (`Hud.engage_badge`), worn too on each machine's row of the orders board; no label names a fight.
  The gorges are nine steps deep and about half carry a faint stream, one body of water each,
  whatever its ways close round flooded (`Map3D._stream_polys`). Since 25 November a machine in
  front of a pack's picture, a wall or a cache's chest is drawn over it (`BattleMapView._machine_over`),
  a pack's threat rating is a chip at its picture's corner, a machine off the screen is a portrait
  tag, a shell wall's ends stand on the highest ground outside them, a hex's dressing and a cache
  press flat under a passing machine (`Map3D._flatten_props`), and the Cassowary sets off straight
  into a lope whose body swells once a step (`_cassowary_lope`; its walk and the stride it changed in
  retired on Ryan's "very jerky ... janky"). Since 23 November a die's double-tap shows
  the whole die at its live numbers and a hold alone locks; a dark entry is its own face under a
  veil; a unit's tap waits out the die's double-tap window; on the map a pack's double-tap opens
  its formation (`FormationBox`, a foe's codex on a tap there) and a cache's its codex, and a pack shows no count. A debug build's settings hold TRIALS and COLOURS
  (`ColourTuner`: Ryan tunes there and sends its COPY text).
- **The hangar page.** `tools/hangar.html` over `tools/hangar_data.py`'s files, a tab a kind
  since 20 November: Chassis (the Bench renamed: every machine a card, a tap its working sheet
  with its codex, flavour and brief, and the Briefs list of the rest; each brief read only, with
  his notes), Components, Modules and Foes on its pattern (a tight list whose row opens the
  sheet, the raw editor behind a toggle; Foes formations first), the Text by chunk, a card an
  entity (`tools/hangar_text.py` is its one inventory), and the models. Since 20 November the
  words the game composes from a piece's numbers are content (`content/templates.json`, read by
  `sim/templates.gd`): the Text tab's Templates view, a card a kind, each template beside the
  pieces that print it, folded like any text; and on a piece's sheet (a Chassis sheet's locked
  pieces, a component's sheet) under its lines, each template a field in place with a hop to its
  Text row. A template's text saves only with the braces its `fills` names. The ledger `docs/hangar/text.json` names nothing as signed, so
  every shown text is a session's draft. His writing waits in the page's `text` collection (the
  Text tab's and a Chassis sheet's codex and flavour) and his notes on the briefs in `designs`: a
  session that touches either folds them in first. The Names tab retired on 20 November: the
  makers' kinds of names are `docs/naming.md`, the check `tools/check_name.py`.
- **Art and models.** Every machine's model is lowforge's with a rig sidecar; a hardpoint
  wears one of four silhouette classes (barrel, twin barrel, rack, dish), and a test holds
  each model's pins to its chassis's hardpoints. Every foe has art, a placeholder stamped "?"
  where no pick exists, and each boss a 48-pixel picture for the map. The hangar's live view
  can be driven headless in a cloud session (three.js 0.128.0 from npm in place of its CDN,
  the page served locally, Playwright aiming its camera); no script for it is kept. A lost
  machine goes down its own way, a death in its sidecar (`b.death`) for most of the roster
  and the slump for the rest: falling slow then hard, on the floor every frame, its body only
  ever going down, resting on what touches it and kept on its hex, its lights stuttering out
  (the bible's death row; `tools/death_floor.gd` reads each). Ryan has passed the Nemesis's
  kneel, the Clydesdale's face-plant, the Funnel-web, the Cassowary, the Whip Scorpion and the
  Ammit; the rest wait on his read, and some still cross parts as they lie (the to-do). The
  Cottonmouth fires every weapon from its drum (since 28 November his numbers, a shot of 3, Spread
  and Penetrate 1, heat 3 on a maximum of 10), its Integrated Volatile Gas Canister among them
  (27 November, his piece and his status; the rules' Volatile Gas, the bible's Cottonmouth row):
  each Sprite its shot hits takes a gas that turns into a random debuff as the round ends. The Honey Badger and the Wild Boar wear
  Minerva's vent, the Polar Bear's (16 and 17 November). The Echidna is built (20 November, his
  kit that day, at tier one; the rules' Sonic Needle, the bible's Echidna row): every foe it
  strikes and every foe whose blow lands on it takes a Sonic Needle, a conductor of Chain, and
  the third in a foe fires Chain 2 on every conductor, that foe included (Chain a ping of HP lost
  since 24 November, his "The under-armour ping is simpler"); its Supersonic Spike
  Tether lures and saps, its directions Spiker and Chaos. On the ping, alone, every pack at 200
  seeds (25 November, the measurements): 49% as on the strike, its fights against armour 1 three
  to four rounds shorter, either direction five or six points more. A foe wears its needles on a chip
  counting toward the bolt ("1/3"), and the Mole's Applied Momentum on one (22 November, on his
  report that the Howitzer's needles showed on its target alone: laid on every foe it hit, worn by
  none); a status no chip line names wears its term's mark, never a star, on a foe or a machine
  (`test_screen.gd` holds both). Its model is look A with five spines a bank (24 November, his
  pick): skid steer, the Tether a spike launcher on the prow, Minerva's vents across its back, the
  spines' beads ringing one by one; his read of it running waits (the to-do). The Mole is the
  squad's marker (24 November, his role and kit, at tier two; the rules' reboot section, the
  bible's Mole row): it burrows in its reboot's place, banking no Momentum but armoured at once,
  each turn under bringing 3 shield, 6 cooling and 5 Momentum (up to 10); its Inertia Drill, a
  Rapid weapon ignoring armour, Ward and Barrier, lays Applied Momentum, Brittle climbing under a
  Pinned each of the foe's turns, a blow of 1, and 5 of the Mole's Momentum drained, the drill
  home at none; every use on the drilled foe gives a Momentum back. Its directions are the Glacial
  Mole (Frozen Momentum, Frozen keeping a Cryo through its cash) and the Magma Mole (Heated
  Momentum's held Ablate), each with an immunity. Its model holds
  Burrowed and Drill Out from the statuses (a form may let others go as it is held, `releases`),
  and a form asked while a firing slice plays waits for it to land, so the drill launches and
  then the Mole comes up with its bore empty. The Macaque is a model from its third look round,
  reworked on Ryan's notes of 19 November: its main hand a mount over its fist, its offhand
  carrying the rifle, the blade and the kite of light, the last two made of light (`b.beams`),
  seen only while lit. In a fight it holds its offhand's armament (a form a slot, held while its
  offhand's form is in that slot) and dashes as its Aile Booster fires; off the field its idle
  runs the cycle. Look tests of four chassis are stills in `docs/looks/`, their
  choices in their briefs, never content.
- **Audio.** Three pairs play in the game (Hold The Line, Night Shift, The Far Bank;
  `Sound.PAIRS`): a battle picks one as it starts and loops it, the map half on the field and
  the battle half in a fight. Low Ground, The Crossing and Full Bore play nowhere until their
  pairs pass, in a music session of Ryan's own. No domain has a boss theme. The peak's sweep
  and a tear opening have their own sounds, and a hunter roars by its family as it turns on a
  machine (first cuts, unheard). Every sound plays from a file a mix rate (44.1 kHz, which
  Godot's Android driver always mixes at, and 48 kHz for the desk), written by the forge from its
  master WAV, whose import is skipped: an effect as PCM, a loop as Ogg Vorbis at quality 10 (24
  November, on Ryan's "The game track sounds much worse to me than the page" and "Yes, fix the
  effects", then "Yes, do Jenny's lines at both rates too"; the bible's row beside the master's,
  and `docs/measurements.md`). QOA's hiss and Godot's rate converter are gone: the music measures
  cleaner than the pair page's AAC, and an effect and a line of Jenny's play their files sample
  for sample, her lines' copies made from her 24 kHz masters (`forge.py encode voice`, and
  `voice_lines.py ship` for new ones). A WAV imports as PCM by the project's default.
- **The runners and tools.** `tools/balance.gd` plays the skirmish with `sim/policy.gd`'s
  ladder and `tools/campaign_run.gd` whole runs (the README has every command). The bot has
  a first play of the reboot, and prices every step of a foe's move and of its fall by one
  table (`Policy.effect_cost`); a brace, a summon, a revival, a swallow, a purge and a merge
  it still counts as nothing; it reads a purge ahead of a blow, and holds a kill only for
  what a round's wait would save of a death blow. `tools/anchor_read.gd` reads every fight
  of a tier at its rating on every squad of its pool, and says who paid by machine: the
  measure the sizing stands on. `tools/battle_run.gd` plays one battle of a run
  whole by squads, reads the field's trial dials from the environment as the game does, and
  with `--whole` plays a player that never fights a pack short at the wall; and `tools/balance.gd --packs rating` fights every composition with squads
  of its rating; its `refit=finds=N` reads a squad a few battles into its tier and its `life=`
  and `blows=` a leader's block. `tools/budget_model.py`,
  `tools/basics_model.py` and `tools/tide_model.py` (what the tide asks of four machines on
  the wall, fights for free) are the small models apart from content.
  `tools/behaviour_trace.gd` checks that a refactor changes no fight.
- **The phone.** A Pixel on a debug build (the README's phone commands). Ryan's reads arrive
  as screenshots, and `CLAUDE.md` says how to work one. What waits on his read is the to-do's
  Ryan list, from the reboot's control and the new targeting to the map's lists and MSAA.
- **Designed and not built.** The promoted forms' one move more (`docs/heroes_proposal.md`);
  the bosses' escorts and stat blocks by tier and ramp (`docs/bosses_proposal.md`); the
  Fracture's prize, the commander layer and the economy's verbs (the bible's sections 8, 10, 12).

## Next, in order

Each a session of its own; Ryan's play runs beside them (the to-do's Ryan list).

1. **The foes' line** (`docs/briefs/foes_line.md`, its one brief since 30 November; its first
   session's branch, `ccr-722ca9f0-yj8na3`, landed whole and is gone). His word of 19
   November is done: every domain's kit and sizing at the baseline (the second battle, four
   machines; the code's ramp 1), the first battle built, the bot pricing a purge. In this
   order from here:
   - His marks on the rest of `docs/domain_statuses_proposal.md`, then its rows built and
     read: a foe's Sapped rider for the Ghost line (Phased by source and a ghost's own side are
     built since 27 November, on his word); his read of the formations that rally (the hangar's Foes
     tab shows each formation by name since 20 November, and the table went to him again by
     those names the same day).
   - Every tier-one leader read again at sixty fights or more (the shaman's warband reads 33%
     at every commit back to its thirty-fight sizing), then any leader moved into its band.
   - The graded tide (the brief's section 11 the order; the formation
     pass runs inside it): each value as it settles (the sends by the Convergence first)
     with its dial cut, his marks on the Meadow's table, the other domains a table at a time,
     and the leaders' and the bosses' blocks as a table once a rating's size at each
     Convergence, the target, is set.
   - His play of a second battle, which says whether the budget's shares stand (the brief's
     section 11): the fights are even across the domains, and the battle whole is tight.
   - The tier-one bench (the brief's section 6): a grid for his marks since
     23 November, each find the vanilla with one thing traded, priced from the vanilla he
     settled that day; its survivors to the hangar as placeholders, then content. It brings
     tier one's slottable numbers down to the basics' (Ryan, 21 November).
   - The scorches on every machine above tier one, then the scaling from the baseline: the
     first battle down, its sizing his ("I'll handle that one"), tiers two and three up.
2. **The design sessions, from the briefs**: each decision a bible row, each brief retired
   once its decisions are rows and content. The locked pieces' footing first (its own session
   since 20 November; the Cassowary's redesign built 26 November; the Cottonmouth's
   Integrated Volatile Gas Canister and its model's five barrels built 27 November, its numbers and its
   branches (Stalker, Spitter) on 28 November, Spitter I's carry on 29 November (his line, always on:
   the last piece appended, every match merged; the drum drops a piece's own Spread and Penetrate),
   then its audit and the pipeline's cleanup the same day (Ryan: "make it clean and make sense and be
   maintainable"): one reading of an entry in a fight (`entry_in_use`), a use in its events, a hit's
   riders in their landing order, every mark the team lays through one path (`Skirmish._lay`: the
   Ward asked there alone, the stun's and the Paradox's included), every act of a Sprite's on a Frame
   through one question (`Skirmish.turned_by`: a Ward turns all, a Rage every debuff; both in
   `tests/test_lays.gd`), one
   calculation of a hit for the die, the bot and the hit (`hit_number`, `hit_taken`), and the die
   and the bot held to what lands (`tests/test_pipeline.gd`);
   the Skua's branch round with Ryan, the Clydesdale's two picks next), then the machine back in design (the Swallowtail), the built but
   unfinished (the Needletail, the Musk Ox) and the gunship, the tier-one
   fronts (an Aphelion tier one; Minerva's White Rhino is built, its branches Warden and Peacekeeper since 1 December, its numbers to come; its Megatherium too, its names, branches and numbers to come), Claude's first rounds on his directions
   of 5 and 6 November, the rest as its session comes. The to-do's roster is grouped to match.
3. **The refit pass's tail** (its brief retired 30 November, `git show 0031c913:docs/briefs/refit_pass.md`;
   the to-do's refit line): his word on the first battle's
   block, his marks on the flanks' second patrols, the stock
   re-deal proper as a table in chat first, the component pass, what prices a round (parked
   on his word).
4. **The 200-seed matrix on the desk machine**, the first read of the roster as it stands: the
   skirmish code audit's structural steps are done and the audit retired (30 November, its order
   of work done: the bot's mirrors onto the engine, statuses as data, the Face, the dead code and
   the comments, each checked by the behaviour trace; `git show e0dc187:docs/skirmish_audit.md`; its leftover the to-do's
   Engine line), so the matrix reads the engine's own numbers.
5. **The stock pass's tail**: Ryan's name pass; the Lammergeier's stock; the pricing pass's
   next reads (the bible's pricing row); the heat session (the to-do's heat line; its brief retired 30 November).
6. **The foes' fresh start and the pacing session**: Ryan's marks (the bible's section 12:
   the elites' names and numbers, the compositions' partition, the escorts, roles) and the
   ramp's numbers; then his play of the clocks on the phone.
7. **Balancing for real**, once the sizing, the stock pass and the formations are in: the
   runner's rows on the roster as it stands, prices and tier ladders, the heat report, and
   Ryan's play deciding feel.
8. **The screens**: a prototype hangar, the mission map and the draft, a run he can play.
9. **The economy pass** (`docs/economy_pass.md`): the spending policy, then every price.
10. The rest in the standing order: Ryan's text; the domains' last engine (the planned moves,
    the bosses' open calls); the battery plan's rest; audio; art; the commander layer after a
    balance baseline; onboarding before a phone leaves the desk.

The documents were cut down on 17 November on Ryan's word, so that a new session does not
wade through earlier forms of the game. A session keeps them so: a stale line is replaced,
never appended to, and what a line replaced stays in git.

## Pages

Every page lives in Ryan's account and is republished by its URL (read first), its database
with it, on his word. Only his account uses them (25 November: "The external accounts no longer
exist"; "Only this account will access our artifacts"), so a publish check's word of outside
invitees or other writers is out of date and is not raised with him. A page's link goes into this file in the same commit as its first
publish; the commands are in `README.md`.
Deleted on his word of 1 December: the terminology standard's marks page, every rule settled and
its 34 marks folded (`tools/pages/terminology_marks_page.py` builds one again when a session has
rules for his marks). Deleted on his word of 20 November: the vocabulary marks, the targeting scenes, the roster
analysis, the effects listening page and the engagement sandbox (the README's docs line has the
copies and the roster analysis in git; the sandbox's source is `docs/canvas/`).

- The bible: https://claude.ai/artifact/LnfQcNkQhaDQNsMTTxrjCF, from `docs/design-bible.html`.
  Cut to summaries on his go of 28 and 29 November (its first row says the form: the
  decision, its reason and what reopens it, a quote of his only where the wording is the rule
  or sets its strength): every row that was over 300 words, 142,000 words down to 99,700, the
  rows 439 with the decisions split out of them. Published at v0.705 on 1 December from
  this file at `4119c85` (the page's Version 541: the next merge's BASE), on Ryan's "republish
  the bible too", onto v0.700 (Version 540, from `2ba1d396`, checked against the live page
  byte for byte first; a publish not built on the live version is refused, so a merge's base
  is the live page's own file): every row main's lines had written since (the Megatherium's
  and its readings, the White Rhino's branches, the Empowered fold and the Ability row, the
  audit's passes, Minerva's roster). The file is at v0.709 since, unpublished: Aftershock's tip in
  the statuses table, put to the standard on his word, the Megatherium's names, and the makers'
  science registers and its passive's and shots' names (2 December). An agent can read the live page and publish in its own context, which
  spares the session's (about 45,000 characters a Read, one or two a turn). Before republishing,
  read the live page; if another session moved it, publish a three-way merge onto it row by
  row (`tools/pages/bible_merge.py`: BASE the last publish both started from, the file of
  the commit of the last publish unless the live page says otherwise, OURS this branch's file, THEIRS the saved
  live source with the tool's wrapper line, its trailing newline and `</body></html>`
  stripped): check BASE against the live page byte for byte first. After main merges in,
  check the tables script's run against the file's tables before keeping it: a row it
  reverts belongs to a branch not yet landed. A publish is refused until the session has Read
  every line of the saved live source, in chunks under the read cap (the whole page is about
  200,000 tokens, so a session near its end leaves the publish to a fresh one; the tables are
  denser than the rows, about 30 KB a chunk there and 60 KB elsewhere); read whole first, the
  file goes up with no refusal.
- The hangar: https://claude.ai/artifact/YAswJ7eGJ43ZFMQ6U1yhuH, source `tools/hangar.html`,
  files from `tools/hangar_data.py`'s printed map. Version 385 (2 December): the four Siege
  Battery files the Megatherium's rename left (its model, rig and two renders, nothing loading
  them) set to nothing, on Ryan's "clean up", over 384 (main at `ebd2c10`, one voice, on his "Sure,
  clean up and republish": the page without a maker's voice over a group, the content's makers
  with their style and voice under design and the Megatherium's rename, the pins, readouts,
  renders list, text inventory with 2068 slots none flagged and the briefs data's stamp, and the
  Megatherium's model, rig and renders, new). Version 383 (1 December): main at `c232de7`,
  the Text tab's lints, on Ryan's "yes republish the hangar", over 382: six files moved, the
  chassis, modules and vocabulary content, the readouts, the text inventory (2068 slots, none
  flagged) and the briefs data's stamp. Version 382 (1 December): main at `aa3a7fe`,
  the status and reach names the vocabulary's and the Megatherium, on Ryan's "yes land it on
  main and republish the hangar", over 381: twelve files moved, the chassis, components and
  vocabulary content, the pins, the readouts, the renders list, the text inventory (2068 slots:
  Chip lines 33 with the forecast's three warnings, Map readout 41, Battle log 286) and the briefs
  data's stamp, and the Megatherium's model, rig and two renders, new; the page as 381 left it.
  Version 381 (1 December): main at `9fd1c1e`, the units' names with their capitals, over 380:
  the text inventory and the briefs data's stamp. Before both publishes `edits`, `text` and
  `designs` were empty. Every branch the hangar has
  carried is on main, so a publish from main takes nothing back. A
  publish sends only the files that moved, each checked against the live copy by hash (the files
  listing gives each one's: the first 32 hex of its sha256), with `edits`, `designs` and `text`
  read first. The page runs
  contract 0.2.63 with the `db` and `user` capabilities; the earlier versions are git's.
  The `candidates` collection (his names, 106 rows) stays in the database unread;
  `docs/name_candidates.md` holds them. The service refuses a republish until the live page's saved source has been
  read whole, every line: read it before the publish, not after the refusal. A view counts only in
  the context that read it, so an agent that reads the page for a session reads any moved file
  and publishes too; a compacted context has lost its views, its own publishes' included, so it
  reads the page and every file the publish replaces again first (the refusal names them).
  `build/hangar/designs.json` is one line of about 980 KB: write it indented before reading it whole.
- The tide and bench marks: https://claude.ai/artifact/EShv1rffs72iQUqNjBEq7k (Version 2, 30
  November, its source the foes' line brief; Version 1 the same day, on his "Can you make me a
  marking artifact?"), made from `docs/briefs/foes_line.md`'s
  sections 2, 3, 6 and 8 and content by
  `tools/pages/tide_bench_marks_page.py`, published with the `db` and `user` capabilities: the
  Meadow's eighteen packs (Agree, Change with a rating, a pace and a gate, Cut, Ask), its five
  earlier tier-one formations and patrols that no battle deals (Retire or Place), what its table
  lacks, the tide's ten numbers (his four dials as picks) and the bench's fourteen finds with its
  equipment line. His marks are its collection `marks`, a document an item keyed by its id
  (`pack-two-mandragoras`, `old-goblin-horde`, `value-sends`, `bench-slugthrower`: `title`,
  `group`, `mark`, `note`, `at`, and the `rating`, `pace` and `from` he picked): read them with
  ArtifactData before the fold, and republish from the script when either brief moves, never
  while he is on the page.
- The rules sweep for his marks: https://claude.ai/artifact/LUUwdjFtsqGsVv3NYWzxpN, from
  `docs/rules_sweep_proposal.md` by `tools/pages/rules_sweep_page.py` (Version 2, 20 November:
  the Mole's brief retired under two of its items).
  His marks are its database's `marks` collection, a document an item (id the item's, `V1`),
  `{item, mark, note, by, day, updated}`: read them with ArtifactData before the fold. The page
  runs contract 0.2.96. Republish it from the script's output when the proposal changes.
- The foe picker: https://claude.ai/artifact/1a2yJbdRMfdpJDYXYQoTei (collection `picks`); the
  fix order that worked is the bible's art row.
- The Melody Desk: https://claude.ai/artifact/PcASpr5ijTdPcx1dNg3UoV
  (`tools/soundforge/melody_desk.html`; collections `parts` and `melodies`), at its version 8.
- The pair page: https://claude.ai/artifact/19BTqzwbJ4q8qoUxCZNtSW
  (`tools/soundforge/out/pairs/`, built by `pair_sketches.py`), at its version 89 (24 November:
  the passed pairs, Hold The Line, Night Shift and The Far Bank, on the switch as they ship, the
  rounds that passed, checked against the game's files channel by channel; their stale
  first-round entries gone; the run on Hold The Line's shipped halves; `pair_sketches.py
  shipped` rebuilds that side from the live manifest, read first, and leaves the rest). A version
  holds at most 256 MiB of files and a publish 64 MB, so a round's new files go up with the
  old round's removals, in two publishes when they pass the limit.
