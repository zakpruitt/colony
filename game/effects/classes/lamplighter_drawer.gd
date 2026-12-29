class_name LamplighterDrawer
extends ClassDrawer
## The looks of the Lamplighter's abilities: light that it lends to the others. Each is a
## [LamplighterLook] of its own, which this hands the ability's events and acts to. Here is what
## they share: the canvas behind the figures ([LamplighterBehind]), and that each hears of the blows
## that land and miss while anything of the drawer's shows.
##
## As a fight begins it reads where light lies on what each hero holds ([LamplighterWeapons]) and
## what its looks find on each monster ([LamplighterBody]), so that nothing is read in the fight.
##
## What a look began in a wind-up that comes to nothing, as its hero is stunned or falls, its target
## falls or the fight ends, is ended by the look ([method LamplighterLook.in_vain]).

## What of the fight each look hears, whoever's it is.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.MISSED]

## Knows whose weapon shines in its light.
var lit_ground: LamplighterLitGround

var _behind := LamplighterBehind.new()


func _init() -> void:
	_book_asks_middles = true
	lit_ground = LamplighterLitGround.new(self)
	add_look(LamplighterLitGround.ID, lit_ground)
	add_look(LamplighterMoths.ID, LamplighterMoths.new(self))
	add_look(LamplighterDazzle.ID, LamplighterDazzle.new(self))
	add_look(LamplighterPassTheFlame.ID, LamplighterPassTheFlame.new(self))


func class_id() -> StringName:
	return &"lamplighter"


func setup(stage: World) -> void:
	LamplighterPool.work_out()
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)


func lost(id: int) -> void:
	for act: Act in _winding.get(id, []):
		(act.shown_by as LamplighterLook).in_vain(act)
	_winding.erase(id)
	super(id)


func fight_over() -> void:
	for id: int in _winding.keys():
		lost(id)
	super()


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_read_figures()
	elif event.kind == SimEvent.Kind.DIED:
		_lose_aim(event.source_id)
	elif event.kind in HEARD and not _acts.is_empty() and _world.may_animate(event):
		for id: StringName in _looks:
			(_looks[id] as LamplighterLook).heard(event)


## Fighter [param id] has fallen. The fight drops every wind-up at it with no event of its own, and
## the hero may begin the next on the same tick: so what it had begun ends here.
func _lose_aim(id: int) -> void:
	for source: int in _winding.keys():
		var begun: Array = _winding[source]
		if begun.any(func(act: Act) -> bool: return act.target == id):
			lost(source)


## Reads the figures of all in the fight that begins, if a hero of the class is in it.
func _read_figures() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null or not battle.heroes.any(_is_one):
		return
	for hero: Combatant in battle.heroes:
		LamplighterWeapons.learn(_world.character(hero.id))
	for monster: Combatant in battle.monsters:
		LamplighterBody.learn(_world.character(monster.id))


func _is_one(hero: Combatant) -> bool:
	return hero.def_id == class_id()


func _draw() -> void:
	super()
	_behind.queue_redraw()
