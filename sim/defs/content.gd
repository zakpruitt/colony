class_name Content
extends RefCounted
## Loads and caches the definitions under res://data.
##
## Each kind of content is a row of [constant KINDS]: its folder, its definition class (a
## [ContentDef], found by its [method ContentDef.key]) and how its ids are listed. The folders
## are read once, on the first request, and each kind's id list is built then and never changes:
## callers get the same read-only array every time, and copy it to change it.

## How a kind's ids are listed: by id; by the definitions' [code]order[/code], then id; or by the
## order of the first area that gives each (resources), then id.
enum Order { BY_ID, BY_ORDER, BY_AREA }
## The kinds, each the index of its row in [constant KINDS].
enum Kind {
	HEROES,
	MONSTERS,
	UPGRADES,
	TRAINING,
	MICROSKILLS,
	QUESTS,
	AREAS,
	ABILITIES,
	MONSTER_ABILITIES,
	RESOURCES,
	GATES,
	COSMETICS,
	PETS,
	TRIPS,
	WORKSHOPS,
	MATERIALS,
	GREAT_WORKS,
	FINDS,
	TALES,
	DRAUGHTS,
	REQUESTS,
	CAMP_TALK,
	TRADES,
}

const DATA_DIR: String = "res://data"
## The one class of heroes' and monsters' abilities.
const ABILITY_DEF: Script = preload("res://sim/defs/ability_def.gd")

## One row a kind, in [enum Kind] order. A definition is found by its [method ContentDef.key]; a
## second definition with a key already taken is refused, one taken in the earlier kind
## [code]apart_from[/code] names too.
## Areas come before resources, whose order they decide.
const KINDS: Array[Dictionary] = [
	{"folder": "heroes", "def": preload("res://sim/defs/hero_class_def.gd"), "order": Order.BY_ID},
	{"folder": "monsters", "def": preload("res://sim/defs/monster_def.gd"), "order": Order.BY_ID},
	{
		"folder": "upgrades",
		"def": preload("res://sim/defs/upgrade_def.gd"),
		"order": Order.BY_ORDER
	},
	{
		"folder": "training",
		"def": preload("res://sim/defs/training_def.gd"),
		"order": Order.BY_ORDER
	},
	{
		"folder": "microskills",
		"def": preload("res://sim/defs/microskill_def.gd"),
		"order": Order.BY_ID
	},
	{"folder": "quests", "def": preload("res://sim/defs/quest_def.gd"), "order": Order.BY_ID},
	{"folder": "areas", "def": preload("res://sim/defs/area_def.gd"), "order": Order.BY_ORDER},
	{"folder": "abilities", "def": ABILITY_DEF, "order": Order.BY_ID},
	{
		"folder": "monster_abilities",
		"def": ABILITY_DEF,
		"order": Order.BY_ID,
		"apart_from": Kind.ABILITIES
	},
	{
		"folder": "resources",
		"def": preload("res://sim/defs/resource_def.gd"),
		"order": Order.BY_AREA
	},
	{"folder": "gates", "def": preload("res://sim/defs/gate_def.gd"), "order": Order.BY_ID},
	{
		"folder": "cosmetics",
		"def": preload("res://sim/defs/cosmetic_def.gd"),
		"order": Order.BY_ORDER
	},
	{"folder": "pets", "def": preload("res://sim/defs/pet_def.gd"), "order": Order.BY_ORDER},
	{"folder": "trips", "def": preload("res://sim/defs/trip_def.gd"), "order": Order.BY_ORDER},
	{"folder": "workshops", "def": preload("res://sim/defs/workshop_def.gd"), "order": Order.BY_ID},
	{"folder": "materials", "def": preload("res://sim/defs/material_def.gd"), "order": Order.BY_ID},
	{
		"folder": "great_works",
		"def": preload("res://sim/defs/great_work_def.gd"),
		"order": Order.BY_ID
	},
	{"folder": "finds", "def": preload("res://sim/defs/find_def.gd"), "order": Order.BY_ORDER},
	{"folder": "tales", "def": preload("res://sim/defs/tale_def.gd"), "order": Order.BY_ID},
	{
		"folder": "draughts",
		"def": preload("res://sim/defs/draught_def.gd"),
		"order": Order.BY_ORDER
	},
	{"folder": "requests", "def": preload("res://sim/defs/request_def.gd"), "order": Order.BY_ID},
	{
		"folder": "camp_talk",
		"def": preload("res://sim/defs/camp_talk_def.gd"),
		"order": Order.BY_ID
	},
	{"folder": "trades", "def": preload("res://sim/defs/trade_def.gd"), "order": Order.BY_ID},
]

## Per kind, its definitions by key.
static var _defs: Array[Dictionary] = []
## Per kind, its keys in list order: a read-only Array[StringName].
static var _ids: Array[Array] = []
static var _loaded: bool = false


## The hero class with this id, or null if there is none.
static func hero_class(id: StringName) -> HeroClassDef:
	return _find(Kind.HEROES, id)


## The monster with this id, or null if there is none.
static func monster(id: StringName) -> MonsterDef:
	return _find(Kind.MONSTERS, id)


## Every hero class id, sorted.
static func hero_class_ids() -> Array[StringName]:
	return _ids_of(Kind.HEROES)


## The ids of the classes the game may hand out ([method HeroClassDef.in_play]), in the order of
## [method hero_class_ids].
static func classes_in_play() -> Array[StringName]:
	return hero_class_ids().filter(func(id: StringName) -> bool: return hero_class(id).in_play())


## Every monster id, sorted.
static func monster_ids() -> Array[StringName]:
	return _ids_of(Kind.MONSTERS)


## The camp upgrade with this id, or null if there is none.
static func upgrade(id: StringName) -> UpgradeDef:
	return _find(Kind.UPGRADES, id)


## Every camp upgrade id, in shop order (by [member UpgradeDef.order], then id).
static func upgrade_ids() -> Array[StringName]:
	return _ids_of(Kind.UPGRADES)


## The paragon stat with this id, or null if there is none.
static func training(id: StringName) -> TrainingDef:
	return _find(Kind.TRAINING, id)


## Every training id, in sheet order (by [member TrainingDef.order], then id).
static func training_ids() -> Array[StringName]:
	return _ids_of(Kind.TRAINING)


## The microskill with this id, or null if there is none.
static func microskill(id: StringName) -> MicroskillDef:
	return _find(Kind.MICROSKILLS, id)


## Every microskill id, sorted.
static func microskill_ids() -> Array[StringName]:
	return _ids_of(Kind.MICROSKILLS)


## The quest with this id, or null if there is none.
static func quest(id: StringName) -> QuestDef:
	return _find(Kind.QUESTS, id)


## Every quest id, sorted.
static func quest_ids() -> Array[StringName]:
	return _ids_of(Kind.QUESTS)


## The area with this id, or null if there is none.
static func area(id: StringName) -> AreaDef:
	return _find(Kind.AREAS, id)


## Every area id, by [member AreaDef.order], then id.
static func area_ids() -> Array[StringName]:
	return _ids_of(Kind.AREAS)


## The ability with this id, a hero's or a monster's, or null if there is none.
static func ability(id: StringName) -> AbilityDef:
	var heros: AbilityDef = _find(Kind.ABILITIES, id)
	return heros if heros != null else _find(Kind.MONSTER_ABILITIES, id)


## Every hero ability's id, sorted.
static func ability_ids() -> Array[StringName]:
	return _ids_of(Kind.ABILITIES)


## Every monster ability's id, sorted.
static func monster_ability_ids() -> Array[StringName]:
	return _ids_of(Kind.MONSTER_ABILITIES)


## The resource with this id, or null if there is none.
static func resource_def(id: StringName) -> ResourceDef:
	return _find(Kind.RESOURCES, id)


## Every resource id, in the order of the areas that give them, then by id.
static func resource_ids() -> Array[StringName]:
	return _ids_of(Kind.RESOURCES)


## The gate with this id, or null if there is none.
static func gate(id: StringName) -> GateDef:
	return _find(Kind.GATES, id)


## Every gate id, sorted.
static func gate_ids() -> Array[StringName]:
	return _ids_of(Kind.GATES)


## The cosmetic with this id, or null if there is none.
static func cosmetic(id: StringName) -> CosmeticDef:
	return _find(Kind.COSMETICS, id)


## Every cosmetic id, in wardrobe order (by [member CosmeticDef.order], then id).
static func cosmetic_ids() -> Array[StringName]:
	return _ids_of(Kind.COSMETICS)


## The pet with this id, or null if there is none.
static func pet(id: StringName) -> PetDef:
	return _find(Kind.PETS, id)


## Every pet id, by [member PetDef.order], then id.
static func pet_ids() -> Array[StringName]:
	return _ids_of(Kind.PETS)


## The gathering trip with this id, or null if there is none.
static func trip(id: StringName) -> TripDef:
	return _find(Kind.TRIPS, id)


## Every trip id, by [member TripDef.order], then id.
static func trip_ids() -> Array[StringName]:
	return _ids_of(Kind.TRIPS)


## The workshop with this id, or null if there is none.
static func workshop(id: StringName) -> WorkshopDef:
	return _find(Kind.WORKSHOPS, id)


## Every workshop id, sorted.
static func workshop_ids() -> Array[StringName]:
	return _ids_of(Kind.WORKSHOPS)


## The material with this id, or null if there is none. A material is not a resource: it is not
## among [method resource_ids].
static func material(id: StringName) -> MaterialDef:
	return _find(Kind.MATERIALS, id)


## Every material id, sorted.
static func material_ids() -> Array[StringName]:
	return _ids_of(Kind.MATERIALS)


## The great work with this id, or null if there is none.
static func great_work(id: StringName) -> GreatWorkDef:
	return _find(Kind.GREAT_WORKS, id)


## Every great work id, sorted.
static func great_work_ids() -> Array[StringName]:
	return _ids_of(Kind.GREAT_WORKS)


## The find with this id, or null if there is none.
static func find(id: StringName) -> FindDef:
	return _find(Kind.FINDS, id)


## Every find id, by [member FindDef.order], then id.
static func find_ids() -> Array[StringName]:
	return _ids_of(Kind.FINDS)


## The tale with this id, or null if there is none.
static func tale(id: StringName) -> TaleDef:
	return _find(Kind.TALES, id)


## Every tale id, sorted.
static func tale_ids() -> Array[StringName]:
	return _ids_of(Kind.TALES)


## The draught with this id, or null if there is none.
static func draught(id: StringName) -> DraughtDef:
	return _find(Kind.DRAUGHTS, id)


## Every draught id, by [member DraughtDef.order], then id.
static func draught_ids() -> Array[StringName]:
	return _ids_of(Kind.DRAUGHTS)


## The notice board's request with this id, or null if there is none.
static func request(id: StringName) -> RequestDef:
	return _find(Kind.REQUESTS, id)


## Every request id, sorted.
static func request_ids() -> Array[StringName]:
	return _ids_of(Kind.REQUESTS)


## The trader's trade with this id, or null if there is none.
static func trade(id: StringName) -> TradeDef:
	return _find(Kind.TRADES, id)


## Every trade id, sorted.
static func trade_ids() -> Array[StringName]:
	return _ids_of(Kind.TRADES)


## The camp's line with this id, or null if there is none.
static func camp_talk(id: StringName) -> CampTalkDef:
	return _find(Kind.CAMP_TALK, id)


## Every id of the camp's lines, sorted.
static func camp_talk_ids() -> Array[StringName]:
	return _ids_of(Kind.CAMP_TALK)


## The first area, in area order, that gives resource [param id]; &"" when none does.
static func area_of_resource(id: StringName) -> StringName:
	for area_id: StringName in area_ids():
		if area(area_id).resource == id:
			return area_id
	return &""


## The definition of [param kind] found by [param key], or null. Asked thousands of times a
## second, so it does no more than look up.
static func _find(kind: Kind, key: StringName) -> Variant:
	if not _loaded:
		_load()
	return _defs[kind].get(key)


static func _ids_of(kind: Kind) -> Array[StringName]:
	if not _loaded:
		_load()
	return _ids[kind]


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for kind: int in KINDS.size():
		var row: Dictionary = KINDS[kind]
		var found: Dictionary = {}
		_defs.append(found)
		var def_class: Script = row["def"]
		for resource: Resource in _resources_in(DATA_DIR.path_join(row["folder"] as String)):
			if not is_instance_of(resource, def_class):
				push_error("Content: %s is not %s" % [resource.resource_path, _named(def_class)])
				continue
			var key: StringName = (resource as ContentDef).key()
			var known: Resource = found.get(key, null)
			if known == null and row.has("apart_from"):
				known = _defs[row["apart_from"]].get(key, null)
			if known != null:
				push_error(
					(
						"Content: %s is a second %s for %s, after %s"
						% [
							resource.resource_path,
							def_class.get_global_name(),
							key,
							known.resource_path
						]
					)
				)
				continue
			found[key] = resource
		var ids: Array[StringName] = _listed(found, row["order"] as Order)
		ids.make_read_only()
		_ids.append(ids)


## The keys of [param found] by [param order], then by id.
static func _listed(found: Dictionary, order: Order) -> Array[StringName]:
	var rank: Dictionary[StringName, int] = {}
	for key: StringName in found:
		match order:
			Order.BY_ORDER:
				rank[key] = (found[key] as Resource).get(&"order")
			Order.BY_AREA:
				rank[key] = _area_order_of(key)
			_:
				rank[key] = 0
	var ids: Array[StringName] = []
	ids.assign(found.keys())
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			if rank[a] != rank[b]:
				return rank[a] < rank[b]
			return String(a) < String(b)
	)
	return ids


## The order of the first area giving resource [param id]; a large number when none does.
static func _area_order_of(id: StringName) -> int:
	var best: int = 1 << 30
	for area_def: AreaDef in _defs[Kind.AREAS].values():
		if area_def.resource == id:
			best = mini(best, area_def.order)
	return best


## The class name with its article: "a MonsterDef", "an AreaDef".
static func _named(def_class: Script) -> String:
	var class_text: String = def_class.get_global_name()
	return ("an " if "AEIOU".contains(class_text.left(1)) else "a ") + class_text


static func _resources_in(dir: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for file: String in ResourceLoader.list_directory(dir):
		if file.get_extension() != "tres":
			continue
		var resource: Resource = load(dir.path_join(file))
		if resource != null:
			found.append(resource)
	return found
