class_name DrawerFighters
extends DrawerCanvas
## A drawer's canvas that also measures the fighters the world shows: how tall each one's picture
## is, where its head and its middle are, and whether it stands. A height is read once a fight
## (the measure searches the sprite's parts) and let go as the fight ends.
##
## A class says in its [code]_init[/code] where its drawer measures otherwise:
## [member _keeps_bare] and [member _keeps_fallen].

## A fighter's height while it has no picture, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0

## Each fighter's picture height, read once a fight.
var _heights: Dictionary[int, float] = {}
## Where each fighter's middle last was while it stood: kept only with [member _keeps_fallen].
var _middles: Dictionary[int, Vector2] = {}
## Whether the height of a fighter with no picture yet is kept for the fight like any other; if
## not, it is asked again until the fighter has its picture.
var _keeps_bare: bool = true
## Whether a fighter that died is measured where it last stood ([method middle_of]), and the
## heights are kept past the fight's end, for what plays out over the fallen; the class then
## lets go of both itself.
var _keeps_fallen: bool = false


## The height of fighter [param id]'s picture, read once a fight; 0 when it is not shown.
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
	if _keeps_bare:
		_heights[id] = NO_PICTURE
	return NO_PICTURE


## How many pixels fighter [param id]'s figure floats over its feet; 0 for one on the floor or not
## shown.
func hover_of(id: int) -> float:
	return roundf(SpriteBounds.hover(_world.character(id)))


## Where a blow strikes fighter [param id]: its middle, as [method place_of] has it. While something
## has carried its figure off, where that has it ([method SpriteLoans.carry_off]): ask
## [method place_of] for what lies on the floor under it or opens round it.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	var middle: Vector2 = place_of(id)
	return sprite.loans.seen_at(middle) if sprite != null else middle


## The middle of fighter [param id] where the fight has it: over its feet, a floating monster's
## whole hover higher; the floor at x 0 when it is not shown. With [member _keeps_fallen], once it
## has died: where its middle last was while it stood (where it lies, if it was never measured
## standing).
func place_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if _keeps_fallen and (sprite == null or sprite.is_dead()) and _middles.has(id):
		return _middles[id]
	if sprite == null:
		return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	var middle: Vector2 = sprite.position - Vector2(0.0, roundf(up))
	if _keeps_fallen and not sprite.is_dead():
		_middles[id] = middle
	return middle


## Where what [param landing] does around fighter [param id] opens: on that fighter while it stands
## (or where it last stood, with [member _keeps_fallen]); once it has fallen, as high over the place
## the landing came down.
func middle_round(id: int, landing: SimEvent) -> Vector2:
	if standing(id) or (_keeps_fallen and _middles.has(id)):
		return place_of(id)
	return Vector2(landing.x * World.TILE, floor_row() - NO_PICTURE * 0.5)


## The top of fighter [param id]'s picture, over its feet, or of what has carried its figure off;
## the floor at x 0 when it is not shown. A hero in a hat that rises over its canvas: the hat's top,
## as the top of [method SpriteBounds.body_rect] (the box of the hat's pixels at rest is kept on the
## sprite, so nothing is searched for it).
func head_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	var top: float = sprite.position.y - roundf(height_of(id) + SpriteBounds.hover(sprite))
	var hat: Rect2i = sprite.look.crowned.box
	if hat.size != Vector2i.ZERO:
		top = minf(top, roundf(SpriteBounds.top_of(sprite, hat, sprite.position.y)))
	return sprite.loans.seen_at(Vector2(sprite.position.x, top))


## True while more contacts show than a heavy blow still bites in ([CastSparks]' rule): a look
## holds back the black it cuts at a landing.
func crowded() -> bool:
	var drawers: ClassDrawers = _world.class_drawers
	return drawers != null and drawers._sparks.flashes.size() > drawers._sparks.CROWDED


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()
