class_name ClockmakerLook
extends AbilityLook
## The look of one of the Clockmaker's abilities: what [ClockmakerDrawer] hands the ability's events
## and acts to. Shared by the four: a clock face behind the figures ([ClockmakerDial], painted in
## [method draw_behind]), the ghosts of what has been ([ClockmakerGhost]) and the watch in its hand,
## which clicks.

## Where the watch and the hand that has it are on the Clockmaker's sheet, and where the watch is
## from its feet, the way it faces and up, when the figure is not shown.
const ON_SHEET: Vector2 = Vector2(22.5, 13.5)
const HAND: Vector2 = Vector2(20.5, 18.5)
const WATCH: Vector2 = Vector2(7, -18)
## The part of the figure that has both, and the pose without the watch.
const PART: NodePath = ^"Mirror/Rig/weapon"
const BARE: StringName = &"bare"
## Where the watch's word is said: that far over the watch.
const SAID: Vector2 = Vector2(2, -18)
## The ring that opens from the watch as it clicks: its seconds, and its size at first and at most.
const CLICKED: float = 0.3
const CLICK_FROM: float = 3.0
const CLICK_MOST: float = 8.0
## Seconds a clock face takes to go.
const CLOSES: float = 0.3
## How much of its colour a line is painted in, over its dim. The glow lightens what is lit
## ([WorldGlow]), and this pale a colour to white; painted so it comes out as the colour itself.
const UNDER_GLOW: float = 0.6

var drawer: ClockmakerDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]).
var lines := DeepglowTone.new()
## What draws this ability's ghosts, in the colours it is worn in.
var ghosts: ShaderMaterial = ClockmakerGhost.material_of()


func _init(by: ClockmakerDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim
	ClockmakerGhost.dress(ghosts, lines)


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## [param event] of the fight, of one of [constant ClockmakerDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## Where the watch of the Clockmaker of [param act] is, in its hand.
func watch_of(act: ClassDrawer.Act) -> Vector2:
	return _on_figure(act, ON_SHEET)


## Where the hand is that has the watch of the Clockmaker of [param act].
func hand_of(act: ClassDrawer.Act) -> Vector2:
	return _on_figure(act, HAND)


## Where [param place] of the sheet of the Clockmaker of [param act] is, as its arm is held now.
func _on_figure(act: ClassDrawer.Act, place: Vector2) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return act.from + Vector2(WATCH.x * act.facing, WATCH.y)
	var part := sprite.get_node(PART) as Sprite2D
	var on_it: Vector2 = part.global_transform * (part.offset + place)
	return sprite.position + on_it - sprite.global_position


## Has the watch out of the Clockmaker's hand in this frame, for [param act] to draw in the air:
## true while the act has its figure ([member ClassDrawer.figures]). Asked for in every frame it is
## out ([method CharacterSprite.hold_pose]).
func watch_is_out(act: ClassDrawer.Act) -> bool:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null:
		sprite.hold_pose(BARE)
	return sprite != null


## The watch of the Clockmaker of [param act] clicks.
func click(act: ClassDrawer.Act) -> void:
	SmallWord.say(drawer.world(), "CLICK", watch_of(act) + SAID, act.source)


## The ring that opens from the watch, [param since] seconds after it has clicked.
func draw_click(act: ClassDrawer.Act, since: float) -> void:
	if since < 0.0 or since >= CLICKED:
		return
	var share: float = since / CLICKED
	var wide: float = roundf(lerpf(CLICK_FROM, CLICK_MOST, DrawerMath.ease_out(share)))
	var dashed: Vector3 = Vector3.ZERO
	if share > 0.5:
		dashed = DrawerCanvas.dashes(Vector2(wide, wide), 2, 2)
	ring(watch_of(act), Vector2(wide, wide), lines.hot if share < 0.4 else lines.colour, dashed)


## A ring over the figures, none of it on the floor's row or below it.
func ring(centre: Vector2, radius: Vector2, colour: Color, dashed: Vector3 = Vector3.ZERO) -> void:
	drawer.ring(centre, radius, colour, dashed, DrawerCanvas.RING_POINTS, drawer.floor_row())


## A stroke [param long] pixels long, [param out] of [param from], none of it on the floor's row or
## below it.
func stroke(from: Vector2, out: Vector2, long: float, colour: Color) -> void:
	var to: Vector2 = from + out * long
	var under: float = drawer.floor_row() - 1.0
	if from.y > under:
		return
	if to.y > under:
		to = from.lerp(to, (under - from.y) / (to.y - from.y))
	drawer.px_line(from, to, colour)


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


## Has fighter [param id] drawn [param pixels] to the right of where it stands in this frame: asked
## for in every one in which it is.
func draw_aside(id: int, pixels: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite != null:
		sprite.loans.move_figure(Vector2(pixels, 0.0))


## How far from its feet its body is drawn in this frame: it lunges, is thrown back and hops, and a
## look may have it drawn elsewhere ([method draw_aside]).
func shift_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2.ZERO
	var mirror := sprite.get_node("Mirror") as Node2D
	var stands: float = 0.0 if sprite.seat.facing > 0 else 1.0
	return own_shift_of(id) + Vector2(mirror.position.x - stands, 0.0)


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


## A ghost of fighter [param id], in the pool from now on, or null when it is not shown.
func ghost_of(id: int) -> ClockmakerGhost:
	if drawer.world().character(id) == null:
		return null
	var ghost: ClockmakerGhost = ClockmakerGhost.make(drawer, id, ghosts)
	return ghost if drawer.world().fx.add(ghost, ClockmakerGhost.BUDGET) else null


## A ghost of fighter [param id] about to do its last blow again, waiting on [param act]; null for
## one that has struck none in this fight.
func ghost_with_its_blow(id: int, act: ClassDrawer.Act) -> ClockmakerGhost:
	var blow: ClockmakerPoses.LastBlow = drawer.poses().of(id)
	if blow == null or not drawer.standing(id):
		return null
	var ghost: ClockmakerGhost = ghost_of(id)
	if ghost != null:
		ghost.first.like(blow.back)
		ghost.second.like(blow.out)
		ghost.facing = blow.facing
		ghost.posed = blow.facing
		ghost.act = act
	return ghost
