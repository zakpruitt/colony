class_name ChampionMark
extends Node2D
## The ring, the crown and the bar, on a champion's sprite and on no other's ([method put_on]).
##
## A ring of its crown's gold ([constant GOLD]) lies round its feet, under the figure and in the
## glow's picture, brightening and dimming slowly; its lit lines are taken [constant GOLD_SHARE]
## of the way to that gold ([method SpriteLook.set_champion]), and so are the bits its script draws
## ([MonsterLife], in [method life_look]), so its body alone tells it from its kind's, whose lines
## are all but the area's hot light. Over its head stands a small crown while
## it waits, and from its fight's start to its death a [constant BAR_SIZE] health bar, a dark
## track (the area light's dim) filled in the area's hot light, the crown at its left end. The
## bar follows the head (a monster that hovers carries it) and empties as the champion is hurt;
## names and callouts over a champion stand [method room_over] higher, over the bar, as they stand
## over one another. All of it goes with the death.
##
## It moves in [method advance], which its sprite calls as it advances. The ring breathes by its
## own [member CanvasItem.self_modulate]; the crown and the bar are drawn again only when the fill
## or the bar's showing changes, so a still frame draws nothing and allocates nothing.

## The bar's size, in world pixels.
const BAR_SIZE: Vector2 = Vector2(24, 2)
## Pixels between the top of the head and the bar's foot: the row of status marks and their gap
## ([StatusMarks]), and one more.
const BAR_RAISE: float = StatusMarks.MARK + StatusMarks.MARK_GAP + 1.0
## How much higher a name or a callout over a champion stands than over any other fighter: clear
## of the crown, which rises above the bar (a name's box reaches some 8 pixels under its anchor).
const ROOM: float = 12.0
## Pixels between the crown and the bar's left end.
const CROWN_GAP: float = 1.0
## The crown's sheet and part.
const CROWN_SHEET: String = "res://assets/sprites/effects/champion_crown.png"
const CROWN_PART: StringName = &"crown"
## The crown's gold (its sheet's `o`), which the ring and the lit lines are drawn in.
const GOLD: StringName = UiColours.GOLD
## How far its lit lines are taken to [constant GOLD]: most of the way, so the gold reads over
## lines that are all but white, while what is left of their own colour keeps a hot line apart
## from the rest. Its dark lines, its shading, are not touched.
const GOLD_SHARE: float = 0.8
## The ring: how far it reaches past the body either side, and how deep it is; one breath in
## [constant RING_SECONDS], between [constant RING_LOW] of its strength and all of it.
const RING_REACH: float = 3.0
const RING_DEPTH: float = 2.0
const RING_SECONDS: float = 2.4
const RING_LOW: float = 0.55

## True while each draw records its rectangles and their colours in [member strokes] and
## [member stroke_colours] (for tests).
static var recording: bool = false
static var _crown: Texture2D
static var _life_look: ShaderMaterial

## The rectangles the last draw of the bar painted and their colours, the crown's box it drew
## (none when it drew no crown), and how many pixels the ring's last draw painted, while
## [member recording].
var strokes: Array[Rect2] = []
var stroke_colours: PackedColorArray = []
var crown_drawn: Rect2 = Rect2()
var ring_drawn: int = 0
## How many times the ring or the crown and bar have been drawn.
var draws: int = 0

var _sprite: CharacterSprite
var _world: World
## The champion's id in the fight.
var _id: int = -1
var _light: DeepglowTone
## The crown and the bar, over the figures and under the names.
var _over: Node2D
## The top of the body's box over the feet, and half its width: read once, as a monster's body
## keeps its box.
var _top: float = 0.0
var _half: float = 0.0
## The bar's fill in pixels, or -1 while it shows no bar.
var _fill: int = -1
var _time: float = 0.0


## Crowns [param sprite], the sprite of [param monster] in [param world]: its mark, made once (a
## second call answers the first's).
static func put_on(sprite: CharacterSprite, monster: Combatant, world: World) -> ChampionMark:
	if sprite.champion != null:
		return sprite.champion
	var mark := ChampionMark.new()
	mark.name = "ChampionMark"
	mark._sprite = sprite
	mark._world = world
	mark._id = monster.id
	var area: StringName = sprite.area
	if area.is_empty():
		area = MonsterLife.home_of(monster.def_id)
	mark._light = UiColours.of_area(area)
	var box: Rect2i = SpriteBounds.box_of(sprite)
	mark._top = float(box.position.y)
	mark._half = maxf(float(-box.position.x), float(box.end.x))
	mark.visibility_layer |= WorldGlow.LAYER
	mark._over = Node2D.new()
	mark._over.name = "Over"
	mark._over.z_index = World.EFFECTS_Z
	mark._over.z_as_relative = false
	mark._over.draw.connect(mark._paint_over)
	mark.add_child(mark._over)
	sprite.add_child(mark)
	sprite.move_child(mark, 0)  # under the figure
	sprite.champion = mark
	sprite.look.set_champion(UiColours.colour(GOLD), GOLD_SHARE)
	if sprite.monster != null:
		sprite.monster.material = life_look()
	mark.advance(0.0)
	return mark


## Takes the mark off [param sprite], if it bears one, and its lines back to its kind's: a
## monster crowned for a while and then not ([ShowcaseChampion]).
static func take_off(sprite: CharacterSprite) -> void:
	if sprite.champion == null:
		return
	sprite.champion.queue_free()
	sprite.remove_child(sprite.champion)
	sprite.champion = null
	sprite.look.set_champion(UiColours.colour(GOLD), 0.0)
	if sprite.monster != null:
		sprite.monster.material = null


## The material a champion's [MonsterLife] draws its bits in: the figure's shader with only its
## lit pixels taken to gold, as its figure's are. One, shared by every champion.
static func life_look() -> ShaderMaterial:
	if _life_look == null:
		_life_look = ShaderMaterial.new()
		_life_look.shader = CharacterSprite.FLASH_SHADER
		_life_look.set_shader_parameter(&"champion_gold", UiColours.colour(GOLD))
		_life_look.set_shader_parameter(&"champion_share", GOLD_SHARE)
	return _life_look


## How much higher than over any other fighter a name or callout over [param sprite] stands: the
## mark's room over a champion's head, 0 over any other.
static func room_over(sprite: CharacterSprite) -> float:
	return ROOM if sprite.champion != null and sprite.champion.visible else 0.0


## Moves it on by [param delta] seconds: the ring's breath, the bar's place over the head and its
## fill from the champion's health in the fight. Hidden for good once the champion is dead, and
## while something has carried it off.
func advance(delta: float) -> void:
	visible = not _sprite.is_dead() and not _sprite.loans.is_away()
	if not visible:
		return
	_time += delta
	self_modulate.a = lerpf(RING_LOW, 1.0, 0.5 + 0.5 * cos(_time * TAU / RING_SECONDS))
	var at := Vector2(0.0, roundf(_top - SpriteBounds.hover(_sprite) - BAR_RAISE - BAR_SIZE.y))
	if _over.position != at:
		_over.position = at
	var fill: int = -1
	var battle: Battle = _world.simulation.expedition.battle
	var fighter: Combatant = battle.combatant(_id) if battle != null else null
	if fighter != null and fighter.is_alive():
		fill = ceili(BAR_SIZE.x * fighter.health / maxf(float(fighter.max_health), 1.0))
		fill = clampi(fill, 0, int(BAR_SIZE.x))
	if fill != _fill:
		_fill = fill
		_over.queue_redraw()


## True while the bar shows: from the fight's start to the death.
func bar_shown() -> bool:
	return _fill >= 0 and is_visible_in_tree()


## The bar's box, in the world's pixels (as [method SpriteBounds.body_rect]'s).
func bar_box() -> Rect2:
	return Rect2(_origin() + _bar().position, BAR_SIZE)


## The crown's box, in the world's pixels.
func crown_box() -> Rect2:
	var crown: Rect2 = _crown_at()
	return Rect2(_origin() + crown.position, crown.size)


## How many pixels of the bar are filled; -1 while it shows no bar.
func filled() -> int:
	return _fill


## The ring's colour: the crown's gold.
func ring_colour() -> Color:
	return UiColours.colour(GOLD)


## The light the bar is filled with and the callout is drawn in: the area's hot light.
func light_colour() -> Color:
	return _light.hot


## Where the bar's top-left stands from its sprite's parent's origin, in the world's pixels.
func _origin() -> Vector2:
	return _sprite.position + World.FEET_LIFT + _over.position


## The bar's box over the crown's node.
func _bar() -> Rect2:
	return Rect2(Vector2(-BAR_SIZE.x / 2.0, 0.0), BAR_SIZE)


## The crown's box over the crown's node: at the bar's left end, or over the middle of the head
## while there is no bar; its foot on the bar's.
func _crown_at() -> Rect2:
	var size: Vector2 = _crown_texture().get_size()
	var x: float = -floorf(size.x / 2.0)
	if _fill >= 0:
		x = -BAR_SIZE.x / 2.0 - CROWN_GAP - size.x
	return Rect2(Vector2(x, BAR_SIZE.y - size.y), size)


## The ring round the feet, a pixel at a time.
func _draw() -> void:
	draws += 1
	var reach: float = roundf(_half + RING_REACH)
	var colour: Color = UiColours.colour(GOLD)
	if recording:
		ring_drawn = 0
	var last: float = -1.0
	for x: int in range(-int(reach), int(reach) + 1):
		var share: float = float(x) / reach
		var y: float = roundf(RING_DEPTH * sqrt(maxf(1.0 - share * share, 0.0)))
		var low: float = y if last < 0.0 else minf(y, last)
		var tall: float = 1.0 + (0.0 if last < 0.0 else absf(y - last))
		_ring_stroke(Rect2(x, low, 1, tall), colour)  # the near side
		_ring_stroke(Rect2(x, -low - tall + 1.0, 1, tall), colour)  # the far side
		last = y


func _paint_over() -> void:
	draws += 1
	if recording:
		strokes.clear()
		stroke_colours.clear()
		crown_drawn = Rect2()
	if _fill >= 0:
		_stroke(_bar(), _light.dim)
		if _fill > 0:
			var lit: Rect2 = _bar()
			lit.size.x = _fill
			_stroke(lit, _light.hot)
	_over.draw_texture_rect(_crown_texture(), _crown_at(), false)
	if recording:
		crown_drawn = _crown_at()


func _ring_stroke(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	if recording:
		ring_drawn += int(rect.size.x * rect.size.y)


func _stroke(rect: Rect2, colour: Color) -> void:
	_over.draw_rect(rect, colour)
	if recording:
		strokes.append(rect)
		stroke_colours.append(colour)


static func _crown_texture() -> Texture2D:
	if _crown == null:
		_crown = PixelSheet.load_sheet(CROWN_SHEET).part(CROWN_PART)
	return _crown
