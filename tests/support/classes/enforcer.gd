extends ClassTable
## The Enforcer's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Enforcer",
		"role": ROLE.DAMAGE,
		"max_health": 70,
		"health_per_level": 9,
		"damage": 13,
		"damage_per_level": 3,
		"attack_interval": 1.2,
		"windup": 0.3,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.15,
		"armor": 2,
		"microskills": [&"lockpicker"],
		"microskill_levels": [2],
		"artifact_name": "Enforcer's Puck",
		"artifact_picture": &"enforcers_puck",
		"artifact_chance": 0.0,
		"recruit_gold": 600,
		"recruit_resource": &"clay",
		"recruit_resource_count": 30,
		"knack": &"claypits",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"chip": [&"rate", 5.0], &"breath": [&"rate", 5.0 / 4.1]}
