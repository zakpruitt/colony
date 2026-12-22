class_name ComingCard
extends HBoxContainer
## What a part of the Camp will do, shown in its tab while it cannot be used yet: its picture and
## beside it its name in bold and a sentence. What opens it is said by the tab, under the card.
## It is made once and never changes: its tab shows it and hides it.

const GAP: int = 12
const ZOOM: int = 2
## How wide the sentence runs before it wraps, in UI pixels.
const SAYS_WIDE: float = 300.0

var picture: WorkPicture
## Its name; empty where the tab says the name itself.
var title: Label
var says: Label


## [param looks] are drawn one over the other, the first at the back.
func _init(looks: Array[Texture2D], called: String, sentence: String) -> void:
	name = "Coming"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	picture = WorkPicture.new(looks[0], ZOOM)
	picture.over = looks.slice(1)
	picture.visible = true
	add_child(picture)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(words)
	title = WindowText.label("Title", called, UiColours.BONE, true)
	title.visible = not called.is_empty()
	words.add_child(title)
	says = WindowText.label("Says", sentence, UiColours.BONE)
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.custom_minimum_size.x = SAYS_WIDE
	words.add_child(says)


## The parts called [param parts] of the sheet at [param path], for the card's picture.
static func looks_of(path: StringName, parts: Array[StringName]) -> Array[Texture2D]:
	var sheet: PixelSheet = PixelSheet.load_sheet(String(path))
	var looks: Array[Texture2D] = []
	for part: StringName in parts:
		looks.append(sheet.part(part))
	return looks
