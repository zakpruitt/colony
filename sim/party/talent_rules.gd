class_name TalentRules
extends RefCounted
## The rules of talent and paragon points that do not need a hero, beside [Hero]. A class that
## lists abilities ([member HeroClassDef.abilities]) earns its points by [AbilityTree]; any other
## by its talent tree's rules below.


## How many talent points a hero of level [param level_number] has earned: one at every
## [constant Hero.TALENT_EVERY]th level, up to [constant Hero.TALENT_POINTS].
static func talent_points_at(level_number: int) -> int:
	return clampi(floori(float(level_number) / Hero.TALENT_EVERY), 0, Hero.TALENT_POINTS)


## How many paragon points a hero of level [param level_number] has earned: one for every level
## after the one that earned the last talent point.
static func paragon_points_at(level_number: int) -> int:
	return maxi(level_number - Hero.TALENT_POINTS * Hero.TALENT_EVERY, 0)


## The talent points a hero of [param class_def] has earned at [param level_number].
static func points_at(class_def: HeroClassDef, level_number: int) -> int:
	if not class_def.abilities.is_empty():
		return AbilityTree.points_at(level_number)
	return talent_points_at(level_number)


## The paragon points a hero of [param class_def] has earned at [param level_number].
static func paragon_at(class_def: HeroClassDef, level_number: int) -> int:
	if not class_def.abilities.is_empty():
		return AbilityTree.paragon_points_at(level_number)
	return paragon_points_at(level_number)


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
