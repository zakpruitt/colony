class_name AbilityLook
extends RefCounted
## The look of one ability: what its class's drawer hands the ability's events and acts to.
##
## A class's looks extend this, most through a base of the class's own (a [MageLook]) that holds
## the typed drawer and what that class's looks share. A look overrides the hooks it draws
## something for; the rest do nothing. It begins acts through its drawer
## ([method ClassDrawer.begin]), works out once as each begins whatever of its shape does not
## change (kept with [method ClassDrawer.keep]), and draws them from their age.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3

## The drawer it paints with and the ability it draws, given as it is added
## ([method ClassDrawer.add_look]); the three colours it paints in, kept ([method tone]); and
## those its bursts of sparks take in turn, kept with them ([method spark_colours]).
var _look_canvas: DrawerCanvas
var _look_ability: StringName = &""
var _look_tone: DeepglowTone
var _look_sparks := PackedColorArray()


## The three colours this look paints in, its ability's ([method HeroLooks.ability_tone]: a skin
## worn on it, else the colours its heroes wear). Kept: worked out as the drawer is set up and
## again when the class changes what it wears ([method dress]), never by the frame.
func tone() -> DeepglowTone:
	if _look_tone == null:
		dress()
	return _look_tone


## The colours the sparks of one of its bursts take in turn: white, its hot, and its colour twice.
## Kept as its tone is, and made again with it.
func spark_colours() -> PackedColorArray:
	if _look_sparks.is_empty():
		var worn: DeepglowTone = tone()
		_look_sparks = [Color.WHITE, worn.hot, worn.colour, worn.colour]
	return _look_sparks


## Has it paint for [param ability_id] with [param canvas]. Call once, as the drawer adds it.
func drawn_by(canvas: DrawerCanvas, ability_id: StringName) -> void:
	_look_canvas = canvas
	_look_ability = ability_id


## Works out its tone again from what its class wears now.
func dress() -> void:
	_look_sparks.clear()
	var class_id: StringName = _look_canvas.class_id() if _look_canvas != null else &""
	var stage: World = _look_canvas.world() if _look_canvas != null else null
	if stage != null and stage.looks != null:
		_look_tone = stage.looks.ability_tone(class_id, _look_ability)
	else:
		_look_tone = HeroLooks.own_tone(class_id)


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its later effects has landed and reached someone. [param augment] is the id of the
## augment that adds [param effect], or the ability's own id. Whom it reached is asked of the
## drawer while this runs ([method ClassDrawer.reached_count], [method ClassDrawer.reached],
## [method ClassDrawer.reached_at]).
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	pass


## The use of the ability dealt a blow or heal ([param event], a HIT or HEALED) there and then.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## A later effect of the ability was laid ([param event], an EFFECT_LAID from its user, its
## [code]x[/code] where it will land).
func laid(_event: SimEvent) -> void:
	pass


## A status of the ability's ended ([param event], a STATUS_ENDED).
func status_ended(_event: SimEvent) -> void:
	pass


## The use of the ability that [param act] was begun for in the wind-up never comes: its hero is
## stunned or has fallen, its target has fallen, or the fight is over ([method ending] is told
## first). The act ends with this, unless the look gives it an end of its own and returns true.
## When its target falls the next wind-up may begin in the same tick: what the act has up already
## can be handed on to that ([method started]).
func dropped(_act: ClassDrawer.Act) -> bool:
	return false


## [param act] has aged by [param delta] game seconds: the sparks it sheds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over. An act that waits on it is let end with it (its end tick set to 0 or
## above); one under way is let play out (its end tick -1, its life to when it is done).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass
