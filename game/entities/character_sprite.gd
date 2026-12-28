class_name CharacterSprite
extends Node2D
## A hero or monster drawn from its part-based sheet (docs/style-bible.md) and animated
## in code: it breathes, walks, winds up and strikes, flinches and dies.
##
## Every pose is computed in [method advance] from elapsed time, never from a wall clock or a
## Tween, so a test can step it exactly. The pose has layers: a base loop (idle or walk), and
## on top of it an attack, a hit and a death, each with its own timer. When a layer ends its
## channels are not computed at all, so the parts return exactly to their rest transforms.
##
## Nodes: this node is where the character stands. Its child Mirror flips it to face left,
## Mirror's child Rig moves the whole body (bob, lean, lunge, knockback, squash), and Rig's
## children are the parts, one Sprite2D each, named as in the sheet and turning around their
## own pivots. Idle motion moves a part's [member Sprite2D.offset] by whole pixels, so it never
## disturbs a part's transform.

## Fires at the moment an attack is released: the end of its wind-up.
signal struck
## Fires once, when the death collapse has ended and the character is hidden.
signal died

const HEROES_DIR: String = "res://assets/sprites/heroes"
const MONSTERS_DIR: String = "res://assets/sprites/monsters"
const FLASH_SHADER: Shader = preload("res://game/entities/flash.gdshader")

# Idle.
## Seconds for one breath.
const BREATH_PERIOD: float = 1.9

# Walking.
## Seconds per step: the body bobs once per step, a swinging part swings once per two.
const STEP_TIME: float = 0.3
## How many pixels a hero's body rises on each step; a monster's script says its own
## ([method MonsterMoves.hop]).
const STEP_HOP: float = 1.5
## How far the body leans into its walk, in radians.
const WALK_LEAN: float = 0.08
## How far an arm and its weapon swing, in radians.
const ARM_SWING: float = 0.3
## Seconds to blend between standing and walking.
const WALK_BLEND: float = 0.15

# Attacks. The attack curve runs from -1 (fully wound up) through 0 (rest) to +1 (struck).
## Seconds for the strike itself, from wound up to past the rest pose.
const STRIKE_TIME: float = 0.06
## Seconds the strike's follow-through is held, so the eye catches it.
const HOLD_TIME: float = 0.14
## Seconds to settle back from the follow-through to rest.
const SETTLE_TIME: float = 0.22
## How far the arm turns back (melee) or up (ranged) when wound up, and forward when struck.
const MELEE_WINDUP_TURN: float = 1.2
const MELEE_STRIKE_TURN: float = 1.0
const RANGED_WINDUP_TURN: float = 1.2
const RANGED_STRIKE_TURN: float = 0.5
## How much further the weapon turns at the hand, back when wound up and forward when struck.
## A ranged wind-up turns it the other way, so the arm lifts it high but keeps it upright.
const WEAPON_WINDUP_TURN: float = 0.5
const WEAPON_STRIKE_TURN: float = 0.35
const WEAPON_RANGED_WINDUP_TURN: float = -0.6
## How many pixels the body shifts back while winding up and forward on the strike: a clear draw
## back and a step in. A shot instead kicks the body back by RANGED_RECOIL.
const BODY_WINDUP_SHIFT: float = 3.5
const BODY_STRIKE_SHIFT: float = 4.5
const RANGED_WINDUP_SHIFT: float = 1.5
const RANGED_RECOIL: float = 2.5
## The furthest the arm and the weapon turn, back (x) and forward (y), however the
## layers of a pose add up, so a weapon never swings through the floor.
const ARM_LIMITS: Vector2 = Vector2(-2.8, 1.3)
const WEAPON_LIMITS: Vector2 = Vector2(-1.2, 0.7)
## How many pixels a character with no arm or weapon gathers back and then lunges.
const LUNGE_BACK: float = 3.0
const LUNGE_FORWARD: float = 7.0

# Hits.
## Seconds the character shows solid white when hit.
const FLASH_TIME: float = 0.08
## Seconds the whole flinch lasts, how far it is knocked back, and how fast it gets there.
const HIT_TIME: float = 0.3
const KNOCKBACK: float = 3.0
const KNOCK_OUT_TIME: float = 0.04
## Seconds the hit squash lasts and how strong it is at first.
const HIT_SQUASH_TIME: float = 0.14
const HIT_SQUASH: float = 0.18

# Death.
## Seconds of the whole collapse (under 0.4, so a death reads as quick), and of the pop that
## starts it.
const DEATH_TIME: float = 0.34
const DEATH_POP_TIME: float = 0.07

# Sitting.
## Seconds the sitting pose takes to ease in, and out again.
const SIT_TIME: float = 0.25
## A sitting body's height as a share of its standing height (squashed about its feet), and how
## many pixels it sinks besides: together they lower a hero's head by four pixels or so.
const SIT_HEIGHT: float = 0.8
const SIT_DROP: float = 1.0
## How much wider a sitting body spreads, as a share of its width.
const SIT_SPREAD: float = 0.06
## How far a sitting character bows its head, and turns its arm and weapon to lay the weapon
## down toward the floor behind it, in radians (positive turns forward, toward its facing).
const SIT_BOW: float = 0.25
const SIT_ARM: float = -0.2
const SIT_WEAPON: float = -1.6

## How far apart in their cycles two characters created one after another start (a fraction of a
## cycle: the golden ratio spreads any number of them evenly).
const PHASE_SPREAD: float = 0.618034

static var _created: int = 0

## True while the character is stunned: a hero stands still in the pose it had and a monster
## comes to rest ([MonsterLife]), though a hit or a death still plays.
var held: bool = false
## The moves it performs for its abilities, laid over every other layer of its pose.
## Read it to see what is playing; start and end moves with [method play_move].
var moves: CharacterMoves = CharacterMoves.new()
## Its colours over the pose: a status's wash, a wind-up's light, a hit's white.
var look: SpriteLook = SpriteLook.new()
## How far it sits, and how far its rig has moved its body.
var seat: SpriteSeat = SpriteSeat.new()
## The floor under a Deepglow figure, from its sheet's hulls.
var hulls: SheetHulls = SheetHulls.new()
## How many times its parts were posed: a frame whose pose would be the last one's adds none.
var posed: int = 0
## True to sit (eased in over SIT_TIME), false to stand (eased out). World sets it.
var sitting: bool = false
## The area whose cave light the top of a hero's rim catches ([DeepglowRim]); empty for none. A
## Deepglow hero takes its rimmed parts for it, kept once made; any other sprite ignores it.
var area: StringName = &"":
	set = _set_area
## A monster's life, moved by its own script ([MonsterLife]); null for others. Read, never set.
var monster: MonsterLife
## A champion's mark, on its sprite ([method ChampionMark.put_on]); null on any other.
var champion: ChampionMark
## The class's companion; null for a class with none.
var companion: HeroCompanion

var _sheet: PixelSheet
var _mirror: Node2D
var _rig: Node2D
## A hero's blinks, drone and lamp; null for any other sprite.
var _life: HeroLife
## A hero's idle extras; null for any other sprite.
var _sparks: HeroSparks
var _parts: Dictionary[StringName, Sprite2D] = {}
var _rest_position: Dictionary[StringName, Vector2] = {}
var _rest_offset: Dictionary[StringName, Vector2] = {}
## Where the weapon's pivot is relative to the arm's, so the weapon turns with the arm.
var _weapon_from_arm: Vector2 = Vector2.ZERO

var _phase: float = 0.0
## How many pixels a monster on the floor rises on each step, as its script said when it was made.
var _monster_hop: float = STEP_HOP
var _time: float = 0.0
var _facing: int = 1
var _walking: bool = false
var _walk_weight: float = 0.0
var _walk_time: float = 0.0
## Seconds since the attack started, or -1 when there is none.
var _attack_time: float = -1.0
var _windup: float = 0.0
var _ranged: bool = false
var _released: bool = false
## Seconds since a wind-up was cancelled, or -1 when none is easing back; and where on the attack
## curve it was when cancelled.
var _cancel_time: float = -1.0
var _cancel_from: float = 0.0
## Seconds since the hit, or -1 when there is none.
var _hit_time: float = -1.0
## Seconds since play_death(), or -1 when not dying.
var _death_time: float = -1.0
var _dead: bool = false

# The pose being built in _apply_pose: whole-body channels and per-part channels.
var _rig_shift: Vector2
var _rig_turn: float
var _rig_scale: Vector2
var _part_turn: Dictionary[StringName, float] = {}
var _part_nudge: Dictionary[StringName, Vector2] = {}
## True while the parts are not posed for the clocks as they stand: never yet, or a pose skipped
## out of sight.
var _pose_due: bool = false


## A character showing every part of the sheet baked at [param sheet_path] (a res:// .png),
## composed as drawn and standing with the sprite's pivot at this node's position.
## Returns null, with an error naming the file, if the sheet cannot be loaded.
static func create(sheet_path: String) -> CharacterSprite:
	if not ResourceLoader.exists(sheet_path):
		push_error("CharacterSprite: no sheet at %s; bake its .px source" % sheet_path)
		return null
	var sheet: PixelSheet = PixelSheet.load_sheet(sheet_path)
	if sheet == null:
		return null
	var character := CharacterSprite.new()
	character._build(sheet, sheet_path)
	return character


## The hero whose class is [param class_id] in its own figure ([method HeroLooks.sheet_for]); a
## hero as it is worn is made from [method HeroLooks.sheet_of].
static func for_hero(class_id: StringName) -> CharacterSprite:
	return create(HeroLooks.sheet_for(class_id, &""))


## The monster [param monster_id], from assets/sprites/monsters/<id>.png, moved by its script
## ([method MonsterMoves.of]). Returns null, with an error naming the monster, if it has none.
static func for_monster(monster_id: StringName) -> CharacterSprite:
	if MonsterMoves.of(monster_id) == null:
		push_error("CharacterSprite: monster %s has no script of its own" % monster_id)
		return null
	return create("%s/%s.png" % [MONSTERS_DIR, monster_id])


## The monster [param monster_id] made before it is wanted: like [method for_monster], but not
## counted among the sprites made, so those made after it have the phases they would have had.
## [method count_in] counts it when it is put to use.
static func for_monster_ahead(monster_id: StringName) -> CharacterSprite:
	var count: int = _created
	var made: CharacterSprite = for_monster(monster_id)
	_created = count
	return made


## Counts [param made], a sprite of [method for_monster_ahead] not yet moved on, as made now: its
## phase is the one a sprite made at this moment has.
static func count_in(made: CharacterSprite) -> void:
	made._phase = fposmod(_created * PHASE_SPREAD, 1.0)
	_created += 1
	if made.monster != null:
		made.monster.take_phase(made._phase)


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible and _rig != null:
		look.show_due()
		# Shown again with a pose left unmade: made now, whether or not a frame advances it.
		if _pose_due:
			_apply_pose()
	elif what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_EXIT_TREE:
		hold_pose(&"")


## Stands still, breathing. Ends a walk; an attack or a hit in progress plays on.
func play_idle() -> void:
	if not _dead:
		_walking = false


## Walks in place: a quicker bob, a lean toward its facing and swinging limbs.
func play_walk() -> void:
	if not _dead:
		_walking = true


## Winds up for [param windup_seconds] (drawing back, or raising the weapon if [param ranged]),
## strikes past the rest pose, emitting [signal struck], and settles back. A character with no
## arm or weapon lunges with its whole body instead.
func play_attack(windup_seconds: float, ranged: bool) -> void:
	if _dead:
		return
	_attack_time = 0.0
	_windup = maxf(windup_seconds, 0.0)
	_ranged = ranged
	_released = false
	_cancel_time = -1.0
	if monster != null:
		monster.attack(_windup)
	_apply_pose()


## A move with a lead replaces the main pose. One without plays over it. A dead or held
## character starts none, as it would play late. An empty move clears both poses immediately.
func play_move(
	move: StringName, lead: float, room: float = INF, pace: float = 1.0, ability: StringName = &""
) -> void:
	if move == &"":
		moves.stop()
	elif not _dead and not held:
		moves.play(move, lead, room, pace, ability)
	_apply_pose()


## Ends an attack still in its wind-up without the strike: [signal struck] does not fire and the
## character eases back to rest and to what it was doing. After the strike, or with no attack,
## does nothing.
func cancel_attack() -> void:
	if _attack_time < 0.0 or _released:
		return
	_cancel_from = _attack_curve()
	_attack_time = -1.0
	_cancel_time = 0.0
	if monster != null:
		monster.cancel()
	_apply_pose()


## True while an attack is wound up or swinging (not once it eases back after a cancel).
func is_attacking() -> bool:
	return _attack_time >= 0.0


## Flashes white, flinches back from its facing with a squash, and recovers to what it was doing.
func play_hit() -> void:
	if _dead:
		return
	_hit_time = 0.0
	_apply_pose()


## Pops, collapses, then hides and emits [signal died]. Later calls do nothing until
## [method revive].
func play_death() -> void:
	if _dead:
		return
	_dead = true
	_death_time = 0.0
	if monster != null:
		monster.cancel()
	_end_all()
	_apply_pose()


## After a death: visible, idle and alive again, at rest. [signal died] fires again on a later
## death. Does nothing to a living character.
func revive() -> void:
	if not _dead:
		return
	_dead = false
	_death_time = -1.0
	_end_all()
	_walk_weight = 0.0
	_walk_time = 0.0
	_reset_pose()
	visible = true


## Holds pose [param pose] of the figure's sheet of poses, until another is held; &"" is the
## figure itself, and so is a pose it has not got. It lets go of one as it falls, is hidden or
## leaves the tree, and holds none while it lies fallen.
func hold_pose(pose: StringName) -> void:
	var was: PixelSheet = look.drawn_sheet
	look.pose = &"" if _dead else pose
	if look.drawn_sheet != was:
		_rest_on(look.drawn_sheet)
		_apply_pose()


## Faces right for 1 and left for -1, mirroring in place around the pivot.
func set_facing(direction: int) -> void:
	var facing: int = -1 if direction < 0 else 1
	if facing == seat.facing and _mirror.scale.x == facing:
		return  # asked every frame: most frames it already faces that way
	_facing = facing
	_mirror.scale = Vector2(_facing, 1)
	# The pivot pixel covers x from 0 to 1; mirroring about x = 0.5 keeps it there.
	_mirror.position = Vector2(0 if _facing > 0 else 1, 0)
	seat.facing = _facing


## True from play_death() on, until revive().
func is_dead() -> bool:
	return _dead


## Advances animation by this much time. Called from _process; tests call it directly. Its clocks
## always move on; its parts are posed only when the pose could differ from the last one: not
## while it is out of sight (it is posed as it is shown again), nor while it is [member held] at
## rest with no hit or death playing. A champion's mark moves on first.
func advance(delta: float) -> void:
	if champion != null:
		champion.advance(delta)
	if _dead and _death_time < 0.0:
		return
	if monster != null and not visible and _at_rest():
		# Out of sight and at rest only its clocks run: it is posed as it shows.
		_time += delta
		moves.advance(delta)
		monster.advance(delta, false)
		_pose_due = true
		return
	var still: bool = held and _hit_time < 0.0 and _death_time < 0.0
	if monster != null:
		still = still and _walk_weight == 0.0
	if not held:
		_advance_motion(delta)
	elif monster != null:
		# A stunned monster comes to rest: its step's hop eases out as its script's pose does.
		_walk_weight = move_toward(_walk_weight, 0.0, delta / WALK_BLEND)
	if _hit_time >= 0.0:
		_hit_time += delta
		if _hit_time >= HIT_TIME:
			_hit_time = -1.0
	if _death_time >= 0.0:
		_death_time += delta
		if _death_time >= DEATH_TIME:
			_death_time = -1.0
			_reset_pose()
			visible = false
			died.emit()
			return
	var asked: int = 0
	if monster != null:
		asked = monster.poses
		monster.advance(delta, held or _dead)
		still = still and monster.poses == asked
	if not visible:
		_pose_due = true
	elif _pose_due or not still or posed == 0:
		_apply_pose()


## Ends all it was doing, at once: its walk, its seat, its moves, its blow, its flinch and its pose.
func _end_all() -> void:
	_walking = false
	sitting = false
	seat.sit = 0.0
	moves.stop()
	_attack_time = -1.0
	_cancel_time = -1.0
	_hit_time = -1.0
	hold_pose(&"")


## True while nothing but its breath moves it: not held, walking, sitting, attacking, hit or dying.
func _at_rest() -> bool:
	var moved: bool = held or _walking or sitting or _walk_weight > 0.0 or seat.sit > 0.0
	var latest: float = maxf(maxf(_attack_time, _cancel_time), maxf(_hit_time, _death_time))
	return not moved and latest < 0.0


## Breathing, walking and attacking move on by [param delta]; held still while stunned.
func _advance_motion(delta: float) -> void:
	_time += delta
	var target: float = 1.0 if _walking else 0.0
	_walk_weight = move_toward(_walk_weight, target, delta / WALK_BLEND)
	_walk_time = _walk_time + delta if _walk_weight > 0.0 else 0.0
	if sitting or seat.sit > 0.0:
		seat.advance(delta)
	if _attack_time >= 0.0:
		_attack_time += delta
		if not _released and _attack_time >= _windup:
			_released = true
			struck.emit()
		if _attack_time >= _windup + STRIKE_TIME + HOLD_TIME + SETTLE_TIME:
			_attack_time = -1.0
	if _cancel_time >= 0.0:
		_cancel_time += delta
		if _cancel_time >= SETTLE_TIME:
			_cancel_time = -1.0
	moves.advance(delta)


func _build(sheet: PixelSheet, sheet_path: String) -> void:
	_sheet = sheet
	name = sheet_path.get_file().get_basename().to_pascal_case()
	_phase = fposmod(_created * PHASE_SPREAD, 1.0)
	_created += 1
	_mirror = Node2D.new()
	_mirror.name = "Mirror"
	add_child(_mirror)
	_rig = Node2D.new()
	_rig.name = "Rig"
	look.setup(self, sheet, _mirror, _rest_on)
	look.sheet_path = sheet_path
	seat.setup(self, _apply_pose)
	_rig.material = look.figure
	_mirror.add_child(_rig)
	for part_name: String in sheet.part_names:
		var key: StringName = StringName(part_name)
		var part := Sprite2D.new()
		part.name = part_name
		part.texture = sheet.part(key)
		part.centered = false
		part.use_parent_material = true
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rig.add_child(part)
		_parts[key] = part
	_rest_on(sheet)
	_reset_pose()
	set_facing(1)
	if look.is_deepglow():
		look.shine(self, _rig, _parts)
		var class_id: StringName = HeroLooks.class_drawn_by(sheet_path)
		if not class_id.is_empty():
			look.hero_class = class_id
			look.skin = HeroLooks.skin_drawn_by(sheet_path)
			look.rim = HeroLooks.class_tone(class_id).colour
			_add_life(class_id)
			look.draw_rim(_parts, area, _life)
			HeroMaterial.wear(look.figure, HeroMaterial.of(class_id))
			_add_sparks(class_id)
			_add_cloth(class_id)
		hulls.find_floor(_parts, SheetHulls.of(sheet, sheet_path), sheet)
	if sheet_path.begins_with(MONSTERS_DIR + "/"):
		var id := StringName(sheet_path.get_file().get_basename())
		monster = MonsterLife.make(id, self, sheet, _mirror, _rig, _parts, _phase)
		_monster_hop = monster.moves.hop()
		add_child(monster)


## Rests each part as [param sheet] has it, about its pivot (stalks: the head's), over the floor.
func _rest_on(sheet: PixelSheet) -> void:
	for key: StringName in _parts:
		var pivot: Vector2i = sheet.part_pivot(&"head" if key == &"stalks" else key)
		_rest_offset[key] = -Vector2(pivot)
		_rest_position[key] = Vector2(pivot - sheet.pivot)
	_weapon_from_arm = Vector2(sheet.part_pivot(&"weapon") - sheet.part_pivot(&"arm"))
	if look.is_deepglow():
		hulls.find_floor(_parts, SheetHulls.of(sheet, HeroPoses.path_of(sheet)), sheet)


func _set_area(shown: StringName) -> void:
	if shown == area:
		return
	area = shown
	if look.rim.a > 0.0:
		look.draw_rim(_parts, area, _life)
	if monster != null:
		monster.set_area(shown)


## Gives a hero of class [param class_id] its companion, if its class has one, and its life
## ([HeroLife]), which moves it on: its blinks, and a drone that hovers beside the body.
func _add_life(class_id: StringName) -> void:
	companion = HeroCompanion.make(class_id, self, _sheet, _parts, _phase)
	_life = HeroLife.make(class_id, _sheet, _parts, _rig, _created - 1, _phase)
	_life.companion = companion
	_mirror.add_child(_life)


## Gives a hero of class [param class_id] its idle extras ([HeroSparks]), drawn over the figure.
func _add_sparks(class_id: StringName) -> void:
	_sparks = HeroSparks.make(class_id, _sheet, _mirror, _rig, _parts, _created - 1)
	if _sparks != null:
		add_child(_sparks)
		look.sparks = _sparks


## Gives a hero of class [param class_id] the ribbon it trails, if its class has one: drawn behind
## the figures, riding its head, in the figure's flash and material (lit from lower down) and in
## the picture of what glows, waving at this sprite's own phase.
func _add_cloth(class_id: StringName) -> void:
	var head: Sprite2D = _parts.get(&"head", null)
	var worn: ShaderMaterial = look.figure.duplicate() as ShaderMaterial
	HeroMaterial.wear(worn, HeroMaterial.of(class_id), true)
	var cloth: HeroCloth = HeroCloth.make(class_id, _sheet, _mirror, _rig, head, worn, _phase)
	if cloth == null:
		return
	look.cloth = worn
	look.ribbon = cloth
	cloth.visibility_layer = visibility_layer
	add_child(cloth)


func _apply_pose() -> void:
	posed += 1
	_pose_due = false
	_rig_shift = Vector2.ZERO
	_rig_turn = 0.0
	_rig_scale = Vector2.ONE
	_part_turn.clear()
	_part_nudge.clear()
	var flash: float = 0.0

	if monster == null:
		_pose_breath(1.0 - _walk_weight)
		if _walk_weight > 0.0:
			_pose_walk(_walk_weight)
		if _attack_time >= 0.0:
			_pose_attack(_attack_curve())
		if _cancel_time >= 0.0:
			_pose_attack(_cancel_from * (1.0 - smoothstep(0.0, 1.0, _cancel_time / SETTLE_TIME)))
	elif _walk_weight > 0.0 and monster.hover() == 0.0:
		# A monster on the floor keeps only the step's hop; one that floats, none.
		var hop: float = absf(sin(PI * (_walk_time / STEP_TIME + 2.0 * _phase)))
		_rig_shift.y -= _walk_weight * _monster_hop * hop
	moves.pose()
	_rig_shift += moves.shift
	_rig_turn += moves.turn
	_rig_scale *= moves.scale
	for key: StringName in moves.turns:
		_turn(key, moves.turns[key])
	# Layers add up (a passive's move over a strike): the arm and weapon keep within their reach.
	if _part_turn.has(&"arm"):
		_part_turn[&"arm"] = clampf(_part_turn[&"arm"], ARM_LIMITS.x, ARM_LIMITS.y)
	if _part_turn.has(&"weapon"):
		_part_turn[&"weapon"] = clampf(_part_turn[&"weapon"], WEAPON_LIMITS.x, WEAPON_LIMITS.y)
	# Sitting lays the weapon further down than a swing may reach, behind the hero on the floor.
	if seat.sit > 0.0:
		_pose_sit(smoothstep(0.0, 1.0, seat.sit))
	if _hit_time >= 0.0:
		_pose_hit(_hit_time)
		if _hit_time < FLASH_TIME:
			flash = 1.0
	if _death_time >= 0.0:
		_pose_death(_death_time)
		if _death_time < DEATH_POP_TIME:
			flash = 1.0

	_rig.rotation = _rig_turn
	_rig.scale = _rig_scale
	look.show_flash(flash)
	if monster != null:
		seat.posed = _rig_shift
		monster.place(_rig_shift, _rig_turn, _rig_scale, _part_turn, _part_nudge)
		return
	for key: StringName in _parts:
		if key == HeroLife.DRONE and _life != null:
			continue  # it hovers at rest in its life, which places it
		var part: Sprite2D = _parts[key]
		part.offset = _rest_offset[key] + _nudge_of(key)
		part.transform = Transform2D(_turn_of(key), _rest_position[key])
	if _parts.has(&"arm") and _parts.has(&"weapon"):
		var in_hand := Transform2D(_turn_of(&"weapon"), _weapon_from_arm)
		_parts[&"weapon"].transform = _parts[&"arm"].transform * in_hand
	if _parts.has(&"stalks"):  # a snail's eyes are on them: they ride its head as if drawn on it
		_parts[&"stalks"].offset = _parts[&"head"].offset
		_parts[&"stalks"].transform = _parts[&"head"].transform
	# The hat rides the head's node, which its breath does not move: it follows the nudge.
	look.crowned.follow(_nudge_of(&"head"))
	# A rise the pose already has (a hop) counts toward the lift; a drop (sitting) stays.
	var lift: float = hulls.tip_lift(_rig_turn, _rig_scale, _part_turn, _part_nudge)
	_rig_shift.y -= maxf(lift + minf(_rig_shift.y, 0.0), 0.0)
	_rig.position = _rig_shift
	seat.posed = _rig_shift
	if _life != null:
		_life.pose(flash > 0.0, _dead, _rig.transform, _walk_weight)
	if _sparks != null:
		_sparks.pose(flash > 0.0, _dead)


func _reset_pose() -> void:
	seat.posed = Vector2.ZERO
	_rig.position = Vector2.ZERO
	_rig.rotation = 0.0
	_rig.scale = Vector2.ONE
	look.show_flash(0.0)
	for key: StringName in _parts:
		_parts[key].offset = _rest_offset[key]
		_parts[key].transform = Transform2D(0.0, _rest_position[key])
	look.crowned.follow(Vector2.ZERO)
	if _life != null:
		_life.pose(false, _dead, _rig.transform)
	if _sparks != null:
		_sparks.pose(false, _dead)


## The idle layer, at [param weight] (it fades out while walking): on the out-breath the head,
## then the arm and its weapon a moment later, sink one pixel.
func _pose_breath(weight: float) -> void:
	if weight <= 0.0:
		return
	var cycle: float = TAU * (_time / BREATH_PERIOD + _phase)
	_nudge(&"head", Vector2(0, roundf(weight * (0.5 - 0.5 * sin(cycle)))))
	var drop := Vector2(0, roundf(weight * (0.5 - 0.5 * sin(cycle - 0.7))))
	_nudge(&"arm", drop)
	# A staff that stands on the floor stays there, the hand moving on it.
	if not hulls.stands(&"weapon"):
		_nudge(&"weapon", drop)


## The walk layer, at [param weight] (it blends in and out over WALK_BLEND).
func _pose_walk(weight: float) -> void:
	# Offset by the character's phase (two steps a cycle), so a crowd does not march in step.
	var steps: float = _walk_time / STEP_TIME + 2.0 * _phase
	_rig_shift.y -= weight * STEP_HOP * absf(sin(PI * steps))
	_rig_turn += weight * WALK_LEAN
	_turn(&"arm", weight * ARM_SWING * sin(PI * steps))


## Where the attack is on its curve: -1 wound up, 0 at rest, +1 struck through.
func _attack_curve() -> float:
	var t: float = _attack_time
	if t < _windup:
		return -_ease_out(t / _windup)
	t -= _windup
	if t < STRIKE_TIME:
		return lerpf(-1.0, 1.0, _ease_out(t / STRIKE_TIME))
	t -= STRIKE_TIME
	if t < HOLD_TIME:
		return 1.0
	t -= HOLD_TIME
	return 1.0 - smoothstep(0.0, 1.0, t / SETTLE_TIME)


func _pose_attack(curve: float) -> void:
	var back: float = maxf(-curve, 0.0)
	var forward: float = maxf(curve, 0.0)
	if _parts.has(&"arm") or _parts.has(&"weapon"):
		var windup_turn: float = RANGED_WINDUP_TURN if _ranged else MELEE_WINDUP_TURN
		var strike_turn: float = RANGED_STRIKE_TURN if _ranged else MELEE_STRIKE_TURN
		var turn: float = forward * strike_turn - back * windup_turn
		if _parts.has(&"arm"):
			_turn(&"arm", turn)
			var cock: float = WEAPON_RANGED_WINDUP_TURN if _ranged else WEAPON_WINDUP_TURN
			_turn(&"weapon", forward * WEAPON_STRIKE_TURN - back * cock)
		else:
			_turn(&"weapon", turn)
		if _ranged:
			_rig_shift.x -= forward * RANGED_RECOIL + back * RANGED_WINDUP_SHIFT
		else:
			_rig_shift.x += forward * BODY_STRIKE_SHIFT - back * BODY_WINDUP_SHIFT
		_rig_turn += 0.07 * forward - 0.05 * back
		_turn(&"head", 0.12 * forward - 0.1 * back)
		return
	# No arm or weapon: gather back and squat, then lunge stretched out with the whole body.
	_rig_shift.x += forward * LUNGE_FORWARD - back * LUNGE_BACK
	_rig_scale *= Vector2(1.0 + 0.15 * back + 0.18 * forward, 1.0 - 0.18 * back - 0.1 * forward)
	_rig_turn += 0.12 * forward


## The sitting layer, [param share] of the way down: lower and shorter about the feet, a little
## wider, the head bowed and the weapon laid toward the floor. Made of the parts it has; no frame
## of its own.
func _pose_sit(share: float) -> void:
	_rig_scale *= Vector2(1.0 + SIT_SPREAD * share, lerpf(1.0, SIT_HEIGHT, share))
	_rig_shift.y += SIT_DROP * share
	_turn(&"head", SIT_BOW * share)
	_turn(&"arm", SIT_ARM * share)
	_turn(&"weapon", SIT_WEAPON * share)


func _pose_hit(t: float) -> void:
	var knock: float
	if t < KNOCK_OUT_TIME:
		knock = t / KNOCK_OUT_TIME
	else:
		knock = 1.0 - smoothstep(0.0, 1.0, (t - KNOCK_OUT_TIME) / (HIT_TIME - KNOCK_OUT_TIME))
	_rig_shift.x -= KNOCKBACK * knock
	_rig_turn -= 0.1 * knock
	if t < HIT_SQUASH_TIME:
		var squash: float = HIT_SQUASH * (1.0 - t / HIT_SQUASH_TIME)
		_rig_scale *= Vector2(1.0 + squash, 1.0 - squash)
	_turn(&"head", -0.25 * knock)
	_turn(&"arm", -0.35 * knock)


func _pose_death(t: float) -> void:
	if t < DEATH_POP_TIME:
		var pop: float = t / DEATH_POP_TIME
		_rig_scale *= Vector2(1.0 - 0.15 * pop, 1.0 + 0.2 * pop)
		_rig_shift.y -= 2.0 * pop
		return
	var fall: float = (t - DEATH_POP_TIME) / (DEATH_TIME - DEATH_POP_TIME)
	var eased: float = fall * fall
	_rig_scale *= Vector2(0.85 + 0.75 * eased, 1.2 - 1.05 * eased)
	_rig_shift.y -= 2.0 * (1.0 - eased)
	_rig_shift.x -= 2.0 * eased
	_rig_turn -= 0.2 * eased
	_turn(&"head", -0.6 * eased)
	_turn(&"arm", 0.9 * eased)
	_turn(&"weapon", 0.6 * eased)


func _turn(key: StringName, radians: float) -> void:
	if _parts.has(key):
		_part_turn[key] = _turn_of(key) + radians


func _nudge(key: StringName, pixels: Vector2) -> void:
	if _parts.has(key):
		_part_nudge[key] = _nudge_of(key) + pixels


func _turn_of(key: StringName) -> float:
	return _part_turn[key] if _part_turn.has(key) else 0.0


func _nudge_of(key: StringName) -> Vector2:
	return _part_nudge[key] if _part_nudge.has(key) else Vector2.ZERO


static func _ease_out(u: float) -> float:
	var clamped: float = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - clamped) * (1.0 - clamped)
