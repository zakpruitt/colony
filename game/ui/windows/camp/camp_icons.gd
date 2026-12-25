class_name CampIcons
extends RefCounted
## The Camp window's 16x16 pictures: one a tab, named for its page, and one a work, named for its
## id.

const PATH: String = "res://assets/sprites/ui/camp_icons.png"
## UI pixels across a picture, and as many down.
const SIZE: float = 16.0
## The tabs' pictures, in [enum ShopWindow.Page] order.
const TABS: Array[StringName] = [
	&"upgrades", &"buildings", &"heroes", &"pets", &"works", &"requests"
]

static var _sheet: PixelSheet


## The picture called [param id]; null for none.
static func picture(id: StringName) -> Texture2D:
	if _sheet == null:
		_sheet = PixelSheet.load_sheet(PATH)
	if _sheet == null or not _sheet.has_part(id):
		return null
	return _sheet.part(id)
