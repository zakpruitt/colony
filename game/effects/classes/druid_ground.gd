class_name DruidGround
extends RefCounted
## The ground that what the Druid plants and calls stands on, in the world's pixels: how high the
## room is over a spot of its floor, whether that is earth, where the room ends, and where the fight
## has the party. That is not where the figures are: as a fight begins they run in two or three
## tiles behind, and from the places it has the party walks on to the enemies.

var _drawer: DruidDrawer


func _init(by: DruidDrawer) -> void:
	_drawer = by


## How many pixels are open over a spot of the floor, [param aside] pixels beside [param foot]: up
## to the ceiling of the room, or of a tunnel that leads out of it; no end where only rock is.
func room_over(aside: float, foot: Vector2) -> float:
	var stage: World = _drawer.world()
	var view: LabyrinthView = stage.labyrinth_view
	var at: Vector2 = view.to_local(stage.to_global(Vector2(foot.x + aside, foot.y)))
	var ceiling: float = view.ceiling_over(at)
	if ceiling == -INF:
		var tile := Vector2i((at / World.TILE).floor())
		while view.is_open(tile):
			ceiling = tile.y * World.TILE
			tile.y -= 1
	return at.y - ceiling


## True if the floor under [param place], a spot on it, is earth, and not a shaft that a ladder
## goes down.
func has_earth(place: Vector2) -> bool:
	var stage: World = _drawer.world()
	var view: LabyrinthView = stage.labyrinth_view
	var under: Vector2 = view.to_local(stage.to_global(place + Vector2(0.0, World.TILE / 2.0)))
	return not view.is_open(Vector2i((under / World.TILE).floor()))


## The x at which the floor of the fight's room begins, and the one at which it ends; no end for a
## fight in none.
func room() -> Vector2:
	var chamber: LabyrinthChamber = _drawer.world().simulation.expedition.chamber()
	if chamber == null:
		return Vector2(-INF, INF)
	var columns: Vector2 = Vector2(chamber.floor_columns()) * World.TILE
	return Vector2(columns.x, columns.y + World.TILE)


## The x at which the fight has fighter [param id]; [param otherwise] for one who is in none.
func place_of(id: int, otherwise: float) -> float:
	var battle: Battle = _drawer.world().simulation.expedition.battle
	var one: Combatant = battle.combatant(id) if battle != null else null
	return one.x * World.TILE if one != null else otherwise


## The x of the first and of the last of the allies who stand, where the fight will have them
## [param seconds] from now if those they are after stay where they are; [param otherwise] for none.
func party_in(seconds: float, otherwise: float) -> Vector2:
	var battle: Battle = _drawer.world().simulation.expedition.battle
	var found := Vector2(INF, -INF)
	if battle != null:
		for one: Combatant in battle.heroes:
			if _drawer.standing(one.id):
				var x: float = (one.x + _walks(battle, one, seconds)) * World.TILE
				found = Vector2(minf(found.x, x), maxf(found.y, x))
	return found if found.x < INF else Vector2(otherwise, otherwise)


## How many tiles fighter [param one] of [param battle] goes in [param seconds], at most until it
## has an enemy in reach: the one it is after, or the nearest to one that is busy with an ally.
static func _walks(battle: Battle, one: Combatant, seconds: float) -> float:
	var after: Combatant = battle.combatant(one.target_id)
	if after == null or not after.is_alive() or after.team == one.team:
		after = battle.aim.nearest_enemy(one)
	if after == null:
		return 0.0
	var apart: float = after.x - one.x
	var gap: float = maxf(absf(apart) - one.attack_range, 0.0)
	return signf(apart) * minf(gap, one.move_speed * seconds)
