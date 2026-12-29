# The rift's shell: five trial looks

**Status: a trial, built 24 December, the dome redrawn on the 25th. Nothing is decided and nothing
here is a rule.** Ryan, 22 December, of the wall on the seven's outer edges: "I think we need to
revisit the boss barrier, both the look at how it's placed on the map. I see this kind of broken
shield too often"; "The look of the barrier still seems less like part of the painted world to me.
I wonder if we can try a few different ideas for what it should look like - not just as hex
borders, even"; then, of five ideas in chat, "Yes mock them all up"; then, 24 December, the first
cuts seen running: "I'd like to see dome but done a little differently, more of a pixelated energy
field that shreds out at the top as it curves over, so it doesn't actually cover the rift
visually". (2 December, of the same wall: "I'm up for a whole rethink".)

The wall is still the game's. The five stand in its place only where a debug build asks.

## Seeing them

- On the phone, a debug build: MENU, SETTINGS, TRIALS, BARRIER picks the wall or a look, at once.
  BARRIER DEMO, the row under it, runs whichever stands through its Fractures and its Rupture
  over and over, so each is judged running and never from a still.
- On the desk: `RIFTGATE_SHELL_LOOK=<look> RIFTGATE_SHELL_DEBUG=1 godot --path .` and open a battle.
- A still: the screenshot tool's `shell` pose with `RIFTGATE_SHELL_LOOK` and `RIFTGATE_SHOT_CRACKS`
  (the README's Running section).

## The five

| look | standing | a Fracture | the Rupture |
|---|---|---|---|
| `pylons` | Spires grown at the seven's outer corners, one a Fracture the Rupture takes, the rift's lightning chained from top to top between two small anchors at the field's edge | Fells a spire, the ends first; its stump stays and the chain closes over the gap | The last spire falls, the chain flares and is gone |
| `bramble` | The rift's tendrils grown into a thorned thicket over the seven, its buds beating; what stands on a hex stands in it | Withers its share of the hexes to grey husks, the ends first | What is left is thrown up and out from the mouth |
| `dome` | A field of pixels rising round the seven and the rift, squares in the rift's magentas climbing from a bright foot; as it curves over it tears into strips, then single squares, and ends short of the vortex | Its share of the field flares white, crumbles and is left a broken, flickering line along the foot, the ends first; the whole field thins a little | It flashes white, is thrown up and out from the mouth in chunks, and is eaten away |
| `ground` | No wall: the seven flooded with the rift's own floor, the vortex's arms turning on across it, its veins beating out from the mouth and lightning crawling on it | Drains its share of the hexes to a dithered stain, the ends first | What is left burns white and is gone |
| `storm` | The rift's lightning thrown from its eye up and over to the seven's outer edge, a strike at eleven places along it, a scorch on the ground where they land | Thins the strikes, evenly along the edge | Every place struck at once, then nothing |

What they share:

- Each is drawn in the painting's own terms: letter art at the painting's pixel, the rift's inks,
  and lightning plotted a design pixel at a time as the vortex's own is. Spent reads from standing
  by shape and by light, never by a hue.
- Each is worn down in step with the Fractures the Rupture takes, three to five by tier, so it
  is nearly spent as the last one lands: the pylons lose one of as many, and the bramble, the dome
  and the ground a share of the seven, six by the last Fracture before the Rupture, the boss's hex
  left for it. The wall cracks one stretch of seven a Fracture, so a three-Fracture rift bursts with
  four stretches whole.
- None breaks beside a gorge or on raised ground. The pylons and the storm run as one chain from
  one end of the rift's row to the other, each foot on the seal's own ground or on top of what is
  raised in front of it, and what is raised behind lifts nothing; the dome's foot runs the same
  line and closes behind the rift; the bramble and the ground lie on the seven themselves.

The wall's own "broken shield" was a fault, mended the same day: beside a chasm a stretch was
stood on the edge nearest where the chasm's floor is drawn, far down the glass, so an outer edge
was left open and a panel stood on an inner one, on three gorge maps of four and on no other
shape. It stands whole beside them now. It still climbs raised ground behind it as well as in
front, which the to-do had against it on 2 December.

All of it is in `game/battle/shell_looks.gd`, with the art, and the dome's `dome_field.gdshader`; the
looks not chosen leave with the files. The art is a session's first cut: the spires and the canes
came out of a script and are kept as letter art (the script is not), and a chosen look's art is his
or the foes' pipeline's to redo.

## The dome, redrawn

What his words left open, as the session drew it, each his to overrule. The first cut, a closed
bubble over the rift, is in git (`git show 8da71b1:game/battle/shell_looks.gd`).

- A Fracture never clears its stretch: the broken line stays along the foot until the Rupture, since
  the hexes behind it stay closed until then.
- It comes apart lower down in front of whatever stands inside (the boss, a cache, a pack), which is
  seen over it.
- Its far side is drawn under a move's marks and every unit, so it covers neither. The ground and the
  props there are seen through it, and less well: in WALL LEFT, about a hex of ground past its top side.

## Open, his

1. Which look, or which parts of which (the storm's lightning over the flooded ground, say), or
   the wall, now that it stands whole. The session's other suggestion, a map that keeps the hexes
   outside the shell flat and open, answered the broken wall and is withdrawn with it.
2. Whether a look has to show exactly which hexes are closed. The wall does, by standing on
   their edges. The pylons' chain, the storm's strikes and the dome's foot run near the seven's
   edge and cut its corners; the bramble and the ground cover the seven themselves. A lit move
   never offers a closed hex under any of them.
3. The pylons count the Fractures on the map: the spires standing are the Fractures to go. The
   others show a share spent. Whether the count on the map is wanted beside the top bar's.
4. Whether a spent piece stays on the field after the Rupture (a stump, a husk, a stain). Today
   everything of the shell goes with the seal.
