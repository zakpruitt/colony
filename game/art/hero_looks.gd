class_name HeroLooks
extends RefCounted
## The one answer to what colour a hero is drawn in (docs/style-bible.md, "Colourways"): the
## colourway its class wears from the wardrobe, or its class's own three colours; to what hat
## it wears on its head ([method hat_of]); to the effect its colours wear ([method effect_of]); and
## to the colours one of its abilities is drawn in ([method ability_tone]: an ability skin's); and
## to the sheet it is drawn from ([method sheet_of]: its skin's, or its class's own). Whatever
## draws or measures a hero asks here for its sheet; no other script under game/ builds one's path.
##
## [Main] makes one with the simulation and hands it to whoever draws a hero; the [World] has it
## hear the wardrobe's events ([method hear]), and it tells its listeners which class changed
## ([signal changed]), once a change. What a class's own colour is (a class shown, not a hero:
## a tint, a recruit's picture) is [method class_tone].

## Emitted when class [param class_id] puts on or takes off a colourway, a hat, an effect, a skin
## or an ability skin.
signal changed(class_id: StringName)

## What the name of a class's sheet of poses adds to its figure's ([HeroPoses]).
const POSES: String = "_poses"

## How many tones it has made, and how many times an ability's tone was asked: for tests.
var tones_made: int = 0
var ability_asks: int = 0

## Per class id, the colourway it wears; a class that wears none has no entry.
var _worn: Dictionary[StringName, StringName] = {}
## Per class id, the hat it wears, and the effect; a class that wears none has no entry.
var _hats: Dictionary[StringName, StringName] = {}
var _effects: Dictionary[StringName, StringName] = {}
## Per class id, the skin it wears; a class that wears none has no entry.
var _figures: Dictionary[StringName, StringName] = {}
## Per class id, the sheet it is drawn from now (a res:// .png): kept as asked, dropped on a
## change of skin.
var _sheets: Dictionary[StringName, StringName] = {}
## Per class id, its tone as worn now: worked out on a change, so asking costs a look-up.
var _tones: Dictionary[StringName, DeepglowTone] = {}
## Per class id, the ability skins it wears: the skin's id by its ability's id. A class that wears
## none has no entry.
var _skins: Dictionary[StringName, Dictionary] = {}
## Per ability skin's id, its three colours, made the first time it is worn and kept.
var _skin_tones: Dictionary[StringName, DeepglowTone] = {}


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
		var figure: StringName = wardrobe.worn(class_id, CosmeticDef.Kind.SKIN)
		if not figure.is_empty():
			_figures[class_id] = figure
		for ability_id: StringName in Content.hero_class(class_id).abilities:
			var skin: StringName = wardrobe.worn_on(class_id, ability_id)
			if not skin.is_empty():
				_wear_skin(class_id, ability_id, skin)


## The three colours a hero of class [param class_id] is drawn in: its colourway's, or those of
## the class it looks like ([method own_tone]).
func tone_of(class_id: StringName) -> DeepglowTone:
	if not _tones.has(class_id):
		var worn: StringName = colourway_of(class_id)
		_tones[class_id] = own_tone(class_id) if worn.is_empty() else Deepglow.of_colourway(worn)
		tones_made += 1
	return _tones[class_id]


## The three colours class [param class_id]'s ability [param ability_id] is drawn in: the ability
## skin worn on it, else [method tone_of]. Asked as a look's tone is dropped, never by the frame:
## whoever draws keeps it until [signal changed] names the class.
func ability_tone(class_id: StringName, ability_id: StringName) -> DeepglowTone:
	ability_asks += 1
	var skin: StringName = skin_on(class_id, ability_id)
	if skin.is_empty():
		return tone_of(class_id)
	if not _skin_tones.has(skin):
		_skin_tones[skin] = Deepglow.of_colourway(skin)
		tones_made += 1
	return _skin_tones[skin]


## The ability skin class [param class_id] wears on its ability [param ability_id], or &"" for
## none.
func skin_on(class_id: StringName, ability_id: StringName) -> StringName:
	if not _skins.has(class_id):
		return &""
	var worn: Dictionary = _skins[class_id]
	var id: StringName = worn.get(ability_id, &"")
	return id


## The res:// path of the baked sheet a hero of class [param class_id] is drawn from: its skin's,
## or the sheet of the class it looks like ([method sheet_for]). Kept once asked, until
## [signal changed] names the class.
func sheet_of(class_id: StringName) -> StringName:
	if not _sheets.has(class_id):
		_sheets[class_id] = sheet_for(class_id, skin_of(class_id))
	return _sheets[class_id]


## The skin class [param class_id] wears, or &"" for none.
func skin_of(class_id: StringName) -> StringName:
	var id: StringName = _figures.get(class_id, &"")
	return id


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


## Follows [param event] when it is a cosmetic put on (COSMETIC_WORN) or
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
	var def: CosmeticDef = Content.cosmetic(id)
	match def.kind:
		CosmeticDef.Kind.ABILITY_SKIN:
			_hear_skin(class_id, def.ability, id, worn)
		CosmeticDef.Kind.HAT:
			_hear_slot(_hats, class_id, id, worn)
		CosmeticDef.Kind.EFFECT:
			_hear_slot(_effects, class_id, id, worn)
		CosmeticDef.Kind.SKIN:
			_sheets.erase(class_id)
			_hear_slot(_figures, class_id, id, worn)
		CosmeticDef.Kind.COLOURWAY:
			_hear_colourway(class_id, id, worn)


## Has class [param class_id] wear colourway [param id] when [param worn], else take it off, and
## tells of it if that changes what it wears.
func _hear_colourway(class_id: StringName, id: StringName, worn: bool) -> void:
	if worn and colourway_of(class_id) != id:
		_worn[class_id] = id
	elif not worn and colourway_of(class_id) == id:
		_worn.erase(class_id)
	else:
		return
	_tones.erase(class_id)
	changed.emit(class_id)


## Has class [param class_id] wear skin [param id] on its ability [param ability_id] when
## [param worn], else take it off, and tells of it if that changes what it wears.
func _hear_skin(class_id: StringName, ability_id: StringName, id: StringName, worn: bool) -> void:
	var was: StringName = skin_on(class_id, ability_id)
	if worn and was != id:
		_wear_skin(class_id, ability_id, id)
	elif not worn and was == id:
		var skins: Dictionary = _skins[class_id]
		skins.erase(ability_id)
		if skins.is_empty():
			_skins.erase(class_id)
	else:
		return
	changed.emit(class_id)


func _wear_skin(class_id: StringName, ability_id: StringName, id: StringName) -> void:
	if not _skins.has(class_id):
		_skins[class_id] = {}
	var skins: Dictionary = _skins[class_id]
	skins[ability_id] = id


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


## The res:// path of the baked sheet a hero of class [param class_id] is drawn from in skin
## [param skin] (&"" for none): the skin's, or the sheet of the class it looks like
## ([method HeroClassDef.look]) when it wears none or the skin has no sheet.
static func sheet_for(class_id: StringName, skin: StringName) -> StringName:
	var def: CosmeticDef = Content.cosmetic(skin) if not skin.is_empty() else null
	if (
		def != null
		and def.kind == CosmeticDef.Kind.SKIN
		and ResourceLoader.exists(def.skin_sheet())
	):
		return StringName(def.skin_sheet())
	var hero_class: HeroClassDef = Content.hero_class(class_id)
	var look: StringName = hero_class.look() if hero_class != null else class_id
	return StringName("%s/%s.png" % [CharacterSprite.HEROES_DIR, look])


## The res:// path of the baked sheet of the other poses of class [param class_id]'s figure
## ([HeroPoses]); &"" for a class with none.
static func poses_for(class_id: StringName) -> StringName:
	var path: String = "%s/%s%s.png" % [CharacterSprite.HEROES_DIR, class_id, POSES]
	return StringName(path) if ResourceLoader.exists(path) else &""


## The class whose sheet of poses is at [param path], or &"" when it is no such sheet.
static func class_posed_by(path: String) -> StringName:
	var drawn: String = path.get_file().get_basename()
	if path.get_base_dir() != CharacterSprite.HEROES_DIR or not drawn.ends_with(POSES):
		return &""
	return StringName(drawn.trim_suffix(POSES))


## The class whose rig the sheet at [param path] is drawn on: a hero sheet's class, or a skin's
## class's look; &"" for any other sheet, one of poses too.
static func class_drawn_by(path: String) -> StringName:
	if not class_posed_by(path).is_empty():
		return &""
	if path.get_base_dir() == CharacterSprite.HEROES_DIR:
		return StringName(path.get_file().get_basename())
	var skin: StringName = skin_drawn_by(path)
	if skin.is_empty():
		return &""
	var hero_class: HeroClassDef = Content.hero_class(Content.cosmetic(skin).hero_class)
	return hero_class.look() if hero_class != null else &""


## The skin whose sheet is at [param path], or &"" when it is no skin's.
static func skin_drawn_by(path: String) -> StringName:
	if path.get_base_dir() != CosmeticDef.SKINS_DIR:
		return &""
	var id := StringName(path.get_file().get_basename())
	var def: CosmeticDef = Content.cosmetic(id)
	return id if def != null and def.kind == CosmeticDef.Kind.SKIN else &""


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
