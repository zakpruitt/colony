class_name CampBeacon
extends CampGreatWork
## The Beacon in [CampScene]. At its last stage the beam ([member beam], [code]beam_0[/code] to
## [code]beam_3[/code], [constant BEAM_RATE] frames a second) turns about the lamp behind the
## tower, carrying the lamp's glow, which swells and eases with it. The scene stands this before
## its tents, fire and figures, so the beam is over the sky and under them.

const SHEET: StringName = &"res://assets/sprites/props/camp_beacon.png"
const BEACON: StringName = &"beacon"
## The beam's frames a second.
const BEAM_RATE: float = 2.0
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


func _staged() -> void:
	beam.visible = _stage >= _def.stages()


func _live() -> void:
	if not beam.visible:
		return
	var frame: int = floori(_time * BEAM_RATE) % _beams.size()
	if frame != _beam_frame:
		_beam_frame = frame
		beam.texture = _beams[frame]
