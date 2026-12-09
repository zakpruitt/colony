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
## Seconds between blinks, and how long the eyes stay shut.
const BLINK_EVERY: float = 3.3
const BLINK_TIME: float = 0.12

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
## How far above the floor at rest, in pixels, a part that never turns on its own (a head, a hat)
## may stand and still be brought below it by the body's lean: higher, it is never the lowest.
const HULL_REACH: float = 12.0

static var _created: int = 0
## Per sheet path, per part: the corners of its opaque pixels' convex hull, in the part's canvas.
static var _hulls: Dictionary[String, Dictionary] = {}

## True while the character is stunned: a hero stands still in the pose it had and a monster
## comes to rest ([MonsterLife]), though a hit or a death still plays.
var held: bool = false
## The moves it performs for its abilities, laid over every other layer of its pose.
## Read it to see what is playing; start and end moves with [method play_move].
var moves: CharacterMoves = CharacterMoves.new()
## How many poses had their hulls turned to find the lowest pixel; one standing still has none.
var hull_reads: int = 0
## How many times a status's or a wind-up's look was handed to its shaders.
var looks_set: int = 0
## How many times its parts were posed: a frame whose pose would be the last one's adds none.
var posed: int = 0
## True to sit (eased in over SIT_TIME), false to stand (eased out). World sets it.
var sitting: bool = false
## The area whose cave light the top of a hero's rim catches ([DeepglowRim]); empty for none. A
## hero on a Deepglow sheet takes its rimmed parts for it, kept once made; any other sprite
## ignores it.
var area: StringName = &"":
	set = _set_area
## A monster's life, which its own script moves ([MonsterLife]); null for a hero or any other
## sprite. Read it, never set.
var monster: MonsterLife

var _sheet: PixelSheet
## The colour a hero's rim lifts its edges to; transparent for a sprite with no rim.
var _rim: Color = Color.TRANSPARENT
var _mirror: Node2D
var _rig: Node2D
var _flash: ShaderMaterial
## The ribbon's copy of [member _flash], which lights its material from lower down; null for none.
var _cloth_look: ShaderMaterial
## A hero's blinks, drone and lamp; null for any other sprite.
var _life: HeroLife
## A hero's idle extras; null for any other sprite.
var _sparks: HeroSparks
## The flash last handed to the shaders.
var _shown_flash: float = 0.0
var _parts: Dictionary[StringName, Sprite2D] = {}
var _rest_position: Dictionary[StringName, Vector2] = {}
var _rest_offset: Dictionary[StringName, Vector2] = {}
## Where the weapon's pivot is relative to the arm's, so the weapon turns with the arm.
var _weapon_from_arm: Vector2 = Vector2.ZERO
## Per part that can be the lowest, the corners of its opaque pixels' hull: whichever goes lowest
## in a pose is one of them.
var _hull: Dictionary = {}
## How far below the pivot the lowest pixel's bottom edge is at rest: the floor.
var _rest_low: float = 0.0
## Per part, how far its lowest pixel stands above the floor at rest.
var _slack: Dictionary[StringName, float] = {}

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
## The looks of the statuses it bears and of an action's wind-up (see
## [method set_status_look] and [method set_glow]).
var _tint_share: float = 0.0
var _tint: Color = Color.WHITE
var _fade: float = 1.0
var _glow: float = 0.0
var _glow_colour: Color = Color.WHITE
## How far into the sitting pose it is, moving toward [member sitting] over SIT_TIME.
var _sit: float = 0.0

# The pose being built in _apply_pose: whole-body channels and per-part channels.
var _rig_shift: Vector2
var _rig_turn: float
var _rig_scale: Vector2
var _part_turn: Dictionary[StringName, float] = {}
var _part_nudge: Dictionary[StringName, Vector2] = {}
## The shift the last pose gave the body, in the Mirror's pixels ([method rig_shift]).
var _posed_shift: Vector2 = Vector2.ZERO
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


## The hero whose class is [param class_id], from assets/sprites/heroes/<id>.png.
static func for_hero(class_id: StringName) -> CharacterSprite:
	return create("%s/%s.png" % [HEROES_DIR, class_id])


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
	# Shown again with a pose left unmade: made now, whether or not a frame advances it.
	if what == NOTIFICATION_VISIBILITY_CHANGED and _pose_due and visible and _rig != null:
		_apply_pose()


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


## Performs [param move] (one of [constant AbilityDef.MOVES], or a cheer or hop of
## [CharacterMoves]) so that its blow falls [param lead] seconds from now, then recovers. A move
## with a lead replaces the one playing; one with none (a passive's flourish) plays over whatever
## the character is doing. A leap or dash goes at most [param room] pixels forward, and at
## [param pace] game seconds a second its recovery is that much shorter. An empty [param move]
## ends every move at once, leaving the character at rest in this same frame. A dead or
## [member held] character starts none: its move would play late, when it moves again.
func play_move(move: StringName, lead: float, room: float = INF, pace: float = 1.0) -> void:
	if move == &"":
		moves.stop()
	elif not _dead and not held:
		moves.play(move, lead, room, pace)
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
	_walking = false
	sitting = false
	_sit = 0.0
	moves.stop()
	_attack_time = -1.0
	_cancel_time = -1.0
	_hit_time = -1.0
	_apply_pose()


## After a death: visible, idle and alive again, at rest. [signal died] fires again on a later
## death. Does nothing to a living character.
func revive() -> void:
	if not _dead:
		return
	_dead = false
	_death_time = -1.0
	moves.stop()
	_walking = false
	_walk_weight = 0.0
	_walk_time = 0.0
	sitting = false
	_sit = 0.0
	_attack_time = -1.0
	_cancel_time = -1.0
	_hit_time = -1.0
	_reset_pose()
	visible = true


## Faces right for 1 and left for -1, mirroring in place around the pivot.
func set_facing(direction: int) -> void:
	_facing = -1 if direction < 0 else 1
	_mirror.scale = Vector2(_facing, 1)
	# The pivot pixel covers x from 0 to 1; mirroring about x = 0.5 keeps it there.
	_mirror.position = Vector2(0 if _facing > 0 else 1, 0)


## True from play_death() on, until revive().
func is_dead() -> bool:
	return _dead


## True when its sheet is a Deepglow sheet: it is drawn over the darkness, and its colours glow.
func is_deepglow() -> bool:
	return _sheet != null and _sheet.palette == PixelSheet.DEEPGLOW


## Washes the character toward [param tint] by [param share] (0 for none) and draws it
## at [param fade] of its opacity (1 for whole), for the statuses it bears.
## Its shaders are written only when the look changes.
func set_status_look(tint: Color, share: float, fade: float) -> void:
	if fade != _fade:
		_fade = fade
		_mirror.modulate.a = fade
	if tint == _tint and share == _tint_share:
		return
	_tint = tint
	_tint_share = share
	_set_look(&"tint", tint)
	_set_look(&"tint_share", share)
	looks_set += 1


## Lights the character toward [param color] by [param amount] (0 for none), while it
## winds up an action. Its shaders are written only when the glow changes.
func set_glow(color: Color, amount: float) -> void:
	if color == _glow_colour and amount == _glow:
		return
	_glow = amount
	_glow_colour = color
	_set_look(&"glow_color", color)
	_set_look(&"glow", amount)
	looks_set += 1


## How far the rig moves the body from the sprite's place this frame (lunge, knockback, hop,
## sit), in the sprite's parent's whole pixels.
func rig_shift() -> Vector2:
	return Vector2(roundf(_posed_shift.x * _facing), roundf(_posed_shift.y)) * scale


## How far the character is washed toward a status's colour, from 0 to 1.
func shown_tint() -> float:
	return _tint_share


## How far it is lit by an action's wind-up, from 0 to 1.
func shown_glow() -> float:
	return _glow


## How far into the sitting pose it is, 0 standing to 1 sat.
func shown_sit() -> float:
	return _sit


## Puts the pose where [member sitting] says at once, with no easing: a picture caught up.
func snap_sit() -> void:
	var settled: float = 1.0 if sitting and not _dead else 0.0
	if settled != _sit:
		_sit = settled
		_apply_pose()


## Advances animation by this much time. Called from _process; tests call it directly. Its clocks
## always move on; its parts are posed only when the pose could differ from the last one: not
## while it is out of sight (it is posed as it is shown again), nor while it is [member held] at
## rest with no hit or death playing.
func advance(delta: float) -> void:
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


## True while nothing but its breath moves it: not held, walking, sitting, attacking, hit or dying.
func _at_rest() -> bool:
	return (
		not held
		and not _walking
		and not sitting
		and _walk_weight == 0.0
		and _sit == 0.0
		and _attack_time < 0.0
		and _cancel_time < 0.0
		and _hit_time < 0.0
		and _death_time < 0.0
	)


## Breathing, walking and attacking move on by [param delta]; held still while stunned.
func _advance_motion(delta: float) -> void:
	_time += delta
	var target: float = 1.0 if _walking else 0.0
	_walk_weight = move_toward(_walk_weight, target, delta / WALK_BLEND)
	_walk_time = _walk_time + delta if _walk_weight > 0.0 else 0.0
	_sit = move_toward(_sit, 1.0 if sitting and not _dead else 0.0, delta / SIT_TIME)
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
	_flash = ShaderMaterial.new()
	_flash.shader = FLASH_SHADER
	_flash.set_shader_parameter("flash", 0.0)
	# The looks' starting values, which set_status_look and set_glow compare against.
	_flash.set_shader_parameter("tint", _tint)
	_flash.set_shader_parameter("tint_share", _tint_share)
	_flash.set_shader_parameter("glow_color", _glow_colour)
	_flash.set_shader_parameter("glow", _glow)
	_flash.set_shader_parameter("keep_dark", is_deepglow())  # a status keeps it dark
	_rig.material = _flash
	_mirror.add_child(_rig)
	for part_name: String in sheet.part_names:
		var key: StringName = StringName(part_name)
		var pivot: Vector2i = sheet.part_pivot(key)
		var part := Sprite2D.new()
		part.name = part_name
		part.texture = sheet.part(key)
		part.centered = false
		part.use_parent_material = true
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rest_offset[key] = -Vector2(pivot)
		_rest_position[key] = Vector2(pivot - sheet.pivot)
		part.offset = _rest_offset[key]
		part.position = _rest_position[key]
		_rig.add_child(part)
		_parts[key] = part
	if _parts.has(&"arm") and _parts.has(&"weapon"):
		_weapon_from_arm = Vector2(sheet.part_pivot(&"weapon") - sheet.part_pivot(&"arm"))
	if is_deepglow():
		_find_floor(_hulls_of(sheet, sheet_path))
	set_facing(1)
	if is_deepglow():
		_shine()
		if sheet_path.begins_with(HEROES_DIR + "/"):
			var class_id: StringName = StringName(sheet_path.get_file().get_basename())
			_rim = Deepglow.of_class(class_id).colour
			_add_life(class_id)
			_draw_rim()
			HeroMaterial.wear(_flash, HeroMaterial.of(class_id))
			_add_sparks(class_id)
			_add_cloth(class_id)
	if sheet_path.begins_with(MONSTERS_DIR + "/"):
		var id := StringName(sheet_path.get_file().get_basename())
		monster = MonsterLife.make(id, self, sheet, _mirror, _rig, _parts, _phase)
		_monster_hop = monster.moves.hop()
		add_child(monster)


func _set_area(shown: StringName) -> void:
	if shown == area:
		return
	area = shown
	if _rim.a > 0.0:
		_draw_rim()
	if monster != null:
		monster.set_area(shown)


## Gives each part its texture rimmed in the class's colour and [member area]'s top light.
func _draw_rim() -> void:
	var top: Color = Color.BLACK
	if not area.is_empty():
		top = Deepglow.ramp(area)[DeepglowRim.CAVE_STEP]
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(_sheet, _rim, top)
	for key: StringName in _parts:
		_parts[key].texture = rimmed[key]
	if _life != null:
		_life.dress(rimmed)


## Gives a hero of class [param class_id] its life ([HeroLife]): its blinks, and a drone that
## hovers on its own beside the body, taken off the rig.
func _add_life(class_id: StringName) -> void:
	_life = HeroLife.make(class_id, _sheet, _parts, _rig, _created - 1, _phase)
	_life.visibility_layer |= WorldGlow.LAYER
	_mirror.add_child(_life)


## Gives a hero of class [param class_id] its idle extras ([HeroSparks]), drawn over the figure
## and in the picture of what glows.
func _add_sparks(class_id: StringName) -> void:
	_sparks = HeroSparks.make(class_id, _sheet, _mirror, _rig, _parts, _created - 1)
	if _sparks != null:
		_sparks.visibility_layer |= WorldGlow.LAYER
		add_child(_sparks)


## Gives a hero of class [param class_id] the ribbon it trails, if its class has one: drawn behind
## the figures, riding its head, in the figure's flash and material (lit from lower down) and in
## the picture of what glows, waving at this sprite's own phase.
func _add_cloth(class_id: StringName) -> void:
	var head: Sprite2D = _parts.get(&"head", null)
	var look: ShaderMaterial = _flash.duplicate() as ShaderMaterial
	HeroMaterial.wear(look, HeroMaterial.of(class_id), true)
	var cloth: HeroCloth = HeroCloth.make(class_id, _sheet, _mirror, _rig, head, look, _phase)
	if cloth == null:
		return
	_cloth_look = look
	cloth.visibility_layer = visibility_layer
	add_child(cloth)


## Hands the shaders [param flash] (1 for solid white) when it is not what they have.
func _show_flash(flash: float) -> void:
	if flash != _shown_flash:
		_shown_flash = flash
		_set_look(&"flash", flash)


## Sets [param parameter] of the figure's shader, and of its ribbon's and extras', to
## [param value].
func _set_look(parameter: StringName, value: Variant) -> void:
	_flash.set_shader_parameter(parameter, value)
	if _cloth_look != null:
		_cloth_look.set_shader_parameter(parameter, value)
	# A hit's white stays on the figure: a spark that has left it does not flash.
	if _sparks != null and parameter != &"flash":
		(_sparks.material as ShaderMaterial).set_shader_parameter(parameter, value)


## A Deepglow character is drawn over the cave's darkness, which would dim its one bright colour,
## and under the veil; it and every node down to its parts are in the picture of what glows.
func _shine() -> void:
	z_index = World.DEEPGLOW_Z
	z_as_relative = false
	var drawn: Array[CanvasItem] = [self, _mirror, _rig]
	for part: Sprite2D in _parts.values():
		drawn.append(part)
	for item: CanvasItem in drawn:
		item.visibility_layer |= WorldGlow.LAYER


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
	if _sit > 0.0:
		_pose_sit(smoothstep(0.0, 1.0, _sit))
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
	_show_flash(flash)
	if monster != null:
		_posed_shift = _rig_shift
		monster.place(_rig_shift, _rig_turn, _rig_scale, _part_turn, _part_nudge)
		return
	for key: StringName in _parts:
		if key == HeroLife.DRONE and _life != null:
			continue  # it hovers at rest in its life, which places it
		var part: Sprite2D = _parts[key]
		part.offset = _rest_offset[key] + _nudge_of(key)
		part.transform = Transform2D(_turn_of(key), _rest_position[key])
	if _parts.has(&"arm") and _parts.has(&"weapon"):
		var arm: Sprite2D = _parts[&"arm"]
		var weapon: Sprite2D = _parts[&"weapon"]
		weapon.transform = arm.transform * Transform2D(_turn_of(&"weapon"), _weapon_from_arm)
	if _parts.has(&"eyes"):
		var blink: float = fposmod(_time + _phase * BLINK_EVERY, BLINK_EVERY)
		_parts[&"eyes"].visible = blink >= BLINK_TIME
	# A rise the pose already has (a hop) counts toward the lift; a drop (sitting) stays.
	_rig_shift.y -= maxf(_tip_lift() + minf(_rig_shift.y, 0.0), 0.0)
	_rig.position = _rig_shift
	_posed_shift = _rig_shift
	if _life != null:
		_life.pose(flash > 0.0, _dead, _rig.transform)
	if _sparks != null:
		_sparks.pose(flash > 0.0, _dead)


## How far a Deepglow figure's lowest pixel would sink below the floor in this pose, turned and
## stretched about the pivot (a foot it leans toward, a staff swung down): the body rises by it,
## so it tips on its edge instead of through the floor. Every other sheet leans about its pivot.
func _tip_lift() -> float:
	if _slack.is_empty():
		return 0.0
	if _rig_turn == 0.0 and _rig_scale.y <= 1.0 and _part_turn.values().all(_is_zero):
		# Nothing turns: a part sinks only by as far as it is nudged down past its slack.
		var sink: float = 0.0
		for key: StringName in _part_nudge:
			if _slack.has(key):
				sink = maxf(sink, _part_nudge[key].y - _slack[key])
		return sink
	hull_reads += 1
	return maxf(_lowest(Transform2D(_rig_turn, _rig_scale, 0.0, Vector2.ZERO)) - _rest_low, 0.0)


static func _is_zero(value: float) -> bool:
	return value == 0.0


## Reads the floor and each part's slack above it from [param hulls] at rest, and keeps the hulls
## of the parts that can be the lowest: those that turn, and those near the floor.
func _find_floor(hulls: Dictionary) -> void:
	_hull = hulls
	_rest_low = _lowest(Transform2D.IDENTITY)
	var kept: Dictionary = {}
	for key: StringName in hulls:
		var part: Sprite2D = _parts[key]
		var low: float = -INF
		var corners: PackedVector2Array = hulls[key]
		for corner: Vector2 in corners:
			low = maxf(low, (part.transform * (part.offset + corner)).y)
		_slack[key] = _rest_low - low
		if key in [&"arm", &"weapon"] or _slack[key] <= HULL_REACH:
			kept[key] = corners
	_hull = kept


## The lowest point of the parts as they are now posed, under [param rig] about the pivot.
func _lowest(rig: Transform2D) -> float:
	var low: float = -INF
	for key: StringName in _hull:
		var part: Sprite2D = _parts[key]
		var drawn: Transform2D = rig * part.transform
		var corners: PackedVector2Array = _hull[key]
		for corner: Vector2 in corners:
			low = maxf(low, (drawn * (part.offset + corner)).y)
	return low


## Per part of [param sheet], the corners of its opaque pixels' convex hull, in the part's canvas;
## read once a sheet.
static func _hulls_of(sheet: PixelSheet, sheet_path: String) -> Dictionary:
	if _hulls.has(sheet_path):
		return _hulls[sheet_path]
	var found: Dictionary = {}
	for part_name: String in sheet.part_names:
		var part: AtlasTexture = sheet.part(StringName(part_name))
		var image: Image = SpriteBounds.image_of(part.atlas)
		if image == null:
			continue
		var region := Rect2i(part.region)
		var points: Array[Vector2] = []
		for y: int in region.size.y:
			for x: int in region.size.x:
				if image.get_pixel(region.position.x + x, region.position.y + y).a >= 0.5:
					points.append_array(
						[Vector2(x, y), Vector2(x + 1, y), Vector2(x, y + 1), Vector2(x + 1, y + 1)]
					)
		if not points.is_empty():
			found[StringName(part_name)] = Geometry2D.convex_hull(PackedVector2Array(points))
	_hulls[sheet_path] = found
	return found


func _reset_pose() -> void:
	_posed_shift = Vector2.ZERO
	_rig.position = Vector2.ZERO
	_rig.rotation = 0.0
	_rig.scale = Vector2.ONE
	_show_flash(0.0)
	for key: StringName in _parts:
		_parts[key].offset = _rest_offset[key]
		_parts[key].transform = Transform2D(0.0, _rest_position[key])
	if _life != null:
		_life.pose(false, _dead, _rig.transform)
	if _sparks != null:
		_sparks.pose(false, _dead)


## The idle layer, at [param weight] (it fades out while walking): on the out-breath the head,
## then the arm and its weapon a moment later, sink one pixel.
func _pose_breath(weight: float) -> void:
	if weight <= 0.0:
		return
	var breath: float = sin(TAU * (_time / BREATH_PERIOD + _phase))
	var lagged: float = sin(TAU * (_time / BREATH_PERIOD + _phase) - 0.7)
	_nudge(&"head", Vector2(0, _pixel(weight * (0.5 - 0.5 * breath))))
	var arm_drop: float = _pixel(weight * (0.5 - 0.5 * lagged))
	_nudge(&"arm", Vector2(0, arm_drop))
	_nudge(&"weapon", Vector2(0, arm_drop))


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


## Rounds to whole pixels, so idle motion moves parts a pixel at a time and stays crisp.
static func _pixel(value: float) -> float:
	return roundf(value)


static func _ease_out(u: float) -> float:
	var clamped: float = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - clamped) * (1.0 - clamped)
