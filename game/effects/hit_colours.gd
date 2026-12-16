class_name HitColours
extends RefCounted
## Whose colours a hit, a heal and a burst take (docs/style-bible.md, "Effects"): a hero's are the
## ones it wears ([HeroLooks]: its colourway's, or its class's), or, for a blow or heal of an
## ability it wears a skin on, the skin's; the pet's, its own ([method Deepglow.of_pet]); anything
## else's the light of the area the fight is in ([method Deepglow.of_area]); and what a monster's
## burst needs of its body. Each class's, colourway's and skin's, each pet's, each area's and each
## kind of monster's are worked out once and kept
## (a skin's as the looks change), so a hit or a death looks nothing up and searches no tree.

## Which of an area's eight cave colours its dust is.
const EARTH_STEP: int = 6

## Each area's light, kept for [method thrown_by].
static var _lights: Dictionary[StringName, Color] = {}


## The colours one striker's effects take, kept together.
class Kit:
	extends RefCounted
	## Its colour, hot and dim (a class's, or an area's light).
	var colour: Color
	var hot: Color
	var dim: Color
	## A hit's sparks, a crit's, a heavy blow's shards and a heal's sparkles, each cycled through.
	var sparks: PackedColorArray
	var crit: PackedColorArray
	var shards: PackedColorArray
	var sparkles: PackedColorArray
	## The flash at a hit's impact, and at a crit's.
	var flash: Color
	var crit_flash: Color

	func _init(tone: DeepglowTone, hero: bool) -> void:
		colour = tone.colour
		hot = tone.hot
		dim = tone.dim
		var pale: Color = Deepglow.colour(&"white")
		sparkles = PackedColorArray([colour, pale])
		shards = PackedColorArray([colour, hot, dim, pale])
		flash = hot
		if hero:
			sparks = PackedColorArray([colour, hot, dim])
			crit = PackedColorArray([pale, hot, pale])
			crit_flash = pale
		else:
			sparks = PackedColorArray([colour, hot, colour])
			crit = sparks
			crit_flash = hot


## What a burst with no area's light puffs in.
var smoke: Color = UiColours.colour(UiColours.SOFT)


## What a monster's burst needs of its body, the same for every monster of its kind.
class Body:
	extends RefCounted
	## How far its body reaches either side of its feet, and the height of its canvas, in pixels.
	var half_width: float
	var height: float
	## Its sheet's colours; and, once a guardian of its kind has died, those weighted by use.
	var colours: PackedColorArray
	var weighted: PackedColorArray


## What a sheet with no colours bursts in.
var blank: Color = UiColours.colour(UiColours.WHITE)

## What each hero wears; null draws every hero in its class's own colours. Set once: a class's
## kit and colour name are worked out again as it changes what it wears.
var looks: HeroLooks:
	set(value):
		looks = value
		_classes.clear()
		_names.clear()
		_skin_kits.clear()
		_skin_names.clear()
		if looks != null:
			looks.changed.connect(_on_looks_changed)
			for class_id: StringName in Content.hero_class_ids():
				_dress_skins(class_id)

var _simulation: Simulation
## Per class id, its heroes' kit and the name of their colour, as worn now.
var _classes: Dictionary[StringName, Kit] = {}
var _names: Dictionary[StringName, StringName] = {}
## Per ability id, the kit and colour name of the skin its class wears on it; an ability with
## no skin worn has no entry.
var _skin_kits: Dictionary[StringName, Kit] = {}
var _skin_names: Dictionary[StringName, StringName] = {}
## The fighter whose blow or heal is being told ([method telling]) and the ability it is
## credited to; -1 and &"" between blows.
var _striker: int = -1
var _striking: StringName = &""
var _areas: Dictionary[StringName, Kit] = {}
var _earths: Dictionary[StringName, Color] = {}
var _sheets: Dictionary[String, PackedColorArray] = {}
var _bodies: Dictionary[StringName, Body] = {}
## Each pet's kit, by its id.
var _pets: Dictionary[StringName, Kit] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## The kit of fighter [param id]: a hero's class's, the pet's for [constant PetDef.COMBATANT_ID],
## else (a monster, or no one) the area's. While
## a blow or heal of the hero's is being told ([method telling]) and credited to an ability it
## wears a skin on, the skin's.
func of(id: int) -> Kit:
	if id == _striker and _skin_kits.has(_striking):
		return _skin_kits[_striking]
	if id >= 0 and id < Expedition.FIRST_MONSTER_ID and _simulation != null:
		var hero: Hero = _simulation.party.hero(id)
		var def: HeroClassDef = hero.def() if hero != null else null
		if def != null:
			if not _classes.has(hero.class_id):
				var tone: DeepglowTone = HeroLooks.own_tone(hero.class_id)
				if looks != null:
					tone = looks.tone_of(hero.class_id)
				_classes[hero.class_id] = Kit.new(tone, true)
			return _classes[hero.class_id]
	if id == PetDef.COMBATANT_ID and _simulation != null:
		return _pet_kit()
	return area()


## The kit of the pet in the fight (or going down, between fights); the area's with none.
func _pet_kit() -> Kit:
	var battle: Battle = _simulation.expedition.battle
	var pet_id: StringName = _simulation.pets.fielded
	if battle != null and battle.pet != null:
		pet_id = battle.pet.def.id
	if pet_id.is_empty():
		return area()
	if not _pets.has(pet_id):
		_pets[pet_id] = Kit.new(Deepglow.of_pet(pet_id), true)
	return _pets[pet_id]


## The colour of what fighter [param id] of [param simulation] throws: a hero's colourway's, as
## [param worn_by] says it wears, or its class's, else the light of the area the fight is in. It
## makes nothing once an area's light is kept.
static func thrown_by(simulation: Simulation, id: int, worn_by: HeroLooks = null) -> Color:
	var hero: Hero = null
	if id >= 0 and id < Expedition.FIRST_MONSTER_ID:
		hero = simulation.party.hero(id)
	var def: HeroClassDef = hero.def() if hero != null else null
	if def != null:
		if worn_by != null:
			return worn_by.tone_of(hero.class_id).colour
		return UiColours.colour(def.look())
	var place: StringName = simulation.expedition.place
	if not _lights.has(place):
		_lights[place] = Deepglow.of_area(place).colour
	return _lights[place]


## Has [method of] answer for fighter [param id]'s blow or heal, credited to [param ability_id]
## (&"" for an ordinary one), until the next call: [AbilityEffects] calls it as it hears each event
## (-1 for one that is no blow) and as each frame's events are over, so the listeners after it hear
## a blow in its colours and nothing else does.
func telling(id: int, ability_id: StringName) -> void:
	_striker = id
	_striking = ability_id


## The name of the colour of fighter [param id]: a hero's class's, else [code]white[/code]; with
## [param ability_id] one it wears a skin on, the skin's.
func name_of(id: int, ability_id: StringName = &"") -> StringName:
	var known: bool = _simulation != null and id >= 0 and id < Expedition.FIRST_MONSTER_ID
	var hero: Hero = _simulation.party.hero(id) if known else null
	if hero == null or hero.def() == null:
		return UiColours.WHITE
	if not ability_id.is_empty() and _skin_names.has(ability_id):
		return _skin_names[ability_id]
	if not _names.has(hero.class_id):
		# Its colourway's id (a colour's name too), or the class it looks like.
		var worn: StringName = looks.colourway_of(hero.class_id) if looks != null else &""
		_names[hero.class_id] = hero.def().look() if worn.is_empty() else worn
	return _names[hero.class_id]


func _on_looks_changed(class_id: StringName) -> void:
	_classes.erase(class_id)
	_names.erase(class_id)
	_dress_skins(class_id)


## Works out again the kits and names of the skins class [param class_id] wears, as it changes.
func _dress_skins(class_id: StringName) -> void:
	var def: HeroClassDef = Content.hero_class(class_id)
	if def == null:
		return
	for ability_id: StringName in def.abilities:
		var skin: StringName = looks.skin_on(class_id, ability_id)
		if skin.is_empty():
			_skin_kits.erase(ability_id)
			_skin_names.erase(ability_id)
		else:
			_skin_kits[ability_id] = Kit.new(looks.ability_tone(class_id, ability_id), true)
			_skin_names[ability_id] = skin


## The dust of the cave the fight is in: one of its lighter cave colours.
func earth() -> Color:
	var place: StringName = _simulation.expedition.place if _simulation != null else &""
	if not _earths.has(place):
		_earths[place] = Deepglow.ramp(place)[EARTH_STEP]
	return _earths[place]


## The kit of the area the fight is in.
func area() -> Kit:
	var place: StringName = _simulation.expedition.place if _simulation != null else &""
	if not _areas.has(place):
		_areas[place] = Kit.new(Deepglow.of_area(place), false)
	return _areas[place]


## The body of [param sprite], a monster of kind [param kind] (its definition's id), worked out
## the first time one of its kind dies and kept; an empty [param kind] is worked out each time.
func body(kind: StringName, sprite: CharacterSprite) -> Body:
	if _bodies.has(kind):
		return _bodies[kind]
	var made := Body.new()
	made.half_width = SpriteBounds.half_width(sprite)
	made.height = SpriteBounds.canvas_height(sprite)
	made.colours = of_sheet(sprite)
	if kind != &"":
		_bodies[kind] = made
	return made


## Every colour drawn in the sheet of [param sprite], read from the
## sheet's pixels once per sheet ([method sheet_colors]).
func of_sheet(sprite: CharacterSprite) -> PackedColorArray:
	var sheet: Texture2D = SpriteBounds.sheet_of(sprite)
	if sheet == null:
		return PackedColorArray()
	var path: String = sheet.resource_path
	if not _sheets.has(path):
		_sheets[path] = sheet_colors(sheet)
	return _sheets[path]


## The distinct opaque colours of a sheet.
static func sheet_colors(sheet: Texture2D) -> PackedColorArray:
	var image: Image = sheet.get_image()
	if image == null or image.is_empty():
		image = Image.load_from_file(ProjectSettings.globalize_path(sheet.resource_path))
	var colors: PackedColorArray = []
	if image == null or image.is_empty():
		return colors
	if image.is_compressed():
		image.decompress()
	var seen: Dictionary[String, bool] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			pixel.a = 1.0
			var key: String = pixel.to_html(false)
			if not seen.has(key):
				seen[key] = true
				colors.append(pixel)
	return colors
