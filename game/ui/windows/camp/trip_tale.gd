class_name TripTale
extends RefCounted
## How a gathering trip's knack, chance, find and tale are worded ([Gathering]): the one place each
## is worked out, for the Heroes tab's cards and trip panel, the camp's bubbles and tips, the
## journal and the away report.
##
## A tale names its hero ([constant TaleDef.HERO]) as [code]the Ranger[/code], with a capital
## where a sentence starts. A find is named lower-cased ([code]a lost purse[/code]). What a trip
## gives is its haul, a windfall's extra counted in, then any gold or material its find adds.

## What the trip panel says of a class's knack.
const KNACK_LINE: String = "The %s has a knack for %s: a quarter more."
## A trip's chance of a find, as one in so many.
const CHANCE_LINE: String = "finds 1 in %d"
## The ends of a sentence, after which a tale's hero is named with a capital.
const SENTENCE_ENDS: String = ".!?"


## Who a tale names: [code]the Ranger[/code].
static func who(def: HeroClassDef) -> String:
	return "the %s" % def.display_name if def != null else "a hero"


## Tale [param tale_id] told of a hero of [param def]: its line with the hero named, a capital
## where a sentence starts; "" for no tale.
static func told(tale_id: StringName, def: HeroClassDef) -> String:
	var tale: TaleDef = Content.tale(tale_id)
	if tale == null:
		return ""
	var named: String = who(def)
	var parts: PackedStringArray = tale.line.split(TaleDef.HERO)
	var line: String = parts[0]
	for i: int in range(1, parts.size()):
		line += (UiFormat.capital(named) if _sentence_starts(line) else named) + parts[i]
	return line


## The tale of hero [param hero_id]'s trip back, told; "" for none.
static func of(simulation: Simulation, hero_id: int) -> String:
	var hero: Hero = simulation.party.hero(hero_id)
	if hero == null:
		return ""
	return told(simulation.gathering.tale_of(hero_id), hero.def())


## Find [param find_id]'s name inside a sentence: [code]a lost purse[/code]; "" for none.
static func find_name(find_id: StringName) -> String:
	var def: FindDef = Content.find(find_id)
	return def.display_name.to_lower() if def != null else ""


## What hero [param hero_id]'s card says once it is back: [code]Back with 18 clay[/code],
## [code]Back with 18 clay and a lost purse[/code], or, a windfall's extra in the count,
## [code]Back with 27 clay, a windfall[/code].
static func back_text(simulation: Simulation, hero_id: int) -> String:
	var find: StringName = simulation.gathering.find_of(hero_id)
	var haul: String = TripPanel.haul_text(simulation, hero_id, _haul_back(simulation, hero_id))
	if find == &"":
		return "Back with %s" % haul
	if _kind(find) == FindDef.Kind.HAUL:
		return "Back with %s, %s" % [haul, find_name(find)]
	return "Back with %s and %s" % [haul, find_name(find)]


## The tip of hero [param hero_id]'s Collect: its tale, then on its own line what collecting
## gives ([code]18 clay and 240 gold[/code]); only what it gives with no tale.
static func collect_tip(simulation: Simulation, hero_id: int) -> String:
	var gives: PackedStringArray = [
		TripPanel.haul_text(simulation, hero_id, _haul_back(simulation, hero_id))
	]
	var more: String = find_part(
		simulation,
		simulation.gathering.find_of(hero_id),
		simulation.gathering.find_amount_of(hero_id)
	)
	if not more.is_empty():
		gives.append(more)
	var tale: String = of(simulation, hero_id)
	var given: String = " and ".join(gives)
	return given if tale.is_empty() else "%s\n%s" % [tale, given]


## What find [param find_id] worth [param amount] gives besides the haul: [code]240 gold[/code],
## [code]4 firebrick[/code]; "" for none, and for a windfall, whose extra is in the haul.
static func find_part(simulation: Simulation, find_id: StringName, amount: int) -> String:
	if find_id == &"" or amount <= 0:
		return ""
	match _kind(find_id):
		FindDef.Kind.GOLD:
			return "%s gold" % UiFormat.group_thousands(amount)
		FindDef.Kind.MATERIAL:
			var material: MaterialDef = Content.material(salvaged(simulation.works))
			if material == null:
				return ""
			var noun: String = material.display_name.to_lower() if amount == 1 else material.plural
			return "%s %s" % [UiFormat.group_thousands(amount), noun]
	return ""


## The material a find of salvage gives, as the simulation gives it: the output of the first
## built workshop in [method Content.workshop_ids]; &"" while none is built.
static func salvaged(works: Works) -> StringName:
	for workshop_id: StringName in Content.workshop_ids():
		if works.level(workshop_id) > 0:
			return Content.workshop(workshop_id).output
	return &""


## A trip's chance of a find as the nearest one in so many: [code]finds 1 in 5[/code]; "" for a
## chance of 0.
static func chance_text(chance: float) -> String:
	if chance <= 0.0:
		return ""
	return CHANCE_LINE % maxi(roundi(1.0 / chance), 1)


## What the trip panel says of [param def]'s knack: [code]The Ranger has a knack for Mossy
## Hollow: a quarter more.[/code]; "" for a class with none.
static func knack_text(def: HeroClassDef) -> String:
	if def == null or def.knack == &"":
		return ""
	return KNACK_LINE % [def.display_name, ResourceIcon.in_sentence(def.knack)]


## The away report's line for a find: [code]The Ranger found a lost purse in Mossy
## Hollow.[/code]
static func found_text(def: HeroClassDef, find_id: StringName, area_id: StringName) -> String:
	return (
		"%s found %s in %s."
		% [UiFormat.capital(who(def)), find_name(find_id), ResourceIcon.in_sentence(area_id)]
	)


## The haul hero [param hero_id] is back with, a windfall's extra counted in.
static func _haul_back(simulation: Simulation, hero_id: int) -> int:
	var haul: int = simulation.gathering.haul_of(hero_id)
	var find: StringName = simulation.gathering.find_of(hero_id)
	if find != &"" and _kind(find) == FindDef.Kind.HAUL:
		haul += simulation.gathering.find_amount_of(hero_id)
	return haul


static func _kind(find_id: StringName) -> FindDef.Kind:
	var def: FindDef = Content.find(find_id)
	return def.kind if def != null else FindDef.Kind.GOLD


## True when what follows [param before] starts a sentence: nothing but spaces before it, or the
## end of one.
static func _sentence_starts(before: String) -> bool:
	var trimmed: String = before.strip_edges(false, true)
	return trimmed.is_empty() or SENTENCE_ENDS.contains(trimmed.right(1))
