class_name ShopShelf
extends HBoxContainer
## The rows of one of the upgrades' shelves in the Camp window ([ShopWindow]): two columns, each
## [constant ShopRow.WIDTH] UI pixels wide with [constant COLUMN_GAP] between, read down the left
## one first, an [code]edge[/code] hairline between two rows. The rows still for sale come first,
## in shop order, then the mastered ones in theirs, each short ([method ShopRow.is_short]). The
## list is broken between the columns where the taller of them is shortest, the left the longer of
## two ways as good. No row moves while its tab shows: one mastered there
## stays whole in its place until the tab is next shown ([method stand]).

const COLUMN_GAP: int = 12

## The rows in shop order: a row's place here is what its number key buys, wherever it stands.
var rows: Array[ShopRow] = []

var _columns: Array[VBoxContainer] = []


func _init(shelf_name: String) -> void:
	name = shelf_name
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", COLUMN_GAP)
	for side: String in ["Left", "Right"]:
		var column := VBoxContainer.new()
		column.name = side
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size.x = ShopRow.WIDTH
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		column.add_theme_constant_override(&"separation", 0)
		add_child(column)
		_columns.append(column)


## Brings every row up to date ([method ShopRow.refresh]), each where it stands.
func refresh(upgrades: Upgrades, party: Party, delta: float) -> void:
	for row: ShopRow in rows:
		row.refresh(upgrades, party, delta)


## Brings every row up to date and has the mastered ones step aside, short, after those for sale.
## Called as the tab is shown, and never while it shows: a row that slid under a pointer still
## clicking would be bought.
func stand(upgrades: Upgrades, party: Party) -> void:
	refresh(upgrades, party, 0.0)  # first: a rank still written holds a short row's name wide
	var moved: bool = _columns[0].get_child_count() == 0
	for row: ShopRow in rows:
		moved = row.stand_short(upgrades.cost(row.id) < 0) or moved
	if moved:
		_lay_out()


## True when no row is left to buy, now or later.
func is_finished(upgrades: Upgrades) -> bool:
	for row: ShopRow in rows:
		if upgrades.cost(row.id) >= 0:
			return false
	return true


## True while every row waits for its guardian.
func is_shut(upgrades: Upgrades) -> bool:
	for row: ShopRow in rows:
		if upgrades.is_open(row.id):
			return false
	return true


func _lay_out() -> void:
	var order: Array[ShopRow] = []
	for short: bool in [false, true]:
		for row: ShopRow in rows:
			if row.is_short() == short:
				order.append(row)
	for column: VBoxContainer in _columns:
		for child: Node in column.get_children():
			column.remove_child(child)
			if not child is ShopRow:
				child.queue_free()
	var left: int = _left_of(order)
	for i: int in order.size():
		var column: VBoxContainer = _columns[0 if i < left else 1]
		if column.get_child_count() > 0:
			column.add_child(ShopWindow.rule())
		column.add_child(order[i])


## How many of [param order] stand in the left column.
static func _left_of(order: Array[ShopRow]) -> int:
	var right_tall: float = 0.0
	for row: ShopRow in order:
		right_tall += row.custom_minimum_size.y
	var left_tall: float = 0.0
	var best: int = 0
	var best_tall: float = right_tall
	for i: int in order.size():
		left_tall += order[i].custom_minimum_size.y
		right_tall -= order[i].custom_minimum_size.y
		var tall: float = maxf(left_tall, right_tall)
		if tall <= best_tall:
			best_tall = tall
			best = i + 1
	return best
