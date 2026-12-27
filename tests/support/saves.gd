class_name Saves
extends RefCounted
## Saves as data, for a test of what loading one gives.


## A save written by hand: a hero for each role, stage 3 the last held, and every field a save must
## hold, each at what a game that never used it holds.
static func by_hand() -> Dictionary:
	return {
		"version": Simulation.SAVE_VERSION,
		"seed": 99,
		"tick": 5000,
		"gold": 321,
		"heroes":
		[
			{"class": "knight", "level": 4, "xp": 300, "talents": [], "used": [], "paragon": {}},
			{"class": "rogue", "level": 3, "xp": 150, "talents": [], "used": [], "paragon": {}},
			{"class": "bard", "level": 2, "xp": 60, "talents": [], "used": [], "paragon": {}},
			{"class": "cleric", "level": 1, "xp": 10, "talents": [], "used": [], "paragon": {}},
		],
		"last_stable_depth": 3,
		"deepest_depth": 4,
		"target_depth": 4,
		"auto_push": false,
		"upgrades": {},
		"auto_buy": false,
		"pace": "steady",
		"guardian_order": "challenge",
		"side_paths": "explore",
		"area": "mossy_hollow",
		"areas": {},
		"open_areas": ["mossy_hollow"],
		"resources": {},
		"guardians_beaten": [],
		"bench": [],
		"artifacts": [],
	}
