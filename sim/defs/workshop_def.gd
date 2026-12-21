class_name WorkshopDef
extends ContentDef
## A workshop at camp ([Works]): built and raised through its levels for gold once its area is
## open, it takes a batch of resources and fires it, one at a time, into a material. Each level's
## numbers are one entry of each [code]level_[/code] list, the first being the workshop itself.
## One .tres file per workshop under res://data/workshops.

@export var id: StringName
@export var display_name: String
## The three words for what it does to a batch, as the game says them: what it is doing
## ([code]Firing[/code]), what it did ([code]fired[/code]) and what it does ([code]Fires[/code]).
@export var working: String
@export var worked: String
@export var works: String
## The area whose opening lets it first be built.
@export var opened_by: StringName
## What one batch costs: resource id to amount.
@export var inputs: Dictionary[StringName, int]
## The material a batch makes, and how much.
@export var output: StringName
@export var amount: int
## Per level: its name, its price in gold, the batches it holds (the one firing counted) and the
## game minutes a batch takes.
@export var level_names: Array[String]
@export var level_gold: Array[int]
@export var level_holds: Array[int]
@export var level_minutes: Array[int]
## The batches fired at which each step of its finish is reached, lowest first.
@export var finish_at: Array[int]


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## How many levels it has.
func levels() -> int:
	return level_names.size()


## The ticks a batch takes at [param level] (1 or more).
func batch_ticks(level: int) -> int:
	return level_minutes[level - 1] * 60 * Simulation.TICKS_PER_SECOND


## One line per problem; empty when the workshop is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	var words: Dictionary[String, String] = {"working": working, "worked": worked, "works": works}
	for word: String in words:
		if words[word].is_empty():
			problems.append("%s is empty: the game words a batch with it" % word)
	if Content.area(opened_by) == null:
		problems.append("opened_by: unknown area '%s'" % opened_by)
	if inputs.is_empty():
		problems.append("inputs is empty: a batch is made of something")
	for resource: StringName in inputs:
		if Content.resource_def(resource) == null:
			problems.append("inputs: unknown resource '%s'" % resource)
		elif inputs[resource] <= 0:
			problems.append("inputs: %d %s is not above 0" % [inputs[resource], resource])
	if Content.material(output) == null:
		problems.append("output: unknown material '%s'" % output)
	if amount <= 0:
		problems.append("amount %d is not above 0: a batch makes something" % amount)
	_check_levels(problems)
	for i: int in finish_at.size():
		var before: int = finish_at[i - 1] if i > 0 else 0
		if finish_at[i] <= before:
			problems.append("finish_at[%d]: %d is not above %d" % [i, finish_at[i], before])
	return problems


func _check_levels(problems: PackedStringArray) -> void:
	var count: int = level_names.size()
	if count == 0:
		problems.append("level_names is empty: a workshop has a level")
	var lists: Dictionary[String, int] = {
		"level_gold": level_gold.size(),
		"level_holds": level_holds.size(),
		"level_minutes": level_minutes.size(),
	}
	for list: String in lists:
		if lists[list] != count:
			problems.append("%s has %d levels, not %d" % [list, lists[list], count])
	for i: int in count:
		if level_names[i].is_empty():
			problems.append("level_names[%d] is empty" % i)
		if i < level_gold.size() and level_gold[i] < 0:
			problems.append("level_gold[%d]: %d is below 0" % [i, level_gold[i]])
		if i < level_holds.size() and level_holds[i] < 1:
			problems.append("level_holds[%d]: %d is below 1" % [i, level_holds[i]])
		if i < level_minutes.size() and level_minutes[i] < 1:
			problems.append("level_minutes[%d]: %d is below 1" % [i, level_minutes[i]])
