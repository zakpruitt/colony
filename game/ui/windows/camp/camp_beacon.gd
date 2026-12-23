class_name CampBeacon
extends CampGreatWork
## The Beacon in [CampScene]. At its last stage the beam ([member beam], [code]beam_0[/code] to
## [code]beam_3[/code], [constant BEAM_RATE] frames a second) turns about the lamp behind the
## tower, carrying the lamp's glow, which swells and eases with it. The scene stands this before
## its tents, fire and figures, so the beam is over the sky and under them.

const SHEET: StringName = &"res://assets/sprites/props/camp_beacon.png"
const BEACON: StringName = &"beacon"
## Its lamp, in sprite pixels from its spot.
const LAMP: Vector2 = Vector2(0, -34)
## The stage its doorway is lit from.
const DOOR_FROM: int = 2
## The beam's frames a second.
const BEAM_RATE: float = 1.25
const BEAMS: Array[StringName] = [&"beam_0", &"beam_1", &"beam_2", &"beam_3"]

## The beam turning over the tower (shown at the last stage only).
var beam: Sprite2D

var _beams: Array[Texture2D] = []
var _beam_frame: int = 0


func _init() -> void:
	super(BEACON)
	name = "CampBeacon"


func _make_under() -> void:
	for part: StringName in BEAMS:
		_beams.append(_sheet.part(part))
	beam = _sprite(BEAMS[0], "Beam")
	beam.visible = false


## Its light at [param stage]: its doorway while it is built, then its lamp.
static func lamp_at(stage: int) -> CampLight.Light:
	if stage >= Content.great_work(BEACON).stages():
		return CampLight.Light.new(BEACON, LAMP, UiColours.GOLD, 58.0, 0.3, false)
	if stage >= DOOR_FROM:
		return CampLight.Light.new(BEACON, Vector2(0, -8), UiColours.GOLD, 24.0, 0.22, true)
	return null


## Where the beam points: 1 to the right, -1 to the left, 0 straight on or while there is none.
func beam_turn() -> float:
	if beam == null or not beam.visible:
		return 0.0
	return -cos(TAU * (_time * BEAM_RATE - 0.5) / _beams.size())


func _staged() -> void:
	beam.visible = _stage >= _def.stages()


func _live() -> void:
	if not beam.visible:
		return
	var frame: int = floori(_time * BEAM_RATE) % _beams.size()
	if frame != _beam_frame:
		_beam_frame = frame
		beam.texture = _beams[frame]
