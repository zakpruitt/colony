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


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_look_them_over()
	elif event.kind in HEARD and _world.may_animate(event):
		for ability_id: StringName in _looks:
			(_looks[ability_id] as ReaperLook).heard(event)


## What the looks go by on the sheets of the others is read before anybody strikes: how large each
## of them is, part by part, and where the enemies have their eyes.
func _look_them_over() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null:
		return
	for fighter: Combatant in battle.fighters():
		var sprite: CharacterSprite = _world.character(fighter.id)
		if sprite == null:
			continue
		SpriteBounds.box_of(sprite)
		if not battle.heroes.has(fighter):
			eyes.learn(sprite)


func _draw() -> void:
	super()
	_behind.queue_redraw()
