extends ClassTable
## The Lamplighter's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Lamplighter",
		"role": ROLE.SUPPORT,
		"max_health": 60,
		"health_per_level": 8,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Lamplighter's Matchbox",
		"artifact_picture": &"lamplighters_matchbox",
		"artifact_chance": 0.0,
		"recruit_gold": 800,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"old_crypt",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"mote": [&"rate", 2.0]}
