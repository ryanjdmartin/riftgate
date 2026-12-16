# The basics, reshaped

Ryan's, 9 to 15 December, in chat: the six basics do not cover the game's shapes ("AoE is a
primary part of our game and it isn't represented as a core piece"), and four reach the front
alone where two reach the back. Nothing here is content yet: the names and makers are his, and
every tier-one stock die is dealt again from this list (its table goes to him in chat first).
The kit row of the bible and the basics' paragraph of `docs/rules.md` change when it lands.

## The list: twelve he named

| Piece | Maker | Reach | Number | Heat | Against today |
|---|---|---|---|---|---|
| Rivet Gun | Minerva | Direct | 3 | 4 | as built: the vanilla |
| Tomography Laser, the Lure piece, in the Shoring Jack's place | Minerva | Direct, one Sprite | Lure, 1 Armoured on its machine | 1 | new; no cooldown ("Yup lock it") |
| Slugthrower, the cooldown gun | Minerva | Direct | 5, cooldown 2 | 5 | the find's name and entry, 4 for 4 until now (15 December: "move slugthrower"); his shape, 14 December: "The one shape we don't have is a big hitter gated by cooldown instead of heat"; his line of the same day: "Let's go with 5-5-2 and see how it feels in context" |
| Laser Carbine | Kestrel | Direct | 4 | 5 | as built |
| Airburst Rocket | Kestrel | Indirect | 2, Spread 1 | 5 | W&S's Airburst Shell, a tier-one find until now (2 for 4 with Brittle); "Airburst at 5" |
| Vulcan Beam | Kestrel | Direct | 2, Penetrate 2 | 4 | W&S's Enfilade Beam, a tier-one find until now (4 for 5, Penetrate 3), renamed for Kestrel (14 December: "enfilade being a W&S term"); "Enfilade at 4" |
| Twin Autoguns | W&S | Direct | 2 twice | 5 | was 3 for 4 (the split a point of heat, the bench's price) |
| Scattershot Coilgun, the set-up gun | W&S | Direct | 1, Spread 1 | 3 | new |
| Ankle Mortar | W&S | Indirect | 3 | 5 | as built |
| Halo Projector | Aphelion | itself or an ally | Barrier, cooldown 1 | 0 | as built |
| Positron Refractor, the laser artillery | Aphelion | Indirect | 1 three times | 5 | new (12 December: "I think it's worth it, let's build it. Maybe a kind of laser artillery for Aphelion?") |
| Microbot Swarm, the Cleanse piece | Aphelion | itself or an ally | Cleanse, 1 Armoured | 0 | new (13 December: "I think a cleanse piece is appropriate"; 15 December: "Add armoured 1 to the cleanse, your shape works"); no cooldown |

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
which do more; 1 Armoured, an answer to volume with the Jack gone (the Swarm's 1 Armoured the
other since 15 December).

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

   The Microbot Swarm's line, settled (his, 15 December: "Add armoured 1 to the cleanse, your
   shape works"): Cleanse and 1 Armoured on itself or an ally, no heat, no cooldown. The Cleanse
   lifts every rider tier one's foes lay (Ablate, Scorched, Brittle, Sapped, Exposed, a foe's
   Jammed and Corrupted); the Armoured is its floor where no rider stands to lift, half the
   Shoring Jack's 2 on itself, so the entry is never dead. A reboot lifts Jammed and Corrupted
   already, so the Swarm is one cure of two and no rider need be sized against it. With a floor
   it is worth a die anywhere, so his worry above, riders tuned around Cleanse, is the stock
   table's to keep. Beside it the Blast Door and the Shoring Jack read as its armour doubled, and
   both are cut (his, the same day: "Cut blast door and jack"; `docs/tier_one_bench_proposal.md`,
   Today's tier-one finds).

   The twelfth, Minerva's, settled: Direct 5 for 5 heat on a cooldown of 2 (his, 14 December: "Let's
   go with 5-5-2 and see how it feels in context"). His shape of that day: "The one shape we don't
   have is a big hitter gated by cooldown instead of heat" and "I didn't mean no heat, just not as a
   sole cost"; its size: "We're not looking for cut above. Cut above is tier 2", "It cannot be 7"
   and "5 kills an armoured goblin, that gives it a role" (a goblin's Shield Wall and the goblin
   shaman's Lightning Shield lay 1 Armoured, so a 4 under it falls to a 5 and stands to the
   Carbine). It pays heat and a cooldown both, which sets aside for this piece his line of 14
   November in the vanilla's bible row ("for basics, the only cost we should have is Heat"); the row
   carries both when the list lands. It is the one weapon with a cooldown: six live pieces carry one
   and none deals damage. The model reads it −3.8, −7.1 and −8.1 in plain play, fishing and two
   copies, the Carbine −1.9, −4.3 and −4.2: knowingly a step past the Carbine, since a cooldown
   gates a 5 only at 6 heat or less, where every 5 reads about twice the Carbine's gain, and a 5
   comes level with the Carbine only at about 8 heat, where a cooldown changes nothing
   (`docs/measurements.md`, 14 December, the third to fifth entries). His play in context says
   whether it stands. The rounds that led here, 5-3-1, 5-5-1, 5-4-2 and a 7 on a cooldown, are in
   git (`git show 1e16c1f:docs/basics_proposal.md`). Its name is the Slugthrower's (his, 15
   December: "move slugthrower"): the find's name and content entry become the basic's, so the
   Mole and the Giant Sloth, whose dice carry the find, carry the basic once the list lands.
2. The names, settled: his of 12 December ("Tomography Laser, Airburst Rocket, Scattershot
   Coilgun"), of 14 December, the Vulcan Beam, the Positron Refractor and the Microbot Swarm, and
   of 15 December, the Slugthrower for the twelfth.
3. The stock dice of tier one, dealt whole from this list and never adapted from what stood
   (his: "that was always just kind of thrown together without much thought"). Claude's deal of
   16 December, in chat for his turn (the draft of 11 December, dealt before the Microbot Swarm,
   the Slugthrower and the White Rhino's control kit, is in git):

   | Chassis | Stock | What it leans on |
   |---|---|---|
   | Badger | Scattershot Coilgun, Vulcan Beam, Tomography Laser | an Ore a Sprite damaged, so a rank and a column; armour under a Lure |
   | Wild Boar | Rivet Gun, Slugthrower, Vulcan Beam, Scattershot Coilgun, Tomography Laser | every gun Direct and Penetrate 2 more under Juggernaut, added to its own (his, 16 December: "Boar should stack penetrate, same as other spread and penetrate granters"): a 5 through a column, the Beam's 2 with 4 behind it, a rank and what stands behind each; the Lure's Armoured holds Juggernaut beside the Plow |
   | Echidna | Scattershot Coilgun, Airburst Rocket, Slugthrower, Halo Projector | a Sonic Needle in each Sprite a use hits, so two wide guns, one at either rank; the Slugthrower the hit its chip lacks; a blow its Barrier takes whole still lays its needle; no Lure piece (his, 12 December) |
   | White Rhino | Ankle Mortar, Vulcan Beam, Microbot Swarm | a weapon that hits the Enforced Sprite Lures it, and it stands in either rank: Indirect reaches it anywhere and the Beam through its column; the Swarm for the riders the blows it draws carry, its Armoured on top of its plate; no Lure piece, as the Echidna |
   | Clydesdale | Alpha: Twin Autoguns, Laser Carbine, Ankle Mortar, Airburst Rocket. Bravo: Tomography Laser, Microbot Swarm, Halo Projector twice | offence against cover, two Direct and two Indirect; Bravo one of each utility basic, the Barrier twice so its cooldown takes turns |
   | Prairie Dog | Scattershot Coilgun, Positron Refractor, Halo Projector | Brittle a blow, after its Flakshot: three Sprites or three strikes |
   | Funnel-web | Twin Autoguns, Positron Refractor, Scattershot Coilgun, Ankle Mortar | a Vitriol a hit, worth most stacked on one big body: two and three strikes deep, the Refractor at either rank; one cheap wide gun, one plain hit anywhere; no Lure piece, since it wants to be looked away from |
   | Cassowary, in slot order | Laser Carbine, Twin Autoguns, Halo Projector, Twin Autoguns, Slugthrower | a Sustained Recoil a hit: 1, 2 and 2 walk the count to five into the last slot, where the Spinner lands at five, and the Slugthrower is the hit worth doubling |
   | Baboon | Laser Carbine, Positron Refractor, Airburst Rocket, Halo Projector | support with a Barrier to give; no basic lays a debuff, so nothing here feeds its Paradox and the row is thin. No Swarm: its Shroud Cleanses already |
   | Macaque | Laser Carbine, Positron Refractor, Twin Autoguns, Scattershot Coilgun | four weapons of four shapes, each turning its offhand: three strikes for the Rifle's side hits, the Carbine for the Sword's half, the cheap Coilgun to take the Shield |
   | Skua | Vulcan Beam, Rivet Gun, Laser Carbine | a weapon a round: two cool guns, three rounds a gauge, and the Carbine for plate, which stops every bounce |
   | Storm Petrel | Laser Carbine, Airburst Rocket, Twin Autoguns, Vulcan Beam | hot guns as fuel, 5, 5, 5 and 4, the 4 so a shot, a shot and its Pulse end at the maximum. No Swarm: its Armoured makes no heat for the hook, as the Jack's did not |

   Every piece is on two dice or more: the Slugthrower on three (the Wild Boar, the Echidna, the
   Cassowary), to be seen in context, a doubled 10 on the Cassowary among them; the Microbot
   Swarm on two alone (the White Rhino, the Clydesdale's Bravo), his worry of riders tuned
   around Cleanse kept; the Halo Projector on five, the Tomography Laser on three, the Rivet Gun
   on two where it filled five, the Vulcan Beam on five. Thinly reasoned still: the Baboon, and the Skua's Rivet Gun.

4. The finds the list overlaps (the Howitzer beside the Airburst Rocket, the Proximity Klaxon
   beside the Tomography Laser, the Flechette Pod beside the Positron Refractor, the Decoherence
   Veil beside the Microbot Swarm): their fates are the tier-one bench's
   (`docs/tier_one_bench_proposal.md`, Today's tier-one finds), where the Blast Door is cut and
   the Slugthrower made the twelfth (his, 15 December).
5. The Cottonmouth's stock at tier two, which may hold the keyword shells its drum is for.
6. A read over content before any number is trusted: the list laid over tier one's second
   battle (`sim/refit.gd`'s spec), then his play.
