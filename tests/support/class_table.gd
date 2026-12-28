class_name ClassTable
extends RefCounted
## A hero class as the tests hold it, to check the game against: its own fields, its four abilities
## and their augments, and what a test over every class has to know of this one. A class's table is
## a script named for its id under [constant FOLDER], extending this; test_380_every_class asks each
## class in [code]data/heroes/[/code] for its own. A field a table leaves out is what a new resource
## of its kind has.

const FOLDER: String = "res://tests/support/classes"
const L := AbilityEffect.Lands
const S := AbilityEffect.Status
const AIM := AbilityDef.Aim
const ROLE := HeroClassDef.Role
## The two values of a row's reach: at any distance, and a melee ability's, in tiles.
const ANYWHERE: float = 0.0
const MELEE: float = 1.5
## Words, and what [method problems] checks as rows of their own.
const NOT_FIELDS: Array[String] = [
	"id", "display_name", "description", "abilities", "effects", "augments", "adds"
]


## The table of [param class_id]; null when it has none.
static func of(class_id: StringName) -> ClassTable:
	var path: String = "%s/%s.gd" % [FOLDER, class_id]
	return (load(path) as GDScript).new() if ResourceLoader.exists(path) else null


## The finished classes with outfits to buy: all but those whose tables say they have none.
static func dressed() -> Array[StringName]:
	return Content.hero_class_ids().filter(
		func(id: StringName) -> bool:
			var table: ClassTable = of(id)
			return table != null and Content.hero_class(id).is_finished() and table.has_outfits()
	)


# --- What a table gives ---------------------------------------------------------


## The class's own fields, by name.
func fields() -> Dictionary:
	return {}


## A row an ability, in the class's order: its aim, reach ([constant ANYWHERE], for one on its
## user too), cooldown, wind-up, move and effects; then, for one that waits for something, its
## condition's fields by name.
func abilities() -> Dictionary[StringName, Array]:
	return {}


## Each ability's augments in order: the id, the augment it needs, the tiles it widens by and the
## effects it adds; then, for one that changes the ability's own effects, the fields that say how by
## name ([code]{"strengthens": 0.5}[/code], [code]{"crits": true}[/code]).
func augments() -> Dictionary[StringName, Array]:
	return {}


## Its two colourways and their names, the cheaper first.
func colourways() -> Dictionary[StringName, String]:
	return {}


## The small things that show about it as it stands ([HeroSparks]), by kind: [&"kept", how many
## show at once], [&"every", seconds between starts] or [&"rate", pieces started a second].
func extras() -> Dictionary[StringName, Array]:
	return {}


## The colours its abilities' looks mix from the tone they are painted in, besides that tone's own
## three: none for most.
func mixed_colours(_tone: DeepglowTone) -> Array[Color]:
	return []


# What a finished class goes without its table says here: left unsaid, the tests ask for it.


## Whether it trails a ribbon of cloth ([HeroCloth]).
func has_ribbon() -> bool:
	return true


## Whether small things show about it as it stands: those of [method extras].
func has_extras() -> bool:
	return true


## Whether there are outfits of its own to buy: those of [method colourways], and a skin for its
## first ability.
func has_outfits() -> bool:
	return true


# --- What follows from it --------------------------------------------------------


## The value of [param named] among [method fields], or, unsaid, a new definition's.
func value_of(named: String) -> Variant:
	return fields().get(named, HeroClassDef.new().get(named))


## The class's natural skill and the level its heroes learn one at.
func natural() -> Array:
	return [(value_of("microskills") as Array)[0], (value_of("microskill_levels") as Array)[0]]


## What a hero of it heals by at [param level].
func healing_at(level: int) -> int:
	return (value_of("heal_power") as int) + (value_of("heal_per_level") as int) * (level - 1)


# --- The rows of an effect -------------------------------------------------------


## Damage of [param multiplier] times the user's.
static func _damage(
	lands: AbilityEffect.Lands,
	multiplier: float,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	return {
		"lands": lands,
		"multiplier": multiplier,
		"radius": radius,
		"delay": delay,
		"repeats": repeats,
		"every": every
	}


## As [method _damage], in points of the user's healing power.
static func _holy(
	lands: AbilityEffect.Lands,
	multiplier: float,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage(lands, multiplier, radius, delay, repeats, every)
	row["damage_from"] = AbilityEffect.Scale.FIGHTER_HEALING
	return row


## As [method _damage], in points of the damage the user has kept.
static func _kept_damage(
	lands: AbilityEffect.Lands,
	multiplier: float,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage(lands, multiplier, radius, delay, repeats, every)
	row["damage_from"] = AbilityEffect.Scale.KEPT
	return row


## The blow of [param row], any of the above, always critical.
static func _critical(row: Dictionary) -> Dictionary:
	return row.merged({"critical": true})


## The last blow of each ally it lands on, again, [param multiplier] times as hard.
static func _repeat(
	lands: AbilityEffect.Lands,
	multiplier: float = 1.0,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage(lands, multiplier, radius, delay, repeats, every)
	row["does"] = AbilityEffect.Does.REPEAT
	return row


## As [method _repeat], the hardest blow of the fight.
static func _repeat_best(
	lands: AbilityEffect.Lands,
	multiplier: float = 1.0,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	return _repeat(lands, multiplier, radius, delay, repeats, every).merged({"best": true})


## The last blow on each ally it lands on taken back, and [param multiplier] times what it took
## dealt to the one who dealt it.
static func _undo(
	lands: AbilityEffect.Lands,
	multiplier: float = 1.0,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage(lands, multiplier, radius, delay, repeats, every)
	row["does"] = AbilityEffect.Does.UNDO
	return row


## A heal of [param multiplier] times the user's healing power.
static func _heal(
	lands: AbilityEffect.Lands,
	multiplier: float,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage(lands, multiplier, 0.0, delay, repeats, every)
	row["does"] = AbilityEffect.Does.HEAL
	return row


## As [method _heal], of the damage the user has kept.
static func _kept_heal(
	lands: AbilityEffect.Lands,
	multiplier: float,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _heal(lands, multiplier, delay, repeats, every)
	row["scale"] = AbilityEffect.Scale.KEPT
	return row


## A push of [param tiles].
static func _push(lands: AbilityEffect.Lands, tiles: float, radius: float) -> Dictionary:
	return {"lands": lands, "does": AbilityEffect.Does.PUSH, "push_tiles": tiles, "radius": radius}


## The fallen it lands on stand up with [param share] of their health.
static func _revive(lands: AbilityEffect.Lands, share: float) -> Dictionary:
	return {"lands": lands, "does": AbilityEffect.Does.REVIVE, "revive_share": share}


## [param status] of [param amount], one in points measured in the user's healing power.
static func _status_on(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float = 0.0,
	radius: float = 0.0,
	delay: float = 0.0
) -> Dictionary:
	return {
		"lands": lands,
		"does": AbilityEffect.Does.STATUS,
		"status": status,
		"seconds": seconds,
		"amount": amount,
		"radius": radius,
		"delay": delay
	}


## As [method _status_on], in points of the user's damage.
static func _by_damage(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float,
	radius: float = 0.0,
	delay: float = 0.0
) -> Dictionary:
	var row: Dictionary = _status_on(lands, status, seconds, amount, radius, delay)
	row["scale"] = AbilityEffect.Scale.FIGHTER_DAMAGE
	return row


## As [method _status_on], a share of its bearer's maximum health.
static func _of_health(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float,
	radius: float = 0.0,
	delay: float = 0.0
) -> Dictionary:
	var row: Dictionary = _status_on(lands, status, seconds, amount, radius, delay)
	row["scale"] = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	return row


## As [method _status_on], in points of the damage the user has kept.
static func _by_kept(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float,
	radius: float = 0.0,
	delay: float = 0.0
) -> Dictionary:
	var row: Dictionary = _status_on(lands, status, seconds, amount, radius, delay)
	row["scale"] = AbilityEffect.Scale.KEPT
	return row


# --- The check ------------------------------------------------------------------


## What of [param def] and its abilities is not as this table has it, one line each; and, of a
## finished class, what the table neither lists nor says it goes without.
func problems(def: HeroClassDef) -> PackedStringArray:
	var found: PackedStringArray = _differences(def, HeroClassDef.new(), fields(), def.id)
	var rows: Dictionary[StringName, Array] = abilities()
	if def.abilities != rows.keys():
		found.append("%s: its abilities are %s, not %s" % [def.id, def.abilities, rows.keys()])
	for id: StringName in rows:
		var ability: AbilityDef = Content.ability(id)
		if ability == null:
			found.append("%s is not under data/abilities" % id)
			continue
		found.append_array(_ability_problems(ability, rows[id]))
		found.append_array(_augment_problems(ability, augments().get(id, []) as Array))
	if def.is_finished():
		var listed: String = "%s: %s: %s, and its table lists %d"
		if has_extras() == extras().is_empty():
			found.append(listed % [def.id, "has_extras", has_extras(), extras().size()])
		if has_outfits() == colourways().is_empty():
			found.append(listed % [def.id, "has_outfits", has_outfits(), colourways().size()])
	return found


static func _ability_problems(ability: AbilityDef, row: Array) -> PackedStringArray:
	var reach: float = row[1]
	var wanted: Dictionary = {
		"aim": row[0], "cooldown": row[2], "windup": row[3], "move": row[4], "ready_at_start": true
	}
	if reach > 0.0:
		wanted["reach"] = reach
	elif ability.aim != AIM.SELF:
		wanted["anywhere"] = true
	if row.size() > 6:
		wanted.merge(row[6] as Dictionary)
	var found: PackedStringArray = _differences(ability, AbilityDef.new(), wanted, ability.id)
	found.append_array(_effect_problems(ability.effects, row[5] as Array, ability.id))
	return found


static func _augment_problems(ability: AbilityDef, rows: Array) -> PackedStringArray:
	var ids: Array[StringName] = []
	for augment: AugmentDef in ability.augments:
		ids.append(augment.id)
	var wanted_ids: Array[StringName] = []
	for row: Array in rows:
		wanted_ids.append(row[0] as StringName)
	if ids != wanted_ids:
		return ["%s: its augments are %s, not %s" % [ability.id, ids, wanted_ids]]
	var found: PackedStringArray = []
	for i: int in rows.size():
		var row: Array = rows[i]
		var what: String = "%s.%s" % [ability.id, ids[i]]
		var wanted: Dictionary = {"needs": row[1], "widens": row[2]}
		if row.size() > 4:
			wanted.merge(row[4] as Dictionary)
		found.append_array(_differences(ability.augments[i], AugmentDef.new(), wanted, what))
		found.append_array(_effect_problems(ability.augments[i].adds, row[3] as Array, what))
	return found


static func _effect_problems(
	effects: Array[AbilityEffect], rows: Array, what: String
) -> PackedStringArray:
	if effects.size() != rows.size():
		return ["%s: %d effects, not %d" % [what, effects.size(), rows.size()]]
	var found: PackedStringArray = []
	for i: int in rows.size():
		var named: String = "%s, effect %d" % [what, i]
		found.append_array(
			_differences(effects[i], AbilityEffect.new(), rows[i] as Dictionary, named)
		)
	return found


## Each field of [param got] that is neither what [param wanted] says nor, unsaid, what
## [param plain], a new resource of its kind, has.
static func _differences(
	got: Resource, plain: Resource, wanted: Dictionary, what: String
) -> PackedStringArray:
	var found: PackedStringArray = []
	for property: Dictionary in plain.get_property_list():
		var field: String = property["name"]
		var ours: int = PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_STORAGE
		var usage: int = property["usage"]
		if (usage & ours) != ours or (NOT_FIELDS.has(field) and not wanted.has(field)):
			continue
		var value: Variant = wanted.get(field, plain.get(field))
		var has: Variant = got.get(field)
		var same: bool = has == value
		if typeof(has) == TYPE_FLOAT:
			same = is_equal_approx(has as float, value as float)
		if not same:
			found.append("%s: %s is %s, not %s" % [what, field, has, value])
	for field: String in wanted:
		if not field in plain:
			found.append("%s: the table has a field %s, which there is not" % [what, field])
	return found
