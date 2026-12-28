extends SceneTree
## Every party of one hero for each role ([method Party.of_each_role]) the classes in play make,
## against the guardian of every area, where it first stands ([GuardianFights]); or what each hero
## does in a party. With --pairs only the few of those parties that stand for all
## ([method PartyStand.few_for_all]). With --hero only what tells one hero's worth: the four a new
## game starts with and the same four with it in its role's place, or it and that role's first hero.
## It may be one not in play.
##
## Run: python tools/dev.py parties [--guardian=claypits] [--pairs] [--without]
##      [--heroes --level=N] [--hero=mage] [--camp=0] [--seeds=3]
## which passes the same options here as --name=value, gives each of several processes its
## --shard=I/N of the work, and makes one object or table of what they print: a JSON list of rows
## each, on a line that starts with "[parties] ". Every row holds its place among all the rows
## ("at"), so they can be put in order again.
##
## A row is a party ("classes") against a guardian: who of it fought ("fought"), the lowest level
## they win at and what their fights there came to ([method GuardianFights.lowest_level]). With
## --without four more follow each, with one hero left out of the four. Each says how many parties
## there are without --pairs ("of").
##
## With --heroes a row is a class among the first heroes of the other roles, all at --level, watched
## against the guardian or against three of its area's ordinary monsters ("against") on each seed
## ([method GuardianFights.watch]): what it did ([method CountedBattle.did]), who the other three
## are ("others"), the damage they dealt beside it ("others_beside") and without it
## ("others_without"), and all the damage their foes took ("party_deals"). Without --guardian it is
## the last guardian meant for that level or a lower one.

var _seeds: int = 3
var _uses_camp: bool = true
var _share: int = 0
var _shares: int = 1


func _init() -> void:
	var options: Dictionary[String, String] = _options()
	_seeds = _option(options, "seeds", "3").to_int()
	_uses_camp = _option(options, "camp", "1") != "0"
	var shard: PackedStringArray = _option(options, "shard", "1/1").split("/")
	_share = shard[0].to_int() - 1
	_shares = shard[1].to_int()
	var level: int = _option(options, "level", "0").to_int()
	var problem: String = _problem(options, level)
	if problem != "":
		push_error("parties: " + problem)
		quit(1)
		return
	var rows: Array[Dictionary] = []
	if options.has("heroes"):
		rows = _hero_rows(_watched_classes(options), _guardian_for(options, level), level)
	else:
		rows = _party_rows(options)
	print("[parties] " + JSON.stringify(rows))
	quit(0)


## Why the run cannot be made; empty when it can.
func _problem(options: Dictionary[String, String], level: int) -> String:
	for area: AreaDef in _areas(options):
		if area == null:
			return "unknown area '%s' (--guardian)" % options["guardian"]
		if _uses_camp and not PartyStand.CAMP.has(area.id):
			return "PartyStand.CAMP has no ranks for '%s': take them, or give --camp=0" % area.id
	if options.has("heroes") and (level < 1 or level > Hero.LEVEL_CAP):
		return "no level %d: they go from 1 to %d (--level)" % [level, Hero.LEVEL_CAP]
	if options.has("hero") and Content.hero_class(StringName(options["hero"])) == null:
		return "unknown hero '%s' (--hero)" % options["hero"]
	if Party.of_each_role(_classes(options)).is_empty():
		return "no party can be made: a role has no hero"
	return ""


## The classes the parties are made of: those in play; with --hero, the four a new game starts with
## and that one.
func _classes(options: Dictionary[String, String]) -> Array[StringName]:
	if not options.has("hero"):
		return Content.classes_in_play()
	var classes: Array[StringName] = Party.STARTING_CLASSES.duplicate()
	var hero := StringName(options["hero"])
	if not classes.has(hero):
		classes.append(hero)
	return classes


## The classes watched one by one: those of [method _classes], with --hero only that one and its
## role's first hero.
func _watched_classes(options: Dictionary[String, String]) -> Array[StringName]:
	var classes: Array[StringName] = _classes(options)
	if not options.has("hero"):
		return classes
	var role: HeroClassDef.Role = Content.hero_class(StringName(options["hero"])).role
	return classes.filter(func(id: StringName) -> bool: return Content.hero_class(id).role == role)


## The areas whose guardian is fought: the one asked for (null if there is none of that id), or all.
func _areas(options: Dictionary[String, String]) -> Array[AreaDef]:
	var ids: Array[StringName] = Content.area_ids()
	if options.has("guardian"):
		ids = [StringName(options["guardian"])]
	var areas: Array[AreaDef] = []
	for id: StringName in ids:
		areas.append(Content.area(id))
	return areas


func _fights_in(area: AreaDef) -> GuardianFights:
	var camp: Upgrades = PartyStand.camp_at(area.id) if _uses_camp else Upgrades.new()
	return GuardianFights.new(area, camp, _seeds)


## True if the row at [param place] is this process's to make.
func _is_mine(place: int) -> bool:
	return place % _shares == _share


## What every row says of [param area]'s guardian, for the row at [param place].
func _row_of(area: AreaDef, place: int) -> Dictionary:
	return {
		"at": place,
		"area": area.id,
		"guardian": area.guardian,
		"stage": area.guardian_stage,
		"guardian_level": area.guardian_level,
		"roles": HeroClassDef.Role.keys(),
		"ticks_per_second": Simulation.TICKS_PER_SECOND,
	}


# --- Every party ----------------------------------------------------------------


## Every party, or with --pairs the few that stand for all, against each guardian asked for.
func _party_rows(options: Dictionary[String, String]) -> Array[Dictionary]:
	var classes: Array[StringName] = _classes(options)
	var every: Array[Array] = Party.of_each_role(classes)
	var played: Array[Array] = PartyStand.few_for_all(classes) if options.has("pairs") else every
	var rows: Array[Dictionary] = []
	var place: int = -1
	for area: AreaDef in _areas(options):
		var fights: GuardianFights = _fights_in(area)
		for party: Array[StringName] in played:
			for left_out: int in range(-1, party.size() if options.has("without") else 0):
				place += 1
				if not _is_mine(place):
					continue
				var fighting: Array[StringName] = party.duplicate()
				if left_out >= 0:
					fighting.remove_at(left_out)
				var row: Dictionary = _row_of(area, place)
				row["classes"] = party
				row["of"] = every.size()
				row.merge(fights.lowest_level(fighting))
				rows.append(row)
	return rows


# --- What a hero does -----------------------------------------------------------


## The area whose guardian the heroes are watched against: the one asked for, or the last of those
## meant for a party of [param level] or below, the first if none is.
func _guardian_for(options: Dictionary[String, String], level: int) -> AreaDef:
	var areas: Array[AreaDef] = _areas(options)
	var found: AreaDef = areas[0]
	for area: AreaDef in areas:
		if area.guardian_level <= level:
			found = area
	return found


## What each of [param classes] does against [param area]'s guardian and monsters, by role.
func _hero_rows(classes: Array[StringName], area: AreaDef, level: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var fights: GuardianFights = _fights_in(area)
	var place: int = -1
	for role: int in HeroClassDef.Role.values():
		for class_id: StringName in classes:
			if Content.hero_class(class_id).role != role:
				continue
			for against: String in ["guardian", "monsters"]:
				place += 1
				if _is_mine(place):
					var row: Dictionary = _row_of(area, place)
					row["class"] = class_id
					row["against"] = against
					row.merge(_watched(fights, class_id, level, against == "monsters"))
					rows.append(row)
	return rows


## What [param class_id] does among the first heroes of the other roles, on every seed together.
func _watched(
	fights: GuardianFights, class_id: StringName, level: int, ordinary: bool
) -> Dictionary:
	# The first hero of each role is the one a new game starts with.
	var four: Array[StringName] = Party.of_each_role(Party.STARTING_CLASSES)[0]
	var place: int = HeroClassDef.Role.values().find(Content.hero_class(class_id).role)
	four[place] = class_id
	var three: Array[StringName] = four.duplicate()
	three.remove_at(place)
	var does: Dictionary[String, int] = {
		"fights": _seeds,
		"ticks": _seeds * Combatant.seconds_to_ticks(GuardianFights.WATCHED_SECONDS),
		"deals": 0,
		"heals": 0,
		"shields": 0,
		"takes": 0,
		"others_beside": 0,
		"others_without": 0,
		"party_deals": 0,
	}
	var told: Dictionary = {}
	var fallen: Dictionary[StringName, int] = {}
	var fallen_without: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, _seeds + 1):
		var with_it: CountedBattle = fights.watch(seed_value, four, level, ordinary)
		var without: CountedBattle = fights.watch(seed_value, three, level, ordinary)
		told["classes"] = GuardianFights.classes_in(with_it)
		told["others"] = GuardianFights.classes_in(without)
		told["foes"] = with_it.monsters.map(func(foe: Combatant) -> StringName: return foe.def_id)
		var id: int = with_it.heroes[place].id
		var did: Dictionary[String, int] = with_it.did(id)
		for what: String in did:
			does[what] += did[what]
		for hero: Combatant in with_it.heroes:
			if hero.id != id:
				does["others_beside"] += with_it.dealt.get(hero.id, 0)
		for hero: Combatant in without.heroes:
			does["others_without"] += without.dealt.get(hero.id, 0)
		for foe: Combatant in with_it.monsters:
			does["party_deals"] += with_it.taken.get(foe.id, 0)
		GuardianFights.count_fallen(with_it, fallen)
		GuardianFights.count_fallen(without, fallen_without)
	told["fallen"] = fallen
	told["fallen_without"] = fallen_without
	told.merge(does)
	return told


## The --name=value options after the "--" on the command line.
func _options() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			found[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	return found


func _option(options: Dictionary[String, String], name: String, fallback: String) -> String:
	return options[name] if options.has(name) else fallback
