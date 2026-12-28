class_name PartyStand
extends RefCounted
## Heroes as the measured player's game (`python tools/dev.py sim --winding --travel --buy-upgrades
## --spend-talents --recruit`) has them at a level: their points spent as [TalentSpender] spends
## them, under the Camp that player holds when a guardian first falls to it. And which few parties
## stand for all ([method few_for_all]).

## That Camp, by area: the ranks that reach a fight (damage and healing, and health), the middle one
## of seeds 1 to 3. To take them again, give that command --stop-beaten=<area> too: they are its
## summary's "upgrades", without those that very fall opens.
const CAMP: Dictionary[StringName, Dictionary] = {
	&"mossy_hollow": {&"sharp_blades": 6, &"stout_armor": 6},
	&"claypits": {&"sharp_blades": 18, &"stout_armor": 17, &"colony_banner": 4},
	&"old_crypt":
	{&"sharp_blades": 21, &"stout_armor": 20, &"colony_banner": 10, &"colony_rampart": 10},
	&"ember_deep":
	{&"sharp_blades": 26, &"stout_armor": 26, &"colony_banner": 20, &"colony_rampart": 20},
}


## The Camp as [constant CAMP] has it for the guardian of [param area_id]; with no rank for an area
## it does not list.
static func camp_at(area_id: StringName) -> Upgrades:
	var camp := Upgrades.new()
	var ranks: Dictionary = CAMP.get(area_id, {})
	for id: StringName in ranks:
		var rank: int = ranks[id]
		camp.set_rank(id, rank)
	return camp


## A hero of [param class_id] at [param level] under [param camp], whole and with no point left.
static func hero(id: int, class_id: StringName, level: int, camp: Upgrades) -> Hero:
	var made := Hero.new(id, Content.hero_class(class_id))
	made.upgrades = camp
	made.level = level
	made.xp = Hero.xp_for_level(level)
	TalentSpender.spend_alone(made)
	made.health = made.max_health()
	return made


## A hero of each of [param classes] ([method hero]), all at [param level], their ids 1, 2, ... in
## the order given.
static func party(classes: Array[StringName], level: int, camp: Upgrades) -> Array[Hero]:
	var heroes: Array[Hero] = []
	for class_id: StringName in classes:
		heroes.append(hero(heroes.size() + 1, class_id, level, camp))
	return heroes


## A few of the parties [param classes] make ([method Party.of_each_role]) that stand for all of
## them: every two heroes of different roles are together in at least one. The first is of each
## role's first hero, one that a new game starts with before any other; each after it is the one in
## which the most pairs meet that have not yet, of equals the first. None while a role has nobody.
##
## No fewer can do it than the two largest roles multiplied. These come to one and a half times as
## many at most: so it was on every cast of up to six heroes a role.
static func few_for_all(classes: Array[StringName]) -> Array[Array]:
	var starting: Array[StringName] = Party.STARTING_CLASSES.filter(classes.has)
	var others: Array[StringName] = classes.filter(
		func(id: StringName) -> bool: return not starting.has(id)
	)
	var every: Array[Array] = Party.of_each_role(starting + others)
	var unmet: Dictionary[Array, bool] = {}
	for four: Array[StringName] in every:
		for pair: Array in _pairs_in(four):
			unmet[pair] = true
	var is_unmet: Callable = func(pair: Array) -> bool: return unmet.has(pair)
	var few: Array[Array] = []
	while not unmet.is_empty():
		var next: Array[StringName] = []
		var most: int = 0
		for four: Array[StringName] in every:
			var meeting: int = _pairs_in(four).filter(is_unmet).size()
			if meeting > most:
				most = meeting
				next = four
		few.append(next)
		for pair: Array in _pairs_in(next):
			unmet.erase(pair)
	return few


## Every two heroes of [param four], the one further to the front first.
static func _pairs_in(four: Array[StringName]) -> Array[Array]:
	var pairs: Array[Array] = []
	for place: int in four.size():
		for behind: int in range(place + 1, four.size()):
			pairs.append([four[place], four[behind]])
	return pairs
