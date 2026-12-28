extends ClassTable
## The Shepherd's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Shepherd",
		"role": ROLE.HEALER,
		"max_health": 72,
		"health_per_level": 10,
		"damage": 4,
		"damage_per_level": 1,
		"heal_power": 18,
		"heal_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 4.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"artifact_name": "Shepherd's Bell",
		"artifact_picture": &"shepherds_bell",
		"artifact_chance": 0.0,
		"recruit_gold": 900,
		"recruit_resource": &"clay",
		"recruit_resource_count": 30,
		"knack": &"claypits",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"tuft": [&"rate", 0.7]}
