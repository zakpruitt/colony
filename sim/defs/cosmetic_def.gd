class_name CosmeticDef
extends ContentDef
## Something a hero wears that changes how it looks and nothing it can do, bought once by the
## colony with gold. One .tres file per cosmetic under res://data/cosmetics.

## What a cosmetic changes. A hero wears one of each kind, and one [constant ABILITY_SKIN] for
## each of its abilities.
enum Kind { COLOURWAY, EFFECT, HAT, SKIN, ABILITY_SKIN }

## Each kind's slot, in [enum Kind] order: its name in lower case. An ability skin's slot is its
## ability's id instead; its entry here is the kind's name, for words.
const SLOTS: Array[StringName] = [&"colourway", &"effect", &"hat", &"skin", &"ability_skin"]
## Where a [constant HAT]'s sheet is baked, named for its id ([method sheet]).
const HATS_DIR: String = "res://assets/sprites/cosmetics/hats"
## Where a [constant SKIN]'s sheet is baked, named for its id ([method sheet]): its class's sheet
## drawn anew on the class's rig (docs/style-bible.md, "Skins").
const SKINS_DIR: String = "res://assets/sprites/cosmetics/skins"

@export var id: StringName
@export var display_name: String
@export var description: String  # one short line, the look it gives
@export var kind: Kind
## The one hero class it fits, a [HeroClassDef] id, or empty for any.
@export var hero_class: StringName = &""
## For an [constant ABILITY_SKIN], the [AbilityDef] id it dresses; empty for any other kind.
@export var ability: StringName = &""
@export var price: int  # in gold
@export var order: int  # its place in the wardrobe, lowest first


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## The slot it is worn in: its kind's name in lower case, or the ability's id for an
## [constant ABILITY_SKIN].
func slot() -> StringName:
	if kind == Kind.ABILITY_SKIN:
		return ability
	return SLOTS[kind]


## The baked sheet a [constant HAT] is drawn from, named for its id; "" for any other kind.
func sheet() -> String:
	if kind != Kind.HAT:
		return ""
	return "%s/%s.png" % [HATS_DIR, id]


## The baked sheet a [constant SKIN] is drawn from, named for its id: its class's figure drawn
## anew on the class's rig; "" for any other kind.
func skin_sheet() -> String:
	if kind != Kind.SKIN:
		return ""
	return "%s/%s.png" % [SKINS_DIR, id]


## True when a hero of class [param class_id] may wear it: the class is known, the cosmetic is
## for any class or that one, and an ability skin's ability is one of the class's.
func fits(class_id: StringName) -> bool:
	var class_def: HeroClassDef = Content.hero_class(class_id)
	if class_def == null:
		return false
	if hero_class != &"" and hero_class != class_id:
		return false
	return kind != Kind.ABILITY_SKIN or class_def.abilities.has(ability)


## One line per problem; empty when the cosmetic is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(
		id, display_name, description, "description"
	)
	if price < 1:
		problems.append("price %d is below 1" % price)
	var class_def: HeroClassDef = null
	if hero_class != &"":
		class_def = Content.hero_class(hero_class)
		if class_def == null:
			problems.append("hero_class: unknown hero class '%s'" % hero_class)
	if kind == Kind.HAT:
		if hero_class != &"":
			problems.append("hero_class: a hat fits any class, not only %s" % hero_class)
		if not ResourceLoader.exists(sheet()):
			problems.append("sheet: no hat sheet at %s; draw and bake it" % sheet())
	if kind == Kind.SKIN:
		if hero_class == &"":
			problems.append("hero_class is empty: a skin is one class's figure drawn anew")
		if not ResourceLoader.exists(skin_sheet()):
			problems.append("sheet: no skin sheet at %s; draw and bake it" % skin_sheet())
	if kind != Kind.ABILITY_SKIN:
		if ability != &"":
			problems.append("ability: only an ability skin dresses an ability, not a %s" % slot())
		return problems
	if ability == &"":
		problems.append("ability is empty: an ability skin dresses one")
	elif Content.ability(ability) == null:
		problems.append("ability: unknown ability '%s'" % ability)
	elif class_def != null and not class_def.abilities.has(ability):
		problems.append("ability: %s is not one of %s's abilities" % [ability, hero_class])
	return problems
