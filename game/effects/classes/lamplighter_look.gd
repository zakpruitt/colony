class_name LamplighterLook
extends AbilityLook
## The look of one of the Lamplighter's abilities: what [LamplighterDrawer] hands the ability's
## events and acts to. Shared by the four: where its lamp is and where the others stand, the light
## it lends to what they hold ([method draw_shine]), and what stands behind the figures
## ([method draw_behind]).
##
## What an ally holds shines for as long as the light it was lent lasts, and is out at once when it
## falls ([class Lent]).


## Light lent to what others hold: whose, and till what age of the act that has it.
class Lent:
	extends RefCounted
	var until: Dictionary[int, float] = {}

	## Lends it to fighter [param id] till [param age]; it keeps it longer if it has it longer.
	func lend(id: int, age: float) -> void:
		var had: float = until.get(id, 0.0)
		until[id] = maxf(had, age)

	## True while fighter [param id] has it at [param age].
	func has(id: int, age: float) -> bool:
		var till: float = until.get(id, 0.0)
		return till > age

	## Takes it from whoever does not stand.
	func leave_the_fallen(drawer: ClassDrawer) -> void:
		for id: int in until:
			if until[id] > 0.0 and not drawer.standing(id):
				until[id] = 0.0

	## All of it is out by [param age], as the fight is over.
	func end(age: float) -> void:
		for id: int in until:
			until[id] = minf(until[id], age)


## Where its lamp is from its feet, the way it faces and up, when the figure is not shown.
const LAMP: Vector2 = Vector2(9, -26)
## The part of the figure that has the lamp.
const POLE: NodePath = ^"Mirror/Rig/weapon"
## How much of its colour a line is painted in, over its dim: the glow lightens what is lit
## ([WorldGlow]), and this bright a colour to white.
const UNDER_GLOW: float = 0.72
## Changes of a flame, and of light on a blade, a second.
const FLICKERS: float = 14.0
## Light lent that is about to go blinks for as long, in seconds.
const GOES_OUT: float = 0.25
## Of a blade's lit pixels, at most as many shine at a time, and as many stray beside it.
const SHINES: int = 48
const STRAYS: int = 3
## A spark thrown where a blow lands: its seconds, how fast it falls and what a bounce leaves.
const SPARK_LIFE: float = 0.4
const SPARK_FALLS: float = 90.0
const SPARK_BOUNCES: float = 0.3
## The embers of a flame that goes out in the air, and how fast they fly.
const EMBERS: int = 4
const EMBERS_FAST: float = 24.0

var drawer: LamplighterDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]).
var lines := DeepglowTone.new()


func _init(by: LamplighterDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: LamplighterBehind) -> void:
	pass


## [param event] of the fight, of one of [constant LamplighterDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## The wind-up that [param act] was begun in has come to nothing: it is over.
func in_vain(act: ClassDrawer.Act) -> void:
	act.life = 0.0


# --- Where things are ---------------------------------------------------------


## Where the lamp of the Lamplighter of [param act] burns, however it holds it or lies.
func lamp_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return act.from + Vector2(LAMP.x * act.facing, LAMP.y)
	var pole := sprite.get_node(POLE) as Sprite2D
	var wick: Vector2 = LamplighterCompanion.WICK + LamplighterSpots.CENTRE
	var on_it: Vector2 = pole.global_transform * (pole.offset + wick)
	return (sprite.position + on_it - sprite.global_position).floor()


## Where fighter [param id] stands, or [param otherwise] when it is not shown.
func feet_of(id: int, otherwise: Vector2 = Vector2.ZERO) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	return sprite.position if sprite != null else otherwise


## The first and the last column that are open beside [param at] in the room as drawn; with no end
## to either side for one who is not in it yet.
func walls_beside(at: Vector2) -> Vector2:
	var room: Array = ClericDrawer.room_of(drawer.world())
	var left: float = ClericDrawer.ray_end(room, at, Vector2.LEFT).x
	var right: float = ClericDrawer.ray_end(room, at, Vector2.RIGHT).x - 1.0
	return Vector2(left, right) if left < right else Vector2(-INF, INF)


## The one fighter that [param effect] of fighter [param id]'s, used on fighter [param target],
## would find now, or -1.
func one_found(effect: AbilityEffect, id: int, target: int = -1) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(id) if battle != null else null
	if user == null:
		return -1
	var aimed: Combatant = battle.combatant(target) if target >= 0 else null
	var found: Combatant = BattleAbilities.one_found(battle, user, effect, aimed)
	return found.id if found != null else -1


## The way enemy [param id] faces: 1 to the right, -1 to the left.
func way_of(id: int) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	return LamplighterBody.of(sprite.look.drawn_sheet).way_of(sprite) if sprite != null else -1.0


## True for a guardian.
func is_guardian(id: int) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	var def: MonsterDef = Content.monster(fighter.def_id) if fighter != null else null
	return def != null and def.guardian


## The place [param share] of the way from [param from] to [param to], over a bow [param high]
## pixels high.
static func over(from: Vector2, to: Vector2, share: float, high: float) -> Vector2:
	return from.lerp(to, share) - Vector2(0.0, sin(share * PI) * high)


## A steady share from 0 up to 1 for the [param index]th of what [param salt] is of.
static func chance(salt: int, index: int) -> float:
	return (hash(Vector2i(salt, index)) & 0xffff) / 65536.0


## Throws [param count] sparks in the lamp's colours out from [param at], at up to [param fast]
## pixels a second.
func throw_sparks(at: Vector2, count: int, fast: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var way: Vector2 = Vector2.from_angle(TAU * (i + rng.randf()) / count)
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		way *= fast * rng.randf_range(0.5, 1.0)
		drawer.spark(at, way, colour, SPARK_LIFE, SPARK_FALLS, SPARK_BOUNCES)


## What was on its way through the air at [param places], and has nobody to go to any more, goes out
## where it is.
func go_out(places: PackedVector2Array) -> void:
	for at: Vector2 in places:
		throw_sparks(at, EMBERS, EMBERS_FAST)


## Lays [param ink] in its own colours on [param canvas], its own middle at [param at], in one
## stroke.
static func lay(canvas: DrawerCanvas, ink: PixelInk, at: Vector2i) -> void:
	canvas.draw_set_transform(Vector2(at))
	ink.draw_on(canvas)
	canvas.draw_set_transform(Vector2.ZERO)
	if canvas.recording:
		for pixel: Vector2 in ink.pixels():
			canvas.recorded[at + Vector2i(pixel)] = ink.colour_at(Vector2i(pixel))


# --- Light on what is held ----------------------------------------------------


## True while fighter [param id] has what [param lent] lends it at [param age] and its figure is
## there to be drawn on: one can be taken out of the world after an act's last [method tick].
func wears(lent: Lent, id: int, age: float) -> bool:
	return lent.has(id, age) and drawer.standing(id)


## What fighter [param id] holds shines at [param age] of an act: every lit pixel of it in the
## lamp's light, which runs along it, and a few beside it. It blinks with [param left] seconds to
## go under [constant GOES_OUT].
func draw_shine(id: int, age: float, left: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or (left < GOES_OUT and DrawerMath.blinked(age)):
		return
	var held: LamplighterWeapons = LamplighterWeapons.of(sprite.look.drawn_sheet)
	if held.lit.is_empty():
		return
	var beat: int = int(age * FLICKERS)
	var placed: Transform2D = held.to_world(sprite)
	var every: int = ceili(held.lit.size() / float(SHINES))
	for index: int in range(beat % every, held.lit.size(), every):
		var at: Vector2 = LamplighterSpots.spot(placed, held.lit[index])
		var turn: int = (index / every + beat) % 4
		drawer.px(at, Color.WHITE if turn == 0 else tone().hot if turn == 1 else tone().colour)
	for stray: int in STRAYS:
		var share: float = chance(id + stray * 31, beat)
		var beside: Vector2 = held.lit[int(share * held.lit.size())]
		var side: int = 1 if (beat + stray) % 2 == 0 else -1
		var off := Vector2(side, -1 - int(share * 7.0) % 2)
		drawer.px(LamplighterSpots.spot(placed, beside) + off, tone().colour)
