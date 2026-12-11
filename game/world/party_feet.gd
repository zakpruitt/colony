class_name PartyFeet
extends RefCounted
## Where the party's feet are in the [World], in world pixels: each hero's as the simulation has
## it, the doorway's while the party changes stage, and the middle of the heroes showing.

var _world: World


func _init(world: World) -> void:
	_world = world


## The middle of the heroes that are showing, at their feet (with [param highest], at the feet of
## the highest of them, which differ on a ladder); not finite when none is showing.
func middle(highest: bool = false) -> Vector2:
	var low: float = INF
	var high: float = -INF
	var feet_y: float = 0.0
	var top: float = INF
	var sprites: Dictionary[int, CharacterSprite] = _world.cast.sprites
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = sprites.get(hero.id, null)
		if sprite == null or not sprite.visible:
			continue
		low = minf(low, sprite.position.x)
		high = maxf(high, sprite.position.x)
		feet_y = sprite.position.y
		top = minf(top, feet_y)
	if low > high:
		return Vector2(INF, INF)
	return Vector2((low + high) / 2.0, top if highest else feet_y)


## The hero the camera and the labyrinth's focus follow: the front of the formation.
func leader_id() -> int:
	var heroes: Array[Hero] = _world.simulation.party.heroes
	return heroes[0].id if not heroes.is_empty() else 1


## Where hero [param hero_id] stands, as the simulation has it; while the party changes stage, at
## the doorway it leaves by or arrives by on the stage shown, never on the way up or down.
func of_hero(hero_id: int) -> Vector2:
	var simulation: Simulation = _world.simulation
	var e: Expedition = simulation.expedition
	var shown: int = _world.shown_stage()
	if shown > 0 and e.state == Expedition.State.CLIMBING:
		return door()
	if shown > 0 and e.state == Expedition.State.JOURNEYING and not StageCrossing.by_door(e):
		# A journey that began in a shaft: the heroes stand on the shown floor.
		var column: float = e.hero_position(hero_id).x
		return WorldPlaces.feet(Vector2(column, simulation.labyrinth.level(shown).floor_y))
	if shown > 0 and e.state == Expedition.State.JOURNEYING and shown != e.depth:
		# A journey begun while arriving by a doorway: the simulation still has the party on
		# the stage it left, and the heroes wait at the doorway shown until the area changes.
		return _world.cast.goals.get(hero_id, WorldPlaces.feet(e.hero_position(hero_id)))
	return WorldPlaces.feet(e.hero_position(hero_id))


## Where the party's anchor is on the stage shown: while it changes stage, the middle of the
## doorway it goes into, then of the one it comes out of.
func door() -> Vector2:
	var simulation: Simulation = _world.simulation
	var e: Expedition = simulation.expedition
	var shown: int = _world.shown_stage()
	var at: Vector2 = PartyPlaces.anchor(e)
	if shown > 0 and e.state == Expedition.State.CLIMBING and not StageCrossing.by_door(e):
		# A shaft joins the two floors in one column, and the climb in it is never shown.
		at.y = simulation.labyrinth.level(shown).floor_y
	return WorldPlaces.feet(at)
