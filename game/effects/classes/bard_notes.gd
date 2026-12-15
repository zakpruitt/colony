class_name BardNotes
extends RefCounted
## The Bard's notes in the air: a pool of [constant MOST] made once, in packed lists written by
## index, so a note thrown makes nothing. A note is the sheet's glyph (a head, a stem one pixel
## wide and four tall, a flag; three pixels across, five down) in the class colour with its flag
## hot; it flies, falls a little, sways as it goes and blinks out in the last of its life. One
## past [constant MOST] ends the oldest.

const MOST: int = 64
## Pixels a second a note falls by, a second.
const FALL: float = 22.0
## How far a note sways each way, and how fast.
const SWAY: float = 2.0
const SWAY_SPEED: float = 5.0
## The share of its life after which a note blinks out.
const BLINK: float = 0.8

var _at := PackedVector2Array()
var _velocity := PackedVector2Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _phase := PackedFloat32Array()
## Each note's colours, its look's: null for the drawer's.
var _tones: Array[DeepglowTone] = []
var _count: int = 0


func _init() -> void:
	_at.resize(MOST)
	_velocity.resize(MOST)
	_age.resize(MOST)
	_life.resize(MOST)
	_phase.resize(MOST)
	_tones.resize(MOST)


## Throws a note from [param at] at [param velocity] (pixels a second) for [param life] game
## seconds, its sway begun at [param phase], in [param worn]'s colours (its look's), else the
## drawer's.
func throw(
	at: Vector2, velocity: Vector2, life: float, phase: float, worn: DeepglowTone = null
) -> void:
	if _count == MOST:
		_move_down()
	_at[_count] = at
	_velocity[_count] = velocity
	_age[_count] = 0.0
	_life[_count] = life
	_phase[_count] = phase
	_tones[_count] = worn
	_count += 1


## How many notes are in the air.
func count() -> int:
	return _count


## Where the [param index]th note in the air is now, without its sway.
func place(index: int) -> Vector2:
	return _at[index]


## Moves every note on by [param delta] game seconds.
func advance(delta: float) -> void:
	var kept: int = 0
	for i: int in _count:
		var age: float = _age[i] + delta
		if age >= _life[i]:
			continue
		var velocity: Vector2 = _velocity[i]
		velocity.y += FALL * delta
		_at[kept] = _at[i] + velocity * delta
		_velocity[kept] = velocity
		_age[kept] = age
		_life[kept] = _life[i]
		_phase[kept] = _phase[i]
		_tones[kept] = _tones[i]
		kept += 1
	_count = kept


## Ends every note.
func clear() -> void:
	_count = 0


## Draws every note with [param drawer]'s pixels.
func draw(drawer: BardDrawer) -> void:
	var own: DeepglowTone = drawer.tone()
	for i: int in _count:
		var age: float = _age[i]
		if age > _life[i] * BLINK and int(age * 16.0) % 2 == 1:
			continue
		var x: int = roundi(_at[i].x + sin(age * SWAY_SPEED + _phase[i]) * SWAY)
		var tone: DeepglowTone = _tones[i] if _tones[i] != null else own
		glyph(drawer, x, roundi(_at[i].y), tone.colour, tone.hot)


## One note's glyph with its head's lower left at ([param x], [param y]): the head and stem in
## [param colour], the flag in [param hot].
static func glyph(drawer: ClassDrawer, x: int, y: int, colour: Color, hot: Color) -> void:
	drawer.px_rect(Rect2i(x, y - 1, 2, 2), colour)
	drawer.px_rect(Rect2i(x + 1, y - 3, 1, 2), colour)
	drawer.px_rect(Rect2i(x + 1, y - 4, 2, 1), hot)
	drawer.px_rect(Rect2i(x + 2, y - 3, 1, 1), hot)


## Drops the oldest note.
func _move_down() -> void:
	for i: int in _count - 1:
		_at[i] = _at[i + 1]
		_velocity[i] = _velocity[i + 1]
		_age[i] = _age[i + 1]
		_life[i] = _life[i + 1]
		_phase[i] = _phase[i + 1]
		_tones[i] = _tones[i + 1]
	_count -= 1
