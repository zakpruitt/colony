class_name RequestDef
extends ContentDef
## A request on the camp's notice board ([Requests]): a small job for the party in one area, and
## the reward the camp pays when it is handed in. One .tres file per request under
## res://data/requests.

## What a request counts, in its area.
enum Kind { KILLS, CHAMPIONS, CACHES, QUESTS, GUARDIAN }

## The most characters a request's line may have, [code]{area}[/code] as written.
const LINE_MOST: int = 70

@export var id: StringName
## Who asks and why, one sentence, with [code]{area}[/code] where its area is named.
@export var line: String
@export var kind: Kind
## How many of its kind it asks for.
@export var count: int
## How likely it is drawn, against the other requests' weights.
@export var weight: int
## The gold it pays: worth this many average kills as it is handed in, at the best of the
## open areas' last safe stages ([method AreaTravel.kill_gold]).
@export var gold_kills: int
## The material ([MaterialDef]) it also pays, put into the works' store; &"" for none.
@export var material: StringName = &""
## How much of [member material] it pays: 1 or more with one, 0 without.
@export var material_count: int = 0


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the request is usable.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id is empty")
	if not Kind.values().has(kind):
		problems.append("kind %d is not a kind of request" % kind)
	if line.strip_edges().is_empty():
		problems.append("line is empty: a request says who asks")
	elif line.length() > LINE_MOST:
		problems.append("line is %d characters, above %d" % [line.length(), LINE_MOST])
	if count < 1:
		problems.append("count %d is below 1: a request asks for something" % count)
	if weight < 1:
		problems.append("weight %d is below 1: a request can be drawn" % weight)
	if gold_kills < 0:
		problems.append("gold_kills %d is below 0" % gold_kills)
	if material != &"" and Content.material(material) == null:
		problems.append("material: unknown material '%s'" % material)
	elif material != &"" and material_count < 1:
		problems.append("%s: material_count %d of %s is below 1" % [id, material_count, material])
	elif material == &"" and material_count != 0:
		problems.append("material_count %d without a material" % material_count)
	return problems
