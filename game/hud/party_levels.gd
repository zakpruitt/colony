class_name PartyLevels
extends RefCounted
## What the party's strength is judged by: its lowest hero level, one rule read by the depth
## ladder's risk, the goals tracker's guardian goal and the defeat note's reason, so the three
## never disagree; and the talent points it has not spent.


## The lowest level of any hero in [param party], living or dead (a fallen hero comes back at its
## level); 1 for a party with no heroes, the level every hero starts at.
static func lowest(party: Party) -> int:
	var found: int = 0
	for hero: Hero in party.heroes:
		if found == 0 or hero.level < found:
			found = hero.level
	return maxi(found, 1)


## The talent points the heroes of [param party] have earned and not spent, together.
static func unspent(party: Party) -> int:
	var points: int = 0
	for hero: Hero in party.heroes:
		points += hero.talent_points()
	return points
