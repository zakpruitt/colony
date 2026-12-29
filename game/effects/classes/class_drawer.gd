class_name ClassDrawer
extends DrawerFighters
## The looks of one class's abilities, drawn in whole world pixels in the class's three Deepglow
## colours and white. A class's drawer names its class ([method class_id]) and adds a look for
## each ability it draws ([method add_look], in its [code]_init[/code]); for those abilities, and
## only those, [ClassDrawers] tells it of the wind-up beginning, the use, each later landing with
## the effect that landed and each blow or heal the use dealt there and then, and it hands each to
## the ability's [AbilityLook]. Nothing else draws those abilities.
##
## What it shows is made of acts and sparks. An act is one thing happening (a cut, a column, a
## patch on the floor): it has a place, an age and a life, and its look draws it from its age and
## may shed sparks from it as it ages. At most [constant MOST_ACTS] acts: one more ends the
## oldest. Acts age in game time ([constant GamePace.RATE]).
##
## A later landing is drawn only if it reached someone: a [LandingBook] keeps the landings heard
## in a sync, whom each reached and the class's own shots due, and hands each to its look as the
## sync settles ([method advance]) or the fight ends ([method fight_over]), whichever is first.
## A class says in its [code]_init[/code] what its book is made with ([member _slack],
## [member _whole_side], [member _book_asks_middles]). A fight's end ends what waits on it, and
## each look says what of its own plays out ([method AbilityLook.ending]).
##
## An act that draws with its hero's own figure has it until something takes it ([member figures]).
##
## An act begun in a wind-up ends with it if its use never comes: its hero is stunned or falls, its
## target falls or the fight ends. Its look is told ([method AbilityLook.dropped]).
##
## A child of the [World] beside [member World.effects_layer], at its absolute z and on the glow's
## layer. The world advances it after each sync's events; with nothing live it does not redraw.
## A drawer with no look added keeps no book and hears no event: one that answers
## [method abilities] itself takes what it is told in the hooks below.

const MOST_ACTS: int = 24
## An act that lies within so many pixels of its user is about its user: half the room two of one
## side keep. A figure drawn is a few pixels behind where its fighter stands while it steps.
const ABOUT_ITS_USER: float = Battle.MIN_SPACING * World.TILE / 2.0


## One thing a drawer shows happening.
class Act:
	extends RefCounted
	var ability_id: StringName = &""
	## The drawer's own name for what this is.
	var look: StringName = &""
	## The look of its ability, which ticks and draws it; one that does nothing where the
	## drawer has none for the ability.
	var shown_by: AbilityLook
	## Fighter ids; -1 for none.
	var source: int = -1
	var target: int = -1
	## World pixels.
	var from: Vector2 = Vector2.ZERO
	var at: Vector2 = Vector2.ZERO
	## Pixels; 0 for one aimed at a fighter.
	var reach: float = 0.0
	## 1 for one that goes to the right, -1 to the left.
	var facing: float = 1.0
	## Game seconds it has been showing, and that it shows for.
	var age: float = 0.0
	var life: float = 0.0
	## For an act that lasts as long as a patch, the simulation tick it ends on; -1 otherwise.
	var end_tick: int = -1
	## Steady randomness for this act.
	var salt: int = 0


## Which act has the figure of each hero of the class ([SpriteLoans]): an act takes it as it begins,
## from the one that had it, and asks for it in every frame it draws with it. It has it no more once
## its hero is stunned, falls or begins another ability, or the fight ends; what else the act shows
## goes on without it.
class Figures:
	extends RefCounted
	var _drawer: ClassDrawer
	var _holders: Dictionary[int, Act] = {}

	func _init(drawer: ClassDrawer) -> void:
		_drawer = drawer

	## [param act] has the figure of its user from now on.
	func take(act: Act) -> void:
		_holders[act.source] = act

	## The sprite of [param act]'s user while the act has its figure and that one stands, else null.
	func of(act: Act) -> CharacterSprite:
		if holder(act.source) != act or not _drawer.standing(act.source):
			return null
		return _drawer.world().character(act.source)

	## The act that has the figure of the hero with [param id], or null.
	func holder(id: int) -> Act:
		return _holders.get(id, null)

	func let_go(id: int) -> void:
		_holders.erase(id)

	func let_go_of_all() -> void:
		_holders.clear()


## Which act has each hero's own figure.
var figures := Figures.new(self)

## What the landing book is made with: the tiles a fighter reached by a ground or area landing
## may stand past its reach, the landings that cannot miss by distance, and whether it asks the
## drawer where a reached fighter's middle was as the landing was told.
var _slack: float = LandingBook.ANYWHERE
var _whole_side: Array[AbilityEffect.Lands] = []
var _book_asks_middles: bool = false
## Each ability's look, by its id, and the ids in the order they were added.
var _looks: Dictionary[StringName, AbilityLook] = {}
var _ids: Array[StringName] = []
## The look of an act whose ability has none.
var _no_look := AbilityLook.new()
## The later landings heard and whom they reached; made as the drawer is set up.
var _book: LandingBook
## Hands a settled landing to its look, made once.
var _draw_landing: Callable
## Shared contact layer. Only the book can separate a delayed blow from an ordinary shot.
var _contact: Callable
var _acts: Array[Act] = []
## The acts begun in each fighter's wind-up whose use has not come yet, by fighter id.
var _winding: Dictionary[int, Array] = {}
var _drawn: Dictionary[StringName, int] = {}
## The augment (or, for one of its own, the ability) of each of the class's abilities' effects,
## filled by [method _fill_later]: for the class's code, through [method _augment_of].
var _later: Dictionary[AbilityEffect, StringName] = {}
## What each act's look worked out once as it began, by act: [method keep] and
## [method shape_of], and [method _let_go] lets go of an ended act's.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []


## Call once: the drawer stands beside [param stage]'s effects layer from then on, and with a
## look added hears its events (a connection made before [ClassDrawers] listens).
func setup(stage: World) -> void:
	_world = stage
	_follow_looks()
	for look: AbilityLook in _looks.values():
		look.dress()
	name = "%sDrawer" % String(class_id()).to_pascal_case()
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	_rng.seed = hash(class_id())
	if _looks.is_empty():
		return
	_book = LandingBook.new(stage, class_id(), _slack, _whole_side)
	if _book_asks_middles:
		_book.middle_of = middle_of
	_draw_landing = _show_landing
	stage.listeners.hear(_on_sim_event)


## The abilities this draws: those a look was added for, in that order.
func abilities() -> Array[StringName]:
	return _ids.duplicate()


## Has [param look] draw [param ability_id] from now on. Call before [method setup].
func add_look(ability_id: StringName, look: AbilityLook) -> void:
	if not _looks.has(ability_id):
		_ids.append(ability_id)
	_looks[ability_id] = look
	look.drawn_by(self, ability_id)


# --- What ClassDrawers tells it, and each act's turn ------------------------------


## An ability's wind-up begins ([param ability] as its user holds it): its look's, if its user
## is shown.
func _started(event: SimEvent, ability: AbilityDef) -> void:
	figures.let_go(event.source_id)
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].started(event, ability)


## An ability is used ([param ability] as its user holds it): its look's, if its user is shown.
func _used(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].used(event, ability)


## An effect that comes later has landed: [param effect] is the effect, an augment's counted as
## [LaterLayout] counts them. The book keeps it until the sync is heard.
func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if _world.character(event.source_id) == null:
		return
	_book.open(event, effect)


## The use of [param ability_id] dealt a blow or heal ([param event], a HIT or HEALED) there and
## then ([method ClassDrawers.dealt_at_once]).
func _struck(event: SimEvent, ability_id: StringName) -> void:
	_looks[ability_id].struck(event)


## [param act] has aged by [param delta] game seconds: the sparks it sheds.
func _tick(act: Act, delta: float) -> void:
	act.shown_by.tick(act, delta)


## Draws [param act] as it is at its age, with the px functions.
func _draw_act(act: Act) -> void:
	act.shown_by.draw(act)


## Tells each act's look that the fight is over.
func _fight_ending() -> void:
	for act: Act in _acts:
		act.shown_by.ending(act)


## Tells the book every event. A later effect laid by an ability drawn here, a status of its that
## ended and one that began outside a landing are its look's.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.DIED:
			_lose_aim(event.source_id)
		SimEvent.Kind.EFFECT_LAID:
			if _looks.has(event.ability_id) and _world.character(event.source_id) != null:
				_looks[event.ability_id].laid(event)
		SimEvent.Kind.STATUS_ENDED:
			if _looks.has(event.ability_id):
				_looks[event.ability_id].status_ended(event)
	_book.hear(event)
	if event.kind != SimEvent.Kind.STATUS_BEGAN or _book.telling():
		return
	if _looks.has(event.ability_id) and _world.character(event.source_id) != null:
		if _world.may_animate(event):
			_looks[event.ability_id].status(event)


## Fighter [param fallen] has died, and with it the fight has dropped every wind-up aimed at it. It
## tells that by no event of its own, and the hero may begin the next in the same tick.
func _lose_aim(fallen: int) -> void:
	for id: int in _winding.keys():
		var winding: Array = _winding[id]
		if winding.any(func(act: Act) -> bool: return act.target == fallen):
			lost(id)


## Has every look work out its tone again as the class changes what it wears.
func _on_looks_changed(changed: StringName) -> void:
	super(changed)
	if changed == class_id():
		for look: AbilityLook in _looks.values():
			look.dress()


func _show_landing(landing: SimEvent, effect: AbilityEffect) -> void:
	_hand_on(landing, effect)
	if _contact.is_valid():
		for i: int in _book.reached_count():
			_contact.call(self, _book.reached_event(i), landing.ability_id)


## Hands a landing the book settled to its look.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	_looks[landing.ability_id].landed(landing, effect, _augment_of(effect))


# --- For the looks ------------------------------------------------------------


## Begins an act named [param look] for [param event], lasting [param life] game seconds: from
## its user's feet, at its target's feet (a later landing's: its place on the fight's floor),
## facing from one to the other; one about its user ([constant ABOUT_ITS_USER]) as its user does.
## One past [constant MOST_ACTS] ends the oldest.
func begin(look: StringName, event: SimEvent, life: float) -> Act:
	var act := Act.new()
	act.ability_id = event.ability_id
	act.look = look
	act.shown_by = _looks.get(event.ability_id, _no_look)
	act.source = event.source_id
	act.life = life
	act.salt = _rng.randi()
	var later: bool = event.kind in [SimEvent.Kind.EFFECT_LAID, SimEvent.Kind.EFFECT_LANDED]
	act.target = -1 if later else event.target_id
	var user: CharacterSprite = _world.character(event.source_id)
	act.from = user.position if user != null else Vector2.ZERO
	if later:
		act.at = Vector2(event.x * World.TILE, _floor())
	else:
		var aimed: CharacterSprite = _world.character(event.target_id)
		act.at = aimed.position if aimed != null else act.from
	var way: float = act.at.x - act.from.x
	if absf(way) > ABOUT_ITS_USER or user == null:
		act.facing = -1.0 if way < 0.0 else 1.0
	else:
		act.facing = float(user.seat.facing)
	if _acts.size() >= MOST_ACTS:
		_acts.remove_at(0)
	_acts.append(act)
	_drawn[act.ability_id] = _drawn.get(act.ability_id, 0) + 1
	if event.kind == SimEvent.Kind.ABILITY_STARTED:
		var winding: Array = _winding.get(act.source, [])
		winding.append(act)
		_winding[act.source] = winding
	_redraw()
	return act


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


## How many fighters the landing being handed to a look reached.
func reached_count() -> int:
	return _book.reached_count()


## The id of the [param index]th fighter the landing being handed to a look reached, its first
## first.
func reached(index: int) -> int:
	return _book.reached_id(index)


## Where the [param index]th fighter the landing being handed to a look reached stood as the
## landing was told: its feet, or with [param middle] where a blow strikes it (for a class whose
## book asks middles).
func reached_at(index: int, middle: bool = false) -> Vector2:
	return _book.reached_at(index, middle)


## The id of the augment of one of the class's abilities that adds [param effect], the ability's
## own id for one of its own, or &"" for any other; the table is filled on the first ask.
func _augment_of(effect: AbilityEffect) -> StringName:
	if _later.is_empty():
		_fill_later()
	return _later.get(effect, &"")


## Fills [member _later] from the abilities [method abilities] names, as Content has them.
func _fill_later() -> void:
	for ability_id: StringName in abilities():
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			continue
		for own: AbilityEffect in ability.effects:
			_later[own] = ability_id
		for augment: AugmentDef in ability.augments:
			for added: AbilityEffect in augment.adds:
				_later[added] = augment.id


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


# --- For tests and the world --------------------------------------------------


## The acts showing, oldest first.
func acts() -> Array[Act]:
	return _acts.duplicate()


## How many acts have been begun for [param ability_id] since the drawer was made.
func drawn(ability_id: StringName) -> int:
	return _drawn.get(ability_id, 0)


## Hands the looks the landings this sync heard that reached someone, then ages every act and
## moves every spark on by [param delta] real seconds at the game's pace; with
## [param catching_up] (a stall) clears everything at once. The world calls it after each sync's
## events.
func advance(delta: float, catching_up: bool) -> void:
	if _book != null:
		if catching_up:
			_book.clear()
		else:
			_book.settle(_draw_landing)
	if catching_up:
		clear()
	elif not (_acts.is_empty() and _spark_at.is_empty()):
		var step: float = delta * GamePace.RATE
		var now: int = _world.simulation.tick
		var kept: int = 0
		for act: Act in _acts:
			act.age += step
			var over: bool = now >= act.end_tick if act.end_tick >= 0 else act.age >= act.life
			if over:
				continue
			_tick(act, step)
			_acts[kept] = act
			kept += 1
		_acts.resize(kept)
		_fly_sparks(step)
		_redraw()  # once more as the last goes, to clear
	_let_go()


## Ends every act and spark, and forgets the landings waiting and what was measured.
func clear() -> void:
	if _book != null:
		_book.clear()
		_book.fight_over()
	_winding.clear()
	if not (_acts.is_empty() and _spark_at.is_empty()):
		_acts.clear()
		_fly_sparks(INF)  # every spark's life is over
		_redraw()
	figures.let_go_of_all()
	_shapes.clear()
	_heights.clear()


## Fighter [param id] has died or been stunned, or lost whoever its wind-up was aimed at: it has its
## figure back, and what it began in a wind-up whose use has not come ends.
func lost(id: int) -> void:
	figures.let_go(id)
	var winding: Array = _winding.get(id, [])
	_winding.erase(id)
	if winding.is_empty():
		return
	for act: Act in winding:
		# In a frame of a stutter one may be over before its use has come.
		if _acts.has(act) and not act.shown_by.dropped(act):
			_acts.erase(act)
	_redraw()


## The fight is over. The landings heard before it are handed on (the one that ended the fight
## among them) and each look is told; then what waited on the fight ends (an act begun in a
## wind-up, one that lasts as long as a patch), while a cut already begun and the sparks play
## out, without the figures.
func fight_over() -> void:
	if _book != null:
		_book.settle(_draw_landing)
		_book.fight_over()
	_fight_ending()
	for id: int in _winding.keys():
		lost(id)
	var ending: Array[Act] = []
	for act: Act in _acts:
		if act.end_tick >= 0:
			ending.append(act)
	if not ending.is_empty():
		for act: Act in ending:
			_acts.erase(act)
		_redraw()
	figures.let_go_of_all()
	_let_go()
	if not _keeps_fallen:
		_heights.clear()


## Fighter [param id] has used an ability: what it began in its wind-up is its use's now.
func used_by(id: int) -> void:
	_winding.erase(id)


# --- Inside -------------------------------------------------------------------


func _draw() -> void:
	if recording:
		recorded.clear()
	for act: Act in _acts:
		_draw_act(act)
	for i: int in _spark_at.size():
		px(_spark_at[i], _spark_colour[i])
