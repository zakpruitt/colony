class_name CharmCell
extends Control
## One charm's cell in the Hero page's collection ([HeroCharms]): its picture in a slot
## ([UiIcon], [constant SLOT] square) and its rank as pips ([CharmPips]) under it. One found
## shows its picture; the one the page's hero wears is lit (framed and washed in
## [constant LIT]); one another hero wears carries that hero's class's colour ([ClassTint]); one
## worn by nobody has the slot's plain frame. One not found is a plain silhouette
## ([method UiIcon.silhouette]) with no pips.
## [method show_charm] changes what it shows; it builds nothing.

## The colour of the cell of the charm the page's hero wears.
const LIT: StringName = UiColours.BONE
## The slot, in UI pixels, and the pixels between it and the pips under it.
const SLOT: Vector2 = Vector2(24, 24)
const PIPS_GAP: float = 2.0

## The charm the cell is.
var charm_id: StringName
## Its picture, or its silhouette; a click on it is the page's to answer.
var icon: UiIcon
var pips: CharmPips
## True while the page's hero wears it.
var lit: bool = false

## What the cell shows: the rank (0: not found) and the colour of its frame (&"": plain).
var _rank: int = -1
var _tint: StringName = &""


func _init(id: StringName) -> void:
	charm_id = id
	name = "Charm_%s" % id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon = UiIcon.new(id, false)
	icon.size = SLOT
	icon.custom_minimum_size = SLOT
	icon.pivot_offset = SLOT / 2.0
	icon.picture_rect.position = ((SLOT - UiIcon.PICTURE_SIZE) / 2.0).floor()
	add_child(icon)
	pips = CharmPips.new()
	pips.position = Vector2(floorf((icon.size.x - pips.size.x) / 2.0), icon.size.y + PIPS_GAP)
	add_child(pips)
	size = Vector2(maxf(icon.size.x, pips.size.x), pips.position.y + pips.size.y)
	custom_minimum_size = size
	show_charm(0, &"", false)


## Shows the charm at [param rank] (0: not found), framed in [param tint] (&"" for none), and
## [param worn_here] (lit) or not.
func show_charm(rank: int, tint: StringName, worn_here: bool) -> void:
	var framed: StringName = LIT if worn_here else tint
	if rank == _rank and framed == _tint and worn_here == lit:
		return
	var found: bool = rank > 0
	if found != (_rank > 0) or _rank < 0:
		icon.picture_rect.texture = (
			UiIcon.picture(charm_id) if found else UiIcon.silhouette(charm_id)
		)
		icon.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND if found else Control.CURSOR_ARROW
		)
	_rank = rank
	_tint = framed
	lit = worn_here
	icon.tint = framed if found else &""
	pips.visible = found
	pips.show_rank(rank)
