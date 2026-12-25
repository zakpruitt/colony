class_name HeroFigure
extends Control
## The hero standing in a hero window's scene ([code]hero_landscape.gd[/code]): a living
## [CharacterSprite] in what its class wears, clipped to this control. At rest it stands where the
## hero's whole picture ([method HeroPortrait.full_picture]) would, and as big: in the middle, its
## lowest pixel [constant GROUND] over the foot, at the most whole UI pixels to a sheet pixel that
## fit, up to [constant MOST_SCALE]. Where one of its class's moves would leave the scene at that
## size, it is the largest whole scale at which none does ([method reach_of]).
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

## Per class, sheet and hat: the box its parts stay in through its class's moves, once measured.
static var _reaches: Dictionary[String, Rect2] = {}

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
## The same through every move of its class.
var _reach: Rect2 = Rect2()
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
	while times > 1.0 and not _holds(times):
		times -= 1.0
	if sprite.scale.x != times:
		sprite.scale = Vector2(times, times)
		HeroMaterial.scale_to(sprite, times)
		if _sparks != null:
			(_sparks.material as ShaderMaterial).set_shader_parameter(HeroMaterial.PIXEL, times)
	sprite.position = _feet_at(times)


## Where the figure's feet stand in this control at [param times] its size.
func _feet_at(times: float) -> Vector2:
	var drawn: Vector2 = _bounds.size * times
	var corner := Vector2(floorf((size.x - drawn.x) * 0.5), size.y - GROUND - drawn.y)
	return corner - _bounds.position * times


## True when the figure stays inside this control through every move at [param times] its size.
func _holds(times: float) -> bool:
	var moving := Rect2(_feet_at(times) + _reach.position * times, _reach.size * times)
	return Rect2(Vector2.ZERO, size).encloses(moving)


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
		if _waited < WAIT_SECONDS - NEAR:
			return
		_start(_pointed)
	else:
		_clock += delta
		if _clock < _length + REST_SECONDS - NEAR:
			return
		_start(_pointed)
	_clock = delta  # the move just started moves on with this frame


func _start(ability_id: StringName) -> void:
	var ability: AbilityDef = Content.ability(ability_id)
	if ability == null or sprite == null:
		return
	_rest()
	_shown = ability_id
	_lead = lead_of(ability)
	_length = _lead + CharacterMoves.RECOVER.get(ability.move, 0.0) / GamePace.RATE
	play(sprite, ability)


## The real seconds from the start of [param ability]'s move to its blow.
static func lead_of(ability: AbilityDef) -> float:
	return GamePace.real(ability.windup)


## Has [param shown] do [param ability]'s move as a fight does ([FightMoves]): the wind-up and the
## recovery at the game's pace, in the pose the ability has of its own; at most [param room]
## pixels toward where it faces.
static func play(shown: CharacterSprite, ability: AbilityDef, room: float = INF) -> void:
	shown.play_move(ability.move, lead_of(ability), room, GamePace.RATE, ability.id)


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
	_reach = reach_of(_class, sprite)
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


## The box, in sheet pixels from the feet, that the parts of [param worn], a figure of class
## [param class_id], stay in through each of its class's moves, its hat and its drone's hover with
## them. Worked out once a class, sheet and hat, by playing the moves on a copy never shown.
static func reach_of(class_id: StringName, worn: CharacterSprite) -> Rect2:
	var key: String = "%s %s" % [class_id, SpriteBounds.reach_key(worn)]
	if not _reaches.has(key):
		_reaches[key] = _measure(class_id, worn)
	return _reaches[key]


static func _measure(class_id: StringName, worn: CharacterSprite) -> Rect2:
	var reached := Rect2(SpriteBounds.box_of(worn))
	var path: String = HeroLooks.sheet_for(class_id, worn.look.skin)
	var made: int = CharacterSprite._created
	var copy: CharacterSprite = CharacterSprite.create(path)
	CharacterSprite._created = made  # not among those shown, whose cycles are spread by the count
	if copy == null:
		return reached
	copy.look.hat = worn.look.hat
	var hulls: Dictionary = SheetHulls.of(PixelSheet.load_sheet(path), path)
	var parts: Array[Sprite2D] = []
	var corners: Array[PackedVector2Array] = []
	for part: Sprite2D in SpriteBounds.parts_of(copy):
		var hull: PackedVector2Array = hulls.get(StringName(part.name), PackedVector2Array())
		if part == copy.look.crowned.node:
			hull = _hull_of_hat(copy.look.hat)
		elif part.name == String(HeroLife.DRONE):
			var bob := Vector2(0.0, HeroLife.DRONE_BOB)
			reached = _with(reached, _placed(copy, part).translated(bob), hull)
			reached = _with(reached, _placed(copy, part).translated(-bob), hull)
			continue  # it hovers beside the body, whatever the body does
		if not hull.is_empty():
			parts.append(part)
			corners.append(hull)
	var frame: float = 1.0 / 60.0
	# Held at the top of its breath, which only ever lowers a part.
	var full: float = CharacterSprite.BREATH_PERIOD * (1.25 - copy._phase)
	for id: StringName in Content.hero_class(class_id).abilities:
		var ability: AbilityDef = Content.ability(id)
		play(copy, ability)
		while copy.moves.is_moving():
			copy._time = full - frame
			copy.advance(frame)
			for i: int in parts.size():
				reached = _with(reached, _placed(copy, parts[i]), corners[i])
	copy.free()
	return reached


## The corners of hat [param hat_id]'s pixels, in its sheet's canvas.
static func _hull_of_hat(hat_id: StringName) -> PackedVector2Array:
	var sheet: PixelSheet = HeroHat.sheet_of(hat_id)
	var hulls: Dictionary = SheetHulls.of(sheet, Content.cosmetic(hat_id).sheet())
	return hulls[StringName(sheet.part_names[0])]


## Where the canvas of [param part] lies as [param posed] is posed now, in sheet pixels from its
## feet.
static func _placed(posed: CharacterSprite, part: Sprite2D) -> Transform2D:
	var placed: Transform2D = part.transform.translated_local(part.offset)
	var above: Node = part.get_parent()
	while above != posed and above is Node2D:
		placed = (above as Node2D).transform * placed
		above = above.get_parent()
	return placed


## [param held] grown to hold [param corners] laid by [param placed].
static func _with(held: Rect2, placed: Transform2D, corners: PackedVector2Array) -> Rect2:
	var grown: Rect2 = held
	for corner: Vector2 in placed * corners:
		grown = grown.expand(corner)
	return grown
