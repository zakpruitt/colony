class_name TalentSave
extends RefCounted
## How each hero's talents and paragon points are saved and checked, kept apart from [Simulation]
## as [AreaSave] is.
##
## A saved hero carries "talents" (its [AbilityTree] nodes, in the order taken), "used" (its
## actions, least recently used first: [member Hero.used]) and "paragon" (a dictionary of
## [TrainingDef] id to the points spent in that stat). Unspent points are not saved: they are
## what the hero's level earns less what it spent.


## Writes [param hero]'s talents and paragon points into its saved dictionary [param saved].
static func write(hero: Hero, saved: Dictionary) -> void:
	var talents: Array = []
	for node: StringName in hero.talents():
		talents.append(String(node))
	var paragon: Dictionary = {}
	for training_id: StringName in Content.training_ids():
		var stat: TrainingDef.Stat = Content.training(training_id).stat
		paragon[String(training_id)] = hero.paragon.rank(stat)
	saved["talents"] = talents
	saved["used"] = Array(hero.used.map(func(id: StringName) -> String: return String(id)))
	saved["paragon"] = paragon


## Gives [param hero] the talents and paragon points of its saved dictionary [param saved],
## which [method check] has passed; paragon points that number more than [param hero]'s level
## earns are all left unspent.
static func read(hero: Hero, saved: Dictionary) -> void:
	var taken: Array[StringName] = []
	for node: Variant in saved["talents"] as Array:
		taken.append(StringName(node as String))
	hero.set_talents(taken)
	var order: Array[StringName] = []
	for id: Variant in saved["used"] as Array:
		order.append(StringName(id as String))
	hero.used.assign(order)
	var paragon: Dictionary = saved["paragon"]
	var spent: int = 0
	for key: Variant in paragon:
		spent += SaveChecks.whole(paragon[key])
	# Spent at a level past the cap, more than the cap earns: every point is given back unspent.
	if spent > TalentRules.paragon_at(hero.def(), hero.level):
		return
	for key: Variant in paragon:
		var stat: TrainingDef.Stat = Content.training(StringName(key as String)).stat
		hero.paragon.set_rank(stat, SaveChecks.whole(paragon[key]))


## Adds a problem, naming the field after [param where], for each thing wrong with the talents
## and paragon points of one saved hero [param saved] of class [param class_def] (null if the
## class is unknown) and level [param level] (0 if unreadable).
static func check(
	problems: PackedStringArray,
	saved: Dictionary,
	class_def: HeroClassDef,
	level: int,
	where: String
) -> void:
	if saved.has("paths"):
		problems.append("%s.paths: a field no save of this version has" % where)
	_check_talents(problems, saved.get("talents"), class_def, level, where + ".talents")
	var usable: Variant = saved.get("talents")
	if class_def != null and not class_def.abilities.is_empty() and usable is Array:
		usable = (usable as Array) + [String(class_def.abilities[0])]
	_check_used(problems, saved.get("used"), usable, where + ".used")
	_check_paragon(problems, saved.get("paragon"), class_def, level, where + ".paragon")


static func _check_talents(
	problems: PackedStringArray, value: Variant, class_def: HeroClassDef, level: int, where: String
) -> void:
	if not (value is Array):
		problems.append("%s: missing or not a list of nodes" % where)
		return
	var taken: Array[StringName] = []
	for i: int in (value as Array).size():
		var node: Variant = (value as Array)[i]
		if typeof(node) != TYPE_STRING:
			problems.append("%s[%d]: not a node id" % [where, i])
			return
		taken.append(StringName(node as String))
	if class_def == null:
		return
	var order: String = _ability_problem(class_def, taken)
	var earned: int = TalentRules.points_at(class_def, level)
	if not order.is_empty():
		problems.append(where + order)
	elif level > 0 and taken.size() > earned:
		problems.append(
			(
				"%s: %d nodes taken, but level %d earns %d talent points"
				% [where, taken.size(), level, earned]
			)
		)


## What is wrong with [param taken] as the [AbilityTree] nodes of a hero of [param class_def], taken
## in that order, after "[index]: "; empty if nothing. Each must be a node of the class, taken once,
## and an augment only after its ability (unless the first) and after the augment it needs.
static func _ability_problem(class_def: HeroClassDef, taken: Array[StringName]) -> String:
	var all: Array[StringName] = AbilityTree.nodes(class_def)
	var so_far: Array[StringName] = []
	for i: int in taken.size():
		var node: StringName = taken[i]
		if not all.has(node):
			return "[%d]: '%s' is not a node of the %s class" % [i, node, class_def.id]
		if so_far.has(node):
			return "[%d]: '%s' is taken twice" % [i, node]
		var text: String = String(node)
		var dot: int = text.find(".")
		if dot >= 0:
			var ability_id: StringName = StringName(text.left(dot))
			if class_def.abilities.find(ability_id) > 0 and not so_far.has(ability_id):
				return "[%d]: '%s' is an augment of %s, which is not held" % [i, node, ability_id]
			var augment: AugmentDef = Content.ability(ability_id).augment(
				StringName(text.substr(dot + 1))
			)
			var needed: StringName = StringName("%s.%s" % [ability_id, augment.needs])
			if augment.needs != &"" and not so_far.has(needed):
				return "[%d]: '%s' needs %s, which is not held" % [i, node, needed]
		so_far.append(node)
	return ""


static func _check_used(
	problems: PackedStringArray, value: Variant, talents: Variant, where: String
) -> void:
	if not (value is Array):
		problems.append("%s: missing or not a list of ability ids" % where)
		return
	var nodes: Array = talents if talents is Array else []
	var seen: Dictionary[String, bool] = {}
	for i: int in (value as Array).size():
		var id: Variant = (value as Array)[i]
		if typeof(id) != TYPE_STRING or not nodes.has(id):
			problems.append("%s[%d]: not one of the hero's nodes" % [where, i])
		elif seen.has(id as String):
			problems.append("%s[%d]: '%s' is in it twice" % [where, i, id])
		else:
			seen[id as String] = true


## A hero may have spent what [method TalentRules.paragon_at] gives at its level.
static func _check_paragon(
	problems: PackedStringArray, value: Variant, class_def: HeroClassDef, level: int, where: String
) -> void:
	if not (value is Dictionary):
		problems.append("%s: missing or not a dictionary of points" % where)
		return
	var points: Dictionary = value
	var spent: int = 0
	for key: Variant in points:
		if typeof(key) != TYPE_STRING:
			problems.append("%s: key %s is not a stat" % [where, str(key)])
			continue
		var field: String = "%s.%s" % [where, key]
		if Content.training(StringName(key as String)) == null:
			problems.append("%s: unknown stat '%s'" % [field, key])
			continue
		if not SaveChecks.is_whole(points[key]):
			problems.append("%s: points missing or not a whole number" % field)
		elif SaveChecks.whole(points[key]) < 0:
			problems.append("%s: points %d are below 0" % [field, SaveChecks.whole(points[key])])
		else:
			spent += SaveChecks.whole(points[key])
	var most: int = TalentRules.paragon_at(class_def, level)
	if level > 0 and spent > most:
		problems.append(
			(
				"%s: %d points spent, but level %d earns %d paragon points"
				% [where, spent, level, most]
			)
		)
