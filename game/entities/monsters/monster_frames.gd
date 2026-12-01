class_name MonsterFrames
extends RefCounted
## A sheet's drawn frames (docs/style-bible.md, "Monsters in Deepglow"): a part named
## `<part>_f<k>` is shown in place of `<part>` in frame k and hidden in every other; a part with no
## such twin shows in every frame. Frame 0 is the figure at rest, as every picture of it is drawn.

const MARK: String = "_f"


## The frame [param part_name] is drawn for, or -1 for a part that is no twin.
static func frame_of(part_name: String) -> int:
	var at: int = part_name.rfind(MARK)
	if at <= 0:
		return -1
	var digits: String = part_name.substr(at + MARK.length())
	if digits.is_empty() or not digits.lstrip("0123456789").is_empty():
		return -1
	return digits.to_int()


## True for a part drawn in one frame only.
static func is_twin(part_name: String) -> bool:
	return frame_of(part_name) >= 0


## The parts of [param part_names] shown in [param frame], in the order they are drawn.
static func shown(part_names: PackedStringArray, frame: int) -> PackedStringArray:
	var found: PackedStringArray = []
	for part_name: String in part_names:
		var own: int = frame_of(part_name)
		if own >= 0:
			if own == frame:
				found.append(part_name)
		elif not part_names.has("%s%s%d" % [part_name, MARK, frame]):
			found.append(part_name)
	return found


## How many frames [param part_names] hold: one more than the highest twin's, and at least one.
static func count(part_names: PackedStringArray) -> int:
	var most: int = 0
	for part_name: String in part_names:
		most = maxi(most, frame_of(part_name))
	return most + 1
