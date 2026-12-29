class_name ShepherdLook
extends AbilityLook
## The look of one of the Shepherd's abilities: what [ShepherdDrawer] hands the ability's events and
## acts to. Shared by the four: the colours their small pictures are drawn in ([ShepherdStamp]),
## what is painted behind the figures ([method draw_behind]), whom a landing reached
## ([method _those_reached]), and where somebody is drawn.


## What a look keeps of one use, for as long as an act shows it. Times are the act's ages.
class Kept:
	extends RefCounted
	## When the fight was over.
	var ended: float = INF


## Those a landing reached, each with where it stood.
class Some:
	extends RefCounted
	var who: Array[int] = []
	var at := PackedVector2Array()


## How much of its colour a line is painted in, over its dim. The glow lightens what is lit
## ([WorldGlow]), and this pale a colour to white; painted so it comes out as the colour itself.
const UNDER_GLOW: float = 0.6
## Where the curl of the crook is on the Shepherd's sheet, and where that is from its feet, the way
## it faces and up, when the figure is not shown.
const ON_SHEET: Vector2 = Vector2(22.5, 3.5)
const CROOK: Vector2 = Vector2(7, -28)
const PART: NodePath = ^"Mirror/Rig/weapon"
## The head of a hero, and where the middle of its face is on a sheet that says of no eyes there.
const HEAD: NodePath = ^"Mirror/Rig/head"
const FACE: Vector2 = Vector2(16.5, 9.5)
## An enemy no wider than this each way is thrown as far as any ([method lightness]).
const SMALL: float = 11.0
## The flecks of wool that fly up from somebody struck: how many, how fast, for how long and how
## they fall.
const FLIES: int = 5
const FLIES_FAST: Vector2 = Vector2(30, 75)
const FLIES_LAST: Vector2 = Vector2(0.3, 0.55)
const FLIES_FALL: float = 130.0
## Seconds after a fight is over by which nothing of a use is seen any more.
const GOES_BY: float = 1.0

var drawer: ShepherdDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]), and all its
## small pictures are drawn in ([constant ShepherdStamp.PAINTS]).
var lines := DeepglowTone.new()
var paints := PackedColorArray()

## The last use of the ability by each Shepherd's id, whether or not it was shown: its tick, and
## whom it was on.
var last_uses: Dictionary[int, Vector2i] = {}


func _init(by: ShepherdDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim
	paints = [drawer.dark, lines.dim, lines.colour, lines.hot, Color.WHITE]


## The seconds from the last use of the ability to [param event], something of it that has landed:
## what the game skipped the use of is picked up as old as that.
func since_use(event: SimEvent) -> float:
	return float(event.tick - _last_use(event).x) / Simulation.TICKS_PER_SECOND


## The use that [param event] is of: its tick, and whom it was on.
func _last_use(event: SimEvent) -> Vector2i:
	return last_uses.get(event.source_id, Vector2i(event.tick, -1))


## The fight is over: whatever [param act] still shows of it is gone soon.
func ending(act: ClassDrawer.Act) -> void:
	var kept: Kept = drawer.shape_of(act) as Kept
	if kept != null:
		kept.ended = minf(kept.ended, act.age)
	act.life = minf(act.life, act.age + GOES_BY)


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## [param event] of the fight, of one of [constant ShepherdDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## Draws [param count] tufts that flew up from [param at] when [param act] was [param began] old, in
## the look's colours ([method ShepherdTufts.draw]).
func _draw_tufts(
	act: ClassDrawer.Act,
	at: Vector2,
	began: float,
	count: int,
	speed: float,
	salt: int,
	way: float = 0.0,
	half: Vector2 = Vector2.ZERO
) -> void:
	var most: float = (drawer.shape_of(act) as Kept).ended + GOES_BY - began
	ShepherdTufts.draw(
		drawer, paints, at, act.age - began, count, speed, act.salt + salt, way, half, most
	)


## Wool flies up from everybody whom the landing being handed to this look reached: a blow is seen
## on whoever it strikes, also on one that it fells.
func _have_wool_fly() -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in drawer.reached_count():
		var middle: Vector2 = drawer.reached_at(i, true)
		for fleck: int in FLIES:
			var out: Vector2 = Vector2.from_angle(rng.randf_range(-PI * 0.9, -PI * 0.1))
			out *= rng.randf_range(FLIES_FAST.x, FLIES_FAST.y)
			var life: float = rng.randf_range(FLIES_LAST.x, FLIES_LAST.y)
			var tint: Color = lines.colour if fleck % 2 == 0 else lines.hot
			drawer.spark(middle, out, tint, life, FLIES_FALL)


## Whom the landing being handed to this look reached.
func _those_reached() -> Some:
	var some := Some.new()
	for i: int in drawer.reached_count():
		some.who.append(drawer.reached(i))
		some.at.append(drawer.reached_at(i))
	return some


## Where the curl of the crook of the Shepherd of [param act] is, as its arm is held now.
func crook_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return act.from + Vector2(CROOK.x * act.facing, CROOK.y)
	return _on_part(sprite, PART, ON_SHEET)


## The box of the eyes in the head of fighter [param id] on its sheet; empty when that says of none.
func eyes_of(id: int) -> Rect2:
	var sprite: CharacterSprite = drawer.world().character(id)
	var found := Rect2()
	if sprite == null:
		return found
	for eye: Vector2i in PixelSheet.load_sheet(sprite.look.sheet_path).eyes(&"head"):
		var there := Rect2(eye, Vector2.ONE)
		found = found.merge(there) if found.has_area() else there
	return found


## Where [param place] of the sheet of hero [param id] is on its head as that is drawn now, or
## [param otherwise] when it is not shown.
func on_head(id: int, place: Vector2, otherwise: Vector2) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	return _on_part(sprite, HEAD, place) if sprite != null else otherwise


static func _on_part(sprite: CharacterSprite, path: NodePath, place: Vector2) -> Vector2:
	var part := sprite.get_node(path) as Sprite2D
	var on_it: Vector2 = part.global_transform * (part.offset + place)
	return sprite.position + on_it - sprite.global_position


## 1 for a fighter [param id] that faces right, -1 for one that faces left.
func facing_of(id: int) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	return float(sprite.seat.facing) if sprite != null else 1.0


## The nearest enemy of fighter [param id], as an effect that lands on it would find it now, or -1.
func nearest_to(id: int) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	var found: Combatant = battle.aim.nearest_enemy(fighter) if fighter != null else null
	return found.id if found != null else -1


## Where fighter [param id] stands, or [param otherwise] when it is not shown.
func feet_of(id: int, otherwise: Vector2 = Vector2.ZERO) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	return sprite.position if sprite != null else otherwise


## How far from its feet its body is drawn in this frame: it lunges, is thrown back and hops, and a
## look may have it drawn elsewhere ([SpriteLoans]).
func shift_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2.ZERO
	var mirror := sprite.get_node("Mirror") as Node2D
	var stands: float = 0.0 if sprite.seat.facing > 0 else 1.0
	return own_shift_of(id) + mirror.position - Vector2(stands, 0.0)


## The same without what a look does to it.
func own_shift_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2.ZERO
	var shift: Vector2 = sprite.seat.rig_shift()
	if sprite.monster != null:
		var own: Vector2 = sprite.monster.body.shift
		shift += Vector2(own.x * sprite.seat.facing, own.y).round()
	return shift


## Whether the figure of fighter [param id] is drawn: a move may have it hidden.
func is_seen(id: int) -> bool:
	var sprite: CharacterSprite = drawer.world().character(id)
	return sprite != null and (sprite.get_node(^"Mirror") as Node2D).visible


## Has the figure of fighter [param id] turned over backwards by [param turned] radians in this
## frame, at [param shape] of its size and [param by] pixels from its place. False when somebody
## else has it, or a strike of its own is out, which would give way: then it is left as it is. The
## hero of [param act] is turned for as long as that has its figure ([member ClassDrawer.figures]).
func tip_back(
	act: ClassDrawer.Act,
	id: int,
	turned: float,
	shape: Vector2 = Vector2.ONE,
	by: Vector2 = Vector2.ZERO
) -> bool:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or sprite.is_dead():
		return false
	if id == act.source:
		if drawer.figures.of(act) == null:
			return false
	elif sprite.loans.is_lent() or _is_striking(id):
		return false
	sprite.loans.move_figure(by, turned)
	if shape != Vector2.ONE:
		sprite.loans.squeeze(shape)
	return true


## Whether hero [param id] is in the middle of a strike that its class draws itself.
func _is_striking(id: int) -> bool:
	var hero: Hero = drawer.world().simulation.party.hero(id) if is_hero(id) else null
	if hero == null:
		return false
	var strike: HeroStrike = drawer.world().bolts.strike_of(hero.class_id)
	return strike != null and strike.hero == id and strike.stage != HeroStrike.Stage.REST


## How far the figure of fighter [param id] is thrown, as a share of what a small one's is: the
## wider it is the less, and a guardian's hardly at all.
func lightness(id: int) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	if sprite == null or fighter == null or fighter.is_guardian():
		return 0.1
	return minf(SMALL / SpriteBounds.half_width(sprite), 1.0)


## The status [param kind] that is on fighter [param id] in the fight now, or null.
func status_on(id: int, kind: AbilityEffect.Status) -> CombatStatus:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter.status(kind) if fighter != null else null


## 0 at both ends of [param share] from 0 to 1 and before and after them, 1 in the middle.
static func there_and_back(share: float) -> float:
	return sin(PI * share) if share > 0.0 and share < 1.0 else 0.0


## Whether [param id] is a hero's.
static func is_hero(id: int) -> bool:
	return id >= 0 and id < Expedition.FIRST_MONSTER_ID
