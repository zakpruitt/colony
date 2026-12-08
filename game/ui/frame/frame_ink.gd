class_name FrameInk
extends RefCounted
## How wide the frame's words ink, kept: a piece lays itself out whenever a word of it changes
## (a count on every kill), and measuring a line is a call a character. The frame shows the same
## few lines again and again, so each is measured once.

## Lines kept per weight before the list starts over: counts run on without end.
const MOST: int = 256

static var _plain: Dictionary[String, float] = {}
static var _bold: Dictionary[String, float] = {}


## How wide [param words] ink in the UI font ([param bold] or not), in UI pixels: their width
## without the spacing after the last glyph.
static func of(words: String, bold: bool = false) -> float:
	var kept: Dictionary[String, float] = _bold if bold else _plain
	if kept.has(words):
		return kept[words]
	if kept.size() >= MOST:
		kept.clear()
	var ink: float = maxf(UiText.width(words, bold) - UiText.SPACING, 0.0)
	kept[words] = ink
	return ink
