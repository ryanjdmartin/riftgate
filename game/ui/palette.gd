class_name Palette
extends RefCounted

## UI colours. The screen is a tactical overlay: near-black ground, chrome in one HUD colour
## the player picks in settings (see Settings), and one fixed set of semantic colours that
## never changes with the chrome. A register a meaning, and every state also carries a glyph or
## a shape, never colour alone: the rift's violet is the enemy's, for what a foe does on the field
## and the map (Ryan, 30 October: "keep purple for enemy activities"), its intent, its chips and
## the terms of its moves wearing the role colours (ROLE_, below); heat is a red-orange, for what
## heats; a red-red is harm to a unit, GAIN's green the other way, and a buff's green is good for
## its unit too; shield is a deep blue and a piece's cooling of its own machine a lighter one (COOL),
## always on its own mark; good and selection are white. A red or an orange is red
## and green alone, never blue (Ryan, 29 October: moving the blue too when he asked for brighter or
## darker is what made the reds hard to judge), and leans red: a lighter, less red orange can read
## as green to him, and green is what is good for a unit (30 October), and past about #ff8200 an
## orange reads as yellow or green.
##
## Each colour is a static var so a debug build's COLOURS page (ColourTuner) can set it to try
## another (Ryan, 30 October); the values here are the defaults every other build draws with.

static var BG := Color("070907")
static var PANEL := Color("0c100c")
static var PANEL_RAISED := Color("121812")
static var RULE := Color("2c3a2c")
static var INK := Color("f2f4ee")
static var MUTED := Color("7b857c")
## The enemy's violet, the rift's light one, which the packs' routes have worn since 29 September
## (Ryan, 30 October: "keep purple for enemy activities"): what a foe does, on a plate or straight
## on a ground: its plaques and an acting foe's marks, the map's rings, bands, routes and marks, the
## rift's bars and tears (its intent and its lines, its chips and its terms wear the role colours:
## ROLE_, below); on the map a deep edge under its lines and a deep and a bright of its own
## (BattleMapView's ENEMY_EDGE, ENEMY_DEEP and ENEMY_HOT). By the Machado simulations its worst case
## on a chip's black is 9.2:1 (protan), where the red it replaced stood 3.0; docs/measurements.md.
static var ENEMY := Color("c8a4ff")
## A machine's hull and a foe's HP alike, never the HUD's (Ryan, 4 December: "the HUD should not
## change the enemy HP bars. Those should be Hull colour").
static var HULL := Color("d8d2c4")
static var SHIELD := Color("2f63d8")
## Heat's orange (Ryan, 5 December, of the COLOURS page's trial: "Debuffs to ff2000 heat ff6000";
## "let's ship the debuff 20 / 60 version so I can try it in game"), moved from the red-orange he
## chose 30 October ("Lighter, less red oranges sometimes look green to me ... when green can mean
## 'good,' that can be a problem. That's why I'd rather redden the heat colour"), the debuff taking
## the red; the engage marks keep that red (ENGAGE).
static var HEAT := Color("ff6000")
## The heat a piece sheds from its own machine, at the die's foot beside the heat it would add and at
## its readout line's head (Ryan, 17 December, of the Knuckles of Fury: "show a blue heat number, to
## indicate it cools it instead of generating heat"): a lighter blue than the shield's, on coolant's
## mark, a thermometer with a falling arrow, so the mark tells it from a shield cost as well as its
## lightness does. His to judge on the COLOURS page.
static var COOL := Color("48a8ff")
static var SELECT := Color("ffffff")
static var TARGET := Color("ffffff")
static var OK := Color("ffffff")
## A number moved in its unit's favour, in the holds and the codex, always with its arrow; the
## other way is LOSS (Ryan, 26 October: "If that means using green, this is the place for it";
## "Positive and negative are always relative to the unit, not the player"). Picked by the
## Machado simulation's worst case: against the red, deutan, lightness 87 to 60; against the
## ink, every simulation a clear step apart.
static var GAIN := Color("5cff6a")
## Harm to a unit, a red-red (Ryan, 30 October: "any other 'reds' can be
## either a slightly more red-red, the violet, or the heat orange-red on a case by case basis"):
## GAIN's other way, a kill or a wreck forecast, an entry that cannot pay (DRY, SHORT), a stop
## with no room, a foe Exposed, the gate's integrity low. A foe's doing is the violet, never this.
static var LOSS := Color("ff0000")
## A dead thing, dimmed: a blank entry, a wrecked machine's die, a dying foe's ghost.
static var LOSS_DIM := Color("7a1400")
## The White Rhino's field: the tether from its emitter to the Sprite it holds (Ryan, 30 November: "The
## seal should be represented as some kind of tether or beam between the two"), in the cyan its prongs
## burn, so the beam is seen to leave them. Bare on the Waste's sand it fails as any light colour does
## (1.6:1 at worst, deutan, by the Machado simulations), so it always rides FIELD_EDGE, which carries it
## on the light grounds (6:1 and up) as the core carries it on the dark ones (5.1:1 at worst, the
## Marsh); the core against its own edge 13.6:1 at worst (docs/measurements.md, 30 November).
static var FIELD := Color("78f4ff")
static var FIELD_EDGE := Color("08141a")
## The Giant Sloth's lights over the enemy's slots, where its burst lands as the round ends (Ryan, 30
## November: "a series of glowing lights in a pattern over the enemy ranks (like in a Gundam anime)"): a
## warm white core. Bare on the Waste's sand it fails as any light colour does (2.0:1 at worst, deutan,
## by the Machado simulations), so it always rides LIGHTS_EDGE, which carries it on the light grounds
## (5.7:1 and up) as the core carries it on the dark ones (6.2:1 at worst, the Marsh); the core against
## its own edge 16.4:1 at worst (docs/measurements.md, 30 November).
static var LIGHTS := Color("fff4c8")
static var LIGHTS_EDGE := Color("1a1206")

## A chip's colour is its role's (Ryan, 2 December: "if we had a standard colour for Buff, Debuff,
## Ability, Intent, and Danger (death/overheat damage/whatever)", in place of the buff's and the
## debuff's wedges; 4 December, of the looks: "Whole, for sure"), and the die's marks and the
## readouts' terms wear the same (4 December: "I think die marks and readouts should follow the same
## colours, yes"): a buff, a debuff, an ability, a Sprite's intent and Death, the skull (Danger
## being Death alone: "So that just leaves Death"). The buff and the ability are his pick of D, tuned
## ("D works the best by far"; preset E, ColourTuner.ROLE_PRESETS): the buff a more saturated green
## ("Might want to try a bit more of a saturated green for buff"), the ability the ink's white, edged
## (5 December, of the chip marks' sheet: "I like that white or whatever that lightest colour is in
## the sample for abilities"; "Make Ability edged not solid"). The intent, the
## debuff and heat are the COLOURS page's trial he shipped (5 December: "let's ship the debuff 20 / 60
## version so I can try it in game"): the intent the map's deep violet brightened ("I'd like to see
## that darker one from the skirmish, actually, as our intent here"; "Try Intents violet a bit
## brighter"), its plate, its words and its lines one colour ("Intent chips and lines need to be the
## same colour, regardless of what we do"), the map's own violets never moved by it ("we should
## definitely not be setting the map intent colours to anything we're changing here"); the debuff a
## red and heat an orange ("Debuffs to ff2000 heat ff6000"). Death is the pure red (4 December: "Death
## in the pure red"), and a darker one fills its solid tile under the COLOURS page's DEATH trial ("If
## filled it also probably wants to be a little darker, even"). His to judge ("I will be the judge of
## colour").
static var ROLE_BUFF := Color("30ff50")
static var ROLE_DEBUFF := Color("ff2000")
static var ROLE_ABILITY := Color("f2f4ee")
static var ROLE_INTENT := Color("7f3ae6")
static var ROLE_DEATH := Color("ff0000")
static var ROLE_DEATH_SOLID := Color("e00000")


## A fight to engage, on the map: the red he approved in the skirmish (Ryan, 24 November: "The
## engageable packs markers should be in red, not white or violet. The engage confirmed pulse needs to
## be in red too"; "I mean the approved red we use in the skirmish, not pure ff0000"), heat's red when
## he said it and its own since heat moved to orange (5 December), so it stays red whatever heat
## wears: the packs a machine in hand could engage, a fight confirmed and its pulse, the queue's
## crossed swords, and that badge on the orders board, always on a dark edge or a plate, since a red
## bare on the field's bright grounds fails whatever its hue (docs/measurements.md). Heat itself is
## never drawn on the map.
static var ENGAGE := Color("ff4000")

## The overlay colour. Settings.apply() sets it from the saved choice; this is the green
## preset's, the default.
static var HUD := Color("60ffb0")
