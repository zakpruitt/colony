class_name ShepherdDrinker
extends RefCounted
## Somebody who has a bottle of the Shepherd's Warm Milk, or has had one, and what shows it for as
## long as it does it good: a white moustache, a golden drop to each heal of Honey in It, bones that
## light up for Strong Bones, and a bigger moustache and bigger arms for Full Cream. Times are the
## ages of the act that shows it ([ShepherdWarmMilk]).

## The mouth from the middle of the eyes, on a sheet, and the upper lip.
const MOUTH: Vector2 = Vector2(2, 3)
const LIP: Vector2 = Vector2(0, 2)
## Where the middle of the eyes is over the feet of one that is not shown.
const EYES: Vector2 = Vector2(0, -21)
## Seconds the moustache is there for without anything that lasts longer, and those it takes to be
## licked off.
const MOUSTACHE: float = 3.0
const LICKED: float = 0.3
## Bones: the seconds they are lit for, and how long each blink is.
const LIT: float = 0.55
const BLINK: float = 0.09
## Arms: where the right one begins from the feet, the seconds they take to swell, and those they
## are bent for at a blow and by how much more.
const SHOULDER: Vector2 = Vector2(4, -15)
const SWELLS: float = 0.18
const FLEXES: float = 0.2
const FLEXED: float = 0.25
## The golden drop: the seconds before a heal at which it begins to gather, the share of them that
## takes, how far over the lip it does, and the seconds it splashes for.
const GATHERS: float = 0.34
const GATHERED: float = 0.4
const OVER: float = 18.0
const SPLASHES: float = 0.16
const SPLASHED: PackedVector2Array = [
	Vector2(-1, 0), Vector2(1, 0), Vector2(-0.7, -0.7), Vector2(0.7, -0.7)
]

var id: int
## How far back it leans in this frame, in radians.
var leans: float = 0.0
## When its bottle was empty, and until when the moustache of that is there.
var wiped: float = INF
var clean: float = 0.0
## From when to when it mends, is stronger and has the shield.
var mends: Vector2 = Vector2(INF, -INF)
var strong: Vector2 = Vector2(INF, -INF)
var shielded: Vector2 = Vector2(INF, -INF)
## When its arms were bent last, and when its bones lit up.
var flexed: float = -INF
var lit: float = -INF

## The look that shows it, and the middle of its eyes on its sheet.
var _look: ShepherdLook
var _eyes: Vector2
var _gold: Color = Deepglow.colour(&"gold")


## Fighter [param who], as [param look] shows it.
func _init(look: ShepherdLook, who: int) -> void:
	id = who
	_look = look
	var eyes: Rect2 = look.eyes_of(who)
	_eyes = eyes.get_center() if eyes.has_area() else ShepherdLook.FACE


## The pixel its mouth is on as it is drawn now, and that of its upper lip.
func mouth() -> Vector2:
	return _on_face(MOUTH)


func lip() -> Vector2:
	return _on_face(LIP)


func _on_face(place: Vector2) -> Vector2:
	return _look.on_head(id, _eyes + place, _look.feet_of(id) + EYES) - ShepherdStamp.HALF


## Its bottle is empty at [param at].
func empties(at: float) -> void:
	wiped = at
	clean = maxf(clean, at + MOUSTACHE)


## What it has had does it no more good from [param at] on, and its moustache is gone by
## [param by].
func ends(at: float, by: float) -> void:
	mends.y = minf(mends.y, at)
	strong.y = minf(strong.y, at)
	shielded.y = minf(shielded.y, at)
	clean = minf(clean, by)


## Until when any of it shows.
func last() -> float:
	return maxf(_moustache_until(), maxf(strong.y, mends.y + SPLASHES))


func _moustache_until() -> float:
	return maxf(clean, maxf(mends.y, maxf(strong.y, shielded.y)))


## What is on it at [param now], over its figure.
func draw(now: float) -> void:
	var facing: float = _look.facing_of(id)
	var since: float = now - lit
	if since < LIT and int(since / BLINK) % 2 == 0:
		var feet: Vector2 = _on_body(Vector2.ZERO)
		ShepherdPictures.bones.draw(_look.drawer, feet, _look.paints, facing, Vector2.ONE, -leans)
	var until: float = _moustache_until()
	if now >= wiped and now < until:
		var stamp: ShepherdStamp = ShepherdPictures.moustache
		if now >= strong.x and now < strong.y:
			stamp = ShepherdPictures.big_moustache
		var left := Vector2(minf((until - now) / LICKED, 1.0), 1.0)
		stamp.draw(_look.drawer, lip(), _look.paints, facing, left)
	if now >= mends.x:
		_draw_honey(now)


## Its arms at [param now], on [param canvas] behind the figures: they swell, and are bent as they
## do and at every blow it lands.
func draw_behind(now: float, canvas: DrawerCanvas) -> void:
	if now < strong.x or now >= strong.y:
		return
	var grown: float = minf((now - strong.x) / SWELLS, 1.0)
	grown = maxf(minf(grown, (strong.y - now) / SWELLS), 0.3)
	var bent: float = ShepherdLook.there_and_back((now - flexed) / FLEXES)
	bent = maxf(bent, ShepherdLook.there_and_back((now - strong.x - SWELLS) / FLEXES))
	var shape: Vector2 = Vector2.ONE * (grown + FLEXED * bent)
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = _on_body(Vector2(SHOULDER.x * side, SHOULDER.y))
		ShepherdPictures.arm.draw(canvas, at, _look.paints, side * _look.facing_of(id), shape)


## Where [param place] from its feet, the way it faces, is on its body as that is drawn now.
func _on_body(place: Vector2) -> Vector2:
	var way: float = _look.facing_of(id)
	var spot: Vector2 = Vector2(place.x * way, place.y).rotated(-leans * way)
	return _look.feet_of(id) + _look.shift_of(id) + spot


## A golden drop gathers over it before a heal, falls to its mouth on the beat and splashes there.
func _draw_honey(now: float) -> void:
	var beat: float = fposmod(now - mends.x, 1.0)
	var drawer: ShepherdDrawer = _look.drawer
	if beat >= 1.0 - GATHERS and now < mends.y:
		var share: float = (beat - 1.0 + GATHERS) / GATHERS
		var fallen: float = maxf(share - GATHERED, 0.0) / (1.0 - GATHERED)
		var at := Vector2i((lip() - Vector2(0.0, OVER * (1.0 - fallen * fallen))).round())
		if share < GATHERED * 0.5:
			drawer.px_rect(Rect2i(at.x, at.y - 1, 1, 2), _gold)
			return
		drawer.px_rect(Rect2i(at.x, at.y - 3, 1, 5), _gold)
		drawer.px_rect(Rect2i(at.x - 1, at.y - 1, 3, 2), _gold)
		drawer.px(Vector2(at.x - 1, at.y - 1), Color.WHITE)
	elif now >= mends.x + 1.0 and now < mends.y + SPLASHES and beat < SPLASHES:
		var out: float = 3.0 + 4.0 * beat / SPLASHES
		var from: Vector2 = lip()
		for aside: Vector2 in SPLASHED:
			drawer.line(from + aside * (out - 1.5), from + aside * out, _gold)
