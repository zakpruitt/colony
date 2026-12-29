class_name ReaperDrawer
extends ClassDrawer
## The looks of the Reaper's abilities: mist, corn, a blade full of light and a moon. Each ability's
## look is a [ReaperLook] of its own, which this hands the ability's events and acts to; here is
## what the four share: the canvas behind the figures ([ReaperBehind]), the mist that lies over the
## enemies ([ReaperFog]) and where those have their eyes ([ReaperEyes]).

## What of the fight each look hears, whoever's it is: a blow that hit nobody.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.MISSED]

## The mist over the enemies. It lies there in a frame in which a look asks for it.
var fog := ReaperFog.new()
var eyes := ReaperEyes.new()

var _behind := ReaperBehind.new()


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


## A moon on its way up goes no further.
func lost(id: int) -> void:
	super(id)
	(_looks[ReaperHarvestMoon.ID] as ReaperHarvestMoon).broken_off(id)


## Nor when it is another ability that begins. When whoever a wind-up was for falls, the next begins
## with nothing told between: what the first has up ends here, once the next has had it to go on
## from.
func _started(event: SimEvent, ability: AbilityDef) -> void:
	if event.ability_id != ReaperHarvestMoon.ID:
		(_looks[ReaperHarvestMoon.ID] as ReaperHarvestMoon).broken_off(event.source_id)
	var given_up: Array = _winding.get(event.source_id, [])
	_winding.erase(event.source_id)
	super(event, ability)
	for act: Act in given_up:
		_acts.erase(act)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_look_them_over()
	elif event.kind in HEARD and _world.may_animate(event):
		for ability_id: StringName in _looks:
			(_looks[ability_id] as ReaperLook).heard(event)


## What the looks go by on the sheets of the others is read before anybody strikes: where the
## enemies have their eyes, how large their bodies are, and how large the heroes' weapons.
func _look_them_over() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null:
		return
	for fighter: Combatant in battle.fighters():
		var sprite: CharacterSprite = _world.character(fighter.id)
		if sprite == null:
			continue
		if battle.heroes.has(fighter):
			ReaperLook.box_of(sprite, ReaperLook.SCYTHE)
		else:
			ReaperLook.box_of(sprite, ReaperSowAndReap.BODY)
			eyes.learn(sprite)


func _draw() -> void:
	super()
	_behind.queue_redraw()
