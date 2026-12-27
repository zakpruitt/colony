extends SceneTree
## Every party of one hero for each role ([method Party.of_each_role]) against the guardian of every
## area, where it first stands ([GuardianFights]); or what each hero does in a party.
##
## Run: python tools/dev.py parties [--guardian=claypits] [--without] [--heroes --level=N]
##      [--camp=0] [--seeds=3]
## which passes the same options here as --name=value, gives each of several processes its
## --shard=I/N of the work, and makes one object or table of what they print: a JSON list of rows
## each, on a line that starts with "[parties] ". Every row holds its place among all the rows
## ("at"), so they can be put in order again.
##
## A row is a party against a guardian: the lowest level it wins at and what its fights there came
## to ([method GuardianFights.lowest_level]). With --without four more follow each, one hero left
## out of the four ("left_out", its place in "classes"; -1 for nobody).
##
## With --heroes a row is a class among the first heroes of the other roles, all at --level, against
## the guardian or against three of its area's ordinary monsters ("against"), none of whom falls,
## for a minute of play a seed: the damage it dealt, the health it gave back, the damage its shields
## absorbed and the damage it took, the damage the other three dealt beside it ("others") and
## without it ("others_without"), and all the damage their foes took ("party_deals"). Without
## --guardian it is the last guardian meant for that level or a lower one.

## How long a fight of --heroes is watched, in seconds of play.
const WATCHED_SECONDS: float = 60.0
const ORDINARY_MONSTERS: int = 3
## The health of a foe that does not fall.
const NEVER_FALLS: int = 1_000_000_000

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
		rows = _hero_rows(_guardian_for(options, level), level)
	else:
		rows = _party_rows(_areas(options), options.has("without"))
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
	if Party.of_each_role(Content.hero_class_ids()).is_empty():
		return "no party can be made: a role has no hero"
	return ""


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
	return GuardianFights.new(area, _camp_at(area), _seeds)


func _camp_at(area: AreaDef) -> Upgrades:
	return PartyStand.camp_at(area.id) if _uses_camp else Upgrades.new()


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
	}


# --- Every party ----------------------------------------------------------------


func _party_rows(areas: Array[AreaDef], without: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var place: int = -1
	for area: AreaDef in areas:
		var fights: GuardianFights = _fights_in(area)
		for classes: Array[StringName] in Party.of_each_role(Content.hero_class_ids()):
			for left_out: int in range(-1, classes.size() if without else 0):
				place += 1
				if not _is_mine(place):
					continue
				var fighting: Array[StringName] = classes.duplicate()
				if left_out >= 0:
					fighting.remove_at(left_out)
				var row: Dictionary = _row_of(area, place)
				row["classes"] = classes
				row["left_out"] = left_out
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


func _hero_rows(area: AreaDef, level: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var fights: GuardianFights = _fights_in(area)
	var place: int = -1
	for role: int in HeroClassDef.Role.values():
		for class_id: StringName in Content.hero_class_ids():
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
		"ticks": 0,
		"deals": 0,
		"heals": 0,
		"shields": 0,
		"takes": 0,
		"others": 0,
		"party_deals": 0,
		"others_without": 0,
	}
	var foes: Array[StringName] = []
	var fallen: Dictionary[StringName, int] = {}
	var fallen_without: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, _seeds + 1):
		var with_it: CountedBattle = _watch(fights, four, level, ordinary, seed_value)
		var without: CountedBattle = _watch(fights, three, level, ordinary, seed_value)
		var id: int = with_it.heroes[place].id
		does["ticks"] += Combatant.seconds_to_ticks(WATCHED_SECONDS)
		does["deals"] += with_it.dealt.get(id, 0)
		does["heals"] += with_it.healed.get(id, 0)
		does["shields"] += with_it.absorbed.get(id, 0)
		does["takes"] += with_it.taken.get(id, 0)
		for hero: Combatant in with_it.heroes:
			if hero.id != id:
				does["others"] += with_it.dealt.get(hero.id, 0)
		for hero: Combatant in without.heroes:
			does["others_without"] += without.dealt.get(hero.id, 0)
		foes.clear()
		for foe: Combatant in with_it.monsters:
			foes.append(foe.def_id)
			does["party_deals"] += with_it.taken.get(foe.id, 0)
		GuardianFights.count_fallen(with_it, fallen)
		GuardianFights.count_fallen(without, fallen_without)
	var told: Dictionary = {
		"classes": four, "foes": foes, "fallen": fallen, "fallen_without": fallen_without
	}
	told.merge(does)
	return told


## A fight of [param classes] watched for its time, against foes who do not fall.
func _watch(
	fights: GuardianFights, classes: Array[StringName], level: int, ordinary: bool, seed_value: int
) -> CountedBattle:
	var heroes: Array[Hero] = PartyStand.party(classes, level, _camp_at(fights.area))
	var foes: Array[Combatant] = []
	if ordinary:
		foes = _ordinary_monsters(fights.area)
	var battle: CountedBattle = fights.begin(seed_value, heroes, foes)
	for foe: Combatant in battle.monsters:
		foe.max_health = NEVER_FALLS
		foe.health = NEVER_FALLS
	GuardianFights.play(battle, WATCHED_SECONDS)
	return battle


## Three of [param area]'s ordinary monsters as the guardian's stage has them, one of each kind that
## has appeared by then, the first kinds again if there are fewer.
func _ordinary_monsters(area: AreaDef) -> Array[Combatant]:
	var kinds: Array[StringName] = []
	for i: int in area.monsters.size():
		if area.monster_stages[i] <= area.guardian_stage:
			kinds.append(area.monsters[i])
	var monsters: Array[Combatant] = []
	for i: int in ORDINARY_MONSTERS:
		var def: MonsterDef = Content.monster(kinds[i % kinds.size()])
		var level: int = area.level_at(area.guardian_stage)
		monsters.append(Combatant.from_monster(def, level, Expedition.FIRST_MONSTER_ID + i))
	return monsters


## The --name=value options after the "--" on the command line.
func _options() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			found[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	return found


func _option(options: Dictionary[String, String], name: String, fallback: String) -> String:
	return options[name] if options.has(name) else fallback
