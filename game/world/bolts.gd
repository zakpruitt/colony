class_name Bolts
extends RefCounted
## The shots and heals in flight in the [World]: launched from the events onto its effects layer,
## kept on their targets as those move, and gone as they arrive.
##
## The hero of a class that draws its own strike ([HeroStrike], looked for by the class's id as the
## world is made) throws no bolt. Such a strike is told of here: its wind-up, its shot, its landing,
## what takes its point and what takes its hero. A strike it cannot show is a bolt like any other.

## Seen before the next tick is stepped, a tick never looks quite over: what lands on the next one
## has not landed.
const LAST_PART: float = 0.99

## The bolts in flight, oldest first. Read it; the bolts are launched and freed here.
var flying: Array[Bolt] = []
## The strikes whose shot has landed in this frame: they flash as a bolt does ([BoltTrails]).
var landed: Array[HeroStrike] = []

var _world: World
## The bolts launched since they were last flown: they are placed, not moved, in their first frame.
var _new: Array[Bolt] = []
## The strikes of the classes that draw their own, by class id, and those with something to show.
var _strikes: Dictionary[StringName, HeroStrike] = {}
var _shown: Array[HeroStrike] = []
## The tick last shown, and how much of the next has gone by.
var _tick: int = 0
var _part: float = 0.0


func _init(world: World) -> void:
	_world = world
	_tick = world.simulation.tick
	for class_id: StringName in Content.hero_class_ids():
		var script: GDScript = HeroStrike.script_of(class_id)
		if script != null:
			var made: HeroStrike = script.new()
			put(made)


## Puts [param made] in the place of its class's strike, the one there freed: a test's stand-in.
func put(made: HeroStrike) -> void:
	var old: HeroStrike = strike_of(made.class_id())
	if old != null:
		_shown.erase(old)
		old.queue_free()
	_strikes[made.class_id()] = made
	made.setup(_world)


## The strike that class [param class_id] draws, or null for one that throws bolts.
func strike_of(class_id: StringName) -> HeroStrike:
	return _strikes.get(class_id, null)


## True when the class of the hero winding up in [param event], an ATTACK_STARTED, shows this
## strike itself, its hero's swing with it.
func wind_up(event: SimEvent) -> bool:
	var strike: HeroStrike = _strike_by(event.source_id)
	var battle: Battle = _world.simulation.expedition.battle
	if strike == null or battle == null:
		return false
	var striker: Combatant = battle.combatant(event.source_id)
	var struck: Combatant = battle.combatant(event.target_id)
	if striker == null or struck == null:
		return false
	return strike.begin(event, Battle.flight_of(striker, struck)) and _show(strike)


## Launches the shot of [param event], a PROJECTILE_LAUNCHED heard [param age] seconds late, from
## its shooter at its target: its class's strike has it, or it is a bolt; no bolt when either has
## no sprite or its flight is already over.
func launch(event: SimEvent, age: float) -> void:
	var strike: HeroStrike = _strike_by(event.source_id)
	if strike != null and strike.launch(event):
		_show(strike)
		return
	var source: CharacterSprite = _world.character(event.source_id)
	var target: CharacterSprite = _world.character(event.target_id)
	var flight: float = float(event.amount) / Simulation.TICKS_PER_SECOND
	if source == null or target == null or age >= flight:
		return
	var aim := Vector2(0, -World.AIM_HEIGHT)
	var bolt: Bolt = Bolt.launch(
		source.position + aim,
		target.position + aim,
		flight,
		age,
		HitColours.thrown_by(_world.simulation, event.source_id, _world.looks),
		event.target_id,
		event.flag
	)
	_world.effects_layer.add_child(bolt)
	flying.append(bolt)
	_new.append(bolt)


## Tells the strikes [param event] of the fight: a blow or a heal that is one's landing, who falls,
## and what takes one's hero.
func heard(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.MISSED, SimEvent.Kind.BLOW_WAITS:
			for strike: HeroStrike in _shown:
				if strike.hero == event.source_id and strike.is_landing(event):
					strike.land(event)
		SimEvent.Kind.DIED:
			for strike: HeroStrike in _shown:
				strike.fell(event.source_id)
		SimEvent.Kind.ABILITY_STARTED:
			_stop(event.source_id)
		SimEvent.Kind.STATUS_BEGAN:
			if event.status in AbilityEffect.HOLDING:
				_stop(event.target_id)


## Which way hero [param id] faces: the way it strikes until a strike of its class's own is over,
## and [param otherwise] at any other time and as it walks on.
func facing_of(id: int, otherwise: int) -> int:
	for strike: HeroStrike in _shown:
		if strike.hero == id and strike.stage != HeroStrike.Stage.REST and not strike.walks:
			return int(strike.way)
	return otherwise


## Moves the strikes on to the tick shown, [param delta] real seconds after the last frame, before
## the heroes move: what each borrows of its hero it asks for now. None goes on when the heroes are
## put where they are ([param snap]: after a stall, on another stage or in another area).
func advance_strikes(delta: float, snap: bool) -> void:
	var tick: int = _world.simulation.tick
	_part = minf(_part + delta * GamePace.TICKS_A_SECOND, LAST_PART) if tick == _tick else 0.0
	_tick = tick
	for strike: HeroStrike in _shown:
		if snap:
			strike.let_go()
		strike.advance(delta, tick + _part)
	for i: int in range(_shown.size() - 1, -1, -1):
		if _shown[i].is_still():
			_shown.remove_at(i)
		else:
			_shown[i].borrow()


## Moves every bolt on by [param delta] seconds toward where its target now is, or what has that
## inside, and frees those that had arrived. The strikes follow their heroes and their targets.
func fly(delta: float) -> void:
	landed.clear()
	for strike: HeroStrike in _shown:
		strike.follow()
		if strike.arrived:
			strike.arrived = false
			landed.append(strike)
	if flying.is_empty():
		return  # most frames: nothing in flight, and nothing to copy
	for bolt: Bolt in flying.duplicate():
		if bolt.arrived():
			flying.erase(bolt)
			_world.effects_layer.remove_child(bolt)
			bolt.free()
			continue
		var target: CharacterSprite = _world.character(bolt.target_id)
		if target != null:
			bolt.to = target.loans.seen_at(target.position + Vector2(0, -World.AIM_HEIGHT))
		bolt.advance(0.0 if _new.has(bolt) else delta)
	_new.clear()


## The fight is over: every bolt in flight vanishes, and what a hero's own strike has out goes home.
func clear() -> void:
	for class_id: StringName in _strikes:
		_strikes[class_id].fight_over()
	for bolt: Bolt in flying:
		_world.effects_layer.remove_child(bolt)
		bolt.free()
	flying.clear()
	_new.clear()


## The strike that the class of hero [param id] draws; null for a monster, or for a class that
## throws bolts.
func _strike_by(id: int) -> HeroStrike:
	if id >= Expedition.FIRST_MONSTER_ID:
		return null
	var striker: Hero = _world.simulation.party.hero(id)
	return strike_of(striker.class_id) if striker != null else null


## [param strike] has something to show from now on. True, for its caller to hand on.
func _show(strike: HeroStrike) -> bool:
	if not _shown.has(strike):
		_shown.append(strike)
	return true


## The strike of hero [param id] goes no further.
func _stop(id: int) -> void:
	for strike: HeroStrike in _shown:
		if strike.hero == id:
			strike.let_go()
