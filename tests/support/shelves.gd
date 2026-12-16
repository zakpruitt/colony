class_name Shelves
extends RefCounted
## The upgrades' shelves, for a test of the Camp's five or of a buy: the Upgrades tab's ids and
## rows, the Colony's left out, any upgrade's row, and a rank bought through the camp.


## Every upgrade of the Camp's shelf, in shop order.
static func camp_ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Content.upgrade_ids():
		if Content.upgrade(id).shelf == UpgradeDef.Shelf.CAMP:
			found.append(id)
	return found


## The rows of [param shop] that show on its Upgrades tab, the Camp's shelf, in shop order.
static func camp_rows(shop: ShopWindow) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for row: ShopRow in shop.rows:
		if Content.upgrade(row.id).shelf == UpgradeDef.Shelf.CAMP:
			found.append(row)
	return found


## Asks [param sim]'s camp to buy [param id] and steps once: true when its rank rose.
static func bought(sim: Simulation, id: StringName) -> bool:
	var before: int = sim.upgrades.rank(id)
	sim.camp.buy_upgrade(id)
	sim.step()
	sim.drain_events()
	return sim.upgrades.rank(id) == before + 1


## The row of [param shop] that shows upgrade [param id], on either shelf; null for none.
static func row_of(shop: ShopWindow, id: StringName) -> ShopRow:
	for each: ShopRow in shop.rows:
		if each.id == id:
			return each
	return null
