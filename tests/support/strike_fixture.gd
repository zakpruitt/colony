class_name StrikeFixture
extends PlayFixture
## A test of how a hero strikes ([HeroStrike]): one of a class and a monster that stand where the
## test has them ([method _stand_off]), in a fight of the world's in which nobody else does anything
## and nobody falls of itself. Its strikes are the battle's own, one after another, in frames as the
## game plays them ([method _play_frame]).

## Far enough off that nothing set to it comes in a test.
const NEVER: int = 100_000
const ENDLESS: int = 1_000_000

## The one that strikes, the one it strikes at, and one more behind that, as the battle has them.
var _user: Combatant
var _aim: Combatant
var _other: Combatant
var _battle: Battle:
	get:
		return _sim.expedition.battle
## Which way the hero strikes in the stand-offs to come: 1 to the right, -1 to the left.
var _side: int = 1
## The next monster's id: no two stand-offs have a monster in common.
var _next_id: int = Expedition.FIRST_MONSTER_ID + 700_000
## The room the world's fight is in, as the expedition knows it, and where the party was in it.
var _room: Vector2i = Vector2i.ZERO
var _party_at: float = 0.0


## Two real frames, in which the particles the strikes retired are freed.
func after_each() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	super()


## A world over a fight in the first room that has one, its CombatEffects with it when
## [param with_effects].
func _open_fight(with_effects: bool = true) -> void:
	var sim := Simulation.new(175)
	var meets: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, meets, 20_000), "setup: a fight")
	_room = sim.expedition._battle_key
	_party_at = sim.expedition.x
	_show(sim, with_effects)
	_play_frame(false)


## A new fight in the same room, with nothing left of the last: the hero of [param class_id]
## [param tiles] from a [param monster] on its [member _side] and one more a tile behind it, everyone
## where they stand and the hero about to strike, within [param reach]: a blow's, or a shot's. The
## other heroes stand beyond the monsters, where none of them leads it. The monsters stand
## [param lower] pixels lower than the heroes.
func _stand_off(
	class_id: StringName,
	tiles: float,
	reach: float = 5.0,
	monster: StringName = &"slime",
	lower: float = 0.0
) -> void:
	_world.bolts.clear()
	for id: StringName in Content.hero_class_ids():
		if _world.bolts.strike_of(id) != null:
			_world.bolts.strike_of(id).let_go()
	_sim.expedition.state = Expedition.State.FIGHTING  # the last fight may have ended
	_sim.expedition._battle_key = _room
	_sim.expedition.x = _party_at
	var place: int = Content.hero_class(class_id).role
	if _sim.party.heroes[place].class_id != class_id:
		_world.cast.remove(stand_in(_sim.party, class_id).id)
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for i: int in 2:
		monsters.append(Combatant.from_monster(Content.monster(monster), 1, _next_id))
		_next_id += 1
	var centre: float = roundf(_sim.expedition.chamber().rect.get_center().x)
	_sim.expedition.battle = Battle.new(
		heroes, monsters, centre - 9.0, centre + 9.0, _side > 0, SimRng.new(12)
	)
	for fighter: Combatant in _battle.fighters():
		fighter.abilities = []
		fighter.move_speed = 0.0
		fighter.attack_range = 50.0
		fighter.crit_chance = 0.0
		fighter.max_health = ENDLESS
		fighter.health = ENDLESS
		fighter.ready_tick = NEVER
	_user = _battle.heroes[place]
	_aim = monsters[0]
	_other = monsters[1]
	_user.x = centre - 2.5 * _side
	_aim.x = _user.x + tiles * _side
	_other.x = _aim.x + 1.0 * _side
	for i: int in heroes.size():
		if heroes[i] != _user:
			heroes[i].x = _other.x + (2.0 + i) * _side
	_user.attack_range = reach
	_user.strikes_mend = false
	_user.target_id = _aim.id  # it faces it before it winds up, as one that waits to strike does
	_user.ready_tick = _battle.tick + 1
	_events.clear()
	_play_frame(false)
	for fighter: Combatant in _battle.fighters():
		var stands := Vector2(fighter.x * TILE, WorldPlaces.fight_line(_sim.expedition))
		if monsters.has(fighter):
			stands.y += lower
			_world.cast.floors[fighter.id] = stands.y
		_world.character(fighter.id).position = stands
	_play_frame(false)


## The hero's sprite.
func _striker() -> CharacterSprite:
	return _world.character(_user.id)


## The class's own strike, or null.
func _own_strike() -> HeroStrike:
	return _world.bolts.strike_of(_sim.party.hero(_user.id).class_id)


## The hero's [param kind] events among [param events].
func _ours(events: Array[SimEvent], kind: SimEvent.Kind) -> Array[SimEvent]:
	return _of_kind(events, kind, _user.id)


## Plays frames until the hero's next event of [param kind], [param each] called after every one
## before it, when given; that event, or null and a failed test after 60 ticks.
func _play_to(kind: SimEvent.Kind, each: Callable = Callable()) -> SimEvent:
	for i: int in 60 * _tick_frames:
		var told: Array[SimEvent] = _ours(_play_frame(), kind)
		if not told.is_empty():
			return told[0]
		if each.is_valid():
			each.call()
	fail_test("no %s came" % SimEvent.Kind.find_key(kind))
	return null


## Plays frames until the hero's strike is at [param stage]; whether it came to it.
func _play_to_stage(stage: HeroStrike.Stage) -> bool:
	for i: int in 60 * _tick_frames:
		if _own_strike().stage == stage:
			return true
		_play_frame()
	return false


## The hero's friend, the one of the next role, hurt and [param tiles] behind it: its next strike
## mends them, and they are who it aims at from here on.
func _hurt_a_friend(tiles: float) -> void:
	var place: int = _battle.heroes.find(_user)
	_aim = _battle.heroes[(place + 1) % _battle.heroes.size()]
	_aim.x = _user.x - tiles * _side
	_aim.health = 1
	_user.strikes_mend = true
	_world.character(_aim.id).position.x = _aim.x * TILE


## Plays the hero's next strike to its end; every frame of it, [member StrikeFrame.grip] being
## pixel [param pixel] of the figure's part [param key].
func _frames_of_a_strike(
	key: StringName = &"body", pixel: Vector2 = Vector2(15, 20)
) -> Array[StrikeFrame]:
	var found: Array[StrikeFrame] = []
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	var strike: HeroStrike = _own_strike()
	var began: float = strike.began
	for i: int in 60 * _tick_frames:
		if strike.stage == HeroStrike.Stage.REST or strike.began != began:
			return found
		var grips: Vector2 = strike.on_figure(key, pixel)
		found.append(StrikeFrame.new(strike, _striker(), _set_aside(_striker()), grips))
		_play_frame()
	fail_test("its strike never ended")
	return found


## Those of [param frames] in which the strike was at [param stage].
static func _at_stage(frames: Array[StrikeFrame], stage: HeroStrike.Stage) -> Array[StrikeFrame]:
	return frames.filter(func(frame: StrikeFrame) -> bool: return frame.stage == stage)


## Plays frames until one of the hero's strike that [param shows] is true of, and has that painted;
## its pixels.
func _picture(shows: Callable) -> Dictionary[Vector2i, Color]:
	var strike: HeroStrike = _own_strike()
	for i: int in 60 * _tick_frames:
		_play_frame()
		if shows.call(StrikeFrame.new(strike, _striker(), Vector2.ZERO, Vector2.ZERO)):
			break
	strike.recording = true
	strike.queue_redraw()
	await _frames()
	strike.recording = false
	return strike.recorded.duplicate()


## Whether nothing of the hero's is out: its figure is its own, in its place and as big as ever,
## its companion is with it, and nothing its strike shows by itself is seen.
func _is_whole() -> bool:
	var sprite: CharacterSprite = _striker()
	var alone: bool = sprite.companion == null or not sprite.companion.taken
	if sprite.companion != null:
		for canvas: Node2D in sprite.companion._canvases:
			alone = alone and canvas.visible
	var mirror := sprite.get_node("Mirror") as Node2D
	var stays: bool = (
		mirror.visible and mirror.rotation == 0.0 and _set_aside(sprite) == Vector2.ZERO
	)
	stays = stays and sprite.loans.squeezed == Vector2.ONE
	var mist := sprite.companion as ReaperCompanion
	stays = stays and (mist == null or mist._climbed == 0.0)
	var still: bool = true
	if _own_strike().stage == HeroStrike.Stage.REST:
		for shown: Node in _own_strike().get_children():
			still = still and not (shown as CanvasItem).visible
	return alone and sprite.look.pose == &"" and stays and still


## How far from its place the figure of [param sprite] is drawn.
func _set_aside(sprite: CharacterSprite) -> Vector2:
	var mirror := sprite.get_node("Mirror") as Node2D
	return mirror.transform * SpriteLoans.FEET - SpriteLoans.FEET
