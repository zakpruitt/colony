class_name GuardianLook
extends RefCounted
## How one monster's move is shown, from its wind-up to what it leaves behind. [GuardianLooks]
## tells it what the simulation says of the move, and everything it shows is a node of the
## world's [FxPool] ([FxMove]) that moves by itself: a look's own work in a frame is
## [method settle].
##
## The wind-up is the same for all: light gathers on the monster ([FxGather]) and the floor is
## marked under each hero the move would strike ([method _mark_floor]). A move extends this in a
## file of its own and says what its landing is ([method _land], [method _strike],
## [method _leave]) and is a row of [constant GuardianLooks.SCRIPTS].

## The pool's budgets: what a wind-up shows, a landing, and what it leaves on the heroes.
const TELL: StringName = &"guardian_tell"
const LANDING: StringName = &"guardian_landing"
const CLING: StringName = &"guardian_cling"

var _world: World
## The light of the area the fight is in, read as a wind-up or a landing begins.
var _light: DeepglowTone
var _ability: AbilityDef
## The fighter winding up, -1 while none does, and whom the move is or was last aimed at.
var _source: int = -1
var _aim: int = -1
## Who landed the move last, and the tick it did.
var _landed_by: int = -1
var _landed_tick: int = -1


## Call once: shows [param ability_id] in [param world].
func setup(world: World, ability_id: StringName) -> void:
	_world = world
	_ability = Content.ability(ability_id)


## A wind-up begins ([param event], its ABILITY_STARTED).
func started(event: SimEvent) -> void:
	lost()
	var sprite: CharacterSprite = _world.character(event.source_id)
	var age: int = _world.simulation.tick - event.tick
	var seconds: float = GamePace.real_of_ticks(event.amount - age)
	if sprite == null or seconds <= 0.0:
		return
	_source = event.source_id
	_aim = event.target_id
	_light = Deepglow.of_area(_world.simulation.expedition.place)
	var gathering := FxGather.new()
	gathering.name = "Gather"
	gathering.gather(sprite, _light, seconds)
	_world.fx.add(gathering, TELL)
	_mark_floor(seconds)


## The move lands ([param event], its ABILITY_USED).
func landed(event: SimEvent) -> void:
	for piece: Node2D in _world.fx.nodes(TELL):
		(piece as FxTelling).land()
	_source = -1
	_aim = event.target_id
	_landed_by = event.source_id
	_landed_tick = event.tick
	_light = Deepglow.of_area(_world.simulation.expedition.place)
	var sprite: CharacterSprite = _world.character(event.source_id)
	if sprite != null:
		_land(sprite)


## Hears a blow: one of the move's own, in the tick it landed, is shown on the hero it struck, a
## shielded one too.
func blow(event: SimEvent) -> void:
	if event.source_id == _landed_by and event.tick == _landed_tick:
		_strike(event.target_id)


## The move has left a status on a hero ([param event], its STATUS_BEGAN).
func left(event: SimEvent) -> void:
	_leave(event)


## A status has ended ([param event], its STATUS_ENDED): what clings for it is let go.
func ended(event: SimEvent) -> void:
	for effect: AbilityEffect in _ability.effects:
		if effect.does == AbilityEffect.Does.STATUS and effect.status == event.status:
			var clinging: FxCling = _clinging_to(event.target_id)
			if clinging != null:
				clinging.let_go()


## Call each frame, once the frame's events are told: a wind-up that is over in the battle and was
## not told as landed struck nobody, and is lost, the monster's own swing with it.
func settle() -> void:
	if _source < 0:
		return
	var battle: Battle = _world.simulation.expedition.battle
	var user: Combatant = battle.combatant(_source) if battle != null else null
	if user != null and user.state == Combatant.State.WINDUP and user.pending_action == _ability:
		return
	var sprite: CharacterSprite = _world.character(_source)
	if sprite != null:
		sprite.cancel_attack()
		sprite.play_move(&"", 0.0)
	lost()


## True while fighter [param id] winds the move up, or is whom it is aimed at.
func hangs_on(id: int) -> bool:
	return _source >= 0 and (id == _source or id == _aim)


## The wind-up came to nothing: what told of it fades.
func lost() -> void:
	if _source < 0:
		return
	_source = -1
	for piece: Node2D in _world.fx.nodes(TELL):
		(piece as FxTelling).lose()


## Fighter [param id] has fallen: when it was the one that landed the move, what is left of the
## landing goes with it, the shake too.
func fallen(id: int) -> void:
	if id != _landed_by:
		return
	_landed_by = -1
	for piece: Node2D in _world.fx.nodes(LANDING):
		_world.fx.remove(piece)


## The fight is over: nothing more is coming, and what it left on the heroes goes.
func fight_over() -> void:
	lost()
	for clinging: Node2D in _world.fx.nodes(CLING):
		(clinging as FxCling).let_go()


## Everything of it goes at once: the world shows another place, or has skipped ahead.
func clear() -> void:
	_source = -1
	for budget: StringName in [TELL, LANDING, CLING]:
		for piece: Node2D in _world.fx.nodes(budget):
			_world.fx.remove(piece)


# --- What a move says of itself -------------------------------------------------


## Marks the floor for a blow [param seconds] away: under each hero in the fight.
func _mark_floor(seconds: float) -> void:
	for hero: Combatant in _world.simulation.expedition.battle.heroes:
		if _world.character(hero.id) == null:
			continue
		var made := FxFloorMark.new()
		made.name = "FloorMark"
		made.mark(_world, _source, hero.id, _ability, _light, seconds)
		_world.fx.add(made, TELL)


## The move has landed; its monster is shown as [param _sprite].
func _land(_sprite: CharacterSprite) -> void:
	pass


## The landing has struck hero [param _hero_id], who may have fallen to it: a piece that runs
## through the party is drawn as far as each it is told of here.
func _strike(_hero_id: int) -> void:
	pass


## The landing has left the status of [param _event] on its target.
func _leave(_event: SimEvent) -> void:
	pass


# --- For the moves --------------------------------------------------------------


## True while the pool holds [param piece], one a look has kept: it may have been freed since, and
## a freed node handed to a typed parameter ([method FxPool.has]) is an error.
func _holds(piece: Variant) -> bool:
	return is_instance_valid(piece) and _world.fx.has(piece as Node2D)


## Puts [param piece] on the effects layer as a part of the landing.
func _show_landing(piece: FxMove, called: String) -> void:
	piece.name = called
	_world.fx.add(piece, LANDING)


## Hangs [param kind] in [param colours] on the hero [param event] put a status on, for as long as
## it lasts; what hangs there already goes on.
func _hang(event: SimEvent, kind: FxCling.Kind, colours: PackedColorArray) -> void:
	if _world.character(event.target_id) == null:
		return
	var seconds: float = GamePace.real_of_ticks(event.amount)
	var clinging: FxCling = _clinging_to(event.target_id)
	if clinging != null:
		clinging.renew(seconds)
		return
	clinging = FxCling.new()
	clinging.name = "Cling"
	clinging.cling(_world, event.target_id, kind, colours, seconds)
	_world.fx.add(clinging, CLING)


func _clinging_to(hero_id: int) -> FxCling:
	if _world.fx.count(CLING) == 0:
		return null
	for clinging: Node2D in _world.fx.nodes(CLING):
		if (clinging as FxCling).hero_id == hero_id:
			return clinging as FxCling
	return null
