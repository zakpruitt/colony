class_name TinkerDrawer
extends ClassDrawer
## The looks of the Tinker's abilities: hard lines, squares, brackets, bars and ones and zeros,
## never a ring. Each ability's look is a [TinkerLook] of its own ([TinkerLob], [TinkerSentry],
## [TinkerScan], [TinkerWelder]), which this hands the ability's events and acts to; here is what
## the four share: where a fighter's hand, torch, drone and middle are, each act's shape, the
## fighters a landing reached, and showers of sparks. The shapes are painted by [TinkerPaint].
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Tinker's own shots due, and hands each on as the
## sync settles ([method advance]) or the fight ends ([method fight_over]), whichever is first. A
## blow on the floor or round the user is taken only where its fighter's picture stands within
## the landing's reach and [constant REACH_SLACK]. A fight's end ends what waits on it, but what
## is under way plays out (a gadget in the air, a streak, a burst), and a fighter that died is
## drawn to where it last stood ([method middle_of]).

## Where the hand, the wrench's tip (its torch) and the drone's eye are, from the feet, toward
## the Tinker's facing: the figure's sheet has them there.
const HAND: Vector2 = Vector2(4, -11)
const TORCH: Vector2 = Vector2(5, -23)
const DRONE: Vector2 = Vector2(-11, -26)
## Tiles a fighter reached by a landing may stand past its reach: its picture moves on to where
## the fight has it a little after.
const REACH_SLACK: float = 1.0
## How an effect lands that cannot find no one where it lands: all but on the floor and on the
## enemies about the user.
const WHOLE_SIDE: Array[AbilityEffect.Lands] = [
	AbilityEffect.Lands.TARGET,
	AbilityEffect.Lands.AROUND_TARGET,
	AbilityEffect.Lands.SELF,
	AbilityEffect.Lands.ALLIES,
	AbilityEffect.Lands.NEAREST_ENEMY,
]
## A shower's sparks: speeds (pixels a second) out and up, the fall, what a bounce keeps, lives.
const SHOWER_OUT: Vector2 = Vector2(20, 110)
const SHOWER_UP: Vector2 = Vector2(40, 110)
const SHOWER_FALL: float = 420.0
const SHOWER_BOUNCE: float = 0.45
const SHOWER_LIFE: Vector2 = Vector2(0.3, 0.8)

## The tick the last fight ended on.
var ended_on: int = -1


func _init() -> void:
	_slack = REACH_SLACK
	_whole_side = WHOLE_SIDE
	_keeps_fallen = true
	add_look(TinkerLob.ID, TinkerLob.new(self))
	add_look(TinkerSentry.ID, TinkerSentry.new(self))
	add_look(TinkerScan.ID, TinkerScan.new(self))
	add_look(TinkerWelder.ID, TinkerWelder.new(self))


func class_id() -> StringName:
	return &"tinker"


## Also fills the table of augments, so a landing reads it with no call.
func setup(stage: World) -> void:
	super(stage)
	_fill_later()


## Lets go of where the fallen stood too.
func clear() -> void:
	super()
	_middles.clear()


## No look of the Tinker's draws a credited blow.
func _struck(_event: SimEvent, _ability_id: StringName) -> void:
	pass


# --- For the looks ------------------------------------------------------------


## The newest act of [param look] begun by fighter [param source] for [param ability_id] (any,
## when empty), or null.
func find_of(look: StringName, source: int, ability_id: StringName) -> Act:
	var found: Act = null
	for act: Act in _acts:
		if act.look == look and act.source == source:
			if ability_id.is_empty() or act.ability_id == ability_id:
				found = act
	return found


## True if fighter [param id] is shown or was seen standing: [method middle_of] knows where it is.
func knows(id: int) -> bool:
	return _middles.has(id) or _world.character(id) != null


## The box of fighter [param id]'s picture where it is, [param wide] pixels to either side of its
## middle, from a pixel over its head to a pixel under its lowest row (a floating monster's whole
## hover over the floor).
func box_of(id: int, wide: int) -> Rect2i:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Rect2i()
	var feet: Vector2i = Vector2i(sprite.position.round())
	var low: int = feet.y - roundi(SpriteBounds.hover(sprite)) + 1
	var top: int = low - roundi(height_of(id)) - 2
	return Rect2i(feet.x - wide, top, wide * 2 + 1, low - top + 1)


## The point [param offset] from feet at [param feet], turned to [param facing].
static func on_figure(feet: Vector2, offset: Vector2, facing: float) -> Vector2:
	return feet + Vector2(offset.x * facing, offset.y)


## [param count] sparks showered from [param at], out toward [param away] (1 right, -1 left; 0
## either way), up, falling and bouncing; a third of them hot. In [param worn]'s colours (a look's
## own), else the class's.
func shower(at: Vector2, count: int, away: float, worn: DeepglowTone = null) -> void:
	var colours: DeepglowTone = worn if worn != null else tone()
	for i: int in count:
		var side: float = away if away != 0.0 else (1.0 if _rng.randi() % 2 == 0 else -1.0)
		var velocity := Vector2(
			_rng.randf_range(SHOWER_OUT.x, SHOWER_OUT.y) * side,
			-_rng.randf_range(SHOWER_UP.x, SHOWER_UP.y)
		)
		var colour: Color = colours.hot if _rng.randi() % 3 == 0 else colours.colour
		var life: float = _rng.randf_range(SHOWER_LIFE.x, SHOWER_LIFE.y)
		spark(at, velocity, colour, life, SHOWER_FALL, SHOWER_BOUNCE)


# --- Inside -------------------------------------------------------------------


## Notes the fight's start, where it lets go of what it measured, and its end.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ENCOUNTER_STARTED:
			_heights.clear()
			_middles.clear()
		SimEvent.Kind.ENCOUNTER_ENDED:
			ended_on = event.tick
	super(event)


## Hands a landing the book settled to its look, its augment read from the table filled at
## [method setup].
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	var augment: StringName = _later.get(effect, &"")
	_looks[landing.ability_id].landed(landing, effect, augment)
