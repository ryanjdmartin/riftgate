# The basics, reshaped

Ryan's, 9 to 14 December, in chat: the six basics do not cover the game's shapes ("AoE is a
primary part of our game and it isn't represented as a core piece"), and four reach the front
alone where two reach the back. Nothing here is content yet: the names and makers are his, and
every tier-one stock die is dealt again from this list (its table goes to him in chat first).
The kit row of the bible and the basics' paragraph of `docs/rules.md` change when it lands.

## The list: eleven he named, a twelfth open

| Piece | Maker | Reach | Number | Heat | Against today |
|---|---|---|---|---|---|
| Rivet Gun | Minerva | Direct | 3 | 4 | as built: the vanilla |
| Tomography Laser, the Lure piece, in the Shoring Jack's place | Minerva | Direct, one Sprite | Lure, 1 Armoured on its machine | 1 | new; no cooldown ("Yup lock it") |
| The twelfth, its line and name open | Minerva | | | | his shape, 14 December: "The one shape we don't have is a big hitter gated by cooldown instead of heat"; a Direct 5, his call of the same day; its line under Open, where no 5 its cooldown gates reads level with the Carbine |
| Laser Carbine | Kestrel | Direct | 4 | 5 | as built |
| Airburst Rocket | Kestrel | Indirect | 2, Spread 1 | 5 | W&S's Airburst Shell, a tier-one find until now (2 for 4 with Brittle); "Airburst at 5" |
| Vulcan Beam | Kestrel | Direct | 2, Penetrate 2 | 4 | W&S's Enfilade Beam, a tier-one find until now (4 for 5, Penetrate 3), renamed for Kestrel (14 December: "enfilade being a W&S term"); "Enfilade at 4" |
| Twin Autoguns | W&S | Direct | 2 twice | 5 | was 3 for 4 (the split a point of heat, the bench's price) |
| Scattershot Coilgun, the set-up gun | W&S | Direct | 1, Spread 1 | 3 | new |
| Ankle Mortar | W&S | Indirect | 3 | 5 | as built |
| Halo Projector | Aphelion | itself or an ally | Barrier, cooldown 1 | 0 | as built |
| Positron Refractor, the laser artillery | Aphelion | Indirect | 1 three times | 5 | new (12 December: "I think it's worth it, let's build it. Maybe a kind of laser artillery for Aphelion?") |
| Microbot Swarm, the Cleanse piece | Aphelion | itself or an ally | Cleanse | 0 | new (13 December: "I think a cleanse piece is appropriate"); the heat and no cooldown are Claude's draft |

His lines that set it: "I still want to keep true riders to T1 pieces. So ablate, shock,
empowered, etc.", so Spread, Penetrate and a split are shapes a basic may hold and a rider is a
find's. Of the Lure: "Yes to no Cooldown, and it should be a single target. Very few pieces
currently grant multi target lure and that makes it a chassis specialty." Ward stays a find.
Cleanse did too, he being "leery of creating a polarized balance situation, where riders are
tuned around the existence of Cleanse", until 13 December: "I think a cleanse piece is
appropriate." Twelve is his the same day: "As far as adding 2 more, I think we might as well,
just because round numbers are good."

Claude's leans he took, each a reason and no rule: the Lure Direct, since every Lure in
content is Indirect and tier one's back rank holds the rider-layers, so the basic moves damage
and an Indirect Lure stays a chassis's or a find's; 1 heat, the price of the Integrated Lures,
which do more; 1 Armoured, the basics' one answer to volume with the Jack gone.

## What the small model said

`tools/shapes_model.py` (three machines, a formation of two ranks, heat under the reboot; no
dice, no shields, no content, its aim greedy: a direction, never a price). A 2 and a 3 both
take two shots at a standard 4, so a 2's cost shows on a thin 3, a thick 6 and plate alone. The
1 with Spread 1 is a set-up gun: beside vanillas it turns a rank of 4s into one-shots, and a
squad of it finishes nothing behind plate. Plate is on 14 of tier one's 176 bodies and nearly
every formation stands shoulder to shoulder, so a Direct 2 with Spread 1 met its counter too
seldom at 4 heat and never at 3 (his: "that chip damage is very efficient against swarms").
At a maximum of 12 a point of heat is no constant price: 3 holds four shots, 4 three, 5 and 6
two each.

The three strikes of 1 from Indirect read as the Ankle Mortar wherever nothing is plated, its
strikes all going into the one body it is aimed at, and as nothing behind a point of plate (a
squad of it never finishes a plated formation). So its worth is all in what counts hits, a
Brittle, an add a hit, a passive that reads each one, and the model holds none of those: it is a
piece for the machines that count, and a weaker Mortar on the rest. A Direct 5 for 7 heat reads
best of the plain guns against plate and behind the Carbine everywhere else; an Indirect 4 for 6
reads as the Carbine, the model having no back rank worth reaching.

A cooldown is only a rate in that model, so `tools/cooldown_model.py` puts its aim and damage on a
die: three dice of five entries holding tier-one basics of 3, 4 and 5 heat, the gun once on the
first, two rerolls a round, against ten formations, three of the shapes model's and seven of tier
one's big bodies and elites as content has them (the treant grove, the wild hunt, the shaman's
warband, the old man, the cinder tortoise, the Nob, the reaper). Its first runs had every other
entry a vanilla, so a gun's heat counted in steps of 4 (one of 4 heat packed three shots to a
reboot, one of 5 two), and were read off eight standard 4s alone, where a big hit is wasted (Ryan,
14 December: "Your comparison doesn't make sense. It's also not just about meeting kill thresholds
on fodder, bosses and elites and massive foes exist too"). What it says now: an entry shows about
one round in five and seldom two running, so a cooldown gates the fishing, never the showing. In
plain play a cooldown of 1 or 2 takes about an eighth off a gun's gain over the vanilla in its
place; where the player spends the rerolls fishing for it, one of 1 takes a fifth to a quarter and
one of 2 up to three eighths; two copies on one die take turns and all but dodge it. That holds for
a gun a gauge holds twice, of 6 heat or less: once its heat holds a gun to a shot a gauge, a
cooldown of 1 adds nothing (a 5 for 7 or for 8 reads alike with one and without).

On a die a point of heat has no constant price either: a shot costs the room in the gauge that
nothing else on the die can use beside it. Beside basics of 3 to 5 heat a shot of 5 to 7 leaves room
for any of them, one of 8 not for a 5, one of 9 for a 3 alone and one of 10 or more for nothing, so
heat past 9 prices nothing (a 7 for 10, 11 or 12 reads alike to a decimal: −2.7 in plain play, −8.1
fished). Two heat a point past the Carbine, the initial pass's price (the Transonic Rifle 5 for 7
and the Thermal Ray 6 for 9; Ryan, 14 December: "That's not my ladder. That's the initial pass as
set"), is a straight line laid over those steps: its 5 for 7 reads twice the Carbine's gain (−3.8 in
plain play, the Carbine −1.9), its 6 for 9 the Carbine's (−2.0) and its 7 for 11 its 7 for 9 less a
little (−2.7 and −3.1). In plain play a 5 comes level with the Carbine between 8 heat (−2.6) and 9
(−0.6), a 6 at 9, and a 7 at no heat at all; fished, the 5 for 8 reads a little past it (−5.0, the
Carbine −4.3), the 6 for 9 past it (−5.9) and every 7 far past (−8.1 or more). In the gun's place
the list's other guns read from under a point ahead of the vanilla to three behind it (the Twin
Autoguns −0.7, the Airburst Rocket +3.1), the model holding none of their riders and most of its
formations big bodies, so the Carbine is the basics' top here as in his play. (The numbers are
`docs/measurements.md`, 14 December, the third to fifth entries.)

## Set aside, each with what it failed

- A plain 2 for 3 heat: the vanilla's equal against a standard 4, so it crowds the Rivet Gun.
- 1 three times, or 1 twice, for 3 heat (his): balanced only where a point of armour is common,
  and useless there.
- An Empowered basic, a debuff basic: a rider is tier one's (10 December). Opened for the twelfth
  on his line of 13 December ("even if it carries one of the more simple riders, perhaps"), and
  passed over on 14 December for his big hitter on a cooldown, with the rest of that bench (a
  Brittle gun, a Shock projector, an Exposed designator, a 5 for 7 as the initial pass priced it;
  their holes are in git).
- An Indirect or a free Lure: the Proximity Klaxon without its Spread, and the Integrated
  Lures undercut.

## Open

1. The makers, settled, three a maker as the table has them (his, 11 December: "We don't want
   70% of the basics to be W&A"; "Give W&S the scattergun and kestrel the airburst shell ...
   Otherwise the makers are fine"; 14 December: "Give Kestrel the beam, renamed to the Vulcan
   Beam (enfilade being a W&S term). Aphelion gets the 1x3 as the Positron Refractor, and the
   Microbot Swarm as the cleanse"). When the list lands the Enfilade Beam's entry becomes the
   Vulcan Beam, as the Airburst Shell's becomes the Airburst Rocket, so the name Enfilade is free
   for a W&S piece.

   The Microbot Swarm's line, Claude's draft for his turn: Cleanse, itself or an ally, no heat,
   no cooldown, nothing more. It lifts every rider tier one's foes lay (Ablate, Scorched,
   Brittle, Sapped, Exposed, a foe's Jammed and Corrupted). It is a dead entry where nobody
   carries one, so a cooldown would only cost it more; and a reboot lifts Jammed and Corrupted
   already, so it is one cure of two and no rider need be sized against it.

   The twelfth, Minerva's, his shape (14 December): "The one shape we don't have is a big hitter
   gated by cooldown instead of heat. We don't have much cooldown gated anything, really, do
   we?", and then: "I didn't mean no heat, just not as a sole cost. What's a viable cooldown 1
   piece look like?" So it pays heat and a cooldown both, which sets aside for this piece his
   line of 14 November in the vanilla's bible row ("for basics, the only cost we should have is
   Heat"); the row carries both when the list lands. Six live pieces carry a cooldown, all of 1
   but the Ammit's Quintessence Tap's 3, and none deals damage: the Halo Projector and the Blast
   Door (a Barrier each), the Phase Inducer, the White Rhino's Polarity Inversion Field and the
   Prairie Dog's Flakshot Spreader. The commander's powers are the one thing a cooldown alone
   prices.

   What the model above reads, each line's change in blows against the vanilla in its place in plain
   play, fishing and two copies: the Carbine −2, −4 and −4 per cent. On a cooldown of 1 a point of
   heat and a point of damage trade about evenly up to 5 heat (5 for 3, 6 for 4 and 7 for 5 read −7
   or −8 in plain play), and past it the gun's worth is its hit: a 7 reads −6 or more at every heat
   to 8 and −3, −9, −7 at 9, a 6 holds at −6 from 5 heat to 7, and a 5 reads about −4 from 5 heat to
   7, −7 or −8 fished. So a big hit, the cooldown as its main price and the basics' level: a line
   holds two of the three. Claude's draft of 14 December, Direct 7 for 5 heat on a cooldown of 1, is
   withdrawn: it stood on the first runs' reading of it as level with the Carbine, and it reads −7,
   −15, −15. The 6 for 4 on a cooldown of 2 offered beside it reads −7, −12, −14, as he said of the
   two: "7 damage for 1 cooldown at any heat, been able to one shot any T1 foe every other round,
   sounds way better than 6 for one less heat."

   His calls (14 December): the basics' level, and no 7. "We're not looking for cut above. Cut
   above is tier 2. And anything that one shots the roster unconditionally is certainly in find
   territory, not a basic. It cannot be 7." Claude's lean of that day, the 7 for 5 a cut above
   knowingly, is passed over. The 5 holds its place by what it kills: "5 kills an armoured goblin,
   that gives it a role." A goblin's Shield Wall gives it and the Sprites beside it 1 Armoured, and
   the goblin shaman's Lightning Shield every Sprite, so a body of 4 under a point of Armoured
   falls to a 5 and stands to the Carbine's 4. The model's eight plated 4s stand for that line:
   every 5 on a cooldown at 3 to 7 heat reads 78 to 82 blows there in plain play, the 5s at 8
   heat 83 and 84, the Carbine 88 and the vanilla 89.

   His first candidate, "What about 5-3-1?": Direct 5, 3 heat, cooldown 1 reads −7, −12, −13, as
   the 7 for 5 in plain play and behind it fished (fishing, the Nob falls in 9.2 rounds beside it,
   8.8 beside the 7 and 10.2 beside the vanilla). Its strength is its heat, a point more than the
   Carbine for two heat less, which puts it well past the basics' level. The model has no shields,
   so a reboot costs its turn alone; in the game the machine stands bare through the foes' turn
   too, so a cheap heat reads stronger there than here.

   The two he weighs now: "I don't hate 5-5-1. What does 5-4-2 look like?" Direct 5 for 5 heat on a
   cooldown of 1 reads −4.0, −7.5 and −8.4, as a 5 for 7 with a cooldown of 1 or none (−3.8, −7.5,
   −6.8) save with two copies: in plain play and fished the cooldown is worth two heat. Direct 5 for
   4 heat on a cooldown of 2 reads −5.0, −8.2 and −10.0, a point past it in plain play, under a
   point past fished and nearly two with two copies. It keeps the vanilla's heat and pays for its
   two more in the cooldown, so it is the nearer to his shape of 14 December; fishing brings it back
   every third round where 5-5-1 comes every other; and its die lands on it dark twice as often (0.3
   times a fight in plain play and 0.6 fished, against 0.1 and 0.3). Beside them, 5 for 4 on a
   cooldown of 3 reads −4.6, −7.3, −9.4 and 5 for 5 on 2 −3.8, −7.1, −8.1. Dice of four and of six
   keep the order. Both are the Carbine's better whenever they show, a 5 at its heat or less, and
   the Carbine keeps the chain.

   Claude's lean, for his turn: 5-5-1, knowingly past the Carbine. Measured against the Carbine, the
   top basic he settled by play, and not against the initial pass, no 5 that its cooldown gates
   reads at the basics' level. A 5 comes level with the Carbine at about 8 heat (−2.6, −5.0, −4.2
   against −1.9, −4.3, −4.2), and there its heat holds it to a shot a gauge, so a cooldown of 1
   changes nothing and one of 2 a few tenths: heat is its price. A cooldown gates a 5 only at 6 heat
   or less, where a gauge holds two, and there the 5s read about twice the Carbine's gain (5-5-1
   −4.0, 5-5-2 −3.8, 5-6-2 −3.5 in plain play), two fifths of the way from the Carbine to the 7 for
   5 he placed at tier two in plain play and a third fished. 5-5-1 is his shape at the Carbine's own
   heat, so the model's missing shield flatters neither. 5-4-2, Claude's lean before, stood on the
   initial pass's 5 for 7 as a yardstick; it reads the further past the Carbine, and its cooler heat
   reads stronger in the game than here. A Direct 5 for 8 is the line if the twelfth must sit level
   with the Carbine, and it gives up his shape: heat its price, no cooldown.
2. The names, settled: his of 12 December ("Tomography Laser, Airburst Rocket, Scattershot
   Coilgun") and of 14 December, the Vulcan Beam, the Positron Refractor and the Microbot Swarm.
   The twelfth's is open.
3. The stock dice of tier one, dealt whole from this list and never adapted from what stood
   (his: "that was always just kind of thrown together without much thought"). Claude's draft,
   in chat on 11 December, for his turn:

   | Chassis | Stock | What it leans on |
   |---|---|---|
   | Badger | Scattershot Coilgun, Vulcan Beam, Tomography Laser | an Ore a Sprite damaged; armour under a Lure |
   | Baboon | Laser Carbine, Vulcan Beam, Airburst Rocket, Halo Projector | support from the back, a Barrier to give |
   | Wild Boar | Rivet Gun, Laser Carbine, Scattershot Coilgun, Vulcan Beam, Tomography Laser | every gun Direct under Juggernaut, the Lure's Armoured holding it |
   | Echidna | Rivet Gun, Scattershot Coilgun, Airburst Rocket, Halo Projector | a Sonic Needle in each Sprite a use hits, one a use since 12 December, so its guns are wide and a split adds nothing; a blow its Barrier takes whole still lays its needle; no Lure piece (his, 12 December: "the echidna and rhino do not want the lures based on their kit and roles") |
   | White Rhino | Rivet Gun, Ankle Mortar, Halo Projector | a weapon to set its Drone at either rank; no Lure piece, as the Echidna |
   | Prairie Dog | Positron Refractor, Scattershot Coilgun, Halo Projector | Brittle a blow, after its Flakshot: three strikes or three Sprites |
   | Macaque | Laser Carbine, Vulcan Beam, Twin Autoguns, Rivet Gun | four weapons, each turning its offhand |
   | Cassowary | Rivet Gun, Twin Autoguns, Positron Refractor, Halo Projector, Laser Carbine | a Sustained Recoil a hit, so two and three strikes charge it and the Carbine is the hit worth doubling; its cylinder opens on a random entry, so no order lines that up by itself |
   | Funnel-web, tier one since 11 December in the Cottonmouth's place | Scattershot Coilgun, Twin Autoguns, Positron Refractor, Airburst Rocket | a Vitriol a hit on each Sprite looking away: two wide, two deep, two Direct and two Indirect |
   | Skua | Twin Autoguns, Vulcan Beam, Rivet Gun | a weapon a round, cool enough to keep its shield up |
   | Storm Petrel | Laser Carbine, Airburst Rocket, Vulcan Beam, Rivet Gun | hot guns as fuel, 5, 5, 4 and 4 |
   | Clydesdale | Alpha: Twin Autoguns, Laser Carbine, Ankle Mortar, Airburst Rocket. Bravo: Tomography Laser twice, Halo Projector twice | offence against defence, two Direct and two Indirect |

   Neither the Microbot Swarm nor the twelfth is on a die yet: the table is dealt again from
   the twelve once both have their lines.
   The Positron Refractor is on the three dice that count hits (12 December, Claude's placing: the
   Prairie Dog, the Cassowary, the Funnel-web) and the Echidna's row follows its needle; every
   other row is the 11 December draft, and Claude told him which were thinly reasoned (the
   Baboon, the Macaque, the Skua, the Storm Petrel, and the Rivet Guns that fill). With it the
   Twin Autoguns are on five dice where they were on seven.

4. The finds the list overlaps, for the tier-one bench (`docs/briefs/foes_line.md`, section 6):
   the Howitzer beside the Airburst Rocket, the Slugthrower's bench trade now the Autoguns', the
   Proximity Klaxon beside the Tomography Laser, the Flechette Pod beside the Positron
   Refractor, the Decoherence Veil and the Blast Door as they were.
5. The Cottonmouth's stock at tier two, which may hold the keyword shells its drum is for.
6. A read over content before any number is trusted: the list laid over tier one's second
   battle (`sim/refit.gd`'s spec), then his play.
