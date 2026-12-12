# The basics, reshaped

Ryan's, 9 to 11 December, in chat: the six basics do not cover the game's shapes ("AoE is a
primary part of our game and it isn't represented as a core piece"), and four reach the front
alone where two reach the back. Nothing here is content yet: the names and makers are his, and
every tier-one stock die is dealt again from this list (its table goes to him in chat first).
The kit row of the bible and the basics' paragraph of `docs/rules.md` change when it lands.

## The list he locked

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

His lines that set it: "I still want to keep true riders to T1 pieces. So ablate, shock,
empowered, etc.", so Spread, Penetrate and a split are shapes a basic may hold and a rider is a
find's. Of the Lure: "Yes to no Cooldown, and it should be a single target. Very few pieces
currently grant multi target lure and that makes it a chassis specialty." Ward and Cleanse stay
finds: he is "leery of creating a polarized balance situation, where riders are tuned around
the existence of Cleanse".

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

## Set aside, each with what it failed

- A plain 2 for 3 heat: the vanilla's equal against a standard 4, so it crowds the Rivet Gun.
- 1 three times, or 1 twice, for 3 heat (his): balanced only where a point of armour is common,
  and useless there.
- An Empowered basic, a debuff basic: a rider is tier one's.
- An Indirect or a free Lure: the Proximity Klaxon without its Spread, and the Integrated
  Lures undercut.

## Open

1. The makers, settled (his, 11 December: "We don't want 70% of the basics to be W&A"; "Give
   W&S the scattergun and kestrel the airburst shell ... Otherwise the makers are fine"): W&S
   the Ankle Mortar, the Twin Autoguns and the set-up gun; Minerva the Rivet Gun and the Lure
   piece; Kestrel the Laser Carbine and the Airburst; Aphelion the Halo Projector and the
   Enfilade Beam.
2. The names, settled (his, 12 December: "Tomography Laser, Airburst Rocket, Scattershot
   Coilgun"): the Lure piece, Minerva's; the Airburst, Kestrel's, a rocket and no shell; the
   set-up gun, W&S's. The Enfilade Beam keeps its name. Below, the table's set-up gun, Airburst
   and Lure piece are these three.
3. The stock dice of tier one, dealt whole from this list and never adapted from what stood
   (his: "that was always just kind of thrown together without much thought"). Claude's draft,
   in chat on 11 December, for his turn:

   | Chassis | Stock | What it leans on |
   |---|---|---|
   | Badger | set-up gun, Enfilade Beam, Lure piece | an Ore a Sprite damaged; armour under a Lure |
   | Baboon | Laser Carbine, Enfilade Beam, Airburst Shell, Halo Projector | support from the back, a Barrier to give |
   | Wild Boar | Rivet Gun, Laser Carbine, set-up gun, Enfilade Beam, Lure piece | every gun Direct under Juggernaut, the Lure's Armoured holding it |
   | Echidna | Twin Autoguns, set-up gun, Airburst, Halo Projector | a Sonic Needle a hit, wide and deep; no Lure piece (his, 12 December: "the echidna and rhino do not want the lures based on their kit and roles") |
   | White Rhino | Rivet Gun, Ankle Mortar, Halo Projector | a weapon to set its Drone at either rank; no Lure piece, as the Echidna |
   | Prairie Dog | Twin Autoguns, set-up gun, Halo Projector | Brittle a blow, after its Flakshot |
   | Macaque | Laser Carbine, Enfilade Beam, Twin Autoguns, Rivet Gun | four weapons, each turning its offhand |
   | Cassowary | Rivet Gun, Twin Autoguns, Ankle Mortar, Halo Projector, Laser Carbine | the Carbine last, where the doubled hit lands |
   | Funnel-web, tier one since 11 December in the Cottonmouth's place | set-up gun, Twin Autoguns, Airburst, Enfilade Beam | a Vitriol a hit on each Sprite looking away |
   | Skua | Twin Autoguns, Enfilade Beam, Rivet Gun | a weapon a round, cool enough to keep its shield up |
   | Storm Petrel | Laser Carbine, Airburst Shell, Enfilade Beam, Rivet Gun | hot guns as fuel, 5, 5, 4 and 4 |
   | Clydesdale | Alpha: Twin Autoguns, Laser Carbine, Ankle Mortar, Airburst Shell. Bravo: Lure piece twice, Halo Projector twice | offence against defence, two Direct and two Indirect |

4. The finds the list overlaps, for the tier-one bench (`docs/briefs/foes_line.md`, section 6):
   the Howitzer beside the Airburst, the Slugthrower's bench trade now the Autoguns', the
   Proximity Klaxon beside the Lure piece, the Decoherence Veil and the Blast Door as they were.
5. The Cottonmouth's stock at tier two, which may hold the keyword shells its drum is for.
6. A read over content before any number is trusted: the list laid over tier one's second
   battle (`sim/refit.gd`'s spec), then his play.
