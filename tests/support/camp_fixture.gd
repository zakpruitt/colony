class_name CampFixture
extends MainFixture
## A test of a workshop standing in the Camp window's scene ([CampWorkshop]): the main scene with
## the workshop in the state the test gives it, as a save would, the Camp open and played by hand
## a frame at a time.

## Ticks a batch has left that no test plays through.
const BATCH_LONG: int = 1_000_000
## Frames over which an ease of the camp's pan has surely arrived, at 60 a second.
const PAN_FRAMES: int = 14
## The only classes in the game for a test that says who stands beside whom, or how many are still
## to be found ([method keep_classes]), so a hero more in the game changes neither.
const SEVEN: Array[StringName] = [
	&"knight", &"rogue", &"bard", &"cleric", &"mage", &"tinker", &"witch_doctor"
]


## The main scene in [param room], the area that opens [param workshop_id] open, the workshop at
## [param level] holding [param held] batches (the one in hand with [param left] ticks to go)
## and having made [param made], the Camp open, looked along to the workshop as near as it can be,
## and drawn.
func _workshop_camp(
	room: Vector2i,
	workshop_id: StringName,
	level: int,
	held: int = 0,
	made: int = 0,
	left: int = BATCH_LONG
) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(workshop_id).opened_by] = true
	if level > 0:
		sim.works.restore_workshop(workshop_id, level, held, left, made)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	main.hud.shop.campsite.pan_to(CampSpots.at(workshop_id))
	_eased(main)
	_frame(main, 0)
	await _frames()
	return main


## Frames of [param main] enough for the camp to stand still again.
func _eased(main: Main) -> void:
	for i: int in PAN_FRAMES:
		_frame(main, 0)


## Puts a hero of each class of [param class_ids] on [param sim]'s bench at level 20; returns their
## ids, in bench order.
static func _bench_classes(sim: Simulation, class_ids: Array[StringName]) -> Array[int]:
	var ids: Array[int] = []
	for class_id: StringName in class_ids:
		ids.append(bench_hero(sim, Content.hero_class(class_id), 20).id)
	return ids


## Opens [param main]'s Camp on [param page], laid out and read.
func _camp_on(main: Main, page: ShopWindow.Page) -> ShopWindow:
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(page)
	for i: int in 3:
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()
	return shop


## The Heroes tab in [param room] with [param benched] at Camp and [param waiting] to join.
func _heroes_on(
	room: Vector2i, benched: Array[StringName], waiting: Array[StringName] = []
) -> Main:
	var main: Main = _main(room)
	_bench_classes(main.simulation, benched)
	main.simulation.party.artifacts.append_array(benched + waiting)
	await _camp_on(main, ShopWindow.Page.HEROES)
	return main


## [param main]'s Camp opened, laid out and drawn.
func _opened_camp(main: Main) -> CampScene:
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main.hud.shop.campsite


## The sheet [param workshop_id] stands as in the camp.
static func _workshop_sheet(workshop_id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet(String(CampWorkshop.row_of(workshop_id).sheet))


## How much larger than at rest [param workshop] is: 1 at rest.
static func _workshop_swell(workshop: CampWorkshop) -> float:
	return (workshop.body.get_parent() as Node2D).scale.x / CampScene.SCALE


## Where the opaque pixels of [param sprite] cover, in [param scene]'s own pixels.
static func _inked_rect(sprite: Sprite2D, scene: CampScene) -> Rect2:
	var used: Rect2i = sprite.texture.get_image().get_used_rect()
	var to_scene: Transform2D = scene.get_global_transform().affine_inverse()
	to_scene *= sprite.get_global_transform()
	var corner: Vector2 = to_scene * (sprite.offset + Vector2(used.position))
	var far: Vector2 = to_scene * (sprite.offset + Vector2(used.end))
	return Rect2(corner, far - corner).abs()


## The seconds, from now, at which [param keeper] begins an attack over [param seconds] of
## frames of [param main].
func _attack_starts(main: Main, keeper: CharacterSprite, seconds: float) -> Array[float]:
	var starts: Array[float] = []
	var was: bool = keeper.is_attacking()
	for i: int in roundi(seconds / STEP):
		_frame(main, 0)
		var now: bool = keeper.is_attacking()
		if now and not was:
			starts.append((i + 1) * STEP)
		was = now
	return starts


## The title and words of the Camp window's tip over [param box], pointed at.
func _camp_tip(main: Main, box: Control) -> PackedStringArray:
	var tip: UiTip = main.hud.shop.tip
	tip.point_at(box.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + 0.05)
	var said := PackedStringArray([tip.shown_title(), tip.shown_text()])
	tip.point_at(UiTip.NOWHERE)
	tip.advance(0.0)
	return said


## The away report's rows of a replay of [param seconds] of [param sim], run to its end.
static func _away_rows(sim: Simulation, seconds: float) -> Array[AwayStory.Row]:
	var replay := AwayReplay.new(sim, seconds)
	while not replay.run(1_000_000_000):
		pass
	return AwayStory.rows(replay.report, sim.party)


## Each of [param rows] as one line of text.
static func _texts_of(rows: Array[AwayStory.Row]) -> Array[String]:
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	return texts


## A camp with both workshops built, [param firebrick] and [param tonics] in store.
func _both_built(firebrick: int, tonics: int, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in [&"kiln", &"apothecary"]:
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.restore_material(&"firebrick", firebrick)
	sim.works.restore_material(&"tonic", tonics)
	return main


## Two still frames of [param main], laid out and drawn.
func _play_still(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


## The tiles of [param strip] that are lit.
static func _lit_tiles(strip: CampStrip) -> Array[StringName]:
	var ids: Array[StringName] = []
	for tile: CampTile in strip.tiles:
		if tile.lit:
			ids.append(tile.id)
	return ids


## Every label of [param card] that shows is whole inside it, and it is whole inside [param room].
func _whole(card: Control, room: Rect2, what: String) -> void:
	var at: Rect2 = card.get_global_rect()
	assert_true(card.is_visible_in_tree(), "%s shows" % what)
	assert_true(room.grow(0.5).encloses(at), "%s: %s in %s" % [what, at, room])
	for part: Node in card.find_children("*", "Label", true, false):
		var label := part as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			var words: Rect2 = label.get_global_rect()
			assert_true(at.grow(0.5).encloses(words), "%s: '%s'" % [what, label.text])
