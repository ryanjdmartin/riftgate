# Brief: the White Rhino, Minerva's tier-one tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 1, "status": "direction", "slot": true, "name": "White Rhino", "built": "white_rhino"} -->

The session designs Ryan's White Rhino, the lure tank of his 4-4-2: "THE tier-1 tank option, with
Storm Petrel a close second." Its kit is decided (25 to 27 November, the bible's White Rhino row)
and planned in content (`white_rhino`, its lock `polarity_inversion_field`, the terms `invert`,
`inverted_polarity` and `rhino_drone`), so what is left is its look and its Drone's model, the Drone's name, and its
branches. The rounds that reached the kit (the cage, the hold, the bar, the price, the ideas past
his four, the split and the trigger) stand in git at `536f3d70`.

**Status**: kit decided, look next. **Maker**: Minerva. **Tier**: one. **Read first**: the
bible's White Rhino row and the threat-shape row (section 5); `docs/rules.md`, The reboot and
Foes; `tools/lure_duel_model.py` (`--split` plays the kit) and the measurements of 27 November.

## What Ryan said

- 25 November: "It has a drone. setting the drone on a target entangles them together. Only the
  lure tank can target the entangled target, and the entangled target can only target the lure
  tank. Undecided if area damage can splash in or not."
- 25 November: "Take another crack at this, ignoring the old briefs. Lets get creative with this
  idea and see how we can make it work and make it interesting. Remember the target niche is for
  this to be THE tier-1 tank option, with Storm Petrel a close second. It can be simpler than
  Petrel, but hopefully no less interesting."
- 26 November: "Issue: against a lone elite, the tank is pretty much never allowed to attack. Or
  if it does, it becomes a janky hit last in the turn to lure, then self target/reboot first the
  next round to break it." And: "A free, persistent lure without a strong tactical downside is
  very overpowered, you must see that."
- 27 November: "What if we split the entanglement onto a component, but put the drone onto the
  passive? Hitting with a weapon moves the drone, so the engagement wouldn't move it." Then: "Lets
  go with the 'suppress the drone's target' version. My initial thought was a rhino with its
  little bird friend."
- 27 November, the name: "I like White Rhino as the dichotomy, like we're making the vengeful
  version of its species (which presumably is wiped out in our future timeline, having been
  endangered and all)."
- 27 November, its shape: "1. Sure let's try two rounds. So that's two stacks that decay at the
  end of the sprites turn? Presumably that means the lock goes on cooldown then, too. 2.
  Thematically, the entanglement shouldn't let anything out, just like it doesn't let anything
  in, I think. It makes AoE backliners a better target and gives it a niche that normal Lures
  don't. 3. I would rather it not have rapid and give it something else, either riding or on the
  debuff/buff itself, like the 50% damage reduction from the entangled target. 4. Tier 1 tank
  stats. It needs to be able to find the lock, so it might want only 3 hardpoints, certainly not
  more than 4."
- 27 November, its model: "Make sure that the model isn't too on the nose for rhino, as with all
  models. It's tempting to slap a huge horn on there as a defining feature, when the kit doesn't
  actually use one. We'll want a drone model, too."
- 27 November, its lock: "The lock is referencing quantum entanglement not physical. Shouldn't be a
  winch, this isn't W&S. More, I dunno, tractor beam. And it can be the "horn" such as it is on the
  model."
- 27 November, the names: "I'm not worried about conflicts. We'll audit the components after,
  since the chassis texts should get first pick. Polarity projector is a weak name anyway, using
  up two very good words. Let's go with Polarity Inversion Field, applies Inverted Polarity. The
  drone can use something with Enforcer or Enforcement? Can I see a drone version with twinned
  fans?"
- 27 November, the Drone: "Why does the drone need that flat platform at the bottom? I kind of like
  the tandem cause it's different. I think just "Askari-class Enforcement Drone," or something
  similar, shortened to "Enforcer" for gameplay text."
- 27 November: "I think we should try a half-track for this one, it's not a silhouette we have
  yet, right? I can't tell looks without seeing them, so I'll need mock ups. Entanglement itself
  is a little too high tech for Minerva, they sit more at the Kestrel range of pseudo-science.
  Something like Polarity Enforcer, magnetism related, harmonics or resonance related. Anything
  that would cause the field to isolate the two while they're connected. Whether that's
  physically or through some shared attribute that would make them, I guess, unaffected by
  others."
- 28 November, the first looks: "A and C are best starting shapes but they're all pretty rough. C
  at least looks like it could take a hit, but it's otherwise very plain. A has visual interest
  but looks flimsy, it has humvee heritage. The Polarity field emitter...thing should be a
  defining feature but all 3 of them look tacked on there...like a horn. There's no reason for it
  to be where it is, and when it's the entire identity, it needs to make an impact on the
  silhouette. Also gun placements on A and B don't work, at all. And the drone needs a real dock,
  it's an extension of the chassis so it should have a real home to either dock into, connect to,
  or a shielded bay to eject out of, or anything like that. Another defining feature that's
  getting missed."
- 28 November, the Drone and the roots: "The tandem drone needs refining. It's very crude and
  flimsy looking. I'm imagining, lore -wise, that this unit has something like SWAT roots (or the
  future-tech equivalent), a versatile vehicle designed for isolating and neutralizing a severe
  threat with its kit working in tandem, or tactical support through being able to hold a line
  and handle distant threats with the drone simultaneously, or even riot control and the like. So
  with that, the drone needs to look rugged and durable enough to endure in a combat situation,
  too. So maybe even the tandem rotor isn't really cutting it for what the silhouette needs to
  be." And its name: "I don't love "class" since that sounds like a vehicle and not a drone, so
  I'll take suggestions."
- 28 November, round two: "F is the coolest, but I think we can do better. Maybe a LITTLE more
  evocative of a rhino. The gun on E makes sense, but it's too exposed. This thing needs to look
  like a real solid, sturdy brute of a vehicle. Not graceful, strong. Weapons that don't look
  like they'll get blown off. We should try a twinned version of the drone. The "brick" version
  you have is ok, but it needs to strike a balance between sturdy and graceful. Where the main
  unit is brute force, the drone has a little more finesse."
- 29 November, round three: "Ok, the good is that it looks like a beast now. The bad is it also
  looks like a dump truck. Can you try a couple versions without the fins? All three current ones
  have good elements on the front end, wheels, and guns. Make sure you're making vents into real
  Minervan vents."
- 29 November, round four, his pick: "I like L the most. I want the full-width bumper from K. Sink
  the hood vents in so they're more flush. I wonder about either putting the third mount coming
  out of the hood, or blending J and L kind of, with a pronged look, not sure."
- 29 November, round five: "Hood mount yes. Prongs, probably, but can we make them bigger?
  Extending over the cab a bit, but not just longer, also thicker too - might mean changing the
  "turret" dimensions too. Make sure the rear section is either the same width as the front, or
  slightly more. Oh also I liked the twin-boom drone the best."
- 29 November, round six: "I don't hate Q, but I would say for both that you should keep the
  sides of the turret square with the treads and not grow it horizontally to fit the expanded
  prongs, instead pushing them towards the center."
- 29 November, the Drone's bay: "Instead of bay doors for the drone, it looks like we should have
  room to do sliding halves instead, which is more Minerva. Even cooler would be if the eventual
  launch animation would have the launch platform rise up from within the bay for the drone to
  take off from, and sink back in once it docks."
- 29 November, round seven, four questions: "Does the turret actually rotate? Can the sliding
  doors slide INTO the body, so that they're slightly inset when closed instead of outset? And
  not in livery colours. Can the livery stripes on the outer treads be raised armour panels like
  on the guns? How would the turret look with its top face made level, or at least not so much
  of a rise to the prongs?"
- 29 November, round eight: "Top level for sure. Can I see both with their prongs pushed farther
  apart? And with the root blocks back on?"
- 29 November, round nine: "Ok I think they need to be pulled into the turret more, so they're
  stubbier and the detailing starts closer to the root. And bring back that piece that was in
  between them at the top. And try to blend the back of the root blocks in a bit."
- 29 November, of round ten: "Oh, sorry that's not what I meant by stubbier. I meant literally
  don't change their shapes from round nine, just pull them in a bit so the detailing overlaps
  and blends in with the turret core."
- 29 November, round eleven: "Ok actually go back to the round 8 turret shape, but pull them in, a
  bit further than you just did."
- 29 November, round twelve, his pick: "Ok I like Q, set in, pulled in, but let's pull in 9
  instead. I think it needs a little something on the turret face between the prongs, a bit of
  detail or geometry or something. And if there's any way for the drone bay to not go all the way
  to the back chamfer, just a little bit of space so it doesn't look like it's falling into
  nothing from the 3/4 angle?"
- 30 November, round thirteen: "Can you draw the prongs out a little bit more, and maybe add an
  raked antenna or something to add some more features to the top of the flat turret?"
- 30 November, round fourteen: "Move it back 1, and lengthen the actual barrel."
- 30 November, round fifteen: "Too long, shorten back a bit. The actual inset at 8.5 is good."

## The kit, decided

- **The Drone**, its passive, the Enforcer in gameplay text (his; its full name is open, the
  content still holding his "Askari-class Enforcement Drone" of 27 November): every weapon it uses on a Sprite moves the Enforcer to that use's target. Draft: "Resolve: If a weapon was used on a Sprite, move the Enforcer to the
  target."
- **The lock**, its Integrated equipment, the Polarity Inversion Field (his name): a field that
  isolates the White Rhino and one Sprite while they are joined, thrown from a projector that is
  its horn, such as it is. Indirect, Invert 2 (the keyword's name the session's draft), Cooldown 1,
  heat 1, not Rapid, a Beam; as it resolves, the Sprite the Drone is on is Suppressed.
- **Inverted Polarity** (his name), sealed both ways at half damage, a stack off at its Sprite's turn end, so it
  holds the round it is set and the next. Draft, worded after Phased: "Targets only the Frame that
  applied it." / "Affects only that Frame and itself." / "Cannot be targeted, damaged, or affected
  in any way by units other than that Frame." / "Deals half damage, rounded down." / "Turn End:
  Reduce stacks by 1."
- **Its numbers**, placeholders: hull 36, shield 8, armour 1 (his tier-one Boar's, 20 November:
  "the Boar at tier 1 needs base armour 1, not 2"), Max Heat 12, move 3, three
  hardpoints stocked with basics (the Rivet Gun, the Ankle Mortar so the Drone reaches a
  backliner, the Shoring Jack). Tracked until a look is picked.

What follows from his words, built so and named: a hit on every Frame from its Sprite lands on
the White Rhino alone; the squad's area, Chain's ping and a Mine's blast pass its Sprite by, and
its own pack's rally, Cleanse and revival never reach it; statuses already on it keep counting
down. The model (`--split`, the White Rhino as settled): against the lone elites the squad loses
about a third less hull than the same tank with no kit, and swarms are untouched, the lock
having no big hitter to take. With half damage the lock is safe enough that hooking whenever it
shows does better than waiting a round for the Drone, so the set-up is the stun's, not the
lock's safety.

## The look rounds

A half-track, his of 27 November ("it's not a silhouette we have yet, right?"): no machine is one,
and the engine moves five ways (tracked, walker, wheeled, hover, flyer), so the White Rhino is
tracked for the rules and a half-track to look at. `tools/lowforge/looks/rhino_looks.py` builds
every round (`$BPY_PYTHON tools/lowforge/looks/sheet.py rhino_looks --sheet SHEET18`): blockouts
for proportion and placement, each wearing its stock's three classes as placeholders.

**Round one** (27 November; `docs/looks/minerva_white_rhino.png`, `2` the twinned fans, `3` the
tandem on each): A the long head, B the shoulder, C the low ram, the projector a horn on each and
the Drone on a cradle. His read of 28 November is above: A and C the shapes to start from, the
emitter tacked on, the guns of A and B without a field of fire, no real dock, the Drone flimsy.

**Round two** (28 November; `docs/looks/minerva_white_rhino4.png`): each hull is built round its
emitter, each gun has the road ahead clear, each Drone has a home in the hull, and each Drone is
an armoured body with its fans sunk in it.

- **D, the yoke** (from C). The hull's front is a horseshoe magnet: two armoured pole arms reach
  forward over the front wheels, coil windings round their roots, lit shoes on their tips and lit
  strips down their inner faces, a lit core in the throat between them; the cab looks down the
  gap. The gun ring is forward on the roof and fires down the gap. The Drone lives in a shielded
  bay sunk in the rear roof, its two lids stood open.
- **E, the turret** (from A, armoured: boxed wheel housings, a blunt bonnet, a push bar). The
  emitter is its turret, where a riot vehicle carries its cannon: a coil drum on trunnions over
  the cab, flaring to a lit dish. The Drone rides a saddle on the turret's bustle, so the two turn
  as one head. The gun and the rack are on the front housings, a bare mount on the bonnet.
- **F, the plates** (from C). Two great raked plates stand down the rear deck, the field's two
  poles, coil bands round them, lit under their caps and up their leading edges; the Drone docks
  in the trench between them on a pad, a charging arm from each plate. The gun ring is on the
  cab's roof ahead of them.
- **The Enforcer, three bodies.** The brick: two fan wells in tandem sunk in one armoured lozenge
  (the tandem made solid). The shield: four wells in a slab behind a broad front plate. The drum:
  one well in a deep armoured drum under a roll cage, on four stout legs. Each has a guard over
  its fans, a chin sensor with a lit lens, and a two-pronged stun fork. On the sheet D carries
  the brick, E the drum and F the shield; any body fits any dock.

His read is above: F the coolest and to be bettered, a little more of the rhino in it, a brute,
its weapons buried; the Drone twinned, between sturdy and graceful.

**Round three** (28 November; `docs/looks/minerva_white_rhino5.png`, `SHEET5`): three takes on F,
the two great plates with the Drone between them. All three share a front: a low head carried
forward of two massive shoulders (each front wheel boxed in, a casemate standing on the box), a
narrow slit under a heavy brow, a blunt snout with two intake grilles, a wide square lip. The
rhino is in that line and mass, the plates standing as the hump over the shoulders, and nowhere
drawn. Each weapon is in its port form in an armoured embrasure in a casemate's face (where E's
gun sat, buried), the third mount a collar sunk in the cab's roof. A keeper joins the plates'
roots behind the cab, a lit slot in its face.

- **G, the back.** F made a brute: the plates run long down the back, the hull's flanks carried
  up, their tips raked forward over the shoulders; the Drone on a pad in the trench between them,
  a charging arm from each plate. G alone wears the boss, Claude's: a low blunt block on the
  snout where a horn was cut, of his "vengeful version of its species".
- **H, the wedge.** The plates toed in from the tail to the cab, an arrowhead from above with the
  field's throat at its point; a shorter, blunter head and a lip the vehicle's whole width.
- **I, the shoulders.** The mass forward: two short tall slabs rake up over the front wheels out
  of the casemates, their tips over the guns, the head low between them; behind, a long low back
  with the Drone in a walled nest, its lids stood open.
- **The Enforcer twinned, three bodies**, each a shaped hull and none a slab. The wasp: two fans
  in tandem with a waist between, a keel under both drawn to a beak, a V tail. The kite: two fans
  side by side on a swept wing, a tapered body, a fin and a tailplane. The twin-boom: two fans
  hard against a narrow pod behind an armoured chevron, a boom back from each to a tailplane.
  Each keeps the guarded fans, the lit lens and the stun fork, on slim skids. On the sheet G
  carries the kite, H the wasp and I the twin-boom.

His read is above: a beast now, and a dump truck, the two plates and the open trench between them
its bed; the front end, the wheels and the guns good on all three.

**Round four** (29 November; `docs/looks/minerva_white_rhino6.png`, `SHEET6`): round three's
front end on all three (the head, the shoulders and their casemates, the buried guns, the lip),
and no fins behind it. The back is a closed armoured mass, the emitter part of it and the
Drone's home sunk in it. Every vent is the Minervan vent (the bible's lean of 16 November): two
big ones in the rear wall, the snout's two intakes where the snout is long enough, and each
take's own; no flat grille anywhere. The emitter's lit faces are cores in rings, a lit panel
the size of a window having read as one.

- **J, the hump.** The emitter is a horseshoe magnet laid on its back: its yoke, wound with three
  coils, stands as the hump behind the head, and a stub pole comes forward from each end of it
  over the shoulders, a lit core in each one's face. Two vents in the hump's rear slope. Behind
  it a closed back, the Drone's bay sunk in it, its two lids folded flat over the flanks. It
  wears the boss.
- **K, the crown.** The emitter is a great wound ring lying on the back with its axis up, so the
  field is thrown up and over as an Indirect piece is: eight windings round it, a lit post in
  each corner of its bore, its front lip raised to a cowl. The Drone nests in the bore. The
  short blunt head and the full-width lip.
- **L, the turret.** The emitter is the gun of a heavy turret on a barbette: a wide stub
  projector wound with two coils between armoured cheeks, three lit cores in its mouth. The
  Drone lives in a bay in the turret's bustle, two vents in the bustle's rear face, and the
  third mount is a collar in the turret's roof.

The three twinned Enforcers stand as round three drew them (he has not picked): J carries the
kite, K the twin-boom, L the wasp.

His pick is above: L, the turret, with K's full-width bumper and the hood's vents sunk flush, and
two things he wondered about, the third mount coming out of the hood, or J and L blended with a
pronged look.

**Round five** (29 November; `docs/looks/minerva_white_rhino7.png`, `SHEET7`): L with his two
changes on every row (the lip the vehicle's whole width; the snout's two vents sunk level with
it, their rims alone over the hood), and his two wonderings drawn to be judged. One builder
makes them all (`_turret_rhino`: its emitter, its third mount's place, a gun fitted or none).

- **L as picked.** The wide stub projector, the third mount still the collar in the turret's
  roof.
- **M, the hood mount.** The third mount comes out of the hood as the Kite's nose mount is made:
  a low armoured hood on the snout's centreline between the two vents, the weapon in its port
  form coming out of a round bore in the hood's mouth. Drawn with a gun fitted, to see it worn;
  the stock's Shoring Jack shows nothing there.
- **N, the prongs, the mount between them.** J and L blended: the turret's gun is J's two poles,
  a pair of square pole pieces carried forward over the cab's roof, each wound with two coils
  and drawn down over its last third to a shoe with a lit core. The third mount is an armoured
  embrasure in the turret's face between them, so a weapon there lies inside the prongs; drawn
  with a gun fitted.
- **O, the prongs, the hood mount.** Both at once, the hood mount bare as the stock wears it.

Every row carries the wasp in the bustle's bay.

His answers are above: the hood mount yes; the prongs probably, bigger, longer and thicker both,
the turret's size to follow them; the rear as wide as the front or a little more; the twin-boom
the Drone.

**Round six** (29 November; `docs/looks/minerva_white_rhino8.png`, `SHEET8`): O carried on. The
third mount comes out of the hood, bare as the stock wears it. The rear is built wide: the
tracks out on the front wheels' line, the hull, its rear wall and its two vents out with them,
the fender carried forward to the shoulder, so the rear measures a little over the front across
its skirts (72.6 to the shoulders' 70.4). The Drone in the bustle's bay is the twin-boom, the
bay cut to it. The prongs and the turret that carries them are scaled up two ways
(`_pronged_rhino`, from `_PRONGS`), a yoke across the two at their roots:

- **P, bigger.** Each prong 12 across and 11.5 deep where round five's were 9 square, their shoes
  over the slit; the turret 52 across at its face and 51.5 high.
- **Q, bigger still.** Each prong 14 across and 13 deep, twice round five's section, their shoes
  over the glacis' foot; the turret 56 across, near the hull's 60, and 53 high.

His read is above: Q not hated, and for both the turret's sides kept square with the treads, the
prongs pushed toward the centre and the turret not grown across to fit them; then the bay's two
halves to slide, and a launch platform to rise out of the bay.

**Round seven** (29 November; `docs/looks/minerva_white_rhino9.png`, `SHEET9`): both sizes of
prong on a turret whose width is the treads' and not the prongs'. "Square with the treads" is
read as round five had it, the turret's sides standing over the middle of each tread (25.5 out
now the treads are, 51 across) and running straight from bustle to face; his to correct if he
meant their inner or outer edge. The prongs are set in toward the centre to fit (the gap between
them 12 for P's and 11 for Q's, where round six had 15), and the cheeks outboard of their roots
are gone, the turret's own corners doing their work. The turret still stands taller for the
thicker prongs.

The Drone's bay (`_lift_bay`): the turret's roof runs level over its bustle; two armoured halves
slide apart across it on a rail ahead of the well and one behind (the roof has the room: each
half 9.7 across, 10 of flat roof either side), their meeting edges striped; and the Drone stands
on a platform on a lift. The sheet draws it open on the two main rows (the halves apart, the
platform down, the Drone docked), then shut (the halves met over the Drone) and raised (the
platform at the roof on four rams, the Drone clear to take off). The model's joints are named
for the act to come: `door_l`, `door_r`, `lift`.

His four questions are above, and round eight answers each on the sheet.

**Round eight** (29 November; `docs/looks/minerva_white_rhino10.png`, `SHEET10`):

- **The turret turns.** It stands on a joint at its ring, and the game's view already turns such
  a joint onto a target before a spend (`MechView3D.aim_at`), so the built machine traverses to
  throw its field; the hull's own guns do not ride it and aim with the hull. It has the room all
  the way round: its body passes the casemates by a unit, and the prongs pass over their
  periscopes, lowered for it, by 0.8. The sheet's last row shoots it turned 40 degrees (the look
  tools take a joint and a turn now).
- **Pocket doors.** The bay's two halves run back into the turret's body and are plain steel:
  shut, they sit a little under the roof's plane inside a dark rebate, their meeting edges
  striped; open, only a sliver of each one's edge shows in its slot. No rail stands on the roof.
- **Raised panels on the treads.** Every skirt plate is steel, and the livery stands on them as
  raised armour panels, two a side, as the casemates wear their bands. The rear measures 72.4
  over them to the front's 70.4.
- **The turret's top.** Level with the prongs' tops from its bustle forward, the yoke over their
  roots gone into the roof, for Q's prongs and for P's; and, beside it, a low rise of 1.5 to Q's
  prongs where round seven had 3.5.

His answer is above: the top level, settled; and for both sizes the prongs pushed farther apart
and the root blocks back on.

**Round nine** (29 November; `docs/looks/minerva_white_rhino11.png`, `SHEET11`): the level top,
for Q's prongs and P's, the prongs pushed apart and the root blocks back on. "The root blocks"
are read as round six's cheeks, the block standing outboard of each prong's root, not the yoke
across their tops (that would stand proud of the level roof). Each block's outer face is flush
with the turret's side (a tenth inside, so the faces never fight), so the turret stays square
with the treads; within that width the blocks and the spacing share one room, and the prongs go
as far apart as the blocks leave them: their centres 14.4 out where round eight's were 12.5 and
12, the gap 14.8 between Q's (11 in round eight, 15 in round six) and 16.8 between P's (12 in
round eight), Q's blocks 4 across and P's 5. Head on, the cores stand 15 per cent farther apart
on Q than in round eight and 20 per cent on P; round eight's two are on the sheet below them.
Under the level roof the blocks stand half a unit below the prongs' tops, where round six's
stood 0.7 above their roots (that turret's face rose over its prongs), so they read as a step on
each front corner more than as blocks.

His read is above: the prongs pulled into the turret, stubbier, their detailing nearer the root;
the piece between them at the top back; the root blocks' backs blended in.

**Round ten** (29 November; `docs/looks/minerva_white_rhino12.png`, `SHEET12`), for both sizes.
Its stubbier prongs, cut down with their detailing crowded toward the root, misread his
"stubbier" and are set aside (his correction is above; the sheet still rebuilds as drawn). What
stands from it:

- **The yoke back.** "The piece that was in between them at the top" is read as the yoke of
  rounds six and seven, across the prongs' roots: its top 0.4 over the level roof, as it stood
  0.4 over those turrets' faces, and deep enough (3) that it bridges the top of the gap between
  them, seen head on.
- **The root blocks blended.** Each block's back ramps down over nine units into the turret's
  chamfered corner, sinking a little under it, where round nine's stood up off the roof as a
  square end.

His correction is above: round nine's prongs, their shapes unchanged, pulled into the turret a
bit so their detailing overlaps and blends in with it.

**Round eleven** (29 November; `docs/looks/minerva_white_rhino13.png`, `SHEET13`), for both sizes:
round nine's prongs, their shapes untouched, slide four back into the turret. Their first winding
(7.5 to 11) now sits on the nose's slope, half sunk in it, ending at the turret's face; the second
sits just past the face; the band, the strip, the taper and the shoe come four nearer with them
(Q's tips at 37.5, P's at 34). Their roots are buried under the roof, rising to meet it at its
front edge, so no top lies in the roof's plane; the part that shows is round nine's. Round ten's
yoke stands right behind the first winding, overlapping it by one as in rounds six and seven, and
the root blocks' backs stay blended. Much deeper and the yoke would sink into the roof. Round
nine's two are drawn below for the comparison.

His read is above: round eight's turret again, the prongs pulled in further than four.

**Round twelve** (29 November; `docs/looks/minerva_white_rhino14.png`, `SHEET14`): the turret is
round eight's, its front corners its own chamfers, no root blocks and no yoke (round eight had
neither; this deep, the yoke would lie back on the roof behind the windings). The prongs, their
shapes round eight's and nine's, slide seven back into it where round eleven's slid four: the
first winding (4.5 to 8) starts just ahead of the roof's front edge and sits on the nose's slope,
the second (10.5 to 14) crosses the turret's face, and the band, the strip, the taper and the shoe
come seven nearer (Q's tips at 34.5, P's at 31), their roots buried under the roof. Whether the
prongs keep round nine's spacing was not said, so each size is drawn both ways: set in as round
eight had them (centres 12.5 out for Q's, 12 for P's) and apart as round nine (14.4).

His pick is above: Q's prongs, set in, pulled in, nine instead of seven; something on the turret's
face between the prongs; a little roof between the bay and the back chamfer.

**Round thirteen** (29 November; `docs/looks/minerva_white_rhino15.png`, `SHEET15`):

- **Q, set in, pulled in nine.** The first winding (2.5 to 6) crosses the roof's front edge, the
  second (8.5 to 12) the turret's face, the tips at 32.5; the shapes are round eight's.
- **The focus.** On the face between the prongs stands the field's focus, an armoured housing four
  out of the face, its top raked forward under two dark ribs, a lit slot in a dark frame on its
  face, below the prongs' tops. It reads head on and from above; from the codex angle the near
  prong hides most of the face, as it hides anything there that stands below the prongs' tops.
- **The bay off the back chamfer.** The bay comes forward two and a half (its middle at -19.5),
  so three of level roof lie between its back edge and the back chamfer; the hatch comes forward
  with it, a little smaller, and the prongs' buried roots stop short of the bay.

The sheet has a close row (head on, codex, rear three-quarter at a larger size) and round
twelve's Q set in for the comparison.

His read is above: the prongs drawn out a little; a raked antenna or the like on the flat top.

**Round fourteen** (30 November; `docs/looks/minerva_white_rhino16.png`, `SHEET16`):

- **Drawn out.** The prongs come out one and a half: seven and a half in, the first winding (4 to
  7.5) seated at the roof's front edge, the second (10 to 13.5) across the turret's face, the tips
  at 34.
- **Comms.** At the roof's left rear corner, on one dark mount, a tall whip (17) raked back 28
  degrees and a short one (9) raked back 36, both splayed out a little. The skirmish camera looks
  down from behind and to the right, so a whip raked back at the right rear pointed almost at it
  and a third of its length showed; at the left rear, splayed, about half shows there, and all of
  it from the codex angle.
- **A searchlight**, the session's, for the riot vehicle in its roots: at the roof's right front, a
  pedestal, a bracket and a lamp looking forward, its face lit. Both ride the turret.

His read is above: the prongs back one, their barrel longer.

**Round fifteen** (30 November; `docs/looks/minerva_white_rhino17.png`, `SHEET17`): the prongs go
back one, eight and a half into the turret, their windings a unit deeper (3 to 6.5 across the
roof's front edge, 9 to 12.5 across the turret's face), and the barrel ahead of the windings is
four longer: the taper starts at 21.5 and the tips reach 37, three past round fourteen's, the
taper, the band, the strip and the shoe round eight's shape on the longer barrel. "The actual
barrel" is read as the prong's shaft ahead of its windings; the focus, the comms and the
searchlight stand as round fourteen drew them.

His read is above: too long, back a bit; the inset at eight and a half good.

**Round sixteen** (30 November; `docs/looks/minerva_white_rhino18.png`, `SHEET18`): the inset stays
at eight and a half, the windings where round fifteen put them, and the barrel comes back halfway,
two longer than round eight's shape where round fifteen's was four: the taper starts at 19.5 and
the tips reach 35, two short of round fifteen's.

## Open for the session

1. The look is L, the turret (his pick of 29 November), on round three's front end, wheels and
   guns, with K's full-width bumper, the hood's vents flush, the third mount coming out of the
   hood ("Hood mount yes") and the rear as wide as the front or a little more; the turret's
   sides square with the treads; the Drone's bay under two sliding halves, the Drone on a lift;
   the turret's top level with the prongs' tops ("Top level for sure"); round eight's turret, no
   root blocks and no yoke; the emitter two prongs, Q's (14 across, 13 deep), set in toward the
   centre and pulled into the turret ("I like Q, set in, pulled in, but let's pull in 9
   instead"), eight and a half in ("The actual inset at 8.5 is good"). Open on round sixteen's
   sheet: the barrel two longer; the comms and the searchlight on the roof; the focus between the
   prongs and the bay's
   roof behind it; his word on the pocket doors and the treads' raised panels. The turret's sides
   stand over the middle of each tread, as asked of him in round seven and never corrected.
2. The Enforcer's body is the twin-boom (his pick of 29 November: "I liked the twin-boom drone
   the best"); its finish waits on the model.
3. The Drone's full name, without "class" (his of 28 November); Enforcer stands in gameplay text.
4. The designation, a session's draft from the roots he named: "TI-36W Threat Isolation Carrier".
5. Name clashes wait on the component audit (his: "We'll audit the components after, since the
   chassis texts should get first pick").
6. Its branches, for tier two.
7. Its numbers once the runner reads it (the bot to price a lock and the Drone's set-up first).

## What the session hands back

On his pick of a look, the model and the Drone's model built and judged running, the launch
among its acts (his of 29 November: the bay's halves slide apart, the platform rises out of the
bay for the Drone to take off from, and sinks back in once it docks); the engine for the Drone,
Inverted Polarity and the lock's Suppress, with the bot's price for them; the content out of
planned, the rules' terms and the vocabulary's, and this brief retired.
