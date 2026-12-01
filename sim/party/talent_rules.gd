class_name TalentRules
extends RefCounted
## The rules of talent and paragon points that do not need a hero, beside [Hero]. A class earns
## its points by [AbilityTree].


## The talent points a hero of [param class_def] has earned at [param level_number].
static func points_at(_class_def: HeroClassDef, level_number: int) -> int:
	return AbilityTree.points_at(level_number)


## The paragon points a hero of [param class_def] has earned at [param level_number].
static func paragon_at(_class_def: HeroClassDef, level_number: int) -> int:
	return AbilityTree.paragon_points_at(level_number)


## True if reaching [param level_number] earns a hero of [param class_def] a talent point.
static func level_pays(class_def: HeroClassDef, level_number: int) -> bool:
	return points_at(class_def, level_number) > points_at(class_def, level_number - 1)


## The [TrainingDef] that names paragon stat [param stat], or null.
static func stat_def(stat: TrainingDef.Stat) -> TrainingDef:
	for training_id: StringName in Content.training_ids():
		var found: TrainingDef = Content.training(training_id)
		if found.stat == stat:
			return found
	return null
