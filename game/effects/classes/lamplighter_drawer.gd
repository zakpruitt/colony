class_name LamplighterDrawer
extends ClassDrawer
## The looks of the Lamplighter's abilities: light that it lends to the others. Each is a
## [LamplighterLook] of its own, which this hands the ability's events and acts to. Here is what
## they share: the canvas behind the figures ([LamplighterBehind]), and that each hears of the blows
## that land and miss while anything of the drawer's shows.
##
## As a fight begins it reads where light lies on what each hero holds ([LamplighterWeapons]), so
## that nothing is read in the fight.

## What of the fight each look hears, whoever's it is.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.MISSED]

var _behind := LamplighterBehind.new()


func _init() -> void:
	_book_asks_middles = true
	add_look(LamplighterLitGround.ID, LamplighterLitGround.new(self))


func class_id() -> StringName:
	return &"lamplighter"


func setup(stage: World) -> void:
	LamplighterPool.work_out()
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_read_weapons()
	elif event.kind in HEARD and not _acts.is_empty() and _world.may_animate(event):
		for look: AbilityLook in _looks.values():
			(look as LamplighterLook).heard(event)


## Reads what each hero of the party holds, if one of the class is among them.
func _read_weapons() -> void:
	var heroes: Array[Hero] = _world.simulation.party.heroes
	for hero: Hero in heroes:
		if hero.class_id != class_id():
			continue
		for each: Hero in heroes:
			LamplighterWeapons.learn(_world.character(each.id))
		return


func _draw() -> void:
	super()
	_behind.queue_redraw()
