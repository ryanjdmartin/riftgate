# The chip marks

Every mark a term wears on a chip, a die and in text is an SVG here, drawn to one standard
(Ryan, 5 December 2026, of the iconography review: "let's go with your recommendation, custom
svg"). The engine rasterises each at the size and density it is drawn at, smoothed, caches it and
tints it in its term's colour (`Glyphs.draw`). The die's grammar (a weapon's sight, equipment's
gear, the shield and the vent that hold a number, the reach marks) and the HUD buttons' marks are
lines, as the chrome is (`Glyphs.draw_lines`).

The files are built, never edited by hand: `tools/marks.py` holds each mark as a few shapes and
writes the SVG and its `keep` import (so the file ships as it is, not as a texture).

```sh
python3 tools/marks.py           # rebuild every mark (needs shapely)
python3 tools/marks.py --check   # fail if a file is stale or a mark breaks the standard
```

## The standard

Claude's draft, his to change.

- A 24-unit grid with a 2-unit margin: nothing is drawn outside 2 to 22.
- Solid shapes, white, one path. A cut-out is at least 1.5 units wide (1.6 is the set's) and a
  bar at least 2 (2.4 is the set's one weight), so at a chip's size on the phone (36 pixels) no
  line is thinner than three pixels.
- Corners cut at 45 degrees, as the HUD's boxes are (1.5 units).
- One idea, one picture: a bolt is electricity, a drop a liquid, a flame fire, the shield the
  shield, a plate the hull. A mark is a silhouette first, so two marks never part by a small
  detail or by colour alone.
- A status held in place (Pinned, Seared) is its status smaller, up and to the left, with the pin
  at its lower right; a status a weapon carries to what it hits (Primed, Charged, Supercooled) is
  the same with a round in the pin's place (Ryan, 5 December: "we could add a little something to it
  like how pinned does it"); a blow raised or lowered (Empowered, Sapped) is the blade with an
  arrow, its head large and its tail short ("the arrowhead needs to be relatively larger and the
  tail shorter").
- The bare skull is Death's (Ryan, 5 December: "Don't use the skull for anything other than
  death"), and a death's rider is the skull with something added (6 December: "Last gasp and
  undying are both death related, so they should modify the skull icon"): Last Gasp the skull
  roaring on the diagonals, and a foe that rises again (Undying, a kill it rises from) the skull
  on wings. Knell is a bell.
- A rule written on one piece wears a mark of its own on the die, never a star shared by every
  rule (Ryan, 9 December: "I think it's worth trying to replace all stars"): its status's where
  the rule names one, a mark already drawn where one fits (a defence struck through for a rule that
  ignores it, the reroll for a rule that rerolls), else its own. `DieFaceView.RULE_MARKS` maps each.
