class_name FourAbilityClass
extends RefCounted
## A made-up class with four abilities, for tests of a hero whose class lists abilities: a copy of
## the Mage under the id [constant CLASS], its abilities each an action hitting the nearest enemy
## every 2 seconds, each with five augments: a, b (needs a), c, d (needs c), e (needs d). Every one
## is made here under an id of its own, put in [Content] by [method put] and taken out again by
## [method take_out], which a test calls in its [code]after_each[/code] and
## [code]after_all[/code].

const CLASS: StringName = &"test_four"
const FIRST: StringName = &"test_strike"
const SECOND: StringName = &"test_bolt"
const THIRD: StringName = &"test_ward"
const FOURTH: StringName = &"test_storm"
const FOUR: Array[StringName] = [FIRST, SECOND, THIRD, FOURTH]
## The augments of each ability, in its order, and the one each needs.
const AUGMENTS: Array[StringName] = [&"a", &"b", &"c", &"d", &"e"]
const NEEDS: Dictionary[StringName, StringName] = {&"b": &"a", &"d": &"c", &"e": &"d"}
## Names of 16 characters, wide letters, for a test of whether names fit: the abilities' in
## [constant FOUR] order, then the augments' in [constant AUGMENTS] order.
const LONG_ABILITY_NAMES: Array[String] = [
	"Mammoth Warcrown", "Hammerwood March", "Thundermaw Wrath", "Wormwood Mammoth"
]
const LONG_AUGMENT_NAMES: Array[String] = [
	"Swarming Warmaws",
	"Woven Whirlwinds",
	"Mirrored Wombats",
	"Hammered Wardens",
	"Mumming Warhorns"
]
## Names of 16 letters with no space, for the same test: the abilities' in [constant FOUR] order,
## and the last augment's, the one that stands deepest.
const ONE_WORD_ABILITY_NAMES: Array[String] = [
	"Mammothwarcrowns", "Hammerwoodwalrus", "Wormwoodmammoths", "Moonwormwardmaws"
]
const ONE_WORD_AUGMENT_NAME: String = "Wormwoodmammoths"

## True while the class and its abilities are in Content.
static var _added: bool = false


## Puts the class and its abilities in Content and returns the class. With [param long_names],
## every ability and augment has a name of 16 characters, and with [param one_word] too, the
## abilities and the last augment have names of 16 letters with no space; else each is named for
## its id ([code]Test Strike[/code], [code]A[/code]).
static func put(long_names: bool = false, one_word: bool = false) -> HeroClassDef:
	var def: HeroClassDef = Content.hero_class(&"mage").duplicate() as HeroClassDef
	def.id = CLASS
	def.display_name = "Test Four"
	def.looks_like = &"mage"
	def.artifact_name = "Test Lens"
	def.artifact_chance = 0.5
	def.recruit_gold = 10
	def.abilities = FOUR.duplicate()
	for i: int in FOUR.size():
		var named: String = LONG_ABILITY_NAMES[i] if long_names else ""
		if long_names and one_word:
			named = ONE_WORD_ABILITY_NAMES[i]
		var made: AbilityDef = made_ability(FOUR[i], named)
		if long_names and one_word:
			made.augments[AUGMENTS.size() - 1].display_name = ONE_WORD_AUGMENT_NAME
		ColonyTest._put_content(Content.Kind.ABILITIES, FOUR[i], made)
	ColonyTest._put_content(Content.Kind.HEROES, CLASS, def)
	_added = true
	return def


## Takes the class, any talent tree under its id and its abilities out of Content, if
## [method put] put them in.
static func take_out() -> void:
	if not _added:
		return
	_added = false
	ColonyTest._put_content(Content.Kind.HEROES, CLASS, null)
	ColonyTest._put_content(Content.Kind.TALENTS, CLASS, null)
	for id: StringName in FOUR:
		ColonyTest._put_content(Content.Kind.ABILITIES, id, null)


## The node id of augment [param augment_id] of ability [param ability_id].
static func node(ability_id: StringName, augment_id: StringName) -> StringName:
	return StringName("%s.%s" % [ability_id, augment_id])


## A hit on the nearest enemy, [param multiplier] times the fighter's damage.
static func hit_effect(multiplier: float) -> AbilityEffect:
	var effect := AbilityEffect.new()
	effect.lands = AbilityEffect.Lands.TARGET
	effect.does = AbilityEffect.Does.DAMAGE
	effect.multiplier = multiplier
	return effect


## Ability [param id]: an action hitting the nearest enemy every 2 seconds from anywhere, with the
## five augments of [constant AUGMENTS]. Named [param named], or for its id when that is "".
static func made_ability(id: StringName, named: String = "") -> AbilityDef:
	var ability := AbilityDef.new()
	ability.id = id
	ability.display_name = named if not named.is_empty() else String(id).capitalize()
	ability.description = "Hits the nearest enemy."
	ability.move = &"cast"
	ability.cooldown = 2.0
	ability.ready_at_start = true
	ability.anywhere = true
	ability.effects = [hit_effect(1.5)]
	var augments: Array[AugmentDef] = []
	for i: int in AUGMENTS.size():
		var augment := AugmentDef.new()
		augment.id = AUGMENTS[i]
		augment.display_name = (
			String(AUGMENTS[i]).capitalize() if named.is_empty() else LONG_AUGMENT_NAMES[i]
		)
		augment.description = "Hits once more."
		augment.needs = NEEDS.get(AUGMENTS[i], &"")
		augment.adds = [hit_effect(0.1 * (i + 1))]
		augments.append(augment)
	ability.augments = augments
	return ability
