# What the battlefield is

A proposal, open (21 December). Ryan, of the battlefield beside the campaign's places: "Is this a
satellite view with an overlay, or is it a rendered tactical display, like part of the table from
the menu? I'm actually not sure anymore what the right answer should be. If it's a satellite view,
then what is the skirmish view representing?" Three directions went to him as stills that day; of
the first: "Let's see where A takes us." Nothing here is decided, and no rule or row has changed.

## The records today

The bible's art direction says a display: the battlefield is "CARE's holographic
reconstruction", drawn "gritty, sunlit"; the skirmish's near ground is "our reconstruction's
ground"; the HUD "is a feed being analysed"; a place "is real and never the reconstruction". The
map's edge softens as the edge of what a table resolves (his note of 21 September). The briefing
table (December) draws a CARE projection as ground made of light; the battlefield draws one as a
textured miniature. That is the mismatch.

The rules ask the picture for little: ground apart from water (a wade) and from a wall (a block),
the field apart from the scenery, and the painting flat at the same heights. Open ground, rough
and ruins play alike.

## The directions

- **A. The table, close up (on trial).** The map is the briefing table's projection of one
  sector: the surveyed land and what stands on it made of the table's light, CARE's machines
  solid over it, the rift raw painting the projector cannot model. The skirmish is the cut to the
  fight itself, on real, lit ground: "the map is the overworld and the skirmish is the battle
  screen", literally. For: one look for every CARE display, the strongest read on a phone, the
  cheapest frame. Against: the map gives up "gritty, sunlit"; the marks' mint sits close to the
  light, so the ground stays dark; a domain shows through the painting alone.
- **B. A live feed.** A high drone's camera on the real place, the marks an overlay, the fight a
  camera behind the squad. For: the places' fidelity, the hour and the weather in battle. Against:
  real ground is no hex column, so the ground and the painting's heights would be made again; the
  air and the shadows compete with the marks; the largest build.
- **C. The reconstruction, made whole.** The bible as written: the field lit and shadowed in full
  detail, falling to the table's light past where the drones reach; the skirmish a camera only a
  reconstruction can place. For: every row and his words kept, the smallest build. Against: inside
  the field it is B's picture, so it answers what the map is no more clearly than today.

The bench, each with what set it aside: a sand table with miniatures ("played dead straight"); a
straight-down satellite (roofs, and the painting's heights lost); a thermal feed (a full-colour
painting inside a one-colour picture reads as a fault); the commander's cockpit ("The carrier is
not the commander entering the battlefield").

## A as built

A debug build's MAP LOOK (MENU, SETTINGS; `RIFTGATE_MAP_LOOK=projection` for a run;
`Settings.map_look`), the game's own look the default and unchanged. Under PROJECTION:

- The ground, the road, the falls, and what stands on them (the props, the city, the wall, the
  gate, a cache) are made of the table's light, by each thing's own lightness
  (`game/battle/projection.gdshaderinc`); water is the table's blue; a face stands darker than a
  top, and a chasm falls to black.
- Every edge of the land is traced in light and the grid runs hotter; the far ground and the city blur as they do in the game's own look (Ryan, 22 December: "I think I want to see the blur back").
- A machine and a wreck stay the solid, lit models they are, inked and outlined as ever. The
  painting, the seam and every mark are untouched.
- A prop stands as a machine passes through it, light through a solid (his, 21 December: "I'd
  like to see it back with the chassis clipping through it, but intentionally this time").
  Nothing lies flat: a wreck's hex keeps its props, and a cache's wears none while the cache is
  there.
- The skirmish's near ground is lit as a real place's: its tile whole, paling into the air toward
  the seam, its grid fainter.

Claude's calls in the cut, each his to move: the wall, the gate and a cache as light and a wreck
solid; the teal and blue fixed whatever the HUD colour, as the table's are; what stands (a rock, a crag, a tower, the wall, a cache) a quiet body with a hot rim, one way for all of them; a gorge lit to its floor.

## What choosing A would change

The bible's battlefield row ("Gritty, sunlit 3D ground") and the skirmish's ("our
reconstruction's ground near"), the rules' line on the far ground softening, the default trace
mode on the map, and the trial's switch cut with the look it replaces. None is written until he
decides.

## Found beside it, not fixed

Under the game's own look the ground is lit by no sun: the columns' tops are wound as back faces,
the shader draws both sides, and the engine turns a back face's normal over, so the tops face
down, take the ambient light alone and catch no shadow; the tile's lift of 1.35 hides it. The fix
is the tops' winding (or the authored normal in `terrain.gdshader` and `road.gdshader`) with the
lift brought down to about three tenths. It matters to B and C, and to today's look if that
stays; A's ground is light and needs none.
