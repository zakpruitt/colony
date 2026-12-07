class_name HitColours
extends RefCounted
## Whose colours a hit, a heal and a burst take (docs/style-bible.md, "Effects"): a hero's are its
## class's ([method Deepglow.of_class]), anything else's the light of the area the fight is in
## ([method Deepglow.of_area]); and what a monster's burst needs of its body. Each class's, each
## area's and each kind of monster's are worked out once and kept, so a hit or a death looks nothing
## up and searches no tree.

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

var _simulation: Simulation
var _classes: Dictionary[StringName, Kit] = {}
var _areas: Dictionary[StringName, Kit] = {}
var _earths: Dictionary[StringName, Color] = {}
var _sheets: Dictionary[String, PackedColorArray] = {}
var _bodies: Dictionary[StringName, Body] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## The kit of fighter [param id]: a hero's class's, else (a monster, or no one) the area's.
func of(id: int) -> Kit:
	if id >= 0 and id < Expedition.FIRST_MONSTER_ID and _simulation != null:
		var hero: Hero = _simulation.party.hero(id)
		var def: HeroClassDef = hero.def() if hero != null else null
		if def != null:
			var look: StringName = def.look()
			if not _classes.has(look):
				_classes[look] = Kit.new(Deepglow.of_class(look), true)
			return _classes[look]
	return area()


## The colour of what fighter [param id] of [param simulation] throws: a hero's class's, else
## the light of the area the fight is in. It makes nothing once an area's light is kept.
static func thrown_by(simulation: Simulation, id: int) -> Color:
	var hero: Hero = null
	if id >= 0 and id < Expedition.FIRST_MONSTER_ID:
		hero = simulation.party.hero(id)
	var def: HeroClassDef = hero.def() if hero != null else null
	if def != null:
		return UiColours.colour(def.look())
	var place: StringName = simulation.expedition.place
	if not _lights.has(place):
		_lights[place] = Deepglow.of_area(place).colour
	return _lights[place]


## The name of the colour of fighter [param id]: a hero's class's, else [code]white[/code].
func name_of(id: int) -> StringName:
	var known: bool = _simulation != null and id >= 0 and id < Expedition.FIRST_MONSTER_ID
	var hero: Hero = _simulation.party.hero(id) if known else null
	var def: HeroClassDef = hero.def() if hero != null else null
	return def.look() if def != null else UiColours.WHITE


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
## sheet's pixels once per sheet ([method CombatEffects.sheet_colors]).
func of_sheet(sprite: CharacterSprite) -> PackedColorArray:
	var sheet: Texture2D = SpriteBounds.sheet_of(sprite)
	if sheet == null:
		return PackedColorArray()
	var path: String = sheet.resource_path
	if not _sheets.has(path):
		_sheets[path] = CombatEffects.sheet_colors(sheet)
	return _sheets[path]
