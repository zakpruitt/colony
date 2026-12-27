class_name ShowcaseSkins
extends RefCounted
## The ability skins' moment of the [Showcase]: the front two heroes wear the skin of their
## class's first ability, and a fight goes on until each has cast it in the skin's colours while
## the two behind cast theirs in their own; then the skins are taken off. Its row in
## [constant Showcase.ROWS] names &"skins", which the showcase hands here rather than to
## [ShowcaseMoments].

## How many heroes, from the front, wear a skin.
const SKINNED: int = 2

## The skins put on, by class, to take off after.
var _worn: Dictionary[StringName, StringName] = {}
## The heroes still to cast their skinned ability, by id: the ability's id.
var _waiting: Dictionary[int, StringName] = {}


## Has the front two own and wear their first ability's skin, and cuts to a fight.
func begin(moments: ShowcaseMoments) -> void:
	moments.cuts.settle_now()
	var sim: Simulation = moments.main.simulation
	_worn.clear()
	_waiting.clear()
	for place: int in mini(SKINNED, sim.party.heroes.size()):
		var hero: Hero = sim.party.heroes[place]
		var skin: StringName = skin_of(hero.class_id)
		if skin.is_empty():
			continue
		if not sim.wardrobe.owns(skin):
			sim.party.gold += Content.cosmetic(skin).price
			sim.wardrobe.buy(skin)
		sim.wardrobe.wear(hero.class_id, skin)
		_worn[hero.class_id] = skin
		_waiting[hero.id] = Content.cosmetic(skin).ability
	moments.cuts.cut_to_fight()


## The ability skin for the first ability of [param class_id], or &"" when it has none.
static func skin_of(class_id: StringName) -> StringName:
	var hero_class: HeroClassDef = Content.hero_class(class_id)
	if hero_class == null or hero_class.abilities.is_empty():
		return &""
	var first: StringName = hero_class.abilities[0]
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind == CosmeticDef.Kind.ABILITY_SKIN and def.ability == first:
			return id
	return &""


## True once each skinned hero has cast its skinned ability, told of [param event].
func watch(event: SimEvent) -> bool:
	if event != null and event.kind == SimEvent.Kind.ABILITY_USED:
		if _waiting.get(event.source_id, &"") == event.ability_id:
			_waiting.erase(event.source_id)
	return _waiting.is_empty() and not _worn.is_empty()


## Takes off what the moment put on.
func end(main: Main) -> void:
	for class_id: StringName in _worn:
		main.simulation.wardrobe.take_off(class_id, _worn[class_id])
	_worn.clear()
	_waiting.clear()
