class_name HeroStrike
extends DrawerFighters
## How the hero of one class strikes: what it throws, sends or does on the way to the one it
## strikes, and the way back, drawn in whole world pixels beside the class's drawer. A class has a
## strike of its own when there is a script named for its id beside this one ([constant STRIKE]);
## the strike of a class without one is a swing and, from further off, the streak of a [Bolt].
##
## [Bolts] makes it with the world and tells it of each strike of its hero: the wind-up beginning
## ([method begin]), the shot leaving ([method launch]), the blow or the heal landing
## ([method land]), and whatever cuts it short ([method let_go]). A script of its own hears of each
## in a hook ([method _began], [method _threw], [method _struck], [method _lost]), says in its
## [code]_init[/code] how long its ways are and how its figure swings, and shows the rest by the
## clock: [method _borrow] asks for what the strike borrows of its hero in this frame,
## [method _place] says where what it throws is ([member at]) and [method _draw_strike] paints.
##
## The clock is the simulation's: [member now] is its tick with the part of the next one gone by.
## A strike is on its way out from [member leaves], at its target from the very frame in which the
## tick its blow lands on is stepped ([member lands]), and back by [member home], before its hero
## winds up again. So a strike heard late is shown from where it would be. A blow that lands as its
## wind-up ends has only the wind-up to get there.
##
## It has nothing to undo as it ends: what it borrows is lent for a frame ([SpriteLoans]), and
## what it shows is painted from nothing. While one of its hero's abilities has the figure or the
## companion it does not begin, and lets go; that strike is a streak ([member declined]).

enum Stage {
	## Nothing shows but sparks still flying.
	REST,
	## Winding up, what it throws in its hero's hands still.
	WINDING,
	## On the way out.
	OUT,
	## Landed, and on the way back.
	BACK,
}

## The script of a class's strike, by its id.
const STRIKE: String = "res://game/effects/classes/%s_strike.gd"
## The least of a wind-up, in ticks, that comes before what it throws leaves.
const LEAST_WINDING: float = 1.0
## The least ticks what it throws takes to come back, however fast its hero strikes.
const LEAST_BACK: float = 1.0

## Each script found, by class id: kept, so that a world built later reads none again.
static var _scripts: Dictionary[StringName, GDScript] = {}

## How far its strike has got.
var stage: Stage = Stage.REST
## Who strikes whom, by their ids; a strike at one of its own mends.
var hero: int = -1
var target: int = -1
## The tick it is, with the part of the next gone by.
var now: float = 0.0
## The ticks its wind-up began and ends on, what it throws leaves on and lands on, and has come
## home on: not known until it is thrown, or lands with nothing thrown.
var began: float = 0.0
var due: float = 0.0
var leaves: float = 0.0
var lands: float = 0.0
var home: float = INF
## The tick its hero's strike is thrown on that is a streak, as this could not show it; -1 for none.
var declined: int = -1
## True in the frame a shot it draws lands in: [BoltTrails] flashes there.
var arrived: bool = false
## Where what it throws is, in the world's pixels.
var at: Vector2 = Vector2.ZERO
## Where its hero's feet are, those of the one it strikes, and where a blow strikes that one, each
## as this frame has them; those of one that has fallen, where it stood.
var from: Vector2 = Vector2.ZERO
var foot: Vector2 = Vector2.ZERO
var mark: Vector2 = Vector2.ZERO
## How far the body of the one it strikes reaches to either side of its feet.
var half: float = 0.0
## 1 when it strikes to the right, -1 to the left.
var way: float = 1.0

## The least ticks its way out is shown for: one from close by leaves before its wind-up ends.
var _least_out: float = 2.0
## The most ticks its way back takes.
var _most_back: float = 6.0
## How its figure swings ([constant CharacterSprite.MELEE_SWING]), and whether that blow falls as
## the strike lands, rather than as what it throws leaves.
var _swing: Dictionary[StringName, Vector2] = CharacterSprite.RANGED_SWING
var _swings_home: bool = false

## True once its shot has left, and once its blow has been told of.
var _thrown: bool = false
var _landed: bool = false
## Whether it borrowed anything of its hero's in the last frame.
var _borrowed: bool = false
## How far each body struck in this fight reaches, by id: measured once, as the heights are.
var _halves: Dictionary[int, float] = {}
## The parts of its hero's figure, of the sprite they were last asked of.
var _figure: Dictionary[StringName, Sprite2D] = {}
var _figure_of: CharacterSprite


## The script of class [param id]'s strike, or null for a class without one of its own.
static func script_of(id: StringName) -> GDScript:
	var path: String = STRIKE % id
	if not _scripts.has(id) and ResourceLoader.exists(path):
		_scripts[id] = load(path)
	return _scripts.get(id, null)


## Call once: it stands beside [param stage_of]'s effects layer from then on, under the class
## drawers, the numbers and the names.
func setup(stage_of: World) -> void:
	_world = stage_of
	_follow_looks()
	name = "%sStrike" % String(class_id()).to_pascal_case()
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	_rng.seed = hash(class_id())
	_world.add_child(self)
	_world.move_child(self, _world.effects_layer.get_index())


# --- What Bolts tells it ------------------------------------------------------


## Its hero winds up ([param event], an ATTACK_STARTED), and its shot will take [param flight]
## ticks from where the two stand (0 for a blow that lands as the wind-up ends). False, and nothing
## shows, when it cannot show this strike: the last one's shot is in the air yet, or an ability has
## the figure or the companion.
func begin(event: SimEvent, flight: int) -> bool:
	var sprite: CharacterSprite = _world.character(event.source_id)
	var lent: bool = sprite == null or (_is_lent(sprite) and not _borrowed)
	if lent or stage == Stage.OUT:
		declined = event.tick + event.amount
		return false
	_set_out(event, event.tick, event.amount, flight)
	var falls: float = lands if _swings_home else leaves
	sprite.play_attack(_seconds_to(falls), true, _swing)
	_began()
	return true


## The shot of [param event], a PROJECTILE_LAUNCHED, leaves. False when it is not this strike's to
## show ([member declined]).
func launch(event: SimEvent) -> bool:
	if event.tick == declined:
		return false
	if stage == Stage.REST or event.tick != int(due):
		# Its wind-up was not heard of: it is shown from here on.
		var fighter: Combatant = _fighter(event.source_id)
		if fighter == null or _world.character(event.source_id) == null:
			return false
		_set_out(event, event.tick - fighter.windup_ticks, fighter.windup_ticks, event.amount)
	lands = event.tick + event.amount
	leaves = minf(leaves, event.tick)
	_thrown = true
	_come_home()
	_threw()
	return true


## The blow or the heal has landed, or missed ([param event]).
func land(event: SimEvent) -> void:
	_landed = true
	if _thrown:
		arrived = true
	else:
		_come_home()
	_struck(event)


## Whether [param event], of a blow or a heal of its hero's, is this strike's landing.
func is_landing(event: SimEvent) -> bool:
	if stage == Stage.REST or _landed or event.tick != int(lands):
		return false
	return event.target_id == target and event.status < 0 and not event.later


## Whether the strike comes to nothing when fighter [param id] falls: its hero, or its target
## before it is struck.
func needs(id: int) -> bool:
	return id == hero or (id == target and not _landed)


## Nothing of the strike shows from now on, whatever it was doing: its hero or its target has
## fallen, its hero has something else to do, or the fight is over.
func let_go() -> void:
	if stage == Stage.REST:
		return
	if not _thrown:
		declined = int(due)
	var sprite: CharacterSprite = _world.character(hero)
	if sprite != null:
		sprite.cancel_attack()
	_end()
	_lost()


## The fight is over: the strike with it, and what was measured in it.
func fight_over() -> void:
	let_go()
	declined = -1
	_heights.clear()
	_halves.clear()


# --- Each frame ---------------------------------------------------------------


## It is [param tick] now, [param delta] real seconds after the last frame: how far the strike has
## got, and what it borrows in this frame. Called before the heroes move on.
func advance(delta: float, tick: float) -> void:
	now = tick
	if stage != Stage.REST and _is_over():
		let_go()
	if stage != Stage.REST:
		_move_on()
	_borrowed = stage != Stage.REST
	if _borrowed:
		_borrow(_world.character(hero))
	if sparks() > 0:
		_fly_sparks(delta * GamePace.RATE)
		_redraw()


## Everyone is where this frame has them: where what it throws is, and its picture.
func follow() -> void:
	var sprite: CharacterSprite = _world.character(hero)
	if sprite == null:
		let_go()
	if stage == Stage.REST:
		return
	from = sprite.position
	_look_at_target()
	_place()
	_redraw()


## Where in the world pixel [param pixel] of part [param key] of its hero's sheet is drawn, as the
## figure is posed now, not rounded to a whole pixel.
func on_figure(key: StringName, pixel: Vector2) -> Vector2:
	var sprite: CharacterSprite = _world.character(hero)
	if sprite == null:
		return from
	if sprite != _figure_of:
		_figure_of = sprite
		_figure.clear()
	if not _figure.has(key):
		_figure[key] = sprite.get_node("Mirror/Rig/%s" % key)
	var part: Sprite2D = _figure[key]
	var centre: Vector2 = part.offset + pixel + HeroCompanion.CENTRE
	return _world.to_local(part.global_transform * centre) - HeroCompanion.CENTRE


## How far it is, from 0 to 1, from tick [param start] to tick [param end].
func gone_by(start: float, end: float) -> float:
	return clampf((now - start) / maxf(end - start, 0.001), 0.0, 1.0)


# --- What a class's own script fills in ---------------------------------------


## Its hero has begun to wind up.
func _began() -> void:
	pass


## Its shot has left.
func _threw() -> void:
	pass


## Its blow or heal has landed, or missed ([param _event]).
func _struck(_event: SimEvent) -> void:
	pass


## The strike has come to nothing.
func _lost() -> void:
	pass


## Asks [param _sprite], its hero's, for the pose and the companion it needs in this frame.
func _borrow(_sprite: CharacterSprite) -> void:
	pass


## Says where what it throws is in this frame ([member at]), and sheds what it sheds.
func _place() -> void:
	at = mark


## Paints the strike as it is, with the px functions.
func _draw_strike() -> void:
	pass


# --- Inside -------------------------------------------------------------------


func _draw() -> void:
	if recording:
		recorded.clear()
	if stage != Stage.REST:
		_draw_strike()
	for i: int in _spark_at.size():
		px(_spark_at[i], _spark_colour[i])


## The strike of [param event] is on: its wind-up began on tick [param start] and takes
## [param windup] ticks, and its shot [param flight].
func _set_out(event: SimEvent, start: int, windup: int, flight: int) -> void:
	hero = event.source_id
	target = event.target_id
	stage = Stage.WINDING
	began = start
	due = start + windup
	lands = due + flight
	leaves = maxf(lands - maxf(flight, _least_out), minf(began + LEAST_WINDING, due))
	home = INF
	_thrown = false
	_landed = false
	arrived = false
	from = _world.character(hero).position
	_look_at_target()


func _end() -> void:
	stage = Stage.REST
	arrived = false
	_redraw()


## Where the one it strikes is, while it stands.
func _look_at_target() -> void:
	var sprite: CharacterSprite = _world.character(target)
	if sprite == null or sprite.is_dead():
		return
	foot = sprite.position
	mark = middle_of(target)
	if not _halves.has(target):
		_halves[target] = SpriteBounds.half_width(sprite)
	half = _halves[target]
	if foot.x != from.x:
		way = signf(foot.x - from.x)


## Works out when it is back: as soon as it can be, and before its hero may wind up again.
func _come_home() -> void:
	var fighter: Combatant = _fighter(hero)
	var wait: float = 0.0
	if fighter != null:
		wait = _world.simulation.tick + fighter.ready_tick - _battle().tick - lands
	home = lands + clampf(wait, LEAST_BACK, _most_back)


## The stage it has got to by the clock.
func _move_on() -> void:
	if now >= lands and home == INF:
		_come_home()  # its landing was not told of
	if now < leaves:
		stage = Stage.WINDING
	elif now < lands:
		stage = Stage.OUT
	elif now < home:
		stage = Stage.BACK
	else:
		_end()


## True once there is something to stop the strike for: its hero is gone, down or walking, an
## ability has its figure or its companion in this frame, or its wind-up ended with nothing thrown.
func _is_over() -> bool:
	var fighter: Combatant = _fighter(hero)
	var sprite: CharacterSprite = _world.character(hero)
	if fighter == null or sprite == null or sprite.is_dead():
		return true
	if fighter.state == Combatant.State.MOVING or _is_asked_for(sprite):
		return true
	return lands > due and not _thrown and now >= due


## True while [param sprite] is lent to someone: what was asked for in the last frame.
static func _is_lent(sprite: CharacterSprite) -> bool:
	var companion: HeroCompanion = sprite.companion
	return not sprite.look.pose.is_empty() or (companion != null and companion.taken)


## True when someone has asked for [param sprite]'s pose or companion in this frame already.
static func _is_asked_for(sprite: CharacterSprite) -> bool:
	return sprite.loans._pose or sprite.loans._companion


## The real seconds from the tick shown to [param tick]; 0 for one gone by.
func _seconds_to(tick: float) -> float:
	return maxf(GamePace.real_of_ticks(tick - _world.simulation.tick), 0.0)


func _battle() -> Battle:
	return _world.simulation.expedition.battle


func _fighter(id: int) -> Combatant:
	var battle: Battle = _battle()
	return battle.combatant(id) if battle != null else null
