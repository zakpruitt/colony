class_name MonsterLife
extends Node2D
## A monster moved by its own script ([MonsterMoves]; docs/style-bible.md, "Monsters in Deepglow").
## Made by its [CharacterSprite] ([method make]) as the sprite's last child, it is the one canvas
## its bits and pieces are drawn on, in the picture of what glows, over the figure.
##
## It keeps the script's clocks: [member MonsterBody.u] on the mock-up's clock of the attack the
## sprite plays, [member MonsterBody.t] its own seconds at the game's pace. Each frame the sprite
## advances it ([method advance]) and then has it place the rig and the parts ([method place]):
## the script's pose under the rig's hit, death and step hop. It shows the drawn frame the script
## asks for, each part rimmed in the light of the area it stands in for the figure of that frame,
## and its eyes shut now and then: copies of the sheet made once for each frame and area and kept.
## A stunned monster comes to its script's pose at rest over [constant STUN_SETTLE] and stays
## there, its script asked no more and its own clock stopped, until the stun ends. The clock of
## its last blow ([member MonsterBody.struck]) runs on through the stun, so the marks the blow
## left play out and go. A dead
## monster's script is not asked, nor a hidden one's; while the [World] catches up its bits go,
## nothing begins and its eyes are open.

enum Attack { NONE, WINDUP, AFTER }

## Seconds a blink lasts, and between the starts of two.
const BLINK: float = 0.11
const BLINK_EVERY: float = 3.1
## Seconds of its own clock two monsters made one after another start apart, at most.
const T_SPREAD: float = 60.0
## How far a dark edge pixel is lifted toward its area's light.
const EDGE: float = 0.15
## The area a monster with none to stand in is lit by, when no area lists it.
const HOME: StringName = &"mossy_hollow"
## Pixels around the screen inside which a monster still sheds.
const SCREEN_MARGIN: float = 16.0
## Real seconds a monster takes to come to its rest pose when a stun begins.
const STUN_SETTLE: float = 0.15
## How far one that hangs from a thread can lean before that tears, in radians, and the share of its
## height under which it has torn that.
const TEARS: float = 0.5
const TORN_UNDER: float = 0.5

## How many sets of frame textures have been made in this process.
static var made: int = 0
## Per sheet and area, made all at once as a monster is first set in that area: per frame, the
## textures of [member _order]'s parts (null for one hidden in it), open and with eyes shut.
static var _kept: Dictionary[String, Array] = {}
static var _homes: Dictionary[StringName, StringName] = {}

## Its script, the body the script poses, and its bits.
var moves: MonsterMoves
var body: MonsterBody
var bits: MonsterBits = MonsterBits.new()
## Seconds of its own time in a real second while it stands in no [World]; in one it plays at
## the game's pace.
var pace: float = 1.0
## How many times its script was asked for a pose.
var poses: int = 0
## What its script draws goes through this, from the feet in the sheet's pixels to its sprite's
## place: turned and moved as its Mirror is, and squeezed with its figure about where that stands
## ([SpriteLoans]).
var drawn_through: Transform2D = Transform2D.IDENTITY

var _id: StringName
var _sheet: PixelSheet
var _sprite: Node2D
var _mirror: Node2D
var _rig: Node2D
var _parts: Dictionary[StringName, Sprite2D] = {}
var _world: World
var _hover: float = 0.0
var _attack: Attack = Attack.NONE
## Real seconds of the wind-up, and since it began; the game's seconds since the blow.
var _windup: float = 0.0
var _since: float = 0.0
var _after: float = 0.0
var _blink_clock: float = 0.0
var _blink_start: float = 0.0
var _shut: bool = false
var _frame: int = -1
var _area: StringName = &""
## The frame and eyes shown, and the frames for the area it stands in (an entry of [member _kept]).
var _shown_frame: int = -1
var _shown_shut: bool = false
var _frames: Array = []
## Its parts in a fixed order, and their names.
var _order: Array[Sprite2D] = []
var _order_keys: Array[StringName] = []
## The pose it eases from (a cancelled wind-up's, or the one a new wind-up broke into), the
## seconds since, and over how many it eases.
var _from: MonsterBody
var _settling: float = -1.0
var _settle_over: float = CharacterSprite.SETTLE_TIME
var _cave: PackedColorArray = []
var _fill: Color = Color.BLACK
var _stalled: bool = false
## True while it is stunned and alive.
var _stunned: bool = false
## True for a script that reads [member MonsterBody.ceiling]; only then is the world asked for it.
var _hangs: bool = false
## The world tile its feet were on when the ceiling over it was last asked for, the view's
## [member LabyrinthView.cuts] then, and the answer.
var _ceiling_tile: Vector2i = Vector2i(-1, -1)
var _ceiling_cuts: int = -1
var _ceiling_y: float = -INF


## The life of monster [param monster_id] on [param sprite], drawn from [param sheet] with
## [param parts] on [param rig] in [param mirror], at [param phase] of a turn (the sprite's own).
## Every monster has a script: one with none stops at an assert. The caller adds it to the sprite
## after the Mirror.
static func make(
	monster_id: StringName,
	sprite: Node2D,
	sheet: PixelSheet,
	mirror: Node2D,
	rig: Node2D,
	parts: Dictionary[StringName, Sprite2D],
	phase: float
) -> MonsterLife:
	var own: MonsterMoves = MonsterMoves.of(monster_id)
	assert(own != null, "MonsterLife: monster %s has no script" % monster_id)
	var life := MonsterLife.new()
	life.name = "Life"
	life.moves = own
	life._id = monster_id
	life._sheet = sheet
	life._sprite = sprite
	life._mirror = mirror
	life._rig = rig
	life._parts = parts
	for key: StringName in parts:
		life._order.append(parts[key])
		life._order_keys.append(key)
	life._hover = roundf(own.hover())
	life._hangs = own is SpiderMoves
	life.body = MonsterBody.new(life, sheet, life._hover)
	life.take_phase(phase)
	life._fill = Deepglow.colour(&"fill")
	life.visibility_layer |= WorldGlow.LAYER
	life.set_area(&"")
	# Its burst's colours, counted now and not in the frame it falls in.
	SheetColours.of(sheet.part(StringName(sheet.part_names[0])).atlas)
	return life


## Starts its script's clock and its blink at [param phase] of a turn: for a life just made, or
## one made before its sprite was counted and not yet moved on.
func take_phase(phase: float) -> void:
	body.t = phase * T_SPREAD
	_blink_start = phase * BLINK_EVERY


## How many pixels its figure floats over its feet.
func hover() -> float:
	return _hover


## The drawn frame showing.
func frame() -> int:
	return _frame


## True while its eyes are shut.
func blinking() -> bool:
	return _shut


## Begins a wind-up of [param windup] real seconds: the blow lands at its end. One that breaks
## into an attack still under way (its way home, most often) eases from the pose it interrupts
## over the rig's settle time, or over the wind-up when that is shorter, so the blow is still the
## script's own pose.
func attack(windup: float) -> void:
	var under_way: bool = _attack != Attack.NONE or _settling >= 0.0
	_attack = Attack.WINDUP
	_windup = maxf(windup, 0.0)
	if under_way and _windup > 0.0:
		_from = body.copy()
		_settling = 0.0
		_settle_over = minf(CharacterSprite.SETTLE_TIME, _windup)
	_since = 0.0
	_after = 0.0
	_update_u()


## Ends its attack: no blow, its clock back to 0, and from a wind-up an ease back to its idle
## over the rig's settle time.
func cancel() -> void:
	if _attack == Attack.WINDUP:
		_from = body.copy()
		_settling = 0.0
		_settle_over = CharacterSprite.SETTLE_TIME
	_attack = Attack.NONE
	_update_u()


## Shows it in [param area]'s light; an empty one is its own area's.
func set_area(area: StringName) -> void:
	_area = area if not area.is_empty() else home_of(_id)
	body.area = _area
	body.light = Deepglow.of_area(_area)
	_cave = Deepglow.ramp(_area)
	var path: String = _sheet.part(StringName(_sheet.part_names[0])).atlas.resource_path
	var key: String = "%s %s" % [path, _area]
	if not _kept.has(key):
		var frames: Array = []
		frames.resize(MonsterFrames.count(_sheet.part_names))
		_kept[key] = frames
	_frames = _kept[key]
	# Every frame's textures now, as it is placed or moves area, never first in a fight.
	for index: int in _frames.size():
		if _frames[index] == null:
			_frames[index] = _textures(index)
	_shown_frame = -1
	_dress()


## Moves its clocks on by [param delta] real seconds and asks its script for a pose, unless it is
## [param still] (stunned or dead) or hidden. One that is still and alive is stunned: its attack
## ends, its clocks stop but its blow's, and its script is asked for its pose at rest only until
## it has eased there. Called by its sprite before it places the parts.
func advance(delta: float, still: bool) -> void:
	_stalled = _world != null and _world.catching_up()
	var rate: float = GamePace.RATE if _world != null else pace
	var game: float = delta * rate
	body.struck += game
	if _stalled:
		bits.clear()
	else:
		_blink_clock += delta
		bits.step(game)
	var shut: bool = fposmod(_blink_clock + _blink_start, BLINK_EVERY) >= BLINK_EVERY - BLINK
	shut = shut and not _stalled
	if shut != _shut:
		_shut = shut
		_dress()
	if not still and not _stunned and _attack == Attack.NONE and not _sprite.visible:
		# Out of sight with no attack on, only its clocks and its blink run: it is posed as it
		# shows.
		body.t += game
		return
	if _hangs:
		body.ceiling = _ceiling()
	var stunned: bool = still and not _dead()
	if stunned and not _stunned:
		_stun()
	_stunned = stunned
	if still:
		if stunned and _settling >= 0.0 and _sprite.visible:
			_pose(delta, 0.0)
			_show_frame()
		queue_redraw()
		return
	body.t += game
	var lands: bool = false
	if _attack == Attack.WINDUP:
		_since += delta
		if _since >= _windup:
			_attack = Attack.AFTER
			_after = (_since - _windup) * rate
			lands = true
	elif _attack == Attack.AFTER:
		_after += game
		if _after >= moves.tail():
			_attack = Attack.NONE
	_update_u()
	if not _sprite.visible:
		return
	_pose(delta, game)
	if lands and not _stalled:
		body.struck = 0.0
		moves.landed(body)
	_show_frame()
	queue_redraw()


## Places the rig and the parts: the script's pose under the rig's [param shift], [param turn]
## and [param scale] (a hit, a death, a step's hop) and its turns and nudges by part.
func place(
	shift: Vector2,
	turn: float,
	scale_by: Vector2,
	turns: Dictionary[StringName, float],
	nudges: Dictionary[StringName, Vector2]
) -> void:
	var lean: float = turn + deg_to_rad(body.lean)
	var basis := Transform2D(lean, scale_by * body.squash, 0.0, Vector2.ZERO)
	var feet := Vector2(0.5, 1.0)
	var at: Vector2 = (shift + body.shift).round() + Vector2(0.0, -_hover) + feet - basis * feet
	_rig.transform = Transform2D(0.0, at) * basis
	var middle := Vector2(0.5, 0.5)
	for key: StringName in _parts:
		var part: Sprite2D = _parts[key]
		var radians: float = turns[key] if turns.has(key) else 0.0
		if body.turns.has(key):
			radians += deg_to_rad(body.turns[key])
		var nudge: Vector2 = nudges[key] if nudges.has(key) else Vector2.ZERO
		if body.nudges.has(key):
			nudge += body.nudges[key]
		var pivot := Vector2(_sheet.part_pivot(key))
		part.offset = -pivot
		var rest: Vector2 = pivot - Vector2(_sheet.pivot) + nudge.round()
		part.transform = Transform2D(radians, rest + middle - middle.rotated(radians))


## Sheds one [param bit] at [param at] moving at [param velocity] (both as the sheet faces, from the
## feet) for [param life] of the game's seconds; nothing while the world catches up, or while it is
## stunned, hidden or off screen.
func shed(bit: MonsterMoves.Bit, at: Vector2, velocity: Vector2, life: float) -> void:
	if _stalled or _stunned or _dead() or not _sprite.visible or not _on_screen():
		return
	var facing: Transform2D = _mirror.transform
	var place_at: Vector2 = _sprite.position + facing * at
	bits.add(bit, place_at, facing.basis_xform(velocity), life, _sprite.position.y)


func _enter_tree() -> void:
	_world = World.above(self)


func _draw() -> void:
	if not _sprite.visible:
		return
	if not _dead():
		var share: Vector2 = _squeezed()
		var feet: Vector2 = body.figure() * Vector2(0.5, 1.0)
		var about_them := Transform2D(0.0, share, 0.0, feet * (Vector2.ONE - share))
		drawn_through = _mirror.transform * about_them
		var over: float = body.ceiling
		if _hangs:
			body.ceiling = _thread_reaches(over)
		draw_set_transform_matrix(drawn_through)
		moves.draw(body, self)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		body.ceiling = over
	for index: int in bits.count():
		var colour: Color = bits.colour(index, body.light, _cave, _fill)
		if colour.a <= 0.0:
			continue
		var size: Vector2 = Vector2(2, 2) if bits.big(index) else Vector2.ONE
		draw_rect(Rect2(bits.place(index).floor() - _sprite.position, size), colour)


## How high over its feet its script draws the thread it hangs from, for that to end at the ceiling
## [param over] them as all of it is drawn: nowhere once it has torn, whoever has its figure on loan
## having it pressed flat or turned over.
func _thread_reaches(over: float) -> float:
	if _squeezed().y < TORN_UNDER or absf(_mirror.rotation) > TEARS:
		return 0.0
	return over if over == INF else -(drawn_through.affine_inverse() * Vector2(0.0, -over)).y


## How much of its width and of its height its figure is drawn at by whoever has that on loan.
func _squeezed() -> Vector2:
	var character: CharacterSprite = _sprite as CharacterSprite
	return character.loans.squeezed if character != null else Vector2.ONE


## A stun begins: its attack ends with no blow, and from anything but its idle it eases to rest
## over [constant STUN_SETTLE]. One already idle has the pose its stopped clock gives.
func _stun() -> void:
	var moving: bool = _attack != Attack.NONE or _settling >= 0.0
	_attack = Attack.NONE
	_update_u()
	if moving:
		_from = body.copy()
		_settling = 0.0
		_settle_over = STUN_SETTLE


## Asks its script for a pose [param game] of the game's seconds after the last, and eases to it
## from the pose it is leaving, [param delta] real seconds further on.
func _pose(delta: float, game: float) -> void:
	body.delta = game
	body.reset()
	moves.pose(body)
	poses += 1
	if _settling >= 0.0:
		_settling += delta
		var share: float = smoothstep(0.0, 1.0, _settling / _settle_over)
		body.ease_from(_from, share)
		if _settling >= _settle_over:
			_settling = -1.0
			_from = null


func _show_frame() -> void:
	if body.frame != _frame:
		_frame = body.frame
		_dress()


func _update_u() -> void:
	match _attack:
		Attack.WINDUP:
			var share: float = _since / _windup if _windup > 0.0 else 1.0
			body.u = 2.0 - moves.lead() * (1.0 - minf(share, 1.0))
		Attack.AFTER:
			body.u = 2.0 + _after
		_:
			body.u = 0.0
	body.attacking = body.u > 0.0


## True once its sprite is dead: its script then draws and sheds nothing while the figure topples.
func _dead() -> bool:
	var character: CharacterSprite = _sprite as CharacterSprite
	return character != null and character.is_dead()


## [member MonsterBody.ceiling] as it stands now: the view is asked again only when its feet are on
## another tile or the view's rooms have changed.
func _ceiling() -> float:
	if _world == null or _world.labyrinth_view == null or not _sprite.is_inside_tree():
		return INF
	var view: LabyrinthView = _world.labyrinth_view
	var feet: Vector2 = _world.to_local(_sprite.global_position)
	var tile := Vector2i((feet / World.TILE).floor())
	if tile != _ceiling_tile or view.cuts != _ceiling_cuts:
		_ceiling_tile = tile
		_ceiling_cuts = view.cuts
		_ceiling_y = view.ceiling_over(view.to_local(_world.to_global(feet)))
	return feet.y - _ceiling_y


func _on_screen() -> bool:
	if not is_inside_tree():
		return true
	var seen: Rect2 = get_viewport_rect().grow(SCREEN_MARGIN)
	return seen.has_point(get_global_transform_with_canvas().origin)


## Shows the parts of the frame showing, rimmed for its area, eyes open or shut.
func _dress() -> void:
	var frame_shown: int = clampi(_frame, 0, _frames.size() - 1)
	if frame_shown == _shown_frame and _shut == _shown_shut:
		return
	_shown_frame = frame_shown
	_shown_shut = _shut
	var sets: Array = _frames[frame_shown]
	var shown: Array = sets[1] if _shut else sets[0]
	for index: int in _order.size():
		var texture: Texture2D = shown[index]
		var part: Sprite2D = _order[index]
		part.visible = texture != null
		if texture != null:
			part.texture = texture


## The parts of [param frame_shown] rimmed for the area, open and with their eyes shut.
func _textures(frame_shown: int) -> Array:
	var shown: PackedStringArray = MonsterFrames.shown(_sheet.part_names, frame_shown)
	var top: Color = _cave[DeepglowRim.CAVE_STEP]
	var light: Color = Deepglow.of_area(_area).colour
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.figure(
		_sheet, shown, light, EDGE, top
	)
	made += 1
	return [_in_order(rimmed), _in_order(_shut_eyes(rimmed))]


## [param textures]'s entries in [member _order], null for a part it does not hold.
func _in_order(textures: Dictionary[StringName, Texture2D]) -> Array:
	var found: Array = []
	for key: StringName in _order_keys:
		found.append(textures[key] if textures.has(key) else null)
	return found


## [param rimmed] with every eye pixel `fill`, or [param rimmed] itself when it has none.
func _shut_eyes(rimmed: Dictionary[StringName, Texture2D]) -> Dictionary[StringName, Texture2D]:
	var eyed: Array[StringName] = []
	for key: StringName in rimmed:
		if not _sheet.eyes(key).is_empty():
			eyed.append(key)
	if eyed.is_empty() or rimmed.is_empty():
		return rimmed
	var first: AtlasTexture = rimmed.values()[0] as AtlasTexture
	var image: Image = SpriteBounds.image_of(first.atlas)
	if image == null:
		return rimmed
	image = image.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	for key: StringName in eyed:
		var corner := Vector2i((rimmed[key] as AtlasTexture).region.position)
		for eye: Vector2i in _sheet.eyes(key):
			image.set_pixelv(corner + eye, _fill)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	# Named for its sheet, as the rimmed copy is: SpriteBounds measures a part by its sheet's path.
	texture.set_path_cache(first.atlas.resource_path)
	var found: Dictionary[StringName, Texture2D] = {}
	for key: StringName in rimmed:
		var region := AtlasTexture.new()
		region.atlas = texture
		region.region = (rimmed[key] as AtlasTexture).region
		found[key] = region
	return found


## The area whose list holds monster [param id], or [constant HOME].
static func home_of(id: StringName) -> StringName:
	if _homes.has(id):
		return _homes[id]
	var found: StringName = HOME
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		if area != null and (area.monsters.has(id) or area.guardian == id):
			found = area_id
			break
	_homes[id] = found
	return found
