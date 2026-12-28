extends ClassTable
## The Druid's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Druid",
		"role": ROLE.HEALER,
		"max_health": 75,
		"health_per_level": 10,
		"damage": 4,
		"damage_per_level": 1,
		"heal_power": 18,
		"heal_per_level": 1,
		"strikes_mend": true,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 2,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"artifact_name": "Druid's Acorn",
		"artifact_picture": &"druids_acorn",
		"artifact_chance": 0.0,
		"recruit_gold": 700,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"old_crypt",
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"antler": [&"kept", 6.0], &"leaf": [&"rate", 0.9]}
