class_name DruidLook
extends AbilityLook
## The look of one of the Druid's abilities: what [DruidDrawer] hands the ability's events and acts
## to. Shared by the four: the inks they paint in, where the top of a head and a spot of a figure
## are drawn now, whom an effect would find, and what stands behind the figures ([method
## draw_behind], [method draw_calm]).

## The part of a figure that holds its crown.
const HEAD: NodePath = ^"Mirror/Rig/head"
## How much of its colour a line is painted in, over its dim: the glow lightens what is lit
## ([WorldGlow]), and this bright a green to white.
const UNDER_GLOW: float = 0.62
## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## An enemy no wider than this each way moves as far as any ([method lightness]).
const SMALL: float = 11.0
## To the left and to the right.
const SIDES: Array[int] = [-1, 1]

var drawer: DruidDrawer
## The colours it paints in, in the order of [constant DruidStamp.INKS], those of what flashes,
## those of leaves that light goes through, those of leaves that stand calm, those of leaves in the
## shade, and those of a thing of which only the outline is seen.
var inks := PackedColorArray()
var lit := PackedColorArray()
var bright := PackedColorArray()
var calm := PackedColorArray()
var shade := PackedColorArray()
var outline := PackedColorArray()


func _init(by: DruidDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	var worn: DeepglowTone = tone()
	inks = [drawer.dark, worn.dim, worn.dim.lerp(worn.colour, UNDER_GLOW), worn.hot, Color.WHITE]
	lit = [drawer.dark, worn.hot, Color.WHITE, Color.WHITE, Color.WHITE]
	bright = [drawer.dark, inks[2], worn.hot, worn.hot, Color.WHITE]
	calm = [drawer.dark, worn.dim, worn.dim, worn.dim, worn.dim]
	shade = [drawer.dark, drawer.dark, worn.dim, worn.dim, worn.dim]
	outline = [DrawerCanvas.NONE, DrawerCanvas.NONE, worn.dim, worn.dim, inks[2]]
	DruidStamp.dress([inks, lit, bright, calm, shade, outline])


## Paints on [param _canvas], behind the figures, what [param _act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## Paints on [param _canvas], under that, what of [param _act] does not glow: what is large and
## stays where the names and numbers of a fight rise.
func draw_calm(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## [param _event] of the fight, of one of [constant DruidDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## Begins an act as [method ClassDrawer.begin] does, but it faces the enemies: the Druid itself
## looks at whomever a move is on, also at an ally behind it.
func begin(look: StringName, event: SimEvent, life: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(look, event, life)
	var enemies: Vector2 = _span(false, act.from.x)
	if enemies.x + enemies.y != act.from.x * 2.0:
		act.facing = signf(enemies.x + enemies.y - act.from.x * 2.0)
	return act


# --- Where things are ---------------------------------------------------------


## Where [param place] of the sheet is drawn by [param sprite], on its part [param part], as it is
## posed and lent now: the world's whole pixel.
func on_figure(sprite: CharacterSprite, part: NodePath, place: Vector2) -> Vector2:
	var drawn := sprite.get_node(part) as Sprite2D
	var middle: Vector2 = drawn.offset + place + Vector2(0.5, 0.5)
	return drawer.to_local(drawn.global_transform * middle).floor()


## The pixel over the top of the head of hero [param id] as that is drawn now, its hat's if it wears
## one; the floor at x 0 when it is not shown.
func crown_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2(0.0, drawer.floor_row())
	var crown: Vector2i = HeroHat.crown_of(sprite.look.sheet_path)
	if crown.x < 0 or not sprite.has_node(HEAD):
		return drawer.head_of(id)
	var hat: Rect2i = sprite.look.crowned.box
	if hat.has_area():
		crown.y = mini(crown.y, sprite.look.drawn_sheet.pivot.y + hat.position.y)
	return on_figure(sprite, HEAD, Vector2(crown.x, crown.y - 1))


## The middle of fighter [param id]'s body as it is drawn now: gone along with its own strike and
## with whatever a look does to its figure. [method DrawerFighters.middle_of] is over its feet, and
## over the head of a low one.
func body_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return drawer.middle_of(id)
	var hovers: float = drawer.hover_of(id)
	var up: float = sprite.position.y - drawer.middle_of(id).y - hovers
	up = minf(up, -SpriteBounds.box_of(sprite).get_center().y) * sprite.loans.squeezed.y
	var half := Vector2(0.5, 0.0)  # its pixel's middle is the same whichever way it is turned
	var at: Vector2 = half + sprite.seat.posed - Vector2(0.0, hovers + up)
	if sprite.monster != null:
		at += sprite.monster.body.shift
	var figure := sprite.get_node(^"Mirror") as Node2D
	return (sprite.transform * (figure.transform * at) - half).round()


## How many pixels the room is high over a spot of its floor, [param aside] pixels beside
## [param foot].
func room_over(aside: float, foot: Vector2) -> float:
	var stage: World = drawer.world()
	var at := Vector2(foot.x + aside, foot.y)
	var view: LabyrinthView = stage.labyrinth_view
	return foot.y - view.ceiling_over(view.to_local(stage.to_global(at)))


## True if the floor under [param place], a spot on it, is earth, and not a shaft that a ladder
## goes down.
func has_ground(place: Vector2) -> bool:
	var stage: World = drawer.world()
	var view: LabyrinthView = stage.labyrinth_view
	var under: Vector2 = view.to_local(stage.to_global(place + Vector2(0.0, World.TILE / 2.0)))
	return not view.is_open(Vector2i((under / World.TILE).floor()))


## The x of the first and of the last who stand of the allies or of the enemies; [param otherwise]
## for none.
func _span(of_allies: bool, otherwise: float) -> Vector2:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var found := Vector2(INF, -INF)
	if battle != null:
		for one: Combatant in battle.heroes if of_allies else battle.monsters:
			if drawer.standing(one.id):
				var x: float = drawer.world().character(one.id).position.x
				found = Vector2(minf(found.x, x), maxf(found.y, x))
	return found if found.x < INF else Vector2(otherwise, otherwise)


# --- Whom it finds ------------------------------------------------------------


## The one fighter that [param effect], of the ability that [param act] shows, would find now; -1
## for none who stands.
func one_found(act: ClassDrawer.Act, effect: AbilityEffect) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	if user == null:
		return -1
	var target: Combatant = battle.combatant(act.target)
	var found: Combatant = BattleAbilities.one_found(battle, user, effect, target)
	return found.id if found != null and drawer.standing(found.id) else -1


## All that [param effect], of the ability that [param act] shows, would land on now.
func all_found(act: ClassDrawer.Act, effect: AbilityEffect) -> PackedInt32Array:
	var ids := PackedInt32Array()
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	if user == null:
		return ids
	var target: Combatant = battle.combatant(act.target)
	for one: Combatant in battle.fighters():
		if BattleAbilities.lands_on(battle, user, effect, target, one, one.x):
			ids.append(one.id)
	return ids


## Whom a use of [param ability_id] by fighter [param source] was on, of which something is still to
## land; -1 when nothing is.
func still_on(source: int, ability_id: StringName) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for echo: BattleEchoes.Echo in battle.echoes:
			if echo.user.id == source and echo.ability.id == ability_id:
				return echo.target.id
	return -1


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
			var to_last: int = echo.due + (echo.left - 1) * echo.every
			var used_at: int = (
				to_last - DrawerEffects.last_landing(echo.ability.effects[echo.index], 0)
			)
			var since: int = came - used_at
			if since <= last and (last - since) % every == 0:
				return float(since) / Simulation.TICKS_PER_SECOND
	return float(last) / Simulation.TICKS_PER_SECOND


## Whom the landing being handed to this look reached.
func those_reached() -> PackedInt32Array:
	var ids := PackedInt32Array()
	for i: int in drawer.reached_count():
		ids.append(drawer.reached(i))
	return ids


## Paints a ring that opens at [param at], [param share] (0 to 1) of the way from [param wide]'s
## first radius to its second: white at first, and in dashes at the end.
func paint_ring(at: Vector2, share: float, wide: Vector2) -> void:
	if share < 0.0 or share >= 1.0:
		return
	var radius: float = lerpf(wide.x, wide.y, DrawerMath.ease_out(share))
	var size := Vector2(radius, radius)
	var dashed: Vector3 = DrawerCanvas.dashes(size, 3, 3) if share > 0.55 else Vector3.ZERO
	var ink: Color = inks[4] if share < 0.2 else inks[3] if share < 0.5 else inks[2]
	drawer.ring(at, size, ink, dashed, DrawerCanvas.RING_POINTS, drawer.floor_row())


## How far fighter [param id]'s figure moves, as a share of what a small one's does: the wider it is
## the less.
func lightness(id: int) -> float:
	return minf(SMALL / SpriteBounds.half_width(drawer.world().character(id)), 1.0)


# --- Curves -------------------------------------------------------------------


## A steady share from 0 up to 1 for the [param index]th of what [param salt] is of.
static func chance(salt: int, index: int) -> float:
	return (hash(Vector2i(salt, index)) & 0xffff) / 65536.0


## Eases [param share] (0 to 1) out past its end and back to it.
static func back_out(share: float) -> float:
	var left: float = clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + 2.9 * left * left * left + 1.9 * left * left


## The place [param share] of the way from [param from] to [param to], over a bow [param high]
## pixels high.
static func over(from: Vector2, to: Vector2, share: float, high: float) -> Vector2:
	return from.lerp(to, share) - Vector2(0.0, sin(share * PI) * high)
