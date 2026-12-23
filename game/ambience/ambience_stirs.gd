class_name AmbienceStirs
extends RefCounted
## What the party's passing sets off among one level's things: each thing of
## [constant TABLE]'s kinds answers once as the party comes by it, and again only after the party
## has gone. [AmbienceLevel] tells it where the party is ([method pass_by]) and throws up what
## each answer asks for ([method flecks]).

## Where on a thing its flecks come from.
enum From { TOP, FOOT, UNDER }

## How near the party's middle comes, aside and up or down, for a thing to answer.
const NEAR: Vector2 = Vector2(22.0, 48.0)
## Pixels the party moves between two looks, and the most it can walk between them: further, it
## was put there, and nothing it stands by answers.
const LOOK_EVERY: float = 3.0
const PUT: float = 40.0

## By kind: how many flecks; from where; the Deepglow names they are in, after the area's id;
## pixels a second up, least and most (below nothing: down); how far aside; how fast they fall
## back, in pixels a second each second; and the seconds they last.
const TABLE: Dictionary[StringName, Array] = {
	&"mushroom": [6, From.TOP, ["_flora", "_7"], 6.0, 18.0, 9.0, 0.0, 1.6],
	&"glow_mushroom": [6, From.TOP, ["_flora", "_light"], 8.0, 20.0, 9.0, 0.0, 1.6],
	&"crystal": [3, From.TOP, ["_light_hot", "_flora"], 10.0, 24.0, 10.0, 0.0, 0.8],
	&"puddle": [5, From.TOP, ["_light", "_7"], 30.0, 52.0, 26.0, 260.0, 0.6],
	&"roots": [4, From.UNDER, ["_6", "_7"], -10.0, -2.0, 6.0, 40.0, 1.2],
	&"stalactite": [2, From.UNDER, ["_5", "_light_dim"], -12.0, -2.0, 3.0, 220.0, 0.9],
	&"web": [3, From.UNDER, ["_light_dim", "_6"], -8.0, -2.0, 6.0, 12.0, 1.4],
	&"urn": [3, From.FOOT, ["_7", "_6"], 12.0, 26.0, 16.0, 90.0, 0.7],
	&"pot": [3, From.FOOT, ["_7", "_6"], 12.0, 26.0, 16.0, 90.0, 0.7],
	&"crate": [4, From.FOOT, ["_7", "_6"], 12.0, 26.0, 18.0, 90.0, 0.7],
	&"bones": [3, From.FOOT, ["_light_dim", "_6"], 12.0, 24.0, 14.0, 90.0, 0.7],
	&"skull": [2, From.FOOT, ["_light_dim", "_6"], 12.0, 24.0, 10.0, 90.0, 0.7],
}
const NAMES: int = 2
## The picture of a candle not lit, and where its wick is on it.
const CANDLE: StringName = &"alcove_candle"
const WICK: Vector2 = Vector2(7, 7)

## Where the wicks of the candles lit so far are, in world pixels.
var candles: PackedVector2Array = []

var _area: StringName
var _things: Array[AmbienceProp] = []
var _by: PackedByteArray = []
var _unlit: Dictionary[AmbienceProp, bool] = {}
var _at: Vector2 = Vector2.INF


## The things of [param props], in a level of [param area], that answer.
func _init(props: Array[AmbienceProp], area: StringName) -> void:
	_area = area
	var stub: Rect2 = PixelSheet.load_sheet(AmbienceLevel.DIR + "crypt.png").part(CANDLE).region
	for prop: AmbienceProp in props:
		var picture: AtlasTexture = prop.texture as AtlasTexture
		if prop.name == &"alcove" and picture != null and picture.region == stub:
			_unlit[prop] = true
		elif not TABLE.has(prop.name):
			continue
		_things.append(prop)
		_by.append(0)


## The party's middle is at [param at] (world pixels) now: the things it has just come by, each
## to answer once. None where the party was put there, not walked. A candle among them is lit.
func pass_by(at: Vector2) -> Array[AmbienceProp]:
	var answering: Array[AmbienceProp] = []
	var moved: float = at.distance_to(_at) if _at.is_finite() else INF
	if moved < LOOK_EVERY:
		return answering
	_at = at
	for i: int in _things.size():
		var middle: Vector2 = _things[i].rect.get_center()
		var near: bool = absf(middle.x - at.x) < NEAR.x and absf(middle.y - at.y) < NEAR.y
		if near and _by[i] == 0 and moved <= PUT:
			answering.append(_things[i])
			if _unlit.erase(_things[i]):
				candles.append(_things[i].drawn_at + WICK)
		_by[i] = 1 if near else 0
	return answering


## What [param prop] gives up, falling no lower than [param floor_px]; nothing for a candle.
func flecks(prop: AmbienceProp, floor_px: float, rng: RandomNumberGenerator) -> Array[AmbienceMote]:
	var given: Array[AmbienceMote] = []
	if not TABLE.has(prop.name):
		return given
	var row: Array = TABLE[prop.name]
	var count: int = row[0]
	var names: Array = row[NAMES]
	for i: int in count:
		var at := Vector2(rng.randf_range(prop.rect.position.x, prop.rect.end.x), 0.0)
		match row[1]:
			From.TOP:
				at.y = prop.rect.position.y
			From.FOOT:
				at.y = prop.rect.end.y - 1.0
			From.UNDER:
				at.y = prop.rect.end.y - rng.randf_range(0.0, prop.rect.size.y * 0.5)
		var named: String = names[i % names.size()]
		var last: float = row[7]
		var fleck := AmbienceMote.new(&"fleck", at, last * rng.randf_range(0.6, 1.0))
		fleck.origin.y = floor_px
		fleck.colour = Deepglow.colour(StringName(_area + named))
		var least: float = row[3]
		var most: float = row[4]
		var aside: float = row[5]
		fleck.velocity = Vector2(rng.randf_range(-aside, aside), -rng.randf_range(least, most))
		fleck.weight = row[6]
		given.append(fleck)
	return given
