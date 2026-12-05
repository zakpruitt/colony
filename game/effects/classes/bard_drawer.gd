class_name BardDrawer
extends ClassDrawer
## The looks of the Bard's abilities: waves and bars, arcs of sound, notes and a staff of wavy
## lines. Each ability's look is a [BardLook] of its own ([BardBallad], [BardCrescendo],
## [BardEarworm], [BardBassline]), which this hands the ability's events and acts to; here is
## what the four share: where a fighter's head and middle are, the notes ([BardNotes], a pool
## kept from the drawer's making) and the drawer's randomness.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached (and where each stood, so a look can draw over one the
## landing killed) and the Bard's own shots due, and hands each on as the sync settles
## ([method advance]) or the fight ends ([method fight_over]), whichever is first. A fight's end
## ends what waits on it, but what is under way plays out (a wave, a burst, a halo, notes).

## A fighter's height while it has no picture, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0
## Where the Bard's instrument is from its feet, toward its facing and up.
const INSTRUMENT: Vector2 = Vector2(6, -13)

## Each ability's look, by its id.
var _looks: Dictionary[StringName, BardLook] = {}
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
## The notes flying.
var _notes := BardNotes.new()
## How many later landings that reached someone have been handed to the looks.
var _handed: int = 0


func _init() -> void:
	_looks[BardBallad.ID] = BardBallad.new(self)
	_looks[BardCrescendo.ID] = BardCrescendo.new(self)
	_looks[BardEarworm.ID] = BardEarworm.new(self)
	_looks[BardBassline.ID] = BardBassline.new(self)
	_draw_landing = _hand_on


func setup(stage: World) -> void:
	super(stage)
	_book = LandingBook.new(stage, class_id(), LandingBook.ANYWHERE, [])
	_book.middle_of = middle_of
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"bard"


func abilities() -> Array[StringName]:
	return [BardBallad.ID, BardCrescendo.ID, BardEarworm.ID, BardBassline.ID]


## Draws the landings this sync heard that reached someone, then ages everything, notes too.
func advance(delta: float, catching_up: bool) -> void:
	if _book != null:
		if catching_up:
			_book.clear()
		else:
			_book.settle(_draw_landing)
	super(delta, catching_up)
	if not catching_up and _notes.count() > 0:
		_notes.advance(delta * maxi(_world.speed, 1))
		_redraw()  # once more as the last goes, to clear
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
	if _notes.count() > 0:
		_notes.clear()
		_redraw()
	super()
	_shapes.clear()
	_heights.clear()


func _started(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].started(event, ability)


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


## The notes flying, a pool kept from the drawer's making.
func notes() -> BardNotes:
	return _notes


## How many later landings that reached someone have been drawn since the drawer was made.
func landings_drawn() -> int:
	return _handed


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


## The id of the [param index]th fighter the landing being handed in reached.
func reached(index: int) -> int:
	return _book.reached_id(index)


## Where the [param index]th fighter the landing being handed in reached stood as the landing
## was told: its feet, or with [param middle] where a blow strikes it.
func reached_at(index: int, middle: bool = false) -> Vector2:
	return _book.reached_at(index, middle)


## The height of fighter [param id]'s picture, read once a fight; 0 when it is not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	var height: float = NO_PICTURE
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			height = float(part.texture.get_height())
			break
	_heights[id] = height
	return height


## Where a blow strikes fighter [param id]: its middle, over its feet, a floating monster's whole
## hover higher; the floor at x 0 when it is not shown.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	return sprite.position - Vector2(0.0, roundf(up))


## The top of fighter [param id]'s picture, over its feet; the floor at x 0 when it is not shown.
func head_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	return sprite.position - Vector2(0.0, roundf(height_of(id) + SpriteBounds.hover(sprite)))


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()


## Where the instrument of a Bard standing at [param feet], facing [param facing], is.
static func instrument(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(INSTRUMENT.x * facing, INSTRUMENT.y)


# --- Inside -------------------------------------------------------------------


func _draw() -> void:
	super()
	_notes.draw(self)


## Tells the book every event; a status of one of the four outside a landing is its look's.
func _on_sim_event(event: SimEvent) -> void:
	_book.hear(event)
	if event.kind != SimEvent.Kind.STATUS_BEGAN or _book.telling():
		return
	if _looks.has(event.ability_id) and _world.character(event.source_id) != null:
		if _world.may_animate(event):
			_looks[event.ability_id].status(event)


## Hands a landing the book settled to its look, with the fighters it reached.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	var look: BardLook = _looks[landing.ability_id]
	look.landed(landing, effect, _augment_of(effect), _book.reached_count())
	_handed += 1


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
