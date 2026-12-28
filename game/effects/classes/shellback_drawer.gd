class_name ShellbackDrawer
extends ClassDrawer
## The looks of the Shellback's abilities. Each is a [ShellbackLook] of its own, which this hands
## the ability's events and acts to; here is what they share: which act has the Shellback's figure
## ([method take_figure]), what is done to it in the fight ([constant HEARD]), and that it strikes
## out of its shell while it is in there.

## What each look hears of the fight when it is done to the Shellback: a blow, one its shield took,
## and a heal.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.MISSED, SimEvent.Kind.HEALED]

## The act that has the figure, or null.
var _holding: Act


func _init() -> void:
	_book_asks_middles = true
	add_look(ShellbackDuckIn.ID, ShellbackDuckIn.new(self))
	add_look(ShellbackRollout.ID, ShellbackRollout.new(self))


func class_id() -> StringName:
	return &"shellback"


## [param act] has the figure of its Shellback from now on: until that is stunned or falls, begins
## another ability, or the fight ends.
func take_figure(act: Act) -> void:
	_holding = act


## The sprite of the Shellback of [param act] while the act has its figure, else null.
func figure_of(act: Act) -> CharacterSprite:
	return _world.character(act.source) if act == _holding and standing(act.source) else null


func clear() -> void:
	super()
	_holding = null


func lost(id: int) -> void:
	super(id)
	if _holding != null and _holding.source == id:
		_holding = null


func fight_over() -> void:
	super()
	_holding = null


func _started(event: SimEvent, ability: AbilityDef) -> void:
	_holding = null
	super(event, ability)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.PROJECTILE_LAUNCHED:
		_strike_from_shell(event)
	if event.kind not in HEARD or event.target_id >= Expedition.FIRST_MONSTER_ID:
		return
	var hero: Hero = _world.simulation.party.hero(event.target_id)
	if hero == null or hero.class_id != class_id() or not _world.may_animate(event):
		return
	for look: AbilityLook in _looks.values():
		(look as ShellbackLook).heard(event)


## The shot of [param event], just launched, comes from where the shell of its Shellback is, if that
## is in it.
func _strike_from_shell(event: SimEvent) -> void:
	var closed: ShellbackLook.Closed = null
	if _holding != null and _holding.source == event.source_id:
		closed = shape_of(_holding) as ShellbackLook.Closed
	if closed == null or closed.came_out < INF or _world.bolts.flying.is_empty():
		return
	var bolt: Bolt = _world.bolts.flying[-1]
	if bolt.target_id == event.target_id:
		bolt.from = closed.shell.middle
