extends HeroCardsFixture
## Acceptance tests for specs/409-the-enforcer/spec.md: what its cards say is so in a fight (R2).

const SEED: int = 417
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/enforcer.gd")
## What it deals here: whatever share of it a card says, that is a whole number.
const DEALS: int = 200
## A room for shoves, in tiles across, and where in it who shoves stands.
const ROOM: float = 16.0
const SHOVES_AT: float = 4.0


func before_all() -> void:
	super()
	_of_class(&"enforcer", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_tick_frames = 1  # what is told is the same however smoothly it is shown
	_check_cards(TABLE.SEEN)


func _make_ready(_ability: StringName) -> void:
	_fighter().damage = DEALS


## One that is moved is told by how far off the wall it comes to be, whatever the room is wide.
func _watched(ability: StringName) -> Array[String]:
	var wall: float = _sim.expedition.chamber().floor_columns().y
	var moved: Dictionary[String, String] = {}
	for foe: Combatant in _battle.monsters.slice(0, 3):
		for place: int in 3:
			var off: float = place * Battle.MIN_SPACING
			var by: String = "%s is moved " % _name_of(foe.id)
			var to: String = "to the wall" if place == 0 else "to %.1f off the wall" % off
			moved["%s%+.1f" % [by, wall - off - foe.x]] = by + to
	var told: Array[String] = []
	for line: String in super(ability):
		for by: String in moved:
			line = line.replace(by, moved[by])
		told.append(line)
	return told


# --- R9 ------------------------------------------------------------------------


## Whoever is shoved to a wall takes the first free place from it, the farthest first, and none
## comes nearer to who shoves than it stood. One that comes to no wall is moved as far as it says.
func test_r9_side_by_side_at_the_wall() -> void:
	var far: float = 24.0
	var row: Array[float] = [13.6, 14.2, 14.8, 15.4, 16.0]
	_check_shoved([6.0, 6.6, 7.2, 7.8, 8.4], far, row, "five to the wall")
	_check_shoved([7.2, 6.0, 8.4, 6.6, 7.8], far, [14.8, 13.6, 16.0, 14.2, 15.4], "in their order")
	_check_shoved([12.0, 12.6, 13.2, 14.8, 15.4], 1.5, [13.5, 14.1, 14.7, 15.4, 16.0], "by less")
	_check_shoved([9.0], far, [16.0], "one alone")
	_check_shoved([6.0, 7.0, 16.0], far, [14.8, 15.4, 16.0], "one of them there already")
	_check_shoved(
		[7.0, 7.5, 16.0], 9.0, [14.8, 15.4, 16.0], "one there that it does not reach", 4.0
	)
	_check_shoved([15.7, 15.8, 16.0], far, [15.7, 15.8, 16.0], "none comes nearer")
	_check_shoved([6.0, 6.2, 9.0], 1.5, [7.5, 7.7, 10.5], "to no wall")
	var small := Vector2(4.0, 6.0)  # two tiles, for five
	_check_shoved([4.2, 4.4, 4.6, 4.8, 5.0], far, [4.2, 4.5, 5.0, 5.5, 6.0], "no room", 0.0, small)


## Enemies that stand at [param stood], in tiles, are at [param stand] once they are shoved
## [param tiles], those within [param radius] of who does it (0: all), in a room from wall to wall
## of [param walls]: whether they stood or walked, and the same the other way about.
func _check_shoved(
	stood: Array[float],
	tiles: float,
	stand: Array[float],
	what: String,
	radius: float = 0.0,
	walls: Vector2 = Vector2(0.0, ROOM)
) -> void:
	for way: float in [1.0, -1.0]:
		for state: Combatant.State in [Combatant.State.IDLE, Combatant.State.MOVING]:
			var hero := Combatant.from_hero(Content.hero_class(_class), 1, 0)
			var foes: Array[Combatant] = []
			for i: int in stood.size():
				var id: int = Expedition.FIRST_MONSTER_ID + i
				foes.append(Combatant.from_monster(make_monster_def(), 1, id))
			var ends: Vector2 = walls * way
			var battle := Battle.new([hero], foes, ends.x, ends.y, way > 0.0, SimRng.new(SEED))
			hero.x = SHOVES_AT * way
			for i: int in stood.size():
				foes[i].x = stood[i] * way
				foes[i].state = state
			var shove := AbilityEffect.new()
			shove.does = AbilityEffect.Does.PUSH
			shove.lands = AbilityEffect.Lands.ENEMIES
			shove.push_tiles = tiles
			shove.radius = radius
			var ability := AbilityDef.new()
			ability.effects = [shove]
			BattleAbilities.land(battle, hero, ability, shove, foes[0], 0)
			var said: String = "%s, %+.0f, %s" % [what, way, Combatant.State.find_key(state)]
			for i: int in stood.size():
				assert_almost_eq(foes[i].x * way, stand[i], 0.001, "%s: enemy %d" % [said, i + 1])
