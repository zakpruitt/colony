class_name ShellbackDrawer
extends ClassDrawer
## The looks of the Shellback's abilities. Each is a [ShellbackLook] of its own, which this hands
## the ability's events and acts to; here is what they share: which act has the Shellback's figure
## ([method take_figure]), that a look hears of a blow on the Shellback and of whom its ability
## mends, and that the Shellback strikes out of its shell while it is in there.
##
## All through a fight the spiral on its shell is lit as far as the share of its health that it has
## kept of the damage dealt to it ([method kept_by]).

## The act that has the figure, or null.
var _holding: Act


func _init() -> void:
	ShellbackShell.make_ready()
	_book_asks_middles = true
	add_look(ShellbackDuckIn.ID, ShellbackDuckIn.new(self))
	add_look(ShellbackRollout.ID, ShellbackRollout.new(self))
	add_look(ShellbackSlick.ID, ShellbackSlick.new(self))
	add_look(ShellbackGiveItBack.ID, ShellbackGiveItBack.new(self))


func class_id() -> StringName:
	return &"shellback"


## [param act] has the figure of its Shellback from now on: until that is stunned or falls, begins
## another ability, or the fight ends.
func take_figure(act: Act) -> void:
	_holding = act


## The sprite of the Shellback of [param act] while the act has its figure, else null.
func figure_of(act: Act) -> CharacterSprite:
	return _world.character(act.source) if act == _holding and standing(act.source) else null


## The closed shell the hero with [param id] is in, or null.
func closed_round(id: int) -> ShellbackShell:
	if _holding == null or _holding.source != id:
		return null
	var closed: ShellbackLook.Closed = shape_of(_holding) as ShellbackLook.Closed
	return closed.shell if closed != null and closed.came_out == INF else null


## What the hero with [param id] has kept of the damage dealt to it, as a share of its health.
func kept_by(id: int) -> float:
	var battle: Battle = _world.simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	if fighter == null or fighter.max_health <= 0:
		return 0.0
	return float(fighter.memory.kept) / fighter.max_health


func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	for hero: Hero in _world.simulation.party.heroes:
		if hero.class_id == class_id() and standing(hero.id):
			var light := _world.character(hero.id).companion as ShellbackCompanion
			if light != null:
				light.light_up(kept_by(hero.id))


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
	var shell: ShellbackShell = closed_round(event.source_id)
	if shell == null or _world.bolts.flying.is_empty():
		return
	var bolt: Bolt = _world.bolts.flying[-1]
	if bolt.target_id == event.target_id:
		bolt.from = shell.middle
