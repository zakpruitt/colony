class_name UiColours
extends RefCounted
## The UI layer's colours, by name (docs/style-bible.md, "The UI in Deepglow"): the one list every
## shared piece of the UI asks, read from assets/style/deepglow.txt through [Deepglow]. The UI
## says a state in words, brightness and blinking, so the list has no colour that means one.

## A panel.
const FILL: StringName = &"fill"
## A title bar, a bar's track, a row under the mouse.
const MID: StringName = &"mid"
## A border.
const EDGE: StringName = &"edge"
## Text.
const BONE: StringName = &"bone"
## Quieter text.
const SOFT: StringName = &"soft"
## The quietest text, and what is off.
const FAINT: StringName = &"faint"
## What you gain or can act on.
const GOLD: StringName = &"gold"
const WHITE: StringName = &"white"
## Every name of the list.
const NAMES: Array[StringName] = [FILL, MID, EDGE, BONE, SOFT, FAINT, GOLD, WHITE]
## Each name asked for and its colour: a label's colour is asked every frame it is set.
static var _found: Dictionary[StringName, Color] = {}


## One of the UI's colours, a class's or an area's light, by name. Any other name is an error
## that names it, and returns magenta.
static func colour(colour_name: StringName) -> Color:
	if _found.has(colour_name):
		return _found[colour_name]
	var made: Color = Deepglow.colour(colour_name)
	if made != Deepglow.MISSING:
		_found[colour_name] = made
	return made


## The colour of the hero class [param class_id], with its hot and dim.
static func of_class(class_id: StringName) -> DeepglowTone:
	return Deepglow.of_class(class_id)


## The light of the area [param area_id], with its hot and dim.
static func of_area(area_id: StringName) -> DeepglowTone:
	return Deepglow.of_area(area_id)


## The colour called [param top] laid over the one called [param under] at [param share] of its
## strength, as one flat colour: the UI layer draws no see-through thing.
static func over(top: StringName, share: float, under: StringName = FILL) -> Color:
	return colour(under).lerp(colour(top), share)
