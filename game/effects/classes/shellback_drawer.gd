class_name ShellbackDrawer
extends ClassDrawer
## The looks of the Shellback's abilities. Each is a [ShellbackLook] of its own, which this hands
## the ability's events and acts to; here is what they share: which act has the Shellback's figure
## ([method take_figure]), that a look hears of a blow on the Shellback and of whom its ability
## mends, and that the Shellback strikes out of its shell while it is in there.

## The act that has the figure, or null.
var _holding: Act


func _init() -> void:
	_book_asks_middles = true
	add_look(ShellbackDuckIn.ID, ShellbackDuckIn.new(self))
	add_look(ShellbackRollout.ID, ShellbackRollout.new(self))
	add_look(ShellbackSlick.ID, ShellbackSlick.new(self))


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
	match event.kind:
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			_strike_from_shell(event)
		SimEvent.Kind.HEALED:
			var mends: bool = event.status == AbilityEffect.Status.MENDING
			if mends and _looks.has(event.ability_id) and _world.may_animate(event):
				(_looks[event.ability_id] as ShellbackLook).mended(event)
		SimEvent.Kind.HIT, SimEvent.Kind.MISSED:
			if _is_ours(event.target_id) and _world.may_animate(event):
				for look: AbilityLook in _looks.values():
					(look as ShellbackLook).struck_at_home(event)


## True for the id of a hero of the class.
func _is_ours(id: int) -> bool:
	if id >= Expedition.FIRST_MONSTER_ID:
		return false
	var hero: Hero = _world.simulation.party.hero(id)
	return hero != null and hero.class_id == class_id()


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
