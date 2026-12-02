class_name RogueDrawer
extends ClassDrawer
## The looks of the Rogue's abilities: straight cuts and drops, quick, close and red. Each
## ability's look is a [RogueLook] of its own ([RogueFangs], [RogueKnives], [RogueStep],
## [RogueThread]), which this hands the ability's events and acts to; here is what the four share:
## where a fighter's hand and middle are, each act's shape, drops that fall and lie on the floor a
## moment, and puffs of smoke.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Rogue's own blows due (so a blow landing just after
## a landing is not taken for its reach), and hands each on as the sync settles ([method
## advance]) or the fight ends ([method fight_over]), whichever is first. A landing with a radius
## reaches only fighters whose picture stands within it and [constant REACH_SLACK]. A fight's end
## ends what waits on it, but what is under way plays out (a knife in the air, a stab, a thread
## whipping back).

## A fighter's height while it has no picture yet, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0
## Where the hand is held, from the feet, toward the Rogue's facing.
const HAND: Vector2 = Vector2(6, -14)
## A drop: its seconds (its fall and a moment lying on the floor), and its fall.
const DROP_LIFE: float = 1.1
const DROP_GRAVITY: float = 360.0
## Tiles a fighter reached by a landing may stand past its reach: it moved while the sync's ticks
## ran, and stands where it is now.
const REACH_SLACK: float = 1.0

## Each ability's look, by its id.
var _looks: Dictionary[StringName, RogueLook] = {}
## The augment (or, for one of its own, the ability) of each of the four abilities' effects.
var _later: Dictionary[AbilityEffect, StringName] = {}
## Each fighter's picture height, read once a fight.
var _heights: Dictionary[int, float] = {}
## What each act's look worked out once as it began, by act.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []
## The later landings heard and whom they reached; made as the drawer is set up.
var _book: LandingBook
## Hands a settled landing to its look, made once.
var _draw_landing: Callable


func _init() -> void:
	_draw_landing = _hand_on
	_looks[RogueFangs.ID] = RogueFangs.new(self)
	_looks[RogueKnives.ID] = RogueKnives.new(self)
	_looks[RogueStep.ID] = RogueStep.new(self)
	_looks[RogueThread.ID] = RogueThread.new(self)


func setup(stage: World) -> void:
	super(stage)
	_book = LandingBook.new(stage, class_id(), REACH_SLACK, [])
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"rogue"


func abilities() -> Array[StringName]:
	return [RogueFangs.ID, RogueKnives.ID, RogueStep.ID, RogueThread.ID]


## Draws the landings this sync heard that reached someone, then ages everything.
func advance(delta: float, catching_up: bool) -> void:
	if _book != null:
		if catching_up:
			_book.clear()
		else:
			_book.settle(_draw_landing)
	super(delta, catching_up)
	_let_go()


## Draws the landings heard before it (the one that ended the fight among them), lets what is
## under way play out, and ends what waits on the fight.
func fight_over() -> void:
	if _book != null:
		_book.settle(_draw_landing)
		_book.fight_over()
	for act: Act in _acts:
		_looks[act.ability_id].ending(act)
	super()
	_let_go()
	_heights.clear()


func clear() -> void:
	if _book != null:
		_book.clear()
		_book.fight_over()
	super()
	_shapes.clear()
	_heights.clear()


func _used(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].used(event, ability)


func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if _world.character(event.source_id) == null:
		return
	_book.open(event, effect)


func _struck(event: SimEvent, ability_id: StringName) -> void:
	_looks[ability_id].struck(event)


func _tick(act: Act, delta: float) -> void:
	_looks[act.ability_id].tick(act, delta)


func _draw_act(act: Act) -> void:
	_looks[act.ability_id].draw(act)


# --- For the looks ------------------------------------------------------------


## The world the drawer stands in.
func world() -> World:
	return _world


## The drawer's own randomness, for shapes worked out once.
func rng() -> RandomNumberGenerator:
	return _rng


## The pixel row of the fight's floor.
func floor_row() -> float:
	return _floor()


## The newest act of [param look] begun by fighter [param source], or null.
func find(look: StringName, source: int) -> Act:
	var found: Act = null
	for act: Act in _acts:
		if act.look == look and act.source == source:
			found = act
	return found


## Keeps [param shape] as what [param act]'s look worked out for it, until the act ends.
func keep(act: Act, shape: RefCounted) -> void:
	_shapes[act] = shape


## What [param act]'s look worked out for it as it began, or null.
func shape_of(act: Act) -> RefCounted:
	return _shapes.get(act, null)


## The height of fighter [param id]'s picture, read once a fight once it has one; 0 when it is
## not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			_heights[id] = float(part.texture.get_height())
			return _heights[id]
	return NO_PICTURE  # not kept: asked again once it has its picture


## Where a blow strikes fighter [param id]: its middle, over its feet, a floating monster's whole
## hover higher; the floor at x 0 when it is not shown.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	return sprite.position - Vector2(0.0, roundf(up))


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()


## The hand of a fighter standing at [param feet], facing [param facing].
static func hand(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(HAND.x * facing, HAND.y)


## A drop from [param at] at [param velocity] (pixels a second), falling to the floor and lying
## there a moment; a third of them dim.
func drop(at: Vector2, velocity: Vector2) -> void:
	var colour: Color = tone().dim if _rng.randi() % 3 == 0 else tone().colour
	spark(at, velocity, colour, DROP_LIFE * _rng.randf_range(0.8, 1.0), DROP_GRAVITY, 0.0)


## [param count] drops sprayed from [param at] toward [param away] (1 right, -1 left), up and
## out.
func spray(at: Vector2, count: int, away: float) -> void:
	for i: int in count:
		var out: float = _rng.randf_range(20.0, 110.0) * away
		drop(at, Vector2(out, -_rng.randf_range(20.0, 90.0)))


## A puff of smoke at [param at], [param size] pixels out from its middle (0 for one pixel), in
## [param colour].
func puff(at: Vector2, size: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if size <= 0:
		_put(x, y, colour)
		return
	px_rect(Rect2i(x - size + 1, y - size, size * 2 - 1, size * 2 + 1), colour)
	px_rect(Rect2i(x - size, y - size + 1, 1, size * 2 - 1), colour)
	px_rect(Rect2i(x + size, y - size + 1, 1, size * 2 - 1), colour)


## True on the frames that a thing blinking out at [param age] is not drawn.
static func blinked(age: float) -> bool:
	return int(age * 16.0) % 2 == 1


# --- Inside -------------------------------------------------------------------


## Tells the book every event. A status of one of the four outside a landing is its look's.
func _on_sim_event(event: SimEvent) -> void:
	_book.hear(event)
	if event.kind != SimEvent.Kind.STATUS_BEGAN or _book.telling():
		return
	if _looks.has(event.ability_id) and _world.character(event.source_id) != null:
		if _world.may_animate(event):
			_looks[event.ability_id].status(event)


## Hands a landing the book settled to its look, with the first fighter it reached and whether
## it was told dying.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	var look: RogueLook = _looks[landing.ability_id]
	look.landed(landing, effect, _augment_of(effect), _book.reached_id(0), _book.reached_felled(0))


## Lets go of the shapes of acts that have ended.
func _let_go() -> void:
	if _shapes.is_empty():
		return
	_gone.clear()
	for act: Act in _shapes:
		if not _acts.has(act):
			_gone.append(act)
	for act: Act in _gone:
		_shapes.erase(act)


## The id of the augment of one of the four abilities that adds [param effect], or the
## ability's own id for one of its own.
func _augment_of(effect: AbilityEffect) -> StringName:
	if _later.is_empty():
		for ability_id: StringName in abilities():
			var ability: AbilityDef = Content.ability(ability_id)
			if ability == null:
				continue
			for own: AbilityEffect in ability.effects:
				_later[own] = ability_id
			for augment: AugmentDef in ability.augments:
				for added: AbilityEffect in augment.adds:
					_later[added] = augment.id
	return _later.get(effect, &"")
