extends ClassTable
## The Shellback's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Shellback",
		"role": ROLE.TANK,
		"max_health": 140,
		"health_per_level": 17,
		"damage": 6,
		"damage_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 5,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
		"artifact_name": "Shellback's Old Shell",
		"artifact_picture": &"shellbacks_old_shell",
		"artifact_chance": 0.0,
		"recruit_gold": 500,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"mossy_hollow",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"spiral": [&"every", 3.6], &"back_light": [&"every", 4.1], &"drip": [&"rate", 0.55]}
