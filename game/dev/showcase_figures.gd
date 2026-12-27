class_name ShowcaseFigures
extends RefCounted
## The skins' moment of the [Showcase]: every hero whose class has a skin (the Knight, and the
## Mage, who stands in for it) wears it in a fight, for long enough to see each swing, cast and walk
## in it; then they are taken off. Its row in [constant Showcase.ROWS] names &"figures", which the
## showcase hands here rather than to [ShowcaseMoments].

## The class with a skin that a new game does not start with.
const STAND_IN: StringName = &"mage"
## The seconds the skins are watched in a fight at least before the moment is seen.
const WORN_SECONDS: float = 2.0

## The skin each class was put in, to take off after.
var _worn: Dictionary[StringName, StringName] = {}
## The seconds into the moment the fight was first seen; -1 before.
var _fight_from: float = -1.0


## Has every hero whose class has a skin own and wear it, and cuts to a fight.
func begin(moments: ShowcaseMoments) -> void:
	moments.cuts.settle_now()
	moments.stand_up(STAND_IN)
	var sim: Simulation = moments.main.simulation
	_worn.clear()
	_fight_from = -1.0
	for hero: Hero in sim.party.heroes:
		var skin: StringName = skin_of(hero.class_id)
		if skin.is_empty() or _worn.has(hero.class_id):
			continue
		if not sim.wardrobe.owns(skin):
			sim.party.gold += Content.cosmetic(skin).price
			sim.wardrobe.buy(skin)
		sim.wardrobe.wear(hero.class_id, skin)
		_worn[hero.class_id] = skin
	moments.cuts.cut_to_fight()


## The first skin that fits [param class_id], or &"" when it has none.
static func skin_of(class_id: StringName) -> StringName:
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind == CosmeticDef.Kind.SKIN and def.fits(class_id):
			return id
	return &""


## True once the skins have been seen in a fight for [constant WORN_SECONDS], [param moment_time]
## the seconds the moment has shown.
func watch(main: Main, moment_time: float) -> bool:
	if main.simulation.expedition.state != Expedition.State.FIGHTING:
		return false
	if _fight_from < 0.0:
		_fight_from = moment_time
	return moment_time - _fight_from >= WORN_SECONDS


## Takes off what the moment put on, and the stand-in with it.
func end(moments: ShowcaseMoments) -> void:
	for class_id: StringName in _worn:
		moments.main.simulation.wardrobe.take_off(class_id, _worn[class_id])
	_worn.clear()
	moments.cuts.settle_now()
	moments.stand_up(&"")
