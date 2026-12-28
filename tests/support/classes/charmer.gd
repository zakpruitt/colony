extends ClassTable
## The Charmer's numbers: no abilities yet, and no cache holds its artifact.


func fields() -> Dictionary:
	return {
		"display_name": "Charmer",
		"role": ROLE.TANK,
		"max_health": 135,
		"health_per_level": 16,
		"damage": 6,
		"damage_per_level": 1,
		"attack_interval": 1.1,
		"windup": 0.4,
		"attack_range": 3.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"armor": 3,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
		"artifact_name": "Charmer's Flute",
		"artifact_picture": &"charmers_flute",
		"artifact_chance": 0.0,
		"recruit_gold": 1400,
		"recruit_resource": &"embers",
		"recruit_resource_count": 25,
		"knack": &"ember_deep",
	}


## Its scarf is alive, and no cloth.
func has_ribbon() -> bool:
	return false


## Its snake is never still.
func has_extras() -> bool:
	return false


## They are still to come.
func has_outfits() -> bool:
	return false
