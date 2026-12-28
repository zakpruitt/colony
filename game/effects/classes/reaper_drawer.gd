class_name ReaperDrawer
extends ClassDrawer
## The looks of the Reaper's abilities: mist, corn, a blade full of light and a moon. Each ability's
## look is a [ReaperLook] of its own, which this hands the ability's events and acts to; here is
## what the four share: the canvas behind the figures ([ReaperBehind]), the mist that lies over the
## enemies ([ReaperFog]), where those have their eyes ([ReaperEyes]) and which act has the Reaper's
## own figure ([method take_figure]).

## What of the fight each look hears, whoever's it is: a blow that hit nobody.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.MISSED]

## The mist over the enemies. It lies there in a frame in which a look asks for it.
var fog := ReaperFog.new()
var eyes := ReaperEyes.new()

var _behind := ReaperBehind.new()
## The act that has each Reaper's figure, by its id.
var _holding: Dictionary[int, Act] = {}


func _init() -> void:
	_book_asks_middles = true
	add_look(ReaperOutOfTheMist.ID, ReaperOutOfTheMist.new(self))
	add_look(ReaperSowAndReap.ID, ReaperSowAndReap.new(self))
	add_look(ReaperLastStraw.ID, ReaperLastStraw.new(self))
	add_look(ReaperHarvestMoon.ID, ReaperHarvestMoon.new(self))


func class_id() -> StringName:
	return &"reaper"


func setup(stage: World) -> void:
	fog.lie_under(self)
	add_child(fog)
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)


## The mist nobody has asked for by the end of the frame is gone.
func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	fog.end_frame(delta * GamePace.RATE)


func clear() -> void:
	super()
	_holding.clear()


## Stunned or fallen, it has its figure back, and a moon on its way up goes no further.
func lost(id: int) -> void:
	super(id)
	_holding.erase(id)
	(_looks[ReaperHarvestMoon.ID] as ReaperHarvestMoon).broken_off(id)


func fight_over() -> void:
	super()
	_holding.clear()


## Begins an act as every drawer does. One aimed at nobody but its own hero, as each later landing
## is, faces the way that one's figure does.
func begin(look: StringName, event: SimEvent, life: float) -> Act:
	var act: Act = super(look, event, life)
	var sprite: CharacterSprite = _world.character(act.source)
	if sprite != null and (act.target < 0 or act.target == act.source):
		act.facing = sprite.seat.facing
	return act


## [param act] has the figure of its Reaper from now on: until that is stunned or falls, begins
## another ability, or the fight ends.
func take_figure(act: Act) -> void:
	_holding[act.source] = act


## The sprite of the Reaper of [param act] while the act has its figure, else null.
func figure_of(act: Act) -> CharacterSprite:
	var has_it: bool = _holding.get(act.source, null) == act and standing(act.source)
	return _world.character(act.source) if has_it else null


func _started(event: SimEvent, ability: AbilityDef) -> void:
	_holding.erase(event.source_id)
	super(event, ability)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_learn_their_eyes()
	elif event.kind in HEARD and _world.may_animate(event):
		for ability_id: StringName in _looks:
			(_looks[ability_id] as ReaperLook).heard(event)


func _learn_their_eyes() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null:
		return
	for monster: Combatant in battle.monsters:
		var sprite: CharacterSprite = _world.character(monster.id)
		if sprite != null:
			eyes.learn(sprite)


func _draw() -> void:
	super()
	_behind.queue_redraw()
