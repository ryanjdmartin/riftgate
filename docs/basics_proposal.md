# The basics, reshaped

Ryan's, 9 to 13 December, in chat: the six basics do not cover the game's shapes ("AoE is a
primary part of our game and it isn't represented as a core piece"), and four reach the front
alone where two reach the back. Nothing here is content yet: the names and makers are his, and
every tier-one stock die is dealt again from this list (its table goes to him in chat first).
The kit row of the bible and the basics' paragraph of `docs/rules.md` change when it lands.

## The list: ten he locked, an eleventh he named, a twelfth open

| Piece | Reach | Number | Heat | Against today |
|---|---|---|---|---|
| Rivet Gun | Direct | 3 | 4 | as built: the vanilla |
| Laser Carbine | Direct | 4 | 5 | as built |
| Twin Autoguns | Direct | 2 twice | 5 | was 3 for 4 (the split a point of heat, the bench's price) |
| Scattershot Coilgun, the set-up gun | Direct | 1, Spread 1 | 3 | new |
| Ankle Mortar | Indirect | 3 | 5 | as built |
| Airburst Rocket | Indirect | 2, Spread 1 | 5 | a tier-one find until now (2 for 4 with Brittle); "Airburst at 5" |
| Enfilade Beam | Direct | 2, Penetrate 2 | 4 | a tier-one find until now (4 for 5, Penetrate 3); "Enfilade at 4" |
| Halo Projector | itself or an ally | Barrier, cooldown 1 | 0 | as built |
| Tomography Laser, the Lure piece, in the Shoring Jack's place | Direct, one Sprite | Lure, 1 Armoured on its machine | 1 | new; no cooldown ("Yup lock it") |
| The laser artillery, Aphelion's, its name open | Indirect | 1 three times | 5 | new, the tenth (12 December: "I think it's worth it, let's build it. Maybe a kind of laser artillery for Aphelion?") |
| A Cleanse piece, Aphelion's, its name and its line open | itself or an ally | Cleanse | 0 | new, the eleventh (13 December: "I think a cleanse piece is appropriate"); the heat and no cooldown are Claude's draft |
| The twelfth, open | | | | 13 December: "It could just be a big hitter ... But I wonder if there's another interesting shape"; the bench is below |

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

## Set aside, each with what it failed

- A plain 2 for 3 heat: the vanilla's equal against a standard 4, so it crowds the Rivet Gun.
- 1 three times, or 1 twice, for 3 heat (his): balanced only where a point of armour is common,
  and useless there.
- An Empowered basic, a debuff basic: a rider is tier one's (10 December). Open again for the
  twelfth alone on his line of 13 December: "even if it carries one of the more simple riders,
  perhaps".
- An Indirect or a free Lure: the Proximity Klaxon without its Spread, and the Integrated
  Lures undercut.

## Open

1. The makers, settled (his, 11 December: "We don't want 70% of the basics to be W&A"; "Give
   W&S the scattergun and kestrel the airburst shell ... Otherwise the makers are fine"): W&S
   the Ankle Mortar, the Twin Autoguns and the set-up gun; Minerva the Rivet Gun and the Lure
   piece; Kestrel the Laser Carbine and the Airburst; Aphelion the Halo Projector, the
   Enfilade Beam and the laser artillery. Twelve is his (13 December, above), three a maker.
   His Cleanse piece is Aphelion's, which makes Aphelion four with Minerva and Kestrel at two,
   so one of Aphelion's moves, his to say. Claude's lean: the Enfilade Beam to Kestrel (two
   lasers and a rocket), leaving the twelfth Minerva's. The other way, should the twelfth be
   Kestrel's: the Barrier basic as Minerva's Blast Door, a find today with the Halo
   Projector's own face.

   The Cleanse piece, Claude's draft of its line for his turn: Cleanse, itself or an ally, no
   heat, no cooldown, nothing more. It lifts every rider tier one's foes lay (Ablate, Scorched,
   Brittle, Sapped, Exposed, a foe's Jammed and Corrupted). It is a dead entry where nobody
   carries one, so a cooldown would only cost it more; and a reboot lifts Jammed and Corrupted
   already, so it is one cure of two and no rider need be sized against it.

   The twelfth, a bench for his pick (13 December), each a line and its hole:
   - Direct 2, Brittle 1, 4 heat: the vanilla with a point traded for the simplest rider, a
     point more from every weapon hit on that Sprite until its turn. The basics hold no piece
     that makes another machine's piece better; this one is who fires first. It partners the
     two guns of several strikes and is what the 1s and 2s lack against plate (Brittle counts
     before armour). Hole: Brittle is the Prairie Dog's kit, and at 1 the edge is small.
     Claude's pick, Minerva's.
   - Direct, Shocked, 2 heat, no damage (Aphelion's Polarity Projector, a find today): the next
     weapon hit aimed at that Sprite is doubled. It pays the few big numbers where Brittle pays
     the many small. Hole: a doubled Carbine fells most of tier one's middle bodies, and he
     named Shock a find's rider.
   - Empowered 1, itself or an ally, no heat: a fourth support beside the Barrier, the Lure
     and the Cleanse. Hole: a turn for a point a hit is often less than a gun, and at 2 it is
     Kestrel's tier-two Overcharge Coil.
   - Indirect, Exposed, 1 heat, no damage: the Sprite stands in Direct reach and its armour
     counts for nothing through the next turn. It answers the two things the list is short of,
     the back rank for five Direct guns and plate for the small ones. Hole: it is the Swift's
     and the Lammergeier's Integrated trick, a chassis specialty by the test he gave the
     many-target Lure.
   - The big hitter: Kestrel's Transonic Rifle (Direct 5 for 7 heat) or Minerva's Shotfire
     Rack (Indirect 4, 6 heat on the ladder). Hole: a rung of the ladder and no shape.
   - Passed over: a gun that ignores armour (the Honey Badger's Claw is that line, and the
     Wild Boar's Juggernaut and the Cassowary's Deadeye sell it), an Ablate gun (the
     Incendiary Shells as they stand, slow against swarms), a Sapped gun (it would out-sap
     the Echidna's and the Baboon's own pieces), an entry that grants a reroll (always spent,
     so no decision), a rolled range (the rules give a weapon one number).
2. The names, settled (his, 12 December: "Tomography Laser, Airburst Rocket, Scattershot
   Coilgun"): the Lure piece, Minerva's; the Airburst, Kestrel's, a rocket and no shell; the
   set-up gun, W&S's. The Enfilade Beam keeps its name. Below, the table's set-up gun, Airburst
   and Lure piece are these three.
   The laser artillery's name is open; Claude's candidates, in Aphelion's register: Syzygy
   Battery (three bodies in a line), Zenith Triplet (a triplet is a lens of three elements),
   Pulsar Mortar.
3. The stock dice of tier one, dealt whole from this list and never adapted from what stood
   (his: "that was always just kind of thrown together without much thought"). Claude's draft,
   in chat on 11 December, for his turn:

   | Chassis | Stock | What it leans on |
   |---|---|---|
   | Badger | set-up gun, Enfilade Beam, Lure piece | an Ore a Sprite damaged; armour under a Lure |
   | Baboon | Laser Carbine, Enfilade Beam, Airburst Shell, Halo Projector | support from the back, a Barrier to give |
   | Wild Boar | Rivet Gun, Laser Carbine, set-up gun, Enfilade Beam, Lure piece | every gun Direct under Juggernaut, the Lure's Armoured holding it |
   | Echidna | Rivet Gun, set-up gun, Airburst, Halo Projector | a Sonic Needle in each Sprite a use hits, one a use since 12 December, so its guns are wide and a split adds nothing; a blow its Barrier takes whole still lays its needle; no Lure piece (his, 12 December: "the echidna and rhino do not want the lures based on their kit and roles") |
   | White Rhino | Rivet Gun, Ankle Mortar, Halo Projector | a weapon to set its Drone at either rank; no Lure piece, as the Echidna |
   | Prairie Dog | laser artillery, set-up gun, Halo Projector | Brittle a blow, after its Flakshot: three strikes or three Sprites |
   | Macaque | Laser Carbine, Enfilade Beam, Twin Autoguns, Rivet Gun | four weapons, each turning its offhand |
   | Cassowary | Rivet Gun, Twin Autoguns, laser artillery, Halo Projector, Laser Carbine | a Sustained Recoil a hit, so two and three strikes charge it and the Carbine is the hit worth doubling; its cylinder opens on a random entry, so no order lines that up by itself |
   | Funnel-web, tier one since 11 December in the Cottonmouth's place | set-up gun, Twin Autoguns, laser artillery, Airburst | a Vitriol a hit on each Sprite looking away: two wide, two deep, two Direct and two Indirect |
   | Skua | Twin Autoguns, Enfilade Beam, Rivet Gun | a weapon a round, cool enough to keep its shield up |
   | Storm Petrel | Laser Carbine, Airburst Shell, Enfilade Beam, Rivet Gun | hot guns as fuel, 5, 5, 4 and 4 |
   | Clydesdale | Alpha: Twin Autoguns, Laser Carbine, Ankle Mortar, Airburst Shell. Bravo: Lure piece twice, Halo Projector twice | offence against defence, two Direct and two Indirect |

   Neither the Cleanse piece nor the twelfth is on a die yet: the table is dealt again from
   the twelve once both have their lines.
   The laser artillery is on the three dice that count hits (12 December, Claude's placing: the
   Prairie Dog, the Cassowary, the Funnel-web) and the Echidna's row follows its needle; every
   other row is the 11 December draft, and Claude told him which were thinly reasoned (the
   Baboon, the Macaque, the Skua, the Storm Petrel, and the Rivet Guns that fill). With it the
   Twin Autoguns are on five dice where they were on seven.

4. The finds the list overlaps, for the tier-one bench (`docs/briefs/foes_line.md`, section 6):
   the Howitzer beside the Airburst, the Slugthrower's bench trade now the Autoguns', the
   Proximity Klaxon beside the Lure piece, the Flechette Pod beside the laser artillery, the
   Decoherence Veil and the Blast Door as they were.
5. The Cottonmouth's stock at tier two, which may hold the keyword shells its drum is for.
6. A read over content before any number is trusted: the list laid over tier one's second
   battle (`sim/refit.gd`'s spec), then his play.
