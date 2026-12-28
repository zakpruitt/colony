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
## [param tiles] from a [param monster] on its [member _side] and one more a tile behind it,
## everyone where they stand and the hero about to strike, within [param reach]: a blow's, or a
## shot's. The other heroes stand beyond the monsters, where none of them leads it. The monsters
## stand [param lower] pixels lower than the heroes.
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


## Plays this strike of the hero's to the end of [param stage]: the places [param canvas] is seen in
## meanwhile, in pixels before its hero's.
func _places_of(canvas: Node2D, stage: HeroStrike.Stage) -> Array[float]:
	var places: Array[float] = []
	var strike: HeroStrike = _own_strike()
	var began: float = strike.began
	while strike.began == began and strike.stage <= stage and strike.stage != HeroStrike.Stage.REST:
		if canvas.visible:
			places.append((canvas.position.x - strike.from.x) * _side)
		_play_frame()
	return places


## Two frames into a strike of the Reaper's: how many pixels the mist that takes it is from where
## it is drawn; INF for no mist.
func _mist_rises_off() -> float:
	for i: int in 2:
		_play_frame()
	var bank := _own_strike().get_node("Mist") as Node2D
	return absf(bank.position.x - _where_shown().x) if bank.visible else INF


## Those of [param frames] in which the strike was at [param stage].
static func _at_stage(frames: Array[StrikeFrame], stage: HeroStrike.Stage) -> Array[StrikeFrame]:
	return frames.filter(func(frame: StrikeFrame) -> bool: return frame.stage == stage)


## The strike is half way to the one it is for.
func _half_way(frame: StrikeFrame) -> bool:
	return frame.stage == HeroStrike.Stage.OUT and frame.share >= 0.5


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


## The room in the world's pixels of what [param canvas] has drawn, as the renderer has it: headless
## Godot paints nothing, but it knows that. Empty for one that is not seen, or drew nothing.
func _drawn_on(canvas: Node2D) -> Rect2:
	if not canvas.is_visible_in_tree():
		return Rect2()
	var drawn: Rect2 = RenderingServer.debug_canvas_item_get_rect(canvas.get_canvas_item())
	return _world.global_transform.affine_inverse() * canvas.global_transform * drawn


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


## [param spot] from the hero's feet, ahead of it above 0.
func _ahead_of_the_hero(spot: Vector2) -> Vector2:
	return (spot - _striker().position) * Vector2(_striker().seat.facing, 1.0)


## Where what the hero strikes with is seen: what it throws, the middle of the lamb, or the Reaper
## itself; INF for one in the mist.
func _where_shown() -> Vector2:
	var strike: HeroStrike = _own_strike()
	if strike is ShepherdStrike:
		return strike.at - Vector2((strike as ShepherdStrike).lamb.scale.x * 4.0, 0.0)
	if strike.class_id() != &"reaper":
		return strike.at
	var seen: bool = (_striker().get_node("Mirror") as Node2D).visible
	return _striker().position + _set_aside(_striker()) if seen else Vector2.INF


## Where, ahead of its feet, [param class_id]'s hero has what it strikes with as its wind-up ends.
func _where_it_sets_out(class_id: StringName) -> Vector2:
	_stand_off(class_id, 4.0)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	var spot: Vector2 = Vector2.ZERO
	while _own_strike().stage == HeroStrike.Stage.WINDING:
		spot = _ahead_of_the_hero(_where_shown())
		_play_frame()
	return spot


## Where that is at home, as its hero stands now.
func _home_now() -> Vector2:
	var strike: HeroStrike = _own_strike()
	var ahead := Vector2(_striker().seat.facing, 0.0)
	match strike.class_id():
		&"shellback":
			return strike.on_figure(&"arm", ShellbackStrike.ON_ARM) + ahead * 6.0
		&"clockmaker":
			return strike.on_figure(&"weapon", Vector2(23, 12))
		&"reaper":
			return _striker().position
		&"shepherd":
			return _striker().companion.place() - ahead * 4.0
	return _striker().companion.place() + ahead * 3.0


## Whether what the hero strikes with is out again, in a strike after the one that began on tick
## [param began]; the Reaper, which goes from one to the next in the mist, beside that one.
func _is_struck_again(began: float) -> bool:
	var strike: HeroStrike = _own_strike()
	var out: HeroStrike.Stage = HeroStrike.Stage.OUT
	if strike.class_id() == &"reaper":
		out = HeroStrike.Stage.BACK
	return strike.began != began and strike.stage == out


## The world hears of an event of [param kind] of the hero's in the next frame.
func _hear_of(kind: SimEvent.Kind) -> void:
	var event := SimEvent.new(kind, _sim.tick, _user.id, _aim.id)
	event.ability_id = &"cleave" if kind == SimEvent.Kind.ABILITY_STARTED else &""
	_sim._events.append(event)


## The monster stuns the hero for longer than a test lasts.
func _stun() -> void:
	var held := AbilityEffect.new()
	held.does = AbilityEffect.Does.STATUS
	held.status = AbilityEffect.Status.STUNNED
	held.seconds = 5.0
	BattleStatuses.apply(_battle, _aim, _user, held, &"")


## The simulation goes on unseen for longer than the world plays after.
func _stall() -> void:
	for i: int in World.STALL_TICKS + 1:
		_sim.step()


## The one the hero strikes at falls to somebody else.
func _fell_the_target() -> void:
	_battle._die(_aim)


## The hero's target falls to another, and it walks to the next, out of its reach.
func _walk_on() -> void:
	_fell_the_target()
	_other.x += 4.0 * _side
	_user.move_speed = 2.5


## The last monsters fall to others, and the party goes on.
func _end_the_fight() -> void:
	for monster: Combatant in _battle.monsters:
		if monster.is_alive():
			_battle._die(monster)


## How many pixels past what the hero throws the furthest of [param picture] is.
func _reaches_past(picture: Dictionary[Vector2i, Color]) -> float:
	var most: float = -INF
	for pixel: Vector2i in picture:
		most = maxf(most, (pixel.x + 0.5 - _own_strike().at.x) * _side)
	return most


## Whether pixels of [param picture] join [param from] and [param to]: two of them or fewer from
## one to the next.
static func _joins(picture: Dictionary[Vector2i, Color], from: Vector2, to: Vector2) -> bool:
	var gap: int = 0
	for i: int in int(from.distance_to(to)):
		var spot := Vector2i(from.move_toward(to, i).round())
		var lit: bool = false
		for beside: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN]:
			lit = lit or picture.has(spot + beside)
		gap = 0 if lit else gap + 1
		if gap > 2:
			return false
	return true


## Plays frames, each drawn, until the hero's strike is at [param stage].
func _play_drawn(stage: HeroStrike.Stage) -> void:
	for i: int in 60 * _tick_frames:
		if _own_strike().stage == stage:
			return
		_play_frame()
		await get_tree().process_frame
	fail_test("its strike never came to stage %d" % stage)
