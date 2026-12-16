class_name PetView
extends RefCounted
## The fielded pet, held by the [World] as [member World.pet]: the figure of the pet
## [member Simulation.pets] has going down ([member Pets.fielded]), trailing the last hero.
##
## Each frame with a pet on show (or one coming or going) the world calls [method advance] after
## it has placed the heroes. The pet's place ([method place]) is a tile behind the last hero on
## its floor: one more place in the party's line along the stage's course while it goes, so it
## takes the corners and ladders the heroes take; behind the hindmost hero in a fight; at the
## doorway while the party changes stage; by the fire while it rests at its camp; and by the
## fallen while it is down. The figure heads for where its place was [constant LAG] seconds earlier,
## so it catches up a moment after the party moves or turns; a stall or an arrival puts it there.
##
## A pet fielded as it happens fades in at its place, and one swapped or sent back fades out where
## it stands, over [constant RosterArrivals.FADE_SECONDS], as heroes do; seen late, the change is
## at once. The figures are added, hidden and taken away by [member World.cast]. With no pet
## fielded there is no figure and nothing to do. It hears [constant SimEvent.Kind.PET_FIELDED] and
## [constant SimEvent.Kind.PET_ACTED] and nothing else: a help it may animate plays on the figure
## and sends the pet's shot ([PetEffects]). A fight keeps the pet it began with, so a pet swapped
## in during a fight shows no help until the next fight: the help of the one it replaced, still
## heard, names a pet no longer shown and plays nothing.

## What the figures' habits are drawn from: the view's own seed.
const SEED: int = 24001
## Seconds the pet's place lags the party's.
const LAG: float = 0.12
## Further than this from its place, in pixels, the pet runs straight for it: left behind (a
## ladder the party has left, a fight it has run to), it catches up.
const CATCH_UP: float = 2.0 * World.TILE
## How many places left behind the trail holds: past it (over 500 frames a second) the oldest
## is let go and the lag is a little shorter.
const TRAIL_KEPT: int = 64
## Seconds a pet takes to fade in or out.
const FADE_SECONDS: float = RosterArrivals.FADE_SECONDS
## How far from the fire's middle the pet sits, on the side away from the way ahead, in pixels.
const BY_THE_FIRE: float = 7.0
## How far behind the hero it follows it stands, in pixels.
const BEHIND: float = World.TILE
## Where a shot leaves the pet, over its feet.
const SHOT_FROM: Vector2 = Vector2(0.0, -6.0)

## What [method gone] answers on a frame when no figure has faded out.
static var _none_gone: Array[PetFigure] = []

## The pet on show, or &"".
var shown: StringName = &""

var _world: World
var _figure: PetFigure
## Figures swapped out or sent back, fading where they stand until gone.
var _leaving: Array[PetFigure] = []
## True when the change of pet was heard as it happened: it fades rather than appears.
var _fresh: bool = false
## The places the pet has been sent to over the last [constant LAG] seconds and when each was,
## by [member _clock]: a ring of [constant TRAIL_KEPT], [member _trail_count] of them kept from
## [member _trail_oldest] on.
var _trail: PackedVector2Array = []
var _trail_times: PackedFloat64Array = []
var _trail_oldest: int = 0
var _trail_count: int = 0
var _clock: float = 0.0
var _place: Vector2 = Vector2.ZERO
## The ladders of the level shown, made once a level.
var _ladders: Array[Rect2i] = []
var _ladders_of: LabyrinthLevel


## Listens to [param world]'s pet events. The world calls it once, in its setup.
func setup(world: World) -> void:
	_world = world
	_trail.resize(TRAIL_KEPT)
	_trail_times.resize(TRAIL_KEPT)
	world.listeners.hear(_on_sim_event, [SimEvent.Kind.PET_FIELDED, SimEvent.Kind.PET_ACTED])


## The pet's figure, or null.
func figure() -> Node2D:
	return _figure


## Where the pet goes this frame, in world pixels (feet).
func place() -> Vector2:
	return _place


## How many figures are fading out.
func leaving() -> int:
	return _leaving.size()


## How many figures there are to show: the pet's and those fading out ([method figure_at]).
func figure_count() -> int:
	return _leaving.size() + (1 if _figure != null else 0)


## Figure [param index] of [method figure_count]: those fading out first, then the pet's.
func figure_at(index: int) -> PetFigure:
	return _leaving[index] if index < _leaving.size() else _figure


## Takes away the figures faded out, for [member World.cast] to free. A frame with none gone,
## most frames, makes no array: it answers one shared empty one, which the caller only reads.
func gone() -> Array[PetFigure]:
	var any: bool = false
	for fading: PetFigure in _leaving:
		any = any or fading.shown <= 0.0
	if not any:
		return _none_gone
	var done: Array[PetFigure] = []
	for i: int in range(_leaving.size() - 1, -1, -1):
		if _leaving[i].shown <= 0.0:
			done.append(_leaving[i])
			_leaving.remove_at(i)
	return done


## True when there is anything to do this frame: a pet on show, coming or going.
func busy() -> bool:
	return _figure != null or not _leaving.is_empty() or shown != _world.simulation.pets.fielded


## Moves the pet on by [param delta] real seconds; with [param snap] (a stall, an arrival) it is
## put in its place at once and whatever it played is over.
func advance(delta: float, snap: bool) -> void:
	_clock += delta
	var wanted: StringName = _world.simulation.pets.fielded
	if wanted != shown:
		_swap(wanted, _fresh and not snap)
	_fresh = false
	var fade: float = delta / FADE_SECONDS
	for fading: PetFigure in _leaving:
		fading.shown = 0.0 if snap else maxf(fading.shown - fade, 0.0)
		fading.advance(delta, false)
	if _figure == null:
		return
	_figure.shown = 1.0 if snap else minf(_figure.shown + fade, 1.0)
	_place = _goal()
	var heading: Vector2 = _lagged(_place, snap)
	if _figure.position.distance_to(_place) > CATCH_UP:
		heading = _place
	var from: Vector2 = _figure.position
	if snap:
		_figure.position = _place
		_figure.calm()
	else:
		_figure.position = _moved(from, heading, delta * GamePace.RATE)
	var gap: Vector2 = heading - _figure.position
	var moving: bool = gap.length() > World.MOVING_GAP
	var expedition: Expedition = _world.simulation.expedition
	var camping: bool = expedition.state == Expedition.State.RESTING and _world.camp.is_shown()
	_figure.sitting = camping and not moving
	if absf(gap.x) > World.MOVING_GAP:
		_figure.face(1 if gap.x > 0.0 else -1)
	elif camping:
		_figure.face(1 if _world.camp.fire_feet().x >= _figure.position.x else -1)
	else:
		_figure.face(PartyPlaces.world_facing(expedition))
	_figure.advance(delta, moving)


func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.PET_FIELDED:
		_fresh = _world.may_animate(event)
	elif _figure != null and event.ability_id == shown and _world.may_animate(event):
		_figure.act()
		var from: Vector2 = _figure.position + _world.cast.position + SHOT_FROM
		PetEffects.play(_world, shown, from, event.target_id)


## Shows pet [param wanted] (&"" for none) in place of the one shown, fading ([param fades]) or
## at once.
func _swap(wanted: StringName, fades: bool) -> void:
	if _figure != null:
		_figure.calm()
		if not fades:
			_figure.shown = 0.0  # the cast frees it this frame
		_leaving.append(_figure)
	_figure = null
	shown = wanted
	_trail_count = 0
	if wanted == &"":
		return
	_figure = PetFigure.create(wanted, SEED)
	if _figure == null:
		return
	_figure.fx = _world.fx
	_figure.shown = 0.0 if fades else 1.0
	_place = _goal()
	_figure.position = _place
	_figure.face(PartyPlaces.world_facing(_world.simulation.expedition))
	_figure.advance(0.0, false)


## Where the pet is to stand now: see the class's description.
func _goal() -> Vector2:
	var simulation: Simulation = _world.simulation
	var expedition: Expedition = simulation.expedition
	var heroes: Array[Hero] = simulation.party.heroes
	var ahead: int = PartyPlaces.world_facing(expedition)
	var state: Expedition.State = expedition.state
	var goal: Vector2 = _place
	if heroes.is_empty():
		pass
	elif state == Expedition.State.RESTING and _world.camp.is_shown():
		goal = _world.camp.fire_feet() - Vector2(ahead * BY_THE_FIRE, 0.0)
	elif state == Expedition.State.REVIVING:
		goal = _behind(_world.feet_position(heroes[heroes.size() - 1].id), ahead)
	elif state == Expedition.State.FIGHTING or state == Expedition.State.JOURNEYING:
		goal = _behind_the_hindmost(heroes, ahead)
	elif state == Expedition.State.CLIMBING and _world.shown_stage() > 0:
		goal = _world.party_feet.door()
	else:
		goal = WorldPlaces.feet(PartyPlaces.of(expedition, -1, heroes.size()))
	return goal


## A tile behind the hero whose place is furthest back, the way the party faces ([param ahead]).
func _behind_the_hindmost(heroes: Array[Hero], ahead: int) -> Vector2:
	var goals: Dictionary[int, Vector2] = _world.cast.goals
	var hindmost: Vector2 = Vector2(INF, INF)
	for hero: Hero in heroes:
		var at: Vector2 = goals.get(hero.id, Vector2(INF, INF))
		if at.is_finite() and (not hindmost.is_finite() or at.x * ahead < hindmost.x * ahead):
			hindmost = at
	return _behind(hindmost, ahead) if hindmost.is_finite() else _place


## A tile behind [param feet] the way the party faces ([param ahead]), if that is open; else
## [param feet] itself.
func _behind(feet: Vector2, ahead: int) -> Vector2:
	var there: Vector2 = feet - Vector2(ahead * BEHIND, 0.0)
	var row: int = ceili((there.y - World.SETTLE) / World.TILE) - 1
	var tile := Vector2i(floori(there.x / World.TILE), row)
	return there if _world.labyrinth_view.is_open(tile) else feet


## Where the pet was sent [constant LAG] seconds ago, keeping [param goal] as now's; with
## [param snap], [param goal] itself, the trail begun anew.
func _lagged(goal: Vector2, snap: bool) -> Vector2:
	if snap:
		_trail_count = 0
	var slot: int = (_trail_oldest + _trail_count) % TRAIL_KEPT
	if _trail_count == TRAIL_KEPT:
		_trail_oldest = (_trail_oldest + 1) % TRAIL_KEPT
	else:
		_trail_count += 1
	_trail[slot] = goal
	_trail_times[slot] = _clock
	while _trail_count > 1:
		var next: int = (_trail_oldest + 1) % TRAIL_KEPT
		if _trail_times[next] > _clock - LAG:
			break
		_trail_oldest = next
		_trail_count -= 1
	return _trail[_trail_oldest]


## One frame's move from [param from] to [param heading] over [param game_delta] seconds of game
## time, on the floors and ladders of the stage shown, as a hero moves.
func _moved(from: Vector2, heading: Vector2, game_delta: float) -> Vector2:
	var level: LabyrinthLevel = _world.simulation.labyrinth.level(maxi(_world.shown_stage(), 1))
	if level != _ladders_of:
		_ladders_of = level
		_ladders = level.ladders + level.side_ladders()
	var climbing: bool = _world.simulation.expedition.state == Expedition.State.CLIMBING
	if _ladders.is_empty():
		return LadderRoute.step(from, heading, game_delta, climbing)
	return LadderRoute.eased(_ladders, from, heading, game_delta)
