class_name ReaperLook
extends AbilityLook
## The look of one of the Reaper's abilities: what [ReaperDrawer] hands the ability's events and
## acts to. Shared by the four: whom a landing reached ([class Reached]), where its eyes and its
## blade are, what the blade leaves in the air as it swings, small pictures ([method stamp]), and
## cold round somebody's feet. A cut through a whole row of them is a [ReaperCut].


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


## Where the eyes are on the Reaper's sheet, on its head; and its blade, on the scythe, from the
## haft to the tip.
const HEAD: NodePath = ^"Mirror/Rig/head"
const SCYTHE: NodePath = ^"Mirror/Rig/weapon"
const ARM: NodePath = ^"Mirror/Rig/arm"
const SHOULDER: Vector2 = Vector2(18, 17)
const EYES: Array[Vector2] = [Vector2(14, 11), Vector2(17, 11)]
const BLADE: Array[Vector2] = [
	Vector2(19, 3),
	Vector2(17, 2),
	Vector2(14, 2),
	Vector2(11, 2),
	Vector2(8, 3),
	Vector2(6, 4),
	Vector2(5, 5),
	Vector2(4, 7),
	Vector2(4, 8),
]
## Its hood, on the head too: the runs of its rows, as (from, to, row), and of the rim that has
## light.
const HOOD: Array[Vector3i] = [
	Vector3i(9, 10, 4),
	Vector3i(10, 14, 5),
	Vector3i(10, 17, 6),
	Vector3i(9, 19, 7),
	Vector3i(8, 19, 8),
	Vector3i(8, 20, 9),
	Vector3i(8, 20, 10),
	Vector3i(8, 20, 11),
	Vector3i(8, 20, 12),
	Vector3i(9, 19, 13),
	Vector3i(10, 18, 14),
]
const RIM: Array[Vector3i] = [
	Vector3i(15, 17, 8), Vector3i(18, 18, 9), Vector3i(19, 19, 10), Vector3i(20, 20, 11)
]
## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## Seconds the act of a wind-up whose target fell waits for the next wind-up, which may begin on the
## tick after.
const HANGS_ON: float = 0.15
## Cold round the feet: how far to each side, how many wisps of it, how long one is, and how often a
## second one drifts across.
const COLD_WIDE: float = 9.0
const COLD_WISPS: int = 3
const COLD_LONG: int = 5
const COLD_DRIFTS: float = 0.45
## How far one that is held leans back (radians), and the seconds it takes to and to stand again.
const HELD_LEANS: float = 0.24
const HELD_LEANS_IN: float = 0.12
## One no wider than this each way moves as far and as fast as any ([method _lightness]).
const SMALL: float = 11.0
## The move of one swing of the scythe, and the game seconds it is wound up for.
const SWING: StringName = &"heavy_swing"
const DRAWN_BACK: float = 0.36
## What the blade leaves in the air ([ReaperSmear]): how long before the blow its head sets out, and
## how long after it its tail is in.
const SMEAR_FROM: float = 0.1
const SMEAR_GONE: float = 0.22
## Pixels each way from the world's corner, further than anything is.
const NO_ROOM: float = 1_000_000.0
## The letters of a small picture ([method stamp]), as a sheet has them: the figure's black, dim,
## the colour, hot and white.
const INKS: String = "#moOw"

var drawer: ReaperDrawer

## The colours of [constant INKS], in their order.
var _inks := PackedColorArray()
## The act that had the figure as the fight was over, if one had.
var _had_it: ClassDrawer.Act
## The shoulder that the last arc of the blade went about, which way, and the tick it was seen in.
var _about: Vector2 = Vector2.ZERO
var _way: int = 1
var _swept_in: int = -1


func _init(by: ReaperDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	var worn: DeepglowTone = tone()
	_inks = [drawer.dark, worn.dim, worn.colour, worn.hot, Color.WHITE]


## Paints on [param _canvas], behind the figures, what [param _act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## [param _event] of the fight, of one of [constant ReaperDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## What [param act] has on the blade goes from there, if it has the figure yet ([method _drawn_on]).
## An arc told of with the end, in one slow frame, goes about the shoulder as that is now.
func ending(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null:
		_had_it = act
		if drawer.world().simulation.tick > _swept_in + 1:
			_sweep_about(sprite)


## The game seconds that [param event]'s wind-up lasts.
static func windup_of(event: SimEvent) -> float:
	return float(event.amount) / Simulation.TICKS_PER_SECOND


## Whether an augment has made [param ability]'s own effects stronger, as its user holds it.
static func is_stronger(ability: AbilityDef) -> bool:
	var plain: AbilityDef = Content.ability(ability.id)
	for i: int in plain.effects.size():
		if ability.effects[i].multiplier > plain.effects[i].multiplier:
			return true
	return false


# --- Its figure -----------------------------------------------------------------


## Where [param place] of the sheet is drawn by [param sprite], on its part [param part], as it is
## posed and lent now: the world's whole pixel.
func on_figure(sprite: CharacterSprite, part: NodePath, place: Vector2) -> Vector2:
	return (_placed(sprite, part) * place).floor()


## What takes a pixel of the sheet to the middle of where [param sprite] draws it, on its part
## [param part]: for whoever asks of more than one.
func _placed(sprite: CharacterSprite, part: NodePath) -> Transform2D:
	var drawn := sprite.get_node(part) as Sprite2D
	var whole: Transform2D = drawer.global_transform.affine_inverse() * drawn.global_transform
	return whole.translated_local(drawn.offset + Vector2(0.5, 0.5))


## The box on its sheet of what [param sprite] has on its part [param part]. Every one that a fight
## asks for is read before it: the first time costs a look at each pixel, and every time a key made.
static func box_of(sprite: CharacterSprite, part: NodePath) -> Rect2:
	var drawn := sprite.get_node(part) as Sprite2D
	return Rect2(SpriteBounds.opaque(drawn.texture as AtlasTexture))


## The place on the blade of [param sprite] that is [param share] of the way along it, from the haft
## (0) to the tip (1).
func on_blade(sprite: CharacterSprite, share: float) -> Vector2:
	return on_figure(sprite, SCYTHE, _along_blade(share))


## The same place on the sheet.
static func _along_blade(share: float) -> Vector2:
	var along: float = clampf(share, 0.0, 1.0) * (BLADE.size() - 1)
	var index: int = mini(int(along), BLADE.size() - 2)
	return BLADE[index].lerp(BLADE[index + 1], along - index)


## The blade of [param sprite] is lit in [param colour], from the haft to [param share] of the way
## to its tip.
func draw_blade(sprite: CharacterSprite, colour: Color, share: float = 1.0) -> void:
	var placed: Transform2D = _placed(sprite, SCYTHE)
	var from: Vector2 = (placed * BLADE[0]).floor()
	for i: int in range(1, BLADE.size()):
		var along: float = minf(float(i) / (BLADE.size() - 1), share)
		var to: Vector2 = (placed * _along_blade(along)).floor()
		drawer.line(from, to, colour)
		from = to


## Paints [param runs], as (from, to, row), on the head of [param sprite].
func _draw_on_head(sprite: CharacterSprite, runs: Array[Vector3i], colour: Color) -> void:
	var placed: Transform2D = _placed(sprite, HEAD)
	for run: Vector3i in runs:
		var from: Vector2 = (placed * Vector2(run.x, run.z)).floor()
		drawer.line(from, (placed * Vector2(run.y, run.z)).floor(), colour)


## Its two eyes where the figure of [param sprite] has them, drawn or not, [param open] of the way
## open (0 to 1), in [param colour]: a line each at first, then as large as they get. When they
## [param flare], each has a pixel more on its outer side.
func draw_eyes(sprite: CharacterSprite, open: float, colour: Color, flare: bool = false) -> void:
	if open <= 0.0:
		return
	var tall: int = 2 if open >= 0.6 else 1
	for i: int in EYES.size():
		var eye := Vector2i(on_figure(sprite, HEAD, EYES[i]))
		drawer.px_rect(Rect2i(eye - Vector2i(0, tall - 1), Vector2i(2, tall)), colour)
		if flare:
			var other: float = on_figure(sprite, HEAD, EYES[1 - i]).x
			drawer.px(Vector2(eye.x + (2 if eye.x > other else -1), eye.y), colour)


## [param sprite] swings its scythe, the blow [param until] game seconds from now.
func swing(sprite: CharacterSprite, until: float) -> void:
	sprite.play_move(SWING, maxf(until, 0.0) / GamePace.RATE, 0.0, GamePace.RATE)


## [param sprite]'s figure is its move's in this frame, as it is. A strike that comes between two
## swings is one from where it stands: from further off it would not be back in time.
static func _keep(sprite: CharacterSprite) -> void:
	sprite.loans.squeeze(Vector2.ONE)


## The sprite on whose blade [param act] has something: its user's for as long as the act has the
## figure, and as it stands once the fight is over, if the act had it then; else null.
func _drawn_on(act: ClassDrawer.Act) -> CharacterSprite:
	if act == _had_it and drawer.standing(act.source):
		return drawer.world().character(act.source)
	return drawer.figures.of(act)


## What the blade of [param sprite] leaves in the air is [param smear], [param since] seconds after
## its blow (before it, below 0); [param pale] for a blade full of light. Once the fight is over,
## [param over] seconds after that blow, it closes where it was, though the figure stands up and
## walks off at once; and there is none of a blow that was still to come.
func draw_smear(
	sprite: CharacterSprite, smear: ReaperSmear, since: float, pale: bool = false, over: float = INF
) -> void:
	if since <= -SMEAR_FROM or since >= SMEAR_GONE or over < SLACK * -0.5:
		return
	if over == INF:
		_sweep_about(sprite)
	var tail: float = clampf(since / SMEAR_GONE, 0.0, 1.0)
	var swept := Vector2(tail * tail, clampf(1.0 + since / SMEAR_FROM, 0.0, 1.0))
	var hot: Color = Color.WHITE if pale else tone().hot
	var cold: Color = tone().hot if pale else tone().colour
	smear.draw(drawer, _about, _way, swept, hot, cold)


## An arc of the blade goes about the shoulder of [param sprite] as that is in this frame.
func _sweep_about(sprite: CharacterSprite) -> void:
	_about = on_figure(sprite, ARM, SHOULDER)
	_way = roundi(sprite.seat.facing * signf(sprite.loans.squeezed.x))
	_swept_in = drawer.world().simulation.tick


# --- The enemies ----------------------------------------------------------------


## Whether fighter [param id] has status [param kind] now.
func has_status(id: int, kind: AbilityEffect.Status) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.is_alive() and fighter.has_status(kind)


## Whether fighter [param id] can do nothing now: time stands still for it, or it is stunned.
func _is_held(id: int) -> bool:
	for kind: AbilityEffect.Status in AbilityEffect.HOLDING:
		if has_status(id, kind):
			return true
	return false


## Whom [param effect], of the ability that [param act] shows, would find if it landed now: -1 for
## nobody who stands.
func would_find(act: ClassDrawer.Act, effect: AbilityEffect) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var reaper: Combatant = battle.combatant(act.source) if battle != null else null
	if reaper == null:
		return -1
	var target: Combatant = battle.combatant(act.target)
	var found: Combatant = BattleAbilities.one_found(battle, reaper, effect, target)
	return found.id if found != null and drawer.standing(found.id) else -1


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


## The box the living enemies stand in, their bodies as they rest, in the world; an empty one for
## none.
func box_of_enemies() -> Rect2:
	var box := Rect2()
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return box
	for monster: Combatant in battle.monsters:
		var sprite: CharacterSprite = drawer.world().character(monster.id)
		if not monster.is_alive() or sprite == null:
			continue
		var body: Rect2 = SpriteBounds.body_rect(sprite)
		box = body if box.size.x <= 0.0 else box.merge(body)
	return box


## Those of [param ids] that are held lean back, [param age] seconds into the [param life] of that:
## a big one less.
func lean_back(ids: PackedInt32Array, age: float, life: float) -> void:
	var share: float = clampf(minf(age, life - age) / HELD_LEANS_IN, 0.0, 1.0)
	for id: int in ids:
		if has_status(id, AbilityEffect.Status.STUNNED) and drawer.standing(id):
			var sprite: CharacterSprite = drawer.world().character(id)
			var leans: float = HELD_LEANS * _lightness(sprite) * DrawerMath.ease_out(share)
			sprite.loans.move_figure(Vector2.ZERO, leans)


## How far and how fast [param sprite]'s figure moves, as a share of what a small one does: the
## wider it is the less.
static func _lightness(sprite: CharacterSprite) -> float:
	return minf(SMALL / SpriteBounds.half_width(sprite), 1.0)


# --- What they share --------------------------------------------------------------


## The room the fight is in, in the world's pixels, or as much as anybody could ask for where it is
## in none (a tunnel).
func _room() -> Rect2:
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room == null:
		return Rect2(-NO_ROOM, -NO_ROOM, 2.0 * NO_ROOM, 2.0 * NO_ROOM)
	return Rect2(room.rect.position * World.TILE, room.rect.size * World.TILE)


## Cold hangs round the feet of fighter [param id], [param since] seconds after it came: low wisps
## of it that drift across and back, each its own way.
func draw_cold(id: int, since: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return
	var row: int = roundi(drawer.floor_row()) - 1
	for wisp: int in COLD_WISPS:
		var turn: float = since * COLD_DRIFTS + wisp / float(COLD_WISPS) + id * 0.37
		var off: float = sin(TAU * turn) * COLD_WIDE
		var at := Vector2i(roundi(sprite.position.x + off) - COLD_LONG / 2, row - wisp * 2)
		var before: bool = cos(TAU * turn) > 0.0
		drawer.px_rect(Rect2i(at, Vector2i(COLD_LONG, 1)), tone().colour if before else tone().dim)


## A small picture of [param rows], in the letters of [constant INKS] (a dot is left out), to be
## placed by its pixel [param by]: each run of its rows as its column, its row, how long it is and
## which ink it is in.
static func stamp(rows: Array[String], by: Vector2i) -> Array[Vector4i]:
	var runs: Array[Vector4i] = []
	for y: int in rows.size():
		var x: int = 0
		while x < rows[y].length():
			var ink: int = INKS.find(rows[y][x])
			var from: int = x
			while x < rows[y].length() and rows[y][x] == rows[y][from]:
				x += 1
			if ink >= 0:
				runs.append(Vector4i(from - by.x, y - by.y, x - from, ink))
	return runs


## Paints [param picture] ([method stamp]) on [param canvas], its own pixel at [param at], turned
## round if [param mirrored], and none of it on row [param under] or below.
func draw_stamp(
	canvas: DrawerCanvas,
	picture: Array[Vector4i],
	at: Vector2,
	mirrored: bool = false,
	under: float = INF
) -> void:
	var place := Vector2i(at.round())
	for run: Vector4i in picture:
		if place.y + run.y >= under:
			continue
		var left: int = 1 - run.x - run.z if mirrored else run.x
		canvas.px_rect(Rect2i(place.x + left, place.y + run.y, run.z, 1), _inks[run.w])
