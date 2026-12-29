class_name ShepherdGround
extends RefCounted
## The floor that what the Shepherd calls runs and stands on, in the world's pixels: where it ends,
## and where on it the two sides of the fight are going to meet. That is not where the figures are:
## as a fight begins the party runs in from two or three tiles behind the places the fight has it
## at, and from those both sides walk on until they have each other in reach.

var _drawer: ShepherdDrawer


func _init(by: ShepherdDrawer) -> void:
	_drawer = by


## [param x], or the end of the floor the fight is on if that is nearer.
func on_it(x: float) -> float:
	var room: LabyrinthChamber = _drawer.world().simulation.expedition.chamber()
	if room == null:
		return x
	var columns: Vector2i = room.floor_columns()
	return clampf(x, columns.x * World.TILE, (columns.y + 1.0) * World.TILE)


## The place [param by] pixels behind [param x] for what runs in the way [param way], or as far
## back as there is floor for it: all that of the room, and where a tunnel goes out of that, on to
## rock or to a shaft.
func behind(x: float, way: float, by: float) -> float:
	var back: int = -int(way)
	var edge: int = 0 if way > 0.0 else 1
	var column: int = floori(x / World.TILE)
	while (x - (column + edge) * World.TILE) * way < by and _has_floor(column + back):
		column += back
	return x - way * minf((x - (column + edge) * World.TILE) * way, by)


## Whether column [param column] has floor for what runs: one of the fight's room, where fighters
## stand on a ladder's shaft too, or one in a tunnel with earth under it.
func _has_floor(column: int) -> bool:
	var stage: World = _drawer.world()
	var room: LabyrinthChamber = stage.simulation.expedition.chamber()
	var columns: Vector2i = room.floor_columns() if room != null else Vector2i.ZERO
	if column >= columns.x and column <= columns.y:
		return true
	var view: LabyrinthView = stage.labyrinth_view
	var over := Vector2((column + 0.5) * World.TILE, _drawer.floor_row() - World.TILE * 0.5)
	var tile := Vector2i((view.to_local(stage.to_global(over)) / World.TILE).floor())
	return view.is_open(tile) and not view.is_open(tile + Vector2i.DOWN)


## Where the foremost of the party of [param act]'s hero stands [param seconds] from now, x, and the
## nearest of the enemies, y, if they walk on as they do now; with nobody to walk up to, its hero's
## feet and a tile before them.
func front_in(seconds: float, act: ClassDrawer.Act) -> Vector2:
	var battle: Battle = _drawer.world().simulation.expedition.battle
	var first: Combatant = battle.combatant(act.source) if battle != null else null
	var foe: Combatant = battle.aim.nearest_enemy(first) if first != null else null
	if foe == null:
		return Vector2(act.from.x, act.from.x + act.facing * World.TILE)
	var way: float = 1.0 if foe.x >= first.x else -1.0
	for hero: Combatant in battle.heroes:
		if hero.is_alive() and (hero.x - first.x) * way > 0.0:
			first = hero
	var stands: float = foe.x - way * _walks(foe, first, seconds)
	var party: float = first.x + way * _walks(first, foe, seconds)
	var room: float = _kept_clear(first, foe) / World.TILE
	if (stands - party) * way < room:
		party = stands - way * room
	return Vector2(party, stands) * World.TILE


## How far [param one] walks in the next [param seconds] of [param battle], in pixels, above 0 to
## the right: up to whoever it goes for, if that one walks on as well.
func walk_of(one: Combatant, battle: Battle, seconds: float) -> float:
	var other: Combatant = battle.aim.nearest_enemy(one)
	if other == null:
		return 0.0
	return signf(other.x - one.x) * _walks(one, other, seconds) * World.TILE


## How many tiles [param one] walks in [param seconds] towards [param other], who walks up to it:
## until it has that one in reach.
static func _walks(one: Combatant, other: Combatant, seconds: float) -> float:
	var apart: float = absf(other.x - one.x)
	var closing: float = one.move_speed + other.move_speed
	var together: float = 0.0
	if closing > 0.0:
		var until: float = maxf(one.attack_range, other.attack_range)
		together = clampf((apart - until) / closing, 0.0, seconds)
	var left: float = maxf(apart - closing * together - one.attack_range, 0.0)
	return one.move_speed * together + minf(left, one.move_speed * (seconds - together))


## The pixels that the figure of hero [param hero] is kept from the middle of [param foe]'s, which
## only a guardian needs ([GuardianSpacing]).
func _kept_clear(hero: Combatant, foe: Combatant) -> float:
	var own: CharacterSprite = _drawer.world().character(hero.id)
	var its: CharacterSprite = _drawer.world().character(foe.id)
	if not foe.is_guardian() or own == null or its == null:
		return 0.0
	return SpriteBounds.reach(its) + GuardianSpacing.GAP + SpriteBounds.reach(own)
