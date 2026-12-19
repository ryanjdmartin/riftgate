# How gameplay text is written

Ryan's standard for the text that tells the player how the game works (17 to 24 November): a
term's tip and the keywords list, a component's readout and codex rows, a Sprite move's lines,
passives and module rules, the chips, the battle log and the map's readout. Lore and flavour
quotes are his and follow no rule here. Read this before drafting or changing any of that text;
`docs/voice.md` holds what he has signed as his own, to write beside. A rule tagged *settled* is
his, and every rule here is. An untagged rule is Claude's lean, which the text follows until he
marks it (`tools/pages/terminology_marks_page.py` builds a page for his marks). The pass that
wrote the standard, its counts and its settled calls are in git (`git show
0a5b913:docs/terminology_proposal.md`). `tests/test_terms.gd` holds every tip to the mechanical
parts.

## 1. A tip at a glance

- **Words.** *Frame* is ours, *Sprite* theirs, *unit* either; Frame and Sprite are capitalised and
  never tappable. A piece names its own Frame `{self}`: its name where one is open ("the
  Nemesis"), "this Frame" where none is (rule 3). A Frame *uses* a component, and each blow that lands is a *hit*. A Sprite is
  *defeated*, and the Frame that did it *killed* it; a Frame is *wrecked*, a component *destroyed*.
  A chassis's built-in components are *Integrated*; *Fixed: X* means only X may be used.
  Never foe, machine, enemy, blow, strike, shot, falls or felled; "spend" only for a resource paid
  (rerolls, Ore). The HUD's own voice (ENEMY PHASE) stays.
- **Labels.** A timed line opens with its label and a colon, then a capital (rules 10 and 31).
  An always-on line has none.
- **Conditions** sit inside the line: "When Hit: If targeted, ...". **Riders** land at Resolve and
  name whom first: "Each unit hit gains 2 Exposed." **A grant is a block**: "Attacks Gain:" or "Weapons Gain:", then
  what that thing gains on lines indented two spaces, its events bare ("Hit:", "Resolve:"), drawn
  beside a bar. **Hit By Weapon** labels what only a weapon's hit sets off on the unit hit (rule 41).
- **Stacks.** Whom first, then what it gains, number first ("Each unit hit gains 2 Brittle");
  "Gain N X" on the carrier itself;
  "Reduce stacks by 1", "by half, rounded down". What a status's effect uses up goes after the
  effect ("At 0 Heat: Reboot immediately, then remove Rage."), and what ends is named ("Turn
  Start: Remove Ward.", "Remove all Sapped" where it stacks). A chip and a keyword on the die say
  "X N". A timer's stacks are its clock, never its strength.
- **Damage.** "Hit for N" is a hit: Shield, then Armour, with Barrier, Brittle and When Hit. "Suffer
  N damage" is not a hit: Shield first and nothing else. "Lose N Hull" comes off Hull alone (rule 39).
  An extra hit of a use brings what the use's hits bring, a hit no use makes brings its number
  alone, and only a hit on the target is Targeted: a line names only what differs (rule 40).
- **Numbers.** Digits; rates use "per". A status's numbers are its own, never the move's or the
  passive's that laid it. `{N}` fills with the unit's current sum and goes only on a per-stack
  line ("+1 damage per stack ({N})"); in a keyword's tip it is the keyword's number.
- **Shape.** Technical lines, not prose: "Fixed: Knuckles of Fury", "Reboot disabled.",
  "Cooling disabled." Precise and succinct, a sentence a line, "Then," only where the order
  matters, no semicolon. It names no other
  rule that may change, no piece that carries it, and never its own heading. Game nouns are
  capitalised as his lines write them: Heat, Max Heat, Shield, Hull, HP, Max HP, Armour, Weapon,
  Equipment, Buff, Debuff, Reboot.
- **As written:**
  - Brittle: "When Hit: +1 damage received per stack ({N}). / Turn Start: Reduce stacks by half, rounded down."
  - Shocked: "Hit By Weapon: If targeted, double damage received before applying defensive effects, then remove Shocked. / Conducts Chain."
  - Golden: "Attacks Gain: / Hit: +2 damage dealt. / +1 Armour. / Gain Suppressed upon losing 25% Max HP since the start of the effect. / Suppressed: Remove all Golden. / Turn End: Reduce stacks by 1."
  - Penetrate: "Also hits all other Sprites in the same column, dealing {N} damage."

## 2. The rules

### Who

**1. Frame, Sprite, unit.** (settled 23 November: his word)
Our side's pieces are *Frames*, the other side's are *Sprites*, and *unit* means either, always
capitalised but never tappable terms. "Foe", "machine" and "enemy" leave the shown text (his: "I
want to stop using 'foe'. I'd prefer something like Sprite for the flat faction"; "Sprite and
Frame?"). The engine keeps its own names. The HUD's ENEMY PHASE stays ("Keep it, no need to
change that"). The tips, the target lines and the glossary are swept; the other kinds follow as
each is rewritten.
- "Target: Every Foe" → "Target: Every Sprite"
- "this machine" → "this Frame"

**2. Name a group by who is in it.** (settled 22 November: his mark, 2-A)
Ours are Self, Any Frame, Another Frame, Every Frame, Every Other Frame. The Sprites' are Self,
Another Sprite, Every Sprite, Every other Sprite (rule 1's words). Every Frame is one term for a
buff on your whole team and a Sprite's attack on it, and Every Sprite one for a weapon on every
Sprite and a Sprite's move over its whole side (his yes of 30 November): a tap on either opens both
entries. Built on the target lines and the tips.
- "Any ally or self" → "Any Frame"
- "Every Ally" → "Every Frame"

**3. A piece names the Frame it's on: `{self}`.** (settled 27 November: his word)
A component, a passive, an upgrade, a module and a tip say `{self}` for the Frame they are on
(his: "Use self everywhere, it's more future proof"). It reads as the Frame's name wherever one
is open, "the Nemesis", since a roster holds one of each chassis (his: "I want to lock in only
ever having one of a chassis. Then, we can be more specific, instead of 'this frame' we can use
'the Nemesis'"), and as "this Frame" where none is: the glossary, a piece in the stores. A
Sprite is never named, two of one being their design: on one, `{self}` reads "this Sprite".
It takes a capital where it opens a line or follows a label. A status's own lines still name no
carrier where they say what happens to it ("Gain 1 Brittle", rule 37); a condition that needs
its carrier says `{self}`.
- "Its weapons deal +1 damage to a foe carrying Cryo." → "{self}'s weapons deal +1 damage to a Sprite carrying Cryo."
- "Hit: Change intended target to this Frame." (Lure) → "Hit: Change intended target to {self}.", on the Nemesis's die "to the Nemesis"

**4. A round's halves are the Frames' turn and the Sprites' turn.** (settled 29 November: his word, "Sure, as you say")
Each side by rule 1's word, on the map as in a skirmish (his note of 28 November: "The Frames'
turn"); "you" stays for the player where a line needs one ("the packs you kill"). Ally and enemy
stay out, rule 1 having retired "enemy" (the HUD's ENEMY PHASE aside).
- "at the end of the player's turn" → "at the end of the Frames' turn"
- "on the enemy's turn" → "on the Sprites' turn"

**5. A Sprite's turn, and the move it makes.** (settled 29 November: his word, with his change)
Its *turn* is when it acts, its Turn Start and Turn End around it; its *move* is what it does, a
named act (Bloodlust), and its *intent* the move it shows this round. A unit that loses its act
"Cannot act.", and its status's own decay line says when it acts again (his: "Just say 'Cannot
act.' The decay line should cover the 'next' part"). The word "action" goes, and the term "Foe
action" becomes "Sprite move" (renamed with rule 1).
- "skips its telegraphed action" → "Cannot act."

### Whom

**6. One format for the target line.** (settled 28 November: his mark)
It's "Target:" plus the group, and for a weapon, its reach after a comma. Terms keep their
capitals and everything else is sentence case. A move aimed at a place keeps its plain words
("Target: Empty places"). Built on the die's target lines and on every Sprite move's: whom it acts
on, its condition ("When any Sprite is hurt") and its once and Last Gasp lines.
- "Every foe" → "Every Sprite"
- "One of its own" → "Another Sprite"

**7. "The target" and "each Sprite hit".** (settled 28 November: his mark)
*The target* is the one unit the use or move is aimed at. *Each Sprite hit* (or *each unit hit*) is
every unit it lands on: the target plus anything its area reaches. The tips use both.
- "every foe the entry reaches is Exposed" → "Resolve: Each unit hit gains 2 Exposed."

**8. Area words.** (settled 29 November: his word)
*Beside* means left or right in the same rank. *Behind* and *in front of* mean the other rank of
the same column. *Adjacent* means all of those, never a corner (his note of 28 November, "Every
adjacent"): the Mine's blast, the one text that needs it, said "around".
- "every foe round its slot" → "every Sprite adjacent to it"

**9. The attack's targeting word goes on its target line.** (settled 19 November: built)
"Target: The hottest Frame" and its kin: the sturdiest Frame (Shield+Hull), the flimsiest Frame
(Shield+Hull), the hottest Frame and the most buffed Frame, his picks of 28 November (section 4).

### When

**10. Event labels.** (settled 22 and 23 November: his word)
A timed line opens with its label, then a colon: Turn Start, Turn End, Round Start (his line of 29
November), Round End, and a use's events (rule 31). "Its" never needs to say whose. Past those, the labels the tips use (his "The
rest is fine", with "When broken -> Shield Broken", and his "Hull Damaged" of 24 November): When
defeated, Reboot, Shield Broken, Hull Damaged,
Skirmish Start, When it would gain X, When X would be reduced, At N stacks (a count run down
included: "At 0 stacks:"), X as X is gained
(Golden's "Suppressed:", Drill Out's "Burrowed:"), Hit By Weapon, Buffed (a buff its carrier gains,
his of 30 November: "Commits a die can change to "Buffed:""), and a grant's block,
"X Gain:" with its thing's own Hit, Commit and Resolve under it (rule 41). A carrier's own event
is bare, as a grant's are (his mark of 28 November, B: "Reboot:", "Suppressed:", "Burrowed:"). A status
that names no duration lasts the skirmish (settled 28 November, his word: "Lasts Skirmish should be
the default, and if it was the battle it would say so"); "Lasts the battle." is a line of its own
for what lasts past it, and "Lasts the skirmish." may say the default outright.
- "As its turn ends it halves" → "Turn End: Reduce stacks by half, rounded down."

**11. A status's timing lives in its tip.** (settled 22 November: his mark, 11-A)
A text that applies a status gives its name and number, and states a time only when that source
changes it.
- "It roars and its fur goes gold: its blows hit 2 harder ... for three rounds" → "Gain 3 Golden."

**12. A time is a count with its tick written.** (settled 29 November: his word, "Build the Resolve",
and his Countdown line)
No line says "in 2 rounds" or "for 2 rounds", which leave open whether this round counts (his, 28
November: "I'd rather always use something objective like our Expose stacks where the tick is
clearly defined and spelled out explicitly. No guesswork then"). What lasts is a timer, its stacks
what is left and its tip's label saying when one goes ("Turn Start: Reduce stacks by 1."). What
comes later is a count with its tick, then what its 0 does, named (his line, 29 November: "Round
Start: Reduce stacks by 1. At 0: The Obsidian Tyrant uses Firestorm this round"), its threshold in
rule 10's form: "At 0 stacks: The Obsidian Tyrant uses Firestorm this round." A Sprite's Countdown
is earned, thematic and really lethal ("to earn that, it needs to be REALLY lethal"), and runs
while the Sprite acts: no move winds up in reach (his, of a turn spent gathering: "None of these
are even close to threatening enough to warrant that"), the climbs aside, where the Sprite is out
of reach ("Gain Aloft, then hit next turn"). "This round" stays for the round under way (Parry,
Essence, the Countdown's 0).
- "Gathers for two rounds, then 8 needles at once." → the move's needles alone: it lands as announced
- "Lands in 2 rounds" → "Round Start: Reduce stacks by 1. / At 0: ..." on a chip

**13. Round, skirmish, battle.** (settled 22 November: his mark, 13-A)
A *round* is the Frames' turn plus the Sprites' turn, a *skirmish* one pack fought to the end, a *battle*
the whole map. "Skirmish" is the noun; "fight" stays only as a verb.
- "It lasts the fight" → "Lasts the skirmish."

**14. A stack changes by "reduce stacks"; what ends is removed by name, after its effect.** (settled 23 and 24 November: his word; 29 November, his patterns)
"Reduce stacks by 1", "Reduce stacks by half, rounded down". No plural to adjust. What a status's
effect uses up goes after the effect, "do this, then remove", never "consume to", so the effect
is plainly done even where its removal is prevented (his, 29 November: "switching from 'consume
to...' to 'do this, then remove.' It helps with the confusion we had before as to whether an
effect still does its thing if its consumption is prevented"). What ends is named, never "it" or
"this" ("naming the effect name within itself, when applicable. I think we should specifically
call out what gets interacted with, without using 'this' as the identifier"): "Remove all X" for
a status that stacks, "Remove X" for one that never does (his of 23 November: "non-stacking
statuses shouldn't say 'reduce to 0'"). A Cleanse or a Purge *removes*.
- "a stack fades" → "Reduce stacks by 1."
- "Turn Start: Removed." (Ward) → "Turn Start: Remove Ward."
- "When its heat reaches nothing, the Rage ends and it reboots at once." → "At 0 Heat: Reboot immediately, then remove Rage."
- "Commit: Consume all stacks to gain +1 damage per stack ({N})." (Spun Up) → "Commit: Gain +1 damage per stack ({N}), then remove all Spun Up."

### What things are called

**15. A term is written with its capitals.** (settled 28 November: his mark)
That way it shows in its colour and can be tapped. Ordinary words stay lowercase.
- "every machine scorched, ×4" → "Each Frame hit gains 4 Scorched."

**16. A label writes stacks "Name N"; a sentence names whom, then the number first.** (settled 28 November: his mark; 29 November, his word)
"Ablate 2" on a chip and on a keyword's line on the die; in a sentence, whom first and then what it
gains, the number before the name (his ask of 28 November, "We should try to do 'target -> effect'
style descriptions wherever we can", and his word of 29 November on "each": "Go for each, your
grammar makes sense"): "Each unit hit gains 1 Ablate", "The target gains 2 Empowered", and "Gain 3
Golden" on the carrier itself. "Each" keeps a count on its own unit: a weapon that hits twice with
Spread hits the target and both Sprites beside it twice each, and "Each unit hit gains 2 Brittle
per hit" can only mean 4 on each. His word of 23 November stands under it ("Apply N Ablate, yes.
Not Ablate 1. It's shorthand for 'Apply N stacks of Ablate.'"). "×" only means times, as in a
weapon's hits or a multiplier. "+" and "−" only mean a change to a number.
- "Grants Empowered ×2" → "The target gains 2 Empowered"
- "Resolve: Apply {N} Brittle per hit to each unit hit." → "Resolve: Each unit hit gains {N} Brittle per hit."
- "Corrupt 2" → "Corrupted 2" (his word of 30 November: "Corrupt can get changed into Corrupted to follow the convention"), and with it every keyword the keywords list merges into the status it lays (his, the same day: "yes rename them all"): Exposed, Jammed, Sapped 2, Scorched 2, Shocked and Suppressed, as Ablate, Brittle and Cryo were already. Swallow, out of the list, keeps its own (his, of it and the Invert since retired: "no, dont rename them").

**17. A chip shows its stack count as a plain number.** (settled 28 November: his mark)
"2" instead of "×2"; a single stack shows no number, a timer shows its count at one. Built on the
chips, their readouts ("Brittle 2"), the die's equipment and the codex; his eye on the phone is the
to-do's.

**18. A readout says what kind of act it is, by its name.** (settled 28 November: his mark, with his change)
Attack N, Buff or Debuff, the same three words on both sides, in the title bar or on the line under
the name (his: "it can be in the title bar or somewhere otherwise called out by the name"). A
Sprite move that guards or mends its own side (brace, recover, heal, Cleanse, Barrier, Regenerate,
Phase) is a Buff, as a Frame's equipment that does so is (his, 29 November: "Why is it Defend and
not buff like components?"); its intent keeps the shield mark, so a guard reads apart from a rally.
Built on both sides: a component's readout and codex row say "Buff", and what it grants is a line
under its target, whom first ("The target gains 2 Empowered", rule 16).
- "Grants Empowered ×2" (the line under a buff's name) → "Buff", the grant on a line of its own

**19. A keyword's line matches its chip on the die.** (settled 28 November: his mark)
Built: a gate, the component's own rule, follows it ("Suppressed on a Sprite carrying Brittle").
- "Apply Ablate 2 on hit" → "Ablate 2"

**20. Each stat has one label, spelled out.** (settled 28 November: his mark)
HP stays the only abbreviation.
- "ATK 4 // ARM 1" → "ATTACK 4 // ARMOUR 1"

**21. Attack and hit.** (settled 22 November: his word)
An *attack* is one use of a weapon, or one attack move. A *hit* is one blow landing on a unit,
an attack's or another source's (rules 39 and 40). "Blow", "strike" and "shot" leave the text.

**22. Defeated, wrecked, destroyed.** (settled 23 November: his word)
A Sprite is *defeated* at 0 HP ("When it falls -> when defeated"), and whoever got it there *killed*
it. A Frame is *wrecked*. A component is *destroyed*. "Falls" and "felled" leave the text.
- "When this foe falls" → "When defeated"

**23. A component is used, not spent.** (settled 22 November: his word)
You *use* a component by dropping its die on a target. "Spend" stays the engine's word and the
word for a resource that is gone once paid (rerolls, Ore).

### How it reads

**24. A tip is precise and succinct.** (settled 22 and 23 November: his words; a sentence a line, 4 December: his words)
- It says what happens in the game's terms and nothing more, and names no other rule that may
  change ("if either gets changed, the tip needs editing as well").
- No semicolon. A sentence a line: a tip splits on its periods, and no line chains steps (his, 4
  December: "I think it is probably safe to split on periods"; "as in the case of the mole, we
  shouldn't have 3 steps in one line"). Claude's reading, his to move: a passive's, a step's, a
  module's and a move's lines split so too, and a die's rule keeps its sentences on its one line
  (rule 43: a component's rule is a line).
- "Then," opens a line only where the order matters (his: "we don't need to 'then' things where the
  order doesn't matter"). Effects whose order does not matter may share a sentence, joined by "and",
  another unit's part last and its subject first, so the change of subject is plain (his: "it makes
  sense to put the mole's bit last to make it clear that we're changing subjects from the target to
  the Mole. I also flipped the Mole's bit into 'subject -> effect' as per standard"):
  - "Turn Start: Gain 1 Brittle and Pinned. Then, take a hit for 1 damage and drain 5 Momentum from the Mole." → "Turn Start: Gain 1 Brittle and Pinned. / Then, take a hit for 1 damage and the Mole loses 5 Momentum." (Brittle comes before the hit; the hit and the drain in either order)
- A condition goes inside the line, never in its label ("On Hit: If targeted").
- A per-stack line shows its unit's sum, his {N} ("+1 damage per stack ({N})"); a line that only
  counts stacks shows none.
- A status's numbers are its own, never the move's or the passive's that laid it.
- It names no piece that carries it, and never repeats its heading.

**25. Rule numbers are digits, and rates use "per".** (settled 28 November: his mark)
"For each" stays where a long rule follows the count (his note: "'for each' is still correct in
certain scenarios, such as 'For each stack, {long explanation}.'").
- "a point a stack" → "1 per stack"

**26. Repeat the noun, a sentence each.** (settled 28 November: his mark, with his change)
Two facts are two sentences, each naming its own noun, so no clause leans on another's words
(his: "This should be two independent sentences. Avoid extended prose where the ambiguities of
language can cause even the slightest confusion").
- "a machine's as the player's turn ends, a foe's as its own turn does" → "A Frame's Empowered halves at the end of the Frames' turn. A Sprite's Empowered halves at the end of its own turn."

**27. A move's line is its rule.** (settled 28 November: his mark, with his change; 29 November, his word)
No prose: the flavour leaves a move's lines (his, 29 November: "That's the prose we should be
cutting. That's flavour text, if we decide to add that to moves"), so a move's flavour, if moves
get one, is a text of its own. Its rule follows these rules, and by rule 11 a status it lays is
named, not explained. A group says whom it holds and no more: Every Sprite takes in the
one that moves (his: "'itself included' not needed. It says Every, not Other, so no more needs be
said"). A move's name is its Sprite's own, so moves that work alike need not share one (his, 28
November: "the move is part of their identity. It's not Pokemon").
Built on every dealt move: a blow's prose leaves whole, its composed lines saying it (Attack N, its
target, its riders), and a move that does more says it a line an effect ("Gain 1 Armoured." / "Every
Sprite beside it gains 1 Armoured.").
- "Bloodlust: every foe on the field hits 2 harder, itself too, fading by half each round." → "Every Sprite gains 2 Empowered."

**28. A Sprite's page says what it is, then how it fights.** (settled 22 November: his mark, 28-B)
The lore stays word for word, and advice is cut entirely. Built on every page: how it fights is
said by its moves, its statuses named ("its Kill Order leaves one Frame Exposed for every Sprite to
turn on"), its numbers left to the move lines and a follow-up's rhythm unsaid.

**29. Retired words leave.** (settled 28 November: his mark)
These follow from rulings he has already made: shields and vents as pieces (but the Musk Ox's
reload and machines in design), overshield, Retaliate, a chassis's cooling, "braces" (Armoured),
"burning" for Ablate, "enemy", "falls"; and since, "foe" and "machine" (rule 1), "blow", "strike"
and "shot" (rule 21), "take N damage" (rule 39), and "entry": what the die shows is a component
(his, 29 November: "Go with component everywhere"), and an empty hardpoint comes up blank.

### Timing

His proposal of 22 November, for design and for the player alike: a use split into events, so a
rule says exactly when it acts. "These are not replacements for actual code hooks."

**30. A property has no event.** (settled 22 November: his word)
Spread, Penetrate, Instant and "Ignores Armour" are always on, so they are written bare.
- "Penetrate" → "Also hits all other Sprites in the same column, dealing {N} damage."

**31. A use's events, in order.** (settled 22 November: his words, Commit and Resolve; 29 November, his word, both sides)
*Commit*: the target is chosen, before any hit. *On Hit* and *When Hit*: as each hit lands.
*After Hit* and *After Being Hit*: once that hit's damage is known. *Resolve*: every hit done;
riders land here, so no hit of a use feeds on what the use lays. A Sprite's move is a use with the
same events ("Build the Resolve"): its riders land at its Resolve.

**32. When a status acts.** (settled 22 November: his word)
Turn Start, Turn End, Round Start, Round End, and when it is removed ("Hit By Weapon: If targeted, double damage
received before applying defensive effects, then remove Shocked").

**33. Conditions.** (settled 22 November: his word)
Inside the line: "If any Sprite hit was defeated", "If damage dealt", "If targeted". The extra hits
of Spread and Penetrate fire every event but the target's.

**34. The Honey Badger, written so.** (settled 22 November: his example)
- "Ore" (Resource): "Maximum 3. Consumed by Bullion Fragmenter. At 3 Ore, base Armour increases by 1."
- "Chainsaw Claw": "Ignores Armour. After Hit: If damage dealt, gain 1 Ore."
- "Bullion Fragmenter": "Commit: Consume all Ore. Hit once per Ore consumed. No Ore is gained from these hits."

### Phrases

**35. Common phrases.** (settled 29 November: his words)
A piece's own rule is written in line on the piece, no term standing for it (his, 29 November, of
Consumes: "It probably doesn't need to be, it's self evident I think, and better explained in line
as a special effect"; 30 November, of the Stoker's: "If the self ablate only has one carrier, it
should probably be unique", and of the fourteen other rules one piece each carries: "Those things
you listed should ALL be unique effects"); what only a weapon spends sits in a "Weapons Gain:" block (rule 41), so no
line says "if a weapon was used"; "When it would gain X: Prevent it" for what stops a status
landing; "Cannot be cleansed." on a debuff no Cleanse removes, until the headings say it (rule 24);
X and Y for an entry's two printed numbers ("+X damage per Y Heat vented, as shown on the entry");
"Only X available." gave way to "Fixed: X" for a die held to one component (24 November).
- "Hit: If a weapon, consume all stacks of the named status on the Sprite hit. +{N} damage per stack consumed." (Consumes) → the Backdraft Charge's own line, "Hit: +1 damage per Ablate on the Sprite hit, then remove all Ablate."

**36. A reach over every Sprite targets the field.** (settled 24 November: his word)
"A weapon that hits every sprite, for that reason, should probably be coded as none are targeted,
since its targeting the field." Its tip says "No hit is Targeted", and the engine aims none of its
hits (`docs/rules.md`, Every Foe).

**37. Technical lines, not prose.** (settled 24 November: his word)
"You're still writing prose and not technical lines": a line states the rule, no "its" and no
clause it can do without. A status's trigger lives on what grants it: the Nemesis's passive says
"Turn Start: If at Max Heat or higher, remove all Debuffs and gain Rage.", and Rage says what it
does. So a status never grows itself: its stacks come from what lays them, which says so (his,
27 November, of Paradox: "I don't think stacks should be able to multiply themselves, so it
should be the baboon applying it, as the source").
- "Its Knuckles of Fury are its only component, and gain Instant." → "Fixed: Knuckles of Fury" (Rage) and "During Rage, gain Instant." (the Knuckles)
- "Cannot reboot by choice." → "Reboot disabled."
- "When another Debuff is applied: Gain 1 stack per stack applied." (Paradox) → the line leaves the tip; the Baboon's passive lays the stacks

**38. Game nouns are capitalised.** (settled 28 November: his mark)
His lines of 24 November write Heat, Max Heat, Debuffs and Reboot with capitals, beside Armour
and Max HP: so do Shield, Hull, HP, Weapon, Equipment, Buff and Debuff (his, 29 November: "Add
Weapon, Equipment, Buff, and Debuff to the capital list"). "Damage" stays lowercase, as his lines have it.

### Damage

**39. Hit, suffer, lose.** (settled 24 November: his word)
His format of 24 November: "I like hit for N, suffer N damage, and lose N hull as the format
examples that we want", for his ask the same day, "standardize the difference between something
that hits, and is affected by armour and brittle and such like the Mole's Drill debuff, and flat
damage that bypasses all that like Ablate." Three verbs for the three ways damage lands:
- *Hit for N*: a hit. A Frame's Shield takes it first, then Armour comes off what reaches Hull or
  HP; Barrier, Brittle and every When Hit apply. A status's own line says "take a hit for N damage".
- *Suffer N damage*: not a hit. A Frame's Shield takes it first, then Hull or HP; Armour, Barrier,
  Brittle and the hit events never touch it (Ablate, Corrupted).
- *Lose N Hull* (HP, Shield): off that number alone, nothing before it (Volatile, Overheated,
  Vitriol).

Hull Damaged reads all three. The verb says what touches the damage, so no line adds "Ignores
Armour and Barrier" to say it again.
- "Turn End: Take 1 damage per stack ({N}), then reduce stacks by 1. Ignores Armour and Barrier." (Ablate) → "Turn End: Suffer 1 damage per stack ({N}), then reduce stacks by 1."
- "Take 1 Hull damage per stack ({N}), ignoring Shield and Armour." (Overheated) → "Lose 1 Hull per stack ({N})."
- "Then, take 1 damage" (Applied Momentum) → "Then, take a hit for 1 damage"

**40. What a hit brings.** (settled 25 November: his go-ahead on the session's plan)
Every hit meets the Sprite's Shield, Armour, Barrier and Brittle (rule 39). What it brings from
its source follows from where it comes from, so a line names only what differs:
- An extra hit of a use (Spread, Penetrate, the Beam Rifle, the Beam Sword, a reach over every
  Sprite) starts from its own number and brings everything the use's own hits bring: this
  Frame's bonuses, the weapon's damage rules, its keywords and its riders.
- A hit no use makes (a Mine's blast, the spill past a kill, the Wild Boar's shove, the drill's
  tick) brings its number alone and meets the Sprite's own Armour.
- Only a hit on the use's target is Targeted, so no line says an extra hit is not. A reach over
  every Sprite says so, since the die lands on a Sprite it does not target (rule 36).
- The exceptions say themselves: Ricochet is the use's but brings this Frame's bonuses alone (his
  of 25 November, of its buffs, damage rules, riders and Targeted: "I think it should change to
  yes-no-no-yes and that becomes cleaner"), and the Mine brings the riders it banked.
- "Also hits all other Sprites in the same column, dealing {N} damage. The extra hits are not Targeted." → "Also hits all other Sprites in the same column, dealing {N} damage."
- "for 1 damage, with every effect of the weapon except area" (Ricochet) → "for 1 damage. No effect of the weapon applies."

**41. A grant is a block, a weapon's hit, and whom a rider lands on.** (settled 26 November: his word)
- What a status gives its carrier's attacks, weapons or uses is a block: an "X Gain:" line, then
  what that thing gains on lines indented two spaces, each with its own event written bare (Hit,
  Commit, Resolve), so "on" goes and no line need say "if a weapon was used" (his: "I want to
  further specify the exact thing each buff or debuff applies to"; "I want the block of things
  applied to the weapon or whatever to be visually blocked, so it's clear when subsequent lines are
  part of the grant or not. And note that this lets us get rid of 'on' and simplify our verbs a lot
  to be more clear"). The game draws a block in from the line above, beside a bar. "Attacks Gain"
  where a Sprite may carry the status (rule 21: an attack is a weapon's use or an attack move),
  "Weapons Gain" where only a Frame does, "Weapons and Debuffs Gain" for a weapon's or a debuff's use
  on a Sprite (his, 29 November: "That should say 'Weapons and Debuffs'"), a piece's name for one piece ("Inertia Drill Gains"). A component's own hit is
  "Hit:" too (Lure). "On Weapon Hit", a day old, goes with "On Hit".
- On a passive, an upgrade, a module or a status, a use's event (Commit, Hit, After Hit, Resolve)
  is never bare: it sits in the block of what gains it (settled 30 November, his word: "Remember
  'weapons gain' and not just resolve on a chassis or buff"), "Weapons Gain:", "All Components
  Gain:" or a piece's own name ("Heliographic Death Ray Gains: / Resolve: Reboot immediately.").
  A component's or a keyword's own line stays bare, the use being its own (Lure's "Hit:"), and so
  does an armament's, whose weapon the passive's text says gains it (the Beam Sword's "After Hit:"), and what
  reads its carrier being hit (When Hit, Hit By Weapon, Applied Momentum's "Resolve: If hit").
- *Hit By Weapon* labels what only a weapon's hit sets off on the unit hit, so an equipment's hit
  never reads as one (his: "I was avoiding the nuance between a weapon hit and an equipment hit
  ... We should use 'Hit By Weapon:' and 'On Weapon Hit:' where applicable"). When Hit stays for
  every hit: a Sprite's attack on a Frame, an equipment's hit.
- A rider names whom it lands on, first: "Each unit hit gains", "Each Sprite hit gains" or "Each
  Frame hit gains" (his: "Some keywords are missing 'to all targets hit' which I thought was
  implied but now think is worth the extra words"; "target -> effect", rule 16), in rule 7's words,
  since *the target* is the one unit a use is aimed at and only its hit is Targeted (rule 40).
- "On Hit: -1 damage dealt per stack ({N})." (Sapped) → "Attacks Gain: / Hit: -1 damage dealt per stack ({N})."
- "On Weapon Hit: +2 damage per stack ({N}). Resolve: If a weapon was used, reduce stacks to 0." (Spun Up) → "Weapons Gain: / Hit: +2 damage dealt per stack ({N}). / Resolve: Remove all Spun Up."
- "When Hit: If by a weapon, consume all stacks." (Cryo) → "Hit By Weapon: The attacker loses 1 Heat per stack ({N}), then remove all Cryo."
- "Resolve: Apply {N} Brittle per hit." → "Resolve: Each unit hit gains {N} Brittle per hit."

### Passives, upgrades and modules

**42. A passive, a step and a module rule say when as a tip does.** (settled 1 December: his mark, a session's lean of 30 November; "instead of" and titles 4 December: his word)
- Their timed lines take rule 10's labels, and a use's event its block (rule 41, his word): "Weapons
  Gain: / Resolve: Gain 1 Ore per Sprite damaged.", "Equipment Gains:" beside "Weapons Gain:". Where
  no label fits, the condition is the label, as a Sprite move's condition is (rule 6): "When any
  Sprite is defeated:", "When {self} gains Heat:".
- A status they grant is named and left to its tip (rules 11 and 37): "Barrier: Gain Juggernaut
  Drive.", "When any Sprite is defeated: Gain 1 Essence."
- What a step changes is said with "instead of" (4 December: "Use instead rather than in place"):
  a number, the new one first ("gain +3 damage instead of +2"), or what a rule would do ("Reduce
  Armoured to a third, rounded down, instead of removing it."); one that renames a piece says "X
  becomes the Y.", then the Y's line; what holds while {self} carries a status opens "During X,"
  (his line on the Knuckles of Fury, "During Rage, gain Instant.").
- Each stands under its title, a line of its own (4 December: "titles always on their own line"):
  the passive's name, the step's direction and numeral ("UNBREAKABLE I"), the module's name and its
  source ("SPALL LINER (MODULE)"). A module's one-line rule follows its stat lines ("Hull +8. Hull Damaged: Gain 2 Shield."),
  and a rule with a block starts its own line ("Hull +20, Shield +12. / All Components Gain: /
  Commit: Lose 3 Hull.").
- "Ammo", like "rerolls", is a resource, so it is spent.
- "Hits from Brittle foes deal -1 damage." → "When Hit: If the attacker carries Brittle, -1 damage received."
- "Taking hull damage stands up 2 shield." → "Hull Damaged: Gain 2 Shield."

**43. A component's rule is a line of the standard.** (settled 1 December: his mark; its first part his word of 30 November)
- A rule one piece carries is that piece's own, written whole on it, no term standing for it (his,
  30 November: "Those things you listed should ALL be unique effects"; rule 35): "Commit: Reduce
  Heat to 0. +1 damage per 2 Heat vented.", "Commit: If the target is at or below half Max HP, ×2
  base damage." Only a rule more than one piece carries keeps a term, its line its chip ("Ignores
  Armour", rule 19).
- Every rule is a line of the standard, its event first and whom first, the component's own
  use bare (rule 41): "Resolve: The target's die rolls again.", "Resolve: Gain 1 Armoured."
  What a use lays on its own Frame is a line a grant, "Gain N X" as on any carrier (rule 16; his
  "Gain Ablate 2" of 30 November, the Stoker's): "Resolve: Gain 1 Hardened Light, up to 3." /
  "Resolve: Gain Ward."
- The compact line (the Gauntlet's lists, a Frame's kit in the main menu) is the head as the die shows it,
  the reach as the target line names it (Indirect, Every Sprite), the number, its hits, the
  keywords by their terms, its Cooldown, its Heat and its costs; then each rule, set off by a dot:
  "Indirect 2 Brittle 2 (+3 Heat) · Resolve: The target's Brittle is not reduced this round."
- A hold line names what it comes from, then what it does to the component showing: "Corrupted 2:
  Suffer 6 damage when used.", "Ricochet: The Skua hits the target 3 more times for 1 damage."
- "a kill brings 2 rerolls" → "Resolve: If any Sprite hit was defeated, gain 2 rerolls."
- "Corrupted: bites its owner for 3" → "Corrupted: Suffer 3 damage when used."

**44. A condition on the kind a Frame uses names the kinds.** (settled 1 December: his word)
"Equipment" alone leaves open whether the engine's two other kinds count, the Integrated shield and
vent (a dealt component is a weapon or equipment: the rules' No recovery on the die). A line says
which it means: "a Buff or Debuff" for equipment by the kit words, "Non-Weapon" where those two
kinds count too (his: "officialize it as equipment, but our new convention would specify that as
either 'Buffs or Debuffs' or 'Non-Weapon'"). The Nob's Enrage is the first, a Buff or Debuff.
- "When any Frame uses equipment: Gain {n} Enraged." → "When any Frame uses a Buff or Debuff: Gain {n} Enraged."

**45. The battle log and the map's readout.** (settled 1 December: his word)
The log is present tense, a line an event as the engine resolves it, and may say more than a tip
does (his, 1 December: "the main thing I'd change from your proposal is tense, and smoothing it
out it a little. The log can still be a little more verbose than the other descriptions, that's
kind of its purpose"). A hit gives its damage as it arrives, then what each pool lost, and what
took a share in brackets; a status landing is whom, then what it gains (rule 16); a change to a
unit's own numbers is its name, the change, and its cause in brackets; a Sprite's move speaks
under its name, the Last Gasp's under the term. A cause is its event label (rule 10), its
status or the piece behind it; a component is named by its name (the session's lean of 1 December, for his mark), its
compact line only where no component makes the entry. Capitals follow rules 15 and 38.
- "Kite hits Gel: 8 damage, -7 HP (Armour)", "Gel hits Honey Badger: 4 damage, -1 Shield, -2 Hull (Armour)"
- "Kite gains 1 Ablate", "Honey Badger: -1 Shield (Ablate)", "Honey Badger: +1 Ore"
- "Mandragora's Last Gasp: Honey Badger gains 2 Brittle", "Mandragora: Defeated", "Gel Splits into 2 Half-Gels", "Clydesdale rolls again", "Honey Badger Reboots"

The map's info panel is a technical readout, a label and its value (his, the same day: "that's
often weird prose too, when it should be closer to a technical readout"), the label in bold: a
pack's move, what it strikes the wall for, its target and the time to it (his of 4 December: "NAME
. threat_pips / move: 2 / Wall damage: 15 / Target: Wall / Estimated time to target: 3 turns"; its
threat is the chevrons beside its name, and its members and its size its formation's picture, so
no line says any of them: "Omit Massive from the boss, its redundant - as is Massive on a
formation"), the boss's seal, a cache's numbers, and the ground's crossings a line each by what a hex
costs, in standard words (4 December: "The whole cross/wade/wall in the info panel is silly. That
can be cleaned up and simplified with more standard words"), the Frames' ways and the packs
together ("Just unify into one for both packs and frames").
- "Threat Level: 3" → the chevrons beside the name; "Massive" → the formation's picture; "Goblin · Mandragora · Move 2" → "Move: 2"; "Target: Gate · Attack 15" → "Wall damage: 15" and "Target: Wall"
- "Arrives: 3 turns" → "Estimated time to target: 3 turns"; "Contact: This Turn" → "Contact: Imminent"
- "Sealed: Until the Rupture" → "Rupture required to break seal"; "Blueprint: 25% (one the run lacks)" → "Blueprint: 25%"
- "Cross: Hover, Flyer, Winged packs" → "Move cost 1: Hover, Flyer, Winged packs"; "Wade: Tracked, Walker, Wheeled, Packs (2 Move per hex)" → "Move cost 2: Tracked, Walker, Wheeled, Packs"; "Wall: Tracked, Walker, Wheeled, Hover, Packs" → "Impassable: Tracked, Walker, Wheeled, Hover, Packs"
