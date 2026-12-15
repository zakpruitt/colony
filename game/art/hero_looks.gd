class_name HeroLooks
extends RefCounted
## The one answer to what colour a hero is drawn in (docs/style-bible.md, "Colourways"): the
## colourway its class wears from the wardrobe, or its class's own three colours; to what hat
## it wears on its head ([method hat_of]); and to the effect its colours wear ([method effect_of]).
##
## [Main] makes one with the simulation and hands it to whoever draws a hero; the [World] has it
## hear the wardrobe's events ([method hear]), and it tells its listeners which class changed
## ([signal changed]), once a change. What a class's own colour is (a class shown, not a hero:
## a tint, a recruit's picture) is [method class_tone].

## Emitted when class [param class_id] puts on or takes off a colourway, a hat or an effect.
signal changed(class_id: StringName)

## Per class id, the colourway it wears; a class that wears none has no entry.
var _worn: Dictionary[StringName, StringName] = {}
## Per class id, the hat it wears, and the effect; a class that wears none has no entry.
var _hats: Dictionary[StringName, StringName] = {}
var _effects: Dictionary[StringName, StringName] = {}
## Per class id, its tone as worn now: worked out on a change, so asking costs a look-up.
var _tones: Dictionary[StringName, DeepglowTone] = {}


## Takes what [param wardrobe] has each class wear now (a loaded save's too); null for nothing.
func _init(wardrobe: Wardrobe) -> void:
	if wardrobe == null:
		return
	for class_id: StringName in Content.hero_class_ids():
		var id: StringName = wardrobe.worn(class_id, CosmeticDef.Kind.COLOURWAY)
		if not id.is_empty():
			_worn[class_id] = id
		var hat: StringName = wardrobe.worn(class_id, CosmeticDef.Kind.HAT)
		if not hat.is_empty():
			_hats[class_id] = hat
		var effect: StringName = wardrobe.worn(class_id, CosmeticDef.Kind.EFFECT)
		if not effect.is_empty():
			_effects[class_id] = effect


## The three colours a hero of class [param class_id] is drawn in: its colourway's, or those of
## the class it looks like ([method own_tone]).
func tone_of(class_id: StringName) -> DeepglowTone:
	if not _tones.has(class_id):
		var worn: StringName = colourway_of(class_id)
		_tones[class_id] = own_tone(class_id) if worn.is_empty() else Deepglow.of_colourway(worn)
	return _tones[class_id]


## The effect class [param class_id] wears, or &"" for none.
func effect_of(class_id: StringName) -> StringName:
	var id: StringName = _effects.get(class_id, &"")
	return id


## The colourway class [param class_id] wears, or &"" for none.
func colourway_of(class_id: StringName) -> StringName:
	var id: StringName = _worn.get(class_id, &"")
	return id


## The hat class [param class_id] wears, or &"" for none.
func hat_of(class_id: StringName) -> StringName:
	var id: StringName = _hats.get(class_id, &"")
	return id


## Follows [param event] when it is a colourway, a hat or an effect put on (COSMETIC_WORN) or
## taken off (COSMETIC_TAKEN_OFF), and tells [signal changed] of the class; any other event is let
## pass.
func hear(event: SimEvent) -> void:
	var worn: bool = event.kind == SimEvent.Kind.COSMETIC_WORN
	if not worn and event.kind != SimEvent.Kind.COSMETIC_TAKEN_OFF:
		return
	var classes: Array[StringName] = Content.hero_class_ids()
	var cosmetics: Array[StringName] = Content.cosmetic_ids()
	if event.source_id < 0 or event.source_id >= classes.size():
		return
	if event.target_id < 0 or event.target_id >= cosmetics.size():
		return
	var class_id: StringName = classes[event.source_id]
	var id: StringName = cosmetics[event.target_id]
	var kind: CosmeticDef.Kind = Content.cosmetic(id).kind
	if kind == CosmeticDef.Kind.HAT or kind == CosmeticDef.Kind.EFFECT:
		_hear_slot(_hats if kind == CosmeticDef.Kind.HAT else _effects, class_id, id, worn)
		return
	if kind != CosmeticDef.Kind.COLOURWAY:
		return
	if worn and colourway_of(class_id) != id:
		_worn[class_id] = id
	elif not worn and colourway_of(class_id) == id:
		_worn.erase(class_id)
	else:
		return
	_tones.erase(class_id)
	changed.emit(class_id)


## Has class [param class_id] wear [param id] in [param slot] (its hats or its effects) when
## [param worn], else take it off, and tells of it if that changes what it wears.
func _hear_slot(
	slot: Dictionary[StringName, StringName], class_id: StringName, id: StringName, worn: bool
) -> void:
	var was: StringName = slot.get(class_id, &"")
	if worn and was != id:
		slot[class_id] = id
	elif not worn and was == id:
		slot.erase(class_id)
	else:
		return
	changed.emit(class_id)


## The three colours of class [param class_id] itself, whatever it wears: for what shows a class
## rather than a hero.
static func class_tone(class_id: StringName) -> DeepglowTone:
	return Deepglow.of_class(class_id)


## The three colours a hero of class [param class_id] wears with no colourway: those of the class
## it looks like ([method HeroClassDef.look]), which its sheet is drawn in.
static func own_tone(class_id: StringName) -> DeepglowTone:
	var def: HeroClassDef = Content.hero_class(class_id)
	return class_tone(def.look() if def != null else class_id)


## The three colours of class [param class_id] in colourway [param colourway] (&"" for its own).
static func tone_for(class_id: StringName, colourway: StringName) -> DeepglowTone:
	return class_tone(class_id) if colourway.is_empty() else Deepglow.of_colourway(colourway)


## How far round the colour wheel class [param class_id]'s colour is turned to colourway
## [param colourway]'s, in turns from 0 up to 1; 0 for none.
static func turn_of(class_id: StringName, colourway: StringName) -> float:
	if colourway.is_empty():
		return 0.0
	return fposmod(tone_for(class_id, colourway).colour.h - class_tone(class_id).colour.h, 1.0)
