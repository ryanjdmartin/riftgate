# Campaign code audit, 25 December

Ryan's ask of 24 December: "I'd like the code audit, and the mechanics review, but taking in the
new direction as locked." This is the code audit, the third after the skirmish's and the battle
screen's and with their question, his of 7 November: "weird mechanical exceptions, redundant code
branches, duplications, unused code, and any other spaghetti nonsense". The mechanics review is
`docs/mechanics_audit.md`.

Read from main at `7c7ce9c4` in ten parts: a run's rules (`sim/campaign.gd` against
`docs/rules.md`, The campaign); the same file and what it leans on as code (`sim/profile.gd`,
`refit.gd`, `ramp.gd`, `loadouts.gd`); the campaign's screen; the menus' shared pieces
(`game/ui/menu_screen.gd` and round it); the staging ground, in two parts; the projection table,
the mission map and the Convergence's band; the bay and the showroom; the main menu and the
Gauntlet; the saves. Every file was read whole by at least one reader. Nine of the ten were stopped
by a usage limit before they wrote up; their findings were taken from what they had run, and
Claude checked each against the code before it was built or listed. A line saying *run* was
measured; the rest is read.

The direction taken as locked: the commander's powers leave a run with the Frames' abilities, so
nothing is raised on how a run picks or keeps them.

It retires once its questions are answered and what is left of it is struck or the to-do's.

## Where it stands

Every bug found is fixed, each with a test that failed first, but the three questions below. No
balance number moved. What was wrong:

- **A run's rules.** With the finale due and nobody fit to fight, REPAIR on any quiet city gave the
  capital up. A run that lost no city fought its finale at a fourth tier the game does not have. A
  won finale counted a boss beaten for the domain its ground came from. A boss a run had beaten came
  back in a quarter of runs (*run*: 15 of 60, 0 of 144 since). A guest's packs paid their Anathema to
  the domain leading the rift. A Frame an offer brought stood on its maker's shelf unbuyable, and a
  wreck in the shop could be stripped of its kit. A lost finale was reported as a city fallen.
- **The Gauntlet.** Its finale could open on nobody (*run*: 3 of 90 runs), its hangar sold an
  upgrade one battle early, its hangar card showed an upgraded Frame at its old numbers, and a run
  put down as a fight opened came back to that fight won.
- **The saves.** Orders came back in another order; a fight forgot its rerolls owed and taken and
  its Sponsorship tallies; a save of another version was offered as CONTINUE, which did nothing; a
  save cut short by the app closing was lost with the one before it.
- **The main menu.** The quick battle and the instant skirmish took more than four Frames. A kept
  setup lost the module in the slot an upgrade adds, and fielded a piece sent back to design.
- **The pages.** A finger's tap beside a popup shut it and pressed what lay under it. A finger on a
  keyword of a card opened its tip and chose the card as well: on the main menu, reading an upgrade
  took it. The settings went under the page they had drawn again; a codex under the popup it came
  from. A Frame's page put back as it was still offered SAVE. The showroom's cards kept a damaged
  city's mark-up after its repair. Back opened the menu over an open log, END TURN's question or a
  pack's formation, and a finger on a formation's Sprite could shut the codex it had just opened.
- **The frame.** The menus' scanlines, some 640 rects on the phone, were drawn again every frame,
  behind a battle too; a tap on the mission map framed the whole table again; a battle was made
  before its loading cover came up.
- **The structure.** Both modes extend one garage (`sim/garage.gd`: the roster, the stores, the
  fitting, the tiers); the three places share one eye (`game/campaign/run_place.gd`); both battle
  screens share one question, one log and one outcome (`game/ui/ask_box.gd`, `log_box.gd`,
  `outcome_box.gd`); the four saves have one reader and one writer. The readers of old save forms,
  what nothing called and the word blueprint are gone. *Run*: 24 campaign runs and 12 Gauntlet runs
  report the same before and after the garage, and 656 saves written before the work open and write
  back the same.

## The roots

1. **A mode kept its own copy.** The Gauntlet held its own roster, fitting, upgrade gate and report,
   and three of its four bugs were in the copy. The garage ends the copy, not the habit: what a
   battle or a run needs next goes in the shared file.
2. **A finale is no city.** The capital's rift goes through the code every city's does, and each
   place that forgot to ask gave a bug: the forfeit, the boss count, the lost battle's report, the
   plates still counting down. A new rule on a city asks first whether it is the capital's too.
3. **A tap arrives twice.** Godot sends a finger's press as a mouse's and then as its own, so what
   acts on the first lets the second through to whatever it leaves there. `Hud.shuts` is the one way
   to shut a popup, and `Hud.pressed_through` says which of the two to act on.
4. **A save said less than the undo did.** The undo copied a fight's tallies and the save did not.
   Both read one dictionary now, so a new tally is kept by both or by neither.

## Questions, Ryan's call

1. **The starting front you do not fight first pays only Frames when you win there later.** Both
   starting rifts are dealt before the first battle, when an offer is machines alone, and nothing
   deals the second again (`Campaign.deal_offer`). So a second, third or fourth battle won there
   brings one to three Frames and no component or module, and with the Baboon drafted, Aphelion's
   brings the Macaque alone. The bible's offers row has one of each kind from the second battle.
   Claude's lean: deal it again as the first battle ends, before the next front is chosen.
2. **A second quick press on BUY buys the next thing on the shelf.** BUY takes the chosen item and
   chooses the next one, so two presses are two purchases (Claude's choice in building the shop,
   never yours; `CampaignScreen._buy_item`, and the rules say it). Claude's lean: nothing is chosen
   after a purchase until you tap.
3. **What a finished run adds to the codex.** The profile, built ahead and wired to nothing yet,
   takes every domain the run won a battle against; the word was the domains it beat. The rules say
   what the code does for now. Claude's lean: leave it so, a codex being of what was met; it is
   yours when the profile is wired in.

## For your eye

- At a 16:9 glass the briefing's table is short, and two cities' plates overlap on most of its
  pages, where a tap inside one city's walls can be its neighbour's (*run*; once in fifty pages on
  a glass like your phone's).
- With a final chosen, the plates warn of what the turn costs the other cities as if the battle were
  lost. Winning it also closes that domain's other rifts (28 of 94 finals won), which no plate says.

## Latent

- The range's shots draw from a pool of meshes by kind, and three rounds of one kind in the air at
  once share two (never in 1,800 frames of play).
- The validator passes what the game never deals: an elite or an escort marked for the graded tide,
  a graded patrol that hunts, a formation that hunts, an elite rated under four (the meter counts it
  as four) and a patrol rated four.
- `Profile.absorb` folds the same run in twice if asked twice.
- A save written before this work keeps what the fixes now forbid until the run moves on: a rift
  showing a boss already beaten (it is fought again: twice in 135 old saves played out), a shelf
  stocking a Frame the roster holds, and a Gauntlet fight resumed with no pack, whose parts and
  riders come back unscaled. A save written since has none of them, so nothing mends an old one.
- One test holds a plan's cancel where the mover's own step is under another's; none holds its
  rider's half (`Battle._retaken`).
- A save is written beside the last and moved over it, and no earlier copy is kept: a file cut
  short reads as no save, and that run is gone.

## Structure, left

Each its own small pass with no change in behaviour, none pressing:

- The scroll bar's look is built in five places; `Hud.scroller` is the one (`pause_menu.gd`,
  `codex_box.gd`, `run_cards.gd`, `gauntlet_screen.gd` build their own).
- The campaign's page and the Gauntlet's on the main menu, and the two screens' menu and save, are
  near copies (`MainMenu._campaign_page` and `_gauntlet_page`, `_battle_screen` and
  `_gauntlet_screen`; `_open_menu` and `_save` in both screens).
- Small twins: the shuffle in `sim/campaign.gd` and `sim/battle_map.gd`, the dashed edge in
  `hud_button.gd` and `hud_tile.gd`, a unit's turn toward its next hex in `map_3d.gd` and
  `frame_actor.gd`, a texture's cutting in `shell_looks.gd` and `domain_ground.gd`.
- Three save versions are raised by hand, and most of the run's 47 moved only because the battle's
  did. The run's could be read from the battle's.

## Unused, left

- Built ahead, on purpose: the profile (`sim/profile.gd` and its save), and
  `Campaign.sponsorship_by_maker`, which waits on the Sponsorship's offer.
- Read by tests alone: `Showroom.featured`, `Settings.reset_display`, `Battlefield.is_free`,
  `Effects.explain` with `Effects.effect_text` (some 130 phrases the screen left behind), and a
  dozen small readers of the rig, the die and the sounds. `Tech.JOBS` is a list nothing reads.
- `tools/endgame_fours.py` refuses its own squads, on main too: they are 23 October's, the Baboon's
  five pieces for its four hardpoints and several pieces drafts today.

## Text and records

- The campaign's screens write most of their words in code, as `campaign_screen.gd` and
  `tools/hangar_text.py` both say ("drafts until the flow settles"); the to-do's line on the
  campaign's screens has them going to templates then.
- "Gate damage a battle" in every campaign report before this work read a won battle as none and a
  fallen city as its whole gate (`docs/measurements.md`, 25 December).
