class_name GreatWorkDef
extends ContentDef
## A great work: something the colony raises at camp in stages, in order, each paid for in a
## material ([MaterialDef]) from the store ([method Works.raise]). Each stage's numbers are one
## entry of each [code]stage_[/code] list, the first being the first stage raised.
## One .tres file per great work under res://data/great_works.

@export var id: StringName
@export var display_name: String  # "The Beacon"
## The material every stage is paid in.
@export var material: StringName
## Per stage: its name, a line saying what is seen once it stands, and its price in the material.
@export var stage_names: Array[String]
@export var stage_lines: Array[String]
@export var stage_prices: Array[int]


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## How many stages it has.
func stages() -> int:
	return stage_names.size()


## One line per problem; empty when the great work is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	if Content.material(material) == null:
		problems.append("material: unknown material '%s'" % material)
	var count: int = stage_names.size()
	if count == 0:
		problems.append("stage_names is empty: a great work has a stage")
	var lists: Dictionary[String, int] = {
		"stage_lines": stage_lines.size(),
		"stage_prices": stage_prices.size(),
	}
	for list: String in lists:
		if lists[list] != count:
			problems.append("%s has %d stages, not %d" % [list, lists[list], count])
	for i: int in count:
		if stage_names[i].is_empty():
			problems.append("stage_names[%d] is empty" % i)
		if i < stage_lines.size() and stage_lines[i].is_empty():
			problems.append("stage_lines[%d] is empty" % i)
		if i < stage_prices.size() and stage_prices[i] < 1:
			problems.append("stage_prices[%d]: %d is below 1" % [i, stage_prices[i]])
	return problems
