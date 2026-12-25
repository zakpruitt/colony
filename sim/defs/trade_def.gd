class_name TradeDef
extends ContentDef
## One trade the camp's trader ([Trader]) may offer: so much of one thing for so much of another.
## One .tres file per trade under res://data/trades.

## What [member wants] or [member gives] is when it is gold and not a resource or a material.
const GOLD: StringName = &"gold"

@export var id: StringName
## What he asks for: a resource's id, a material's, or [constant GOLD].
@export var wants: StringName
## How much; gold in average kills at the best of the open areas' last safe stages
## ([method AreaTravel.kill_gold]).
@export var wants_count: int
## What he hands over, counted the same way.
@export var gives: StringName
@export var gives_count: int
## How likely it is drawn, against the other trades' weights.
@export var weight: int


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the trade is usable.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id is empty")
	for field: Array in [["wants", wants, wants_count], ["gives", gives, gives_count]]:
		var thing: StringName = field[1]
		if (
			thing != GOLD
			and Content.resource_def(thing) == null
			and Content.material(thing) == null
		):
			problems.append("%s: unknown resource or material '%s'" % [field[0], thing])
		if (field[2] as int) < 1:
			problems.append("%s_count %d is below 1" % [field[0], field[2]])
	if wants == gives:
		problems.append("wants and gives are both '%s'" % wants)
	if weight < 1:
		problems.append("weight %d is below 1: a trade can be drawn" % weight)
	return problems
