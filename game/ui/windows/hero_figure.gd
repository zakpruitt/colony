class_name HeroFigure
extends Control
## The hero standing in a hero window's scene ([code]hero_landscape.gd[/code]): a living
## [CharacterSprite] in what its class wears, clipped to this control. At rest it stands where the
## hero's whole picture ([method HeroPortrait.full_picture]) would, and as big: in the middle, its
## lowest pixel [constant GROUND] over the foot, at the most whole UI pixels to a sheet pixel that
## fit, up to [constant MOST_SCALE].
##
## Told of an ability the mouse is over ([method point]), it waits [constant WAIT_SECONDS], then
## does that ability's move at a fight's speed ([FightMoves]), rests [constant REST_SECONDS] and
## does it again. Told of another meanwhile, it starts that one at once. Told of none, it comes to
## rest within [constant LEAVE_SECONDS]: a wind-up goes back the way it came, a blow that fell
## settles.
##
## The sprite is made the first time it is seen, and only [method advance] moves it and what hangs
## on it, so a closed window or a hidden page costs nothing. Hidden, it goes to rest at once.

## Seconds the mouse is over an ability before it plays, the figure rests between two rounds, and
## the figure takes to come to rest when the mouse leaves.
const WAIT_SECONDS: float = 0.15
const REST_SECONDS: float = 0.6
const LEAVE_SECONDS: float = 0.15
## UI pixels from the feet to the foot of the scene, inside its border, and those kept clear over
## the figure and under it in all when its scale is chosen.
const GROUND: float = 12.0
const CLEAR: float = 10.0
const MOST_SCALE: float = 3.0
## Less than a frame: seconds summed a frame at a time come this near what they add up to.
const NEAR: float = 0.0001

## The hero's figure; null until it is first seen.
var sprite: CharacterSprite

var _life: HeroLife
var _sparks: HeroSparks
var _cloth: HeroCloth
## The class whose figure it is and what that wears, as last told; put on when next seen.
var _class: StringName = &""
var _hero_class: StringName = &""
var _looks: HeroLooks
var _due: bool = false
## The figure's pixels at rest, hat and all, from its feet, in sheet pixels.
var _bounds: Rect2 = Rect2()
## The ability the mouse is over, and the one last started and not yet let go of; &"" for none.
var _pointed: StringName = &""
var _shown: StringName = &""
## Seconds the mouse has waited, since the move shown started, and since the mouse left.
var _waited: float = 0.0
var _clock: float = 0.0
var _left: float = 0.0
## The move shown: seconds to its blow and to its end, and how far in it was when the mouse left.
var _lead: float = 0.0
var _length: float = 0.0
var _left_at: float = 0.0


func _init() -> void:
	name = "Figure"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Makes it [param hero]'s figure, in what [param looks] has its class wear (null: nothing).
func dress(hero: Hero, looks: HeroLooks) -> void:
	_class = hero.def().look()
	_hero_class = hero.class_id
	_looks = looks
	_due = true
	if is_visible_in_tree():
		_put_on()


## Stands the figure in the middle on its ground, as big as this control has room for.
func fit() -> void:
	if sprite == null or _bounds.size == Vector2.ZERO:
		return
	var room: Vector2 = (Vector2(size.x + 2.0, size.y - CLEAR) / _bounds.size).floor()
	var times: float = clampf(minf(room.x, room.y), 1.0, MOST_SCALE)
	if sprite.scale.x != times:
		sprite.scale = Vector2(times, times)
		HeroMaterial.scale_to(sprite, times)
		if _sparks != null:
			(_sparks.material as ShaderMaterial).set_shader_parameter(HeroMaterial.PIXEL, times)
	var drawn: Vector2 = _bounds.size * times
	var corner := Vector2(floorf((size.x - drawn.x) * 0.5), size.y - GROUND - drawn.y)
	sprite.position = corner - _bounds.position * times


## The figure's pixels at rest, in the scene's own.
func box() -> Rect2:
	if sprite == null:
		return Rect2()
	var corner: Vector2 = position + sprite.position + _bounds.position * sprite.scale
	return Rect2(corner, _bounds.size * sprite.scale)


## The mouse is over [param ability] now; &"" for none.
func point(ability: StringName) -> void:
	if ability == _pointed:
		return
	_pointed = ability
	_waited = 0.0
	if ability.is_empty():
		_left = 0.0
		_left_at = _clock
	elif not _shown.is_empty():
		_start(ability)


## Moves the figure and what hangs on it on by [param delta] seconds.
func advance(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _due:
		_put_on()
	if sprite == null:
		return
	if not _pointed.is_empty():
		_follow(delta)
	elif not _shown.is_empty():
		_let_go(delta)
	sprite.advance(delta)
	if _life != null:
		_life.advance(delta)
	if _sparks != null:
		_sparks.advance(delta)
	if _cloth != null:
		_cloth.step(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_pointed = &""
		_rest()


## Starts the ability pointed at once the mouse has stayed, and again after each rest.
func _follow(delta: float) -> void:
	if _shown.is_empty():
		_waited += delta
		if _waited >= WAIT_SECONDS - NEAR:
			_start(_pointed)
		return
	_clock += delta
	if _clock >= _length + REST_SECONDS - NEAR:
		_start(_pointed)


func _start(ability_id: StringName) -> void:
	var ability: AbilityDef = Content.ability(ability_id)
	if ability == null or sprite == null:
		return
	_rest()
	_shown = ability_id
	_lead = GamePace.real(ability.windup)
	_length = _lead + CharacterMoves.RECOVER.get(ability.move, 0.0) / GamePace.RATE
	sprite.play_move(ability.move, _lead, INF, GamePace.RATE, ability.id)


## Eases the move shown away after the mouse left: before its blow back to its start, after it on
## to its end. The figure's own clock still runs [param delta] after this, so it is taken off.
func _let_go(delta: float) -> void:
	_left += delta
	if _left >= LEAVE_SECONDS - NEAR:
		_rest()
		return
	var end: float = 0.0 if _left_at < _lead else maxf(_length, _left_at)
	var at: float = lerpf(_left_at, end, _left / LEAVE_SECONDS)
	sprite.moves.advance(at - _clock - delta)
	_clock = at


## Ends the move shown, if any: nothing of it is left in the pose.
func _rest() -> void:
	if not _shown.is_empty() and sprite != null:
		sprite.play_move(&"", 0.0)
	_shown = &""
	_waited = 0.0
	_clock = 0.0


## Makes the sprite if there is none and dresses it as last told.
func _put_on() -> void:
	_due = false
	var skin: StringName = _looks.skin_of(_hero_class) if _looks != null else &""
	if sprite == null:
		_make(HeroLooks.sheet_for(_class, skin))
	if sprite == null:
		return
	sprite.look.skin = skin
	if _looks != null:
		sprite.look.colourway = _looks.colourway_of(_hero_class)
		sprite.look.hat = _looks.hat_of(_hero_class)
		sprite.look.effect = _looks.effect_of(_hero_class)
	_bounds = Rect2(SpriteBounds.box_of(sprite))
	fit()


func _make(sheet: String) -> void:
	if not ResourceLoader.exists(sheet):
		return
	sprite = CharacterSprite.create(sheet)
	if sprite == null:
		return
	sprite.process_mode = Node.PROCESS_MODE_DISABLED
	# The world draws a Deepglow figure above its darkness; here it keeps the window's order, its
	# ribbon first so it trails behind.
	sprite.z_index = 0
	sprite.z_as_relative = true
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			_cloth = child as HeroCloth
			_cloth.z_index = 0
			_cloth.z_as_relative = true
		elif child is HeroSparks:
			_sparks = child as HeroSparks
	if _cloth != null:
		sprite.move_child(_cloth, 0)
	for child: Node in sprite.get_node(^"Mirror").get_children():
		if child is HeroLife:
			_life = child as HeroLife
	add_child(sprite)
