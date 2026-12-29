class_name EnforcerLook
extends AbilityLook
## The look of one of the Enforcer's abilities: what [EnforcerDrawer] hands the ability's events and
## acts to. Shared by the four: one act for a wind-up and the use it comes to ([method wind_up],
## [method use]), its age the seconds since the use, below 0 before it; the ice, and where the rink
## ends ([method end_of_rink]); whom a landing reached ([class Reached]), and how those are thrown.


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


## One of them thrown up: since when, by the age of its act, for how long, how high, and how far
## round.
class Thrown:
	extends RefCounted
	var from: float = 0.0
	var takes: float = 1.0
	var up: float = 0.0
	var turns: float = 0.0


## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## The far end of the rink: how far past the furthest enemy it is, and how far off from the
## Enforcer at least, in pixels, and how near to the wall of the room.
const PAST: float = 26.0
const NEAREST: float = 64.0
const OFF_THE_WALL: float = 10.0
## An enemy no wider than this each way is thrown as far as any ([method lightness]).
const SMALL: float = 11.0
## How high a guardian shudders at most, in pixels.
const SHUDDERS: float = 3.0
## How much of its colour a line is painted in, over its dim. The glow lightens what is lit
## ([WorldGlow]), and this pale a colour to white; painted so it comes out as the colour itself.
const UNDER_GLOW: float = 0.6

var drawer: EnforcerDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]).
var lines := DeepglowTone.new()


func _init(by: EnforcerDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim


## Paints on [param _canvas], behind the figures, what [param _act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


# --- A wind-up and its use ----------------------------------------------------


## The act [param look] of the wind-up of [param ability] that [param event] tells of, which has the
## figure from now on.
func wind_up(look: StringName, event: SimEvent, ability: AbilityDef) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(look, event, SLACK)
	act.age = -ability.windup
	drawer.figures.take(act)
	return act


## The act [param look] of the use of [param event], for [param life] seconds from now on: the one
## its wind-up began, or a new one where that was not seen.
func use(look: StringName, event: SimEvent, life: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(look, event.source_id)
	if act == null or act.life != SLACK:
		act = drawer.begin(look, event, life)
	act.age = 0.0
	act.life = life
	drawer.figures.take(act)
	return act


## The seconds that had gone by since its use as [param event], a landing of [param effect], came:
## worked out from what is still to land of that use, or taken for the last of it.
func age_of_use(event: SimEvent, effect: AbilityEffect) -> float:
	var simulation: Simulation = drawer.world().simulation
	var battle: Battle = simulation.expedition.battle
	var last: int = DrawerEffects.last_landing(effect, 0)
	var every: int = maxi(Combatant.seconds_to_ticks(effect.every), 1)
	if battle != null:
		var came: int = battle.tick - (simulation.tick - event.tick)  # by the fight's own clock
		for echo: BattleEchoes.Echo in battle.echoes:
			if echo.user.id != event.source_id or echo.ability.id != event.ability_id:
				continue
			var held: AbilityEffect = echo.ability.effects[echo.index]
			var to_last: int = echo.due + (echo.left - 1) * echo.every
			var since: int = came - (to_last - DrawerEffects.last_landing(held, 0))
			if since <= last and (last - since) % every == 0:
				return float(since) / Simulation.TICKS_PER_SECOND
	return float(last) / Simulation.TICKS_PER_SECOND


## Whether [param act] has just come to its age [param when], [param delta] after the last frame.
static func passed(act: ClassDrawer.Act, when: float, delta: float) -> bool:
	return act.age >= when and act.age - delta < when


# --- Its figure ---------------------------------------------------------------


## Whether the Enforcer of [param act] walks or winds a strike of its own up: what it would glide
## or swing in, a pose of its move's, it is not held in then.
func is_busy(act: ClassDrawer.Act) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(act.source) if battle != null else null
	if fighter == null:
		return true
	var strikes: bool = fighter.state == Combatant.State.WINDUP and fighter.pending_action == null
	return strikes or fighter.state == Combatant.State.MOVING


## Where [param place] of the sheet is drawn by [param sprite], on its part [param part], as it is
## posed and lent now: the world's whole pixel.
func on_figure(sprite: CharacterSprite, part: NodePath, place: Vector2) -> Vector2:
	var drawn := sprite.get_node(part) as Sprite2D
	var whole: Transform2D = drawer.global_transform.affine_inverse() * drawn.global_transform
	return (whole.translated_local(drawn.offset + Vector2(0.5, 0.5)) * place).floor()


# --- The rink -----------------------------------------------------------------


## The columns of the nearest and the furthest enemy standing, as [param act]'s hero faces them;
## where it aimed, with none.
func ends_of_them(act: ClassDrawer.Act) -> Vector2:
	var near: float = INF
	var far: float = -INF
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			if drawer.standing(monster.id):
				var ahead: float = drawer.world().character(monster.id).position.x * act.facing
				near = minf(near, ahead)
				far = maxf(far, ahead)
	if near == INF:
		return Vector2(act.at.x, act.at.x)
	return Vector2(near, far) * act.facing


## The column of the far end of the rink that [param act] is played on: some way past the furthest
## of the enemies, no further than the room goes, unless an enemy stands there.
func end_of_rink(act: ClassDrawer.Act) -> float:
	var way: float = act.facing
	var furthest: float = -INF
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			if drawer.standing(monster.id):
				var sprite: CharacterSprite = drawer.world().character(monster.id)
				var reach: float = sprite.position.x * way + SpriteBounds.half_width(sprite)
				furthest = maxf(furthest, reach)
	if furthest == -INF:
		furthest = act.at.x * way
	var end: float = maxf(furthest + PAST, act.from.x * way + NEAREST)
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room != null:
		var columns: Vector2i = room.floor_columns()
		var wall: float = columns.y + 1.0 if way > 0.0 else -float(columns.x)
		end = maxf(minf(end, wall * World.TILE - OFF_THE_WALL), furthest + 2.0)
	return roundf(end) * way


## Where the Enforcer of [param act] stands, or stood as it began.
func feet_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	return sprite.position if sprite != null else act.from


# --- Whom it reaches ----------------------------------------------------------


## Whom the landing being handed to this look reached.
func those_reached() -> Reached:
	var those := Reached.new()
	for i: int in drawer.reached_count():
		those.ids.append(drawer.reached(i))
		those.at.append(drawer.reached_at(i, true))
	return those


## Where the [param index]th of [param those] is struck: on it while it stands.
func struck_at(those: Reached, index: int) -> Vector2:
	var id: int = those.ids[index]
	return drawer.middle_of(id) if drawer.standing(id) else those.at[index]


## Whether fighter [param id] has status [param kind] now.
func has_status(id: int, kind: AbilityEffect.Status) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.is_alive() and fighter.has_status(kind)


## How far [param sprite]'s figure is thrown, as a share of what a small one's is: the wider it is
## the less.
static func lightness(sprite: CharacterSprite) -> float:
	return minf(SMALL / SpriteBounds.half_width(sprite), 1.0)


## Has the figure of fighter [param id] thrown [param up] pixels up in this frame, [param aside] to
## the right, and turned over backwards about its middle by [param turned] radians: a big one less
## far, and a guardian, too heavy to be thrown, shudders.
func throw_up(id: int, up: float, aside: float = 0.0, turned: float = 0.0) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or sprite.is_dead():
		return
	var light: float = lightness(sprite)
	if drawer.world().guardians.has(id):
		sprite.loans.move_figure(Vector2(0.0, -minf(up * light, SHUDDERS)))
		return
	var by := Vector2(aside, -up) * light
	if turned != 0.0:
		# The loan turns it about its feet and lifts it off the floor: that much back again.
		var box: Rect2i = SpriteBounds.box_of(sprite)
		var half_tall: float = box.size.y * 0.5
		var out: float = SpriteLoans.FEET.x - box.position.x
		if sin(turned) < 0.0:
			out = box.end.x - SpriteLoans.FEET.x
		by.x += half_tall * sin(turned) * sprite.seat.facing
		by.y += out * absf(sin(turned)) - half_tall * (1.0 - cos(turned))
	sprite.loans.move_figure(by, turned)


## Has each of [param thrown], by its fighter's id, as high up as it is at [param now].
func throw_them(thrown: Dictionary[int, Thrown], now: float) -> void:
	for id: int in thrown:
		var one: Thrown = thrown[id]
		var share: float = (now - one.from) / one.takes
		if share > 0.0 and share < 1.0:
			throw_up(id, one.up * there_and_back(share), 0.0, one.turns * share)


# --- Curves -------------------------------------------------------------------


## Eases [param share] (0 to 1) out past its end and back to it.
static func back_out(share: float) -> float:
	var left: float = clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + 3.2 * left * left * left + 2.2 * left * left


## 0 at both ends of [param share] from 0 to 1 and before and after them, 1 in the middle.
static func there_and_back(share: float) -> float:
	return sin(PI * share) if share > 0.0 and share < 1.0 else 0.0
