class_name EnforcerDrawer
extends ClassDrawer
## The looks of the Enforcer's abilities: a rink that comes up with a move and goes with it. Each
## ability's look is an [EnforcerLook] of its own, which this hands the ability's events and acts
## to; here is what the four share: the canvas behind the figures ([EnforcerBehind]) and the ice
## they are played on.
##
## As a fight begins it reads what the looks ask of everyone's sheets, so that no fight waits for a
## sheet to be read in the middle of it.

## How fast the ice of a move runs out over the floor, and melts back to its hero once no move asks
## for it, in pixels a second.
const ICE_RUNS: float = 600.0
const ICE_MELTS: float = 420.0

## The ice of a move. It lies as far as the looks ask for it ([method ask_ice]).
var ice := EnforcerIce.new()

var _behind := EnforcerBehind.new()
## Where the ice begins, the way it goes, and how long it is and is asked to be, in pixels.
var _ice_from: Vector2 = Vector2.ZERO
var _ice_way: float = 1.0
var _ice_long: float = 0.0
var _ice_asked: float = 0.0
## Ticks its glints have been sliding for.
var _ice_clock: float = 0.0


func _init() -> void:
	_book_asks_middles = true
	add_look(EnforcerSlapShot.ID, EnforcerSlapShot.new(self))
	add_look(EnforcerIntoTheBoards.ID, EnforcerIntoTheBoards.new(self))
	add_look(EnforcerDropTheGloves.ID, EnforcerDropTheGloves.new(self))
	add_look(EnforcerHatTrick.ID, EnforcerHatTrick.new(self))
	know_arc(EnforcerStick.BAND, EnforcerStick.SWEEP)
	know_arc(EnforcerDropTheGloves.UP_BAND, EnforcerDropTheGloves.UP_SWEEP)


func class_id() -> StringName:
	return &"enforcer"


func setup(stage: World) -> void:
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)
	add_child(ice)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_read_figures()


## Reads the figures of all in the fight that begins, if a hero of the class is in it.
func _read_figures() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null or not battle.heroes.any(_is_one):
		return
	for hero: Combatant in battle.heroes:
		EnforcerHatTrick.learn(_world.character(hero.id))
	for monster: Combatant in battle.monsters:
		SpriteBounds.box_of(_world.character(monster.id))
		EnforcerHead.learn(_world.character(monster.id))


func _is_one(hero: Combatant) -> bool:
	return hero.def_id == class_id()


## A move wants ice in this frame, from [param from] on the floor to column [param to].
func ask_ice(from: float, to: float) -> void:
	var way: float = -1.0 if to < from else 1.0
	if _ice_long <= 0.0 or way != _ice_way:
		_ice_long = 0.0
		ice.dye(tone())
	_ice_from = Vector2(from, floor_row())
	_ice_way = way
	_ice_asked = absf(to - from)


## Works out the points of a crescent that a look is to paint ([method DrawerCanvas.px_crescent]) to
## both sides: called as the look is made, for no fight to wait for them.
func know_arc(radii: Vector2, sweep: Vector2) -> void:
	for side: float in [1.0, -1.0]:
		_crescent(radii.x, radii.y, sweep.x * side, sweep.y * side)


func advance(delta: float, catching_up: bool) -> void:
	_ice_asked = 0.0
	super(delta, catching_up)
	var pace: float = ICE_RUNS if _ice_asked > _ice_long else ICE_MELTS
	_ice_long = move_toward(_ice_long, _ice_asked, pace * delta * GamePace.RATE)
	if _ice_long >= 1.0:
		_ice_clock += delta * GamePace.TICKS_A_SECOND
		ice.lay(_ice_from, _ice_way, roundi(_ice_long), _ice_clock)
	else:
		ice.visible = false


func clear() -> void:
	super()
	_ice_long = 0.0
	ice.visible = false


func _draw() -> void:
	super()
	_behind.queue_redraw()
