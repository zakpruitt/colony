extends ClassTable
## The Clockmaker's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Clockmaker",
		"role": ROLE.SUPPORT,
		"max_health": 60,
		"health_per_level": 8,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 4.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Clockmaker's Key",
		"artifact_picture": &"clockmakers_key",
		"artifact_chance": 0.0,
		"recruit_gold": 1600,
		"recruit_resource": &"embers",
		"recruit_resource_count": 25,
		"knack": &"ember_deep",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"eyeglass": [&"every", 4.4]}
