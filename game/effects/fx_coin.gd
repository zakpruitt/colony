class_name FxCoin
extends FxNode
## One coin of a gold gain: it spills out of a fallen monster in an arc, bounces on
## the chamber floor, rests a moment, then flies to the gold target. It spills and rests behind
## the figures, so a heap of coins hides no fighter, and flies in front of them. [CombatEffects]
## creates it and hears it arrive; the [FxPool] advances it.

## It has reached its target, carrying [param amount] gold.
signal arrived(amount: int)

enum Phase { SPILL, REST, FLY }

const SHEET_PATH: String = "res://assets/sprites/fx/coin.png"
## The spin, one frame at a time, and seconds per frame.
const SPIN: Array[StringName] = [&"face", &"turn", &"edge", &"turn"]
const SPIN_FRAME: float = 0.08
## Pixels per second per second downward while spilling.
const GRAVITY: float = 520.0
## What a bounce keeps of the fall, and of the speed across.
const BOUNCE: float = 0.45
const GRIP: float = 0.6
## A bounce slower than this many pixels per second settles the coin on the floor.
const SETTLE_SPEED: float = 70.0
## Flying to the target: starting speed, and how much faster each second, in pixels per second.
const FLY_SPEED: float = 60.0
const FLY_ACCELERATION: float = 1400.0
## Closer than this many pixels, it has arrived.
const ARRIVE: float = 6.0
## Seconds after which a coin arrives wherever it is, so none is ever lost.
const MAX_LIFE: float = 4.0
## Seconds a coin with a [member flash] shows it before it is gold.
const FLASH_SECONDS: float = 0.1

## The coin's shape in white, each spin frame cut from it: tinted, it draws in a flat colour.
static var _white: Texture2D
static var _white_parts: Dictionary[StringName, AtlasTexture] = {}

## Its share of the gain, in gold.
var share: int = 1
## Where it flies to now, in world pixels: () -> Vector2.
var target: Callable
var phase: Phase = Phase.SPILL
var velocity: Vector2 = Vector2.ZERO
## The floor it bounces on, in world pixels, and whether it has touched it.
var floor_y: float = 0.0
var landed: bool = false
## Seconds it rests on the floor before it flies.
var rest_time: float = 0.4
var age: float = 0.0
## The light it leaves a kill's burst in, flat over its whole shape for its first
## [constant FLASH_SECONDS]; transparent for a coin that is gold from the start.
var flash: Color = Color.TRANSPARENT

var _exact: Vector2
var _resting: float = 0.0
var _speed: float = FLY_SPEED
var _sheet: PixelSheet
## Seconds since it started; [member age] starts at a random spin.
var _lived: float = 0.0


func _init() -> void:
	_sheet = PixelSheet.load_sheet(SHEET_PATH)
	z_index = World.SPILT_Z
	z_as_relative = false


## Places the coin at [param at] before its first advance.
func start(at: Vector2) -> void:
	_exact = at
	position = at.round()
	queue_redraw()


## Whether it shows its [member flash] now, not its gold.
func flashing() -> bool:
	return flash.a > 0.0 and _lived < FLASH_SECONDS


## Moves it on by [param delta] seconds toward its [member target]. False once it has arrived.
func advance(delta: float) -> bool:
	if _arrived(delta):
		arrived.emit(share)
		return false
	return true


func _arrived(delta: float) -> bool:
	var goal: Vector2 = target.call() if target.is_valid() else _exact
	age += delta
	_lived += delta
	match phase:
		Phase.SPILL:
			velocity.y += GRAVITY * delta
			_exact += velocity * delta
			if _exact.y >= floor_y:
				_exact.y = floor_y
				landed = true
				if absf(velocity.y) < SETTLE_SPEED:
					phase = Phase.REST
					velocity = Vector2.ZERO
				else:
					velocity = Vector2(velocity.x * GRIP, -absf(velocity.y) * BOUNCE)
		Phase.REST:
			_resting += delta
			if _resting >= rest_time:
				phase = Phase.FLY
				z_index = 0
				z_as_relative = true
		Phase.FLY:
			_speed += FLY_ACCELERATION * delta
			var gap: Vector2 = goal - _exact
			var step: float = _speed * delta
			if gap.length() <= maxf(step, ARRIVE):
				_exact = goal
				position = goal.round()
				return true
			_exact += gap / gap.length() * step
	position = _exact.round()
	queue_redraw()
	return age >= MAX_LIFE


func _draw() -> void:
	if _sheet == null:
		return
	var frame: StringName = SPIN[int(age / SPIN_FRAME) % SPIN.size()]
	if phase == Phase.REST:
		frame = &"face"
	var pivot: Vector2i = _sheet.part_pivot(frame)
	if flashing():
		draw_texture(_white_part(_sheet, frame), -Vector2(pivot), flash)
		return
	draw_texture(_sheet.part(frame), -Vector2(pivot))


## Makes the coin's shape in white now, so the first kill's coins need not.
static func prepare() -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(SHEET_PATH)
	for frame: StringName in SPIN:
		_white_part(sheet, frame)


## Spin frame [param frame] of [param sheet], the coin's, in white, made once a process.
static func _white_part(sheet: PixelSheet, frame: StringName) -> AtlasTexture:
	if _white_parts.has(frame):
		return _white_parts[frame]
	var part: AtlasTexture = sheet.part(frame)
	if _white == null:
		var image: Image = part.atlas.get_image()
		if image == null or image.is_empty():
			return part
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, image.get_pixel(x, y).a))
		_white = ImageTexture.create_from_image(image)
	var white := AtlasTexture.new()
	white.atlas = _white
	white.region = part.region
	_white_parts[frame] = white
	return white
