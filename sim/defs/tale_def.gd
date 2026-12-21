class_name TaleDef
extends ContentDef
## One line told of a trip that ended ([Gathering]), and what it fits: drawn evenly from the tales
## that fit the trip's area, the hero's class, what it found and whether it was called home. One
## .tres file per tale under res://data/tales.

## Where the hero is named in [member line]; nothing else in it is in braces.
const HERO: String = "{hero}"

@export var id: StringName
## A short sentence in the journal's voice with [constant HERO] where the hero is named.
@export var line: String
## An [AreaDef] id, or &"" for any area.
@export var area: StringName = &""
## A [HeroClassDef] id, or &"" for any class.
@export var class_id: StringName = &""
## A [FindDef] id, or &"" for a trip that found nothing.
@export var find: StringName = &""
## True for a trip that ended because the hero was called home.
@export var called_home: bool = false


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## True when the tale may be told of a trip in [param area_id] by a hero of [param class_name_id]
## that found [param find_id] (&"" for nothing), [param called] when it was called home.
func fits(
	area_id: StringName, class_name_id: StringName, find_id: StringName, called: bool
) -> bool:
	return (
		(area == &"" or area == area_id)
		and (class_id == &"" or class_id == class_name_id)
		and find == find_id
		and called_home == called
	)


## [member line] with [param hero] where the hero is named.
func told(hero: String) -> String:
	return line.replace(HERO, hero)


## One line per problem; empty when the tale is usable.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id is empty")
	if line.is_empty():
		problems.append("line is empty")
	elif not line.contains(HERO):
		problems.append("line names no %s" % HERO)
	elif line.replace(HERO, "").contains("{") or line.replace(HERO, "").contains("}"):
		problems.append("line has braces other than %s" % HERO)
	if area != &"" and Content.area(area) == null:
		problems.append("area: unknown area '%s'" % area)
	if class_id != &"" and Content.hero_class(class_id) == null:
		problems.append("class_id: unknown class '%s'" % class_id)
	if find != &"" and Content.find(find) == null:
		problems.append("find: unknown find '%s'" % find)
	if called_home and find != &"":
		problems.append("find: a hero called home finds nothing, yet it names %s" % find)
	return problems


## A tale drawn evenly from those that [method fits], one number drawn from [param rng]; &"" when
## none fits.
static func draw(
	rng: SimRng, area_id: StringName, class_name_id: StringName, find_id: StringName, called: bool
) -> StringName:
	var fitting: Array[StringName] = []
	for tale_id: StringName in Content.tale_ids():
		if Content.tale(tale_id).fits(area_id, class_name_id, find_id, called):
			fitting.append(tale_id)
	if fitting.is_empty():
		return &""
	return fitting[rng.next_int(0, fitting.size() - 1)]
