extends PlayFixture
## Acceptance tests for specs/358-a-journey-turned-back-arrives-whole/spec.md. R3 is read by the
## reviewer; R5 is held by the world's older tests.

const SEEDS: Array[int] = [1, 2, 3]
const LEVEL: int = 8
const HOME: StringName = &"mossy_hollow"
const AWAY: StringName = &"claypits"
## Fights seen before the party leaves, so its monsters have been drawn, and after it arrives.
const FIGHTS_BEFORE: int = 2
const FIGHTS_AFTER: int = 3
## Game seconds on the way before the party is turned back.
const ON_THE_WAY: float = 3.0
## The simulation can move a monster many tiles in one tick, and its sprite runs there: into line as
## a fight begins (up to eight tiles), thrown back by a push, or spread over the room again when the
## party falls. Game seconds until the sprite has surely come to it.
const RUNNING: float = 1.0
## More frames than any wait here takes.
const LIMIT: int = 40_000
## A guardian's fight is watched for this many frames, once everyone is in it.
const WATCHED: int = 120
## Far more health than those frames can take.
const TOUGH: int = 10_000_000

## Where the simulation held each monster lately, by id: its place in tiles, by tick.
var _held_at: Dictionary[int, Dictionary] = {}

# --- Helpers -------------------------------------------------------------------


## Plays until [param count] fights have begun and the last of them is over, handing each frame to
## [param each]; false if that never comes.
func _play_fights(count: int, each: Callable = Callable()) -> bool:
	var begun: int = 0
	for i: int in LIMIT:
		if _has(_play_frame(), SimEvent.Kind.ENCOUNTER_STARTED):
			begun += 1
		if each.is_valid():
			each.call()
		if begun >= count and _sim.expedition.state != Expedition.State.FIGHTING:
			return true
	return false


## The furthest any hero is drawn from the place the simulation gives it, in pixels.
func _furthest_hero() -> float:
	var most: float = 0.0
	for hero: Hero in _sim.party.heroes:
		var gap: float = _world.character(hero.id).position.distance_to(_feet(hero.id))
		most = maxf(most, gap)
	return most


## Every living monster the simulation holds on the stage shown, by id.
func _monsters_held() -> Dictionary[int, Combatant]:
	var held: Dictionary[int, Combatant] = {}
	var run: Expedition = _sim.expedition
	var stage: int = _world.shown_stage()
	for room: int in _sim.labyrinth.level(stage).chambers.size():
		if run.chambers.is_populated(stage, room):
			for monster: Combatant in run.chambers.monsters_in(stage, room):
				held[monster.id] = monster
	if run.battle != null:
		for monster: Combatant in run.battle.monsters:
			held[monster.id] = monster
	return held


## How far, in pixels, a sprite at [param at] is from the stretch of floor the simulation held
## monster [param id], now at [param tile], in over the last [constant RUNNING] seconds: 0 on its
## way from one place to the next. Once the monster has stood that long, that is its place alone.
func _astray(id: int, tile: float, at: float) -> float:
	var places: Dictionary = _held_at.get_or_add(id, {})
	places[_sim.tick] = tile
	var low: float = tile
	var high: float = tile
	for tick: int in places.keys():
		# The place it was moved from, the tick before, counts for as long as it may be running.
		if _sim.tick - tick > ticks_in(RUNNING) + 1:
			places.erase(tick)
			continue
		var place: float = places[tick]
		low = minf(low, place)
		high = maxf(high, place)
	return maxf(maxf(low * TILE - at, at - high * TILE), 0.0)


## Notes in [param wrong] each monster drawn that is not one the simulation holds, or is drawn
## over a tile from where it has lately held it ([method _astray]); returns how many living ones
## were looked at.
func _note_monsters(wrong: Dictionary[String, bool]) -> int:
	var looked: int = 0
	var held: Dictionary[int, Combatant] = _monsters_held()
	for id: int in _world.cast.monsters:
		var sprite: CharacterSprite = _world.character(id)
		if sprite.is_dead():
			continue
		looked += 1
		if held.get(id, null) != _world.cast.monsters[id]:
			wrong["monster %d is not one the simulation holds" % id] = true
		elif _astray(id, held[id].x, sprite.position.x) > TILE:
			wrong["monster %d is over a tile off its place" % id] = true
	return looked


## Sends a party of [param seed_value] out of the area it starts in, back to it on the way if
## [param back], and looks at the arrival and the fights after it.
func _check_arrival(seed_value: int, back: bool) -> void:
	var what: String = "seed %d, %s" % [seed_value, "turned back" if back else "straight on"]
	var sim := Simulation.new(seed_value, Labyrinth.Shape.WINDING)
	sim.set_auto_push(false)
	raise_party(sim, LEVEL)
	_show(sim, false, true)
	_held_at.clear()
	sim.expedition.travel.open[AWAY] = true
	assert_true(_play_fights(FIGHTS_BEFORE), "%s: setup, two fights" % what)
	sim.set_destination(AWAY, 1)
	for i: int in LIMIT:
		_play_frame()
		if _sim.expedition.state == Expedition.State.JOURNEYING:
			break
	for i: int in ticks_in(ON_THE_WAY):
		_play_frame()
	assert_eq(_sim.expedition.state, Expedition.State.JOURNEYING, "%s: setup, on its way" % what)
	if back:
		sim.set_destination(HOME, 1)
	var told: Array[SimEvent] = []
	for i: int in LIMIT:
		told = _play_frame()
		if _sim.expedition.state != Expedition.State.JOURNEYING:
			break
	assert_true(_has(told, SimEvent.Kind.AREA_CHANGED), "%s: it arrives" % what)
	assert_eq(sim.expedition.place, HOME if back else AWAY, "%s: where it was sent" % what)
	assert_lte(_furthest_hero(), TILE, "%s: every hero at its place on the first frame" % what)
	var wrong: Dictionary[String, bool] = {}
	assert_gt(_note_monsters(wrong), 0, "%s: monsters wait" % what)
	var looked: Array[int] = [0]
	var fought: bool = _play_fights(
		FIGHTS_AFTER, func() -> void: looked[0] += _note_monsters(wrong)
	)
	assert_true(fought, "%s: three fights after" % what)
	assert_gt(looked[0], 0, "%s: with monsters drawn" % what)
	assert_eq(wrong.keys(), [] as Array[String], "%s: every monster is where it is" % what)


## The world in the first area's guardian's fight, nobody able to fall in the frames watched.
func _face_the_guardian() -> void:
	var sim := Simulation.new(SEEDS[0], Labyrinth.Shape.WINDING)
	raise_party(sim, LEVEL)
	before_guardian(sim, Content.area(HOME).guardian_stage)
	_show(sim)
	assert_true(_play_until(SimEvent.Kind.ENCOUNTER_STARTED), "setup: the fight begins")
	for fighter: Combatant in sim.expedition.battle.heroes + sim.expedition.battle.monsters:
		fighter.max_health = TOUGH
		fighter.health = TOUGH
	for i: int in WATCHED:
		_play_frame()


## The most times a sprite's tree is searched in one of the next [constant WATCHED] frames in
## which nothing is told (a blow's own effects may look at the sprite it lands on); -1 if every
## frame told of something. [param holds] is asked of each frame.
func _most_searches(holds: Callable) -> int:
	var most: int = -1
	for i: int in WATCHED:
		var before: int = SpriteBounds.searched
		var events: Array[SimEvent] = _play_frame()
		var held: bool = holds.call()
		assert_true(held, "setup: frame %d is the kind watched" % i)
		if events.is_empty():
			most = maxi(most, SpriteBounds.searched - before)
	return most


## Steps the rest shown to its end and begins another [param along] tiles further on, all before
## the world's next frame, [param late] ticks into the second rest.
func _rest_again(along: float, late: int = 0) -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	for i: int in 4:
		if _sim.expedition.state == Expedition.State.RESTING:
			_sim.step()
	assert_ne(_sim.expedition.state, Expedition.State.RESTING, "setup: the first rest ends")
	_sim.expedition._place(_sim.expedition.x + along)
	_start_rest()
	for i: int in late:
		_sim.step()


## The party, hurt, begins to rest where it stands, and the next frame is told so.
func _start_rest() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = maxi(1, hero.max_health() / 4)
	_sim.expedition._start_rest()
	_sim.step()
	assert_eq(_sim.expedition.state, Expedition.State.RESTING, "setup: the party rests")


## A camp set up and burning.
func _camped() -> void:
	_show(winding_simulation())
	_play_frame()
	_start_rest()
	for i: int in 60:
		_play_frame(false)
	assert_eq(_world.camp.setup_share(), 1.0, "setup: the first camp stands")


## The middle of the line the party stands in, in world pixels.
func _middle_of_the_line() -> float:
	var low: float = INF
	var high: float = -INF
	for hero: Hero in _sim.party.heroes:
		low = minf(low, _feet(hero.id).x)
		high = maxf(high, _feet(hero.id).x)
	return (low + high) / 2.0


## Where the camp's fire lights the cave, or INF when it does not.
func _fire_light() -> Vector2:
	for light: AmbienceLight in _world.ambience.lights():
		if light.kind == &"campfire" and light == _world.ambience._camp_light:
			return light.position
	return Vector2.INF


# --- R1 ------------------------------------------------------------------------


func test_r1_a_journey_turned_back_arrives_whole() -> void:
	for seed_value: int in SEEDS:
		_check_arrival(seed_value, true)


func test_r1_an_ordinary_journey_arrives_whole() -> void:
	for seed_value: int in SEEDS:
		_check_arrival(seed_value, false)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_guardians_fight_searches_no_sprite() -> void:
	_face_the_guardian()
	var most: int = _most_searches(
		func() -> bool: return GuardianSpacing.fighting_guardian(_sim) != null
	)
	assert_eq(most, 0, "sprites searched in a frame of the fight")


func test_r2_the_fallen_are_not_searched() -> void:
	_face_the_guardian()
	for hero: Combatant in _sim.expedition.battle.heroes:
		hero.health = 1
		_sim.party.hero(hero.id).health = 1
	assert_true(_play_until(SimEvent.Kind.PARTY_WIPED), "setup: the party falls")
	for i: int in WATCHED / 4:
		_play_frame()
	var lies: Callable = func() -> bool: return _world.fallen_party.is_lying(1)
	assert_eq(_most_searches(lies), 0, "sprites searched in a frame of the fallen")


## What the sprite keeps is what the search would find, on every figure and after a change of
## looks: the first part's sheet and the last's.
func test_r2_what_is_kept_is_what_is_found() -> void:
	var paths: Array[String] = []
	for id: StringName in Content.hero_class_ids():
		paths.append(HeroLooks.sheet_for(id, &""))
	for id: StringName in Content.monster_ids():
		paths.append("%s/%s.png" % [CharacterSprite.MONSTERS_DIR, id])
	for path: String in paths:
		var sprite: CharacterSprite = CharacterSprite.create(path)
		_check_kept(sprite, path)
		sprite.free()
	var skins: int = 0
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind != CosmeticDef.Kind.SKIN:
			continue
		skins += 1
		var sprite: CharacterSprite = CharacterSprite.for_hero(def.hero_class)
		sprite.look.skin = id
		_check_kept(sprite, def.skin_sheet())
		sprite.look.hat = HeroHat.ids()[0]
		assert_true(SpriteBounds.reach_key(sprite).begins_with(def.skin_sheet()), "%s: hatted" % id)
		sprite.look.hat = &""
		sprite.look.skin = &""
		_check_kept(sprite, HeroLooks.sheet_for(def.hero_class, &""))
		sprite.free()
	assert_gt(skins, 0, "skins were tried")


func _check_kept(sprite: CharacterSprite, path: String) -> void:
	assert_eq(SpriteBounds.reach_key(sprite), path, "kept")
	assert_eq(SpriteBounds.sheet_of(sprite).resource_path, path, "the first part's sheet")
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		var cut: AtlasTexture = part.texture as AtlasTexture
		if cut != null and cut.atlas != null and part.name != HeroHat.NODE_NAME:
			assert_eq(cut.atlas.resource_path, path, "%s's sheet" % part.name)


# --- R4 ------------------------------------------------------------------------


func test_r4_a_second_camp_in_one_frame_is_laid_out() -> void:
	_camped()
	var first: Vector2 = _world.camp.fire_feet()
	_rest_again(3.0)
	var told: Array[SimEvent] = _play_frame(false)
	assert_true(
		_has(told, SimEvent.Kind.REST_ENDED) and _has(told, SimEvent.Kind.REST_STARTED),
		"setup: one frame tells of both"
	)
	var fire: Vector2 = _world.camp.fire_feet()
	assert_gt(fire.distance_to(first), TILE, "the fire is not the first camp's")
	assert_almost_eq(fire.x, _middle_of_the_line(), 1.0, "but in the middle of the line now")
	assert_lt(_world.camp.setup_share(), 1.0, "and this camp is set up in its turn")
	assert_eq(_fire_light(), Vector2.INF, "the first fire's light is out")
	for i: int in 60:
		_play_frame(false)
	assert_eq(_world.camp.setup_share(), 1.0, "it stands")
	assert_eq(_fire_light(), fire - Vector2(0.0, CampView.LIGHT_RAISE), "and lights its place")


func test_r4_a_second_camp_seen_late_is_whole() -> void:
	_camped()
	_rest_again(3.0, World.STALL_TICKS + 2)
	_play_frame(false)
	assert_eq(_sim.expedition.state, Expedition.State.RESTING, "setup: still at rest")
	var fire: Vector2 = _world.camp.fire_feet()
	assert_almost_eq(fire.x, _middle_of_the_line(), 1.0, "the fire is in the line's middle")
	assert_eq(_world.camp.setup_share(), 1.0, "whole at once")
	assert_eq(_fire_light(), fire - Vector2(0.0, CampView.LIGHT_RAISE), "its light with it")
