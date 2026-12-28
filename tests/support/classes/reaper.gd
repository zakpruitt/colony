extends ClassTable
## The Reaper's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Reaper",
		"role": ROLE.DAMAGE,
		"max_health": 62,
		"health_per_level": 9,
		"damage": 14,
		"damage_per_level": 4,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.15,
		"armor": 1,
		"microskills": [&"lockpicker"],
		"microskill_levels": [2],
		"artifact_name": "Reaper's Hourglass",
		"artifact_picture": &"reapers_hourglass",
		"artifact_chance": 0.0,
		"recruit_gold": 1000,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"mossy_hollow",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"glint": [&"every", 3.1], &"cold_air": [&"rate", 2.1], &"mote": [&"rate", 1.3]}
