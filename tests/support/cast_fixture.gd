class_name CastFixture
extends RosterFixture
## A test of the Camp with as many at it as the whole cast leaves there: nine about its scene, the
## camp round them at any rank, looked along to any of them, and the room each of them and each
## thing of the camp takes.
##
## Who waits is whoever the data has beside a new game's four, the first listed first, each in the
## figure there is of it.

## Everyone the whole cast has at camp at once, and the seat of the last of them.
const NINE: int = 9
const NINTH: int = NINE - 1


func before_each() -> void:
	super()
	_frame_parts = [&"hud", &"moment"]


## As many as the whole cast has at camp of those no new game starts with, the first listed.
static func _nine() -> Array[StringName]:
	return _others().slice(0, NINE)


static func _bench_ids(sim: Simulation) -> Array[int]:
	var ids: Array[int] = []
	for hero: Hero in sim.party.bench:
		ids.append(hero.id)
	return ids


## The main scene with nine at camp, the Camp open and drawn.
func _nine_at_camp(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	_bench_classes(sim, _nine())
	await _opened_camp(main)
	return main


## [method _nine_at_camp] with everything the camp can hold in it at its last rank: the upgrades,
## both workshops, both great works, the trader, the board, the trophies and three pets.
func _full_camp(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = await _nine_at_camp(room)
	var sim: Simulation = main.simulation
	open_board(sim)
	sim.pets.restore(Content.pet_ids(), &"")
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	var offers: Array[StringName] = Content.trade_ids().slice(0, Trader.PLACES)
	var taken: Array[bool] = [false, false, false]
	sim.trader.restore(true, BATCH_LONG, offers, taken)
	await _ranked(main, 3, 99)
	return main


## [param main]'s camp with each upgrade in its look [param look] of three (0: none of it), and
## each workshop and great work at [param level] or its last.
func _ranked(main: Main, look: int, level: int) -> void:
	var sim: Simulation = main.simulation
	for id: StringName in Content.upgrade_ids():
		var top: int = Content.upgrade(id).max_rank
		var ranks: Array[int] = [0, 1, ceili(top / 2.0), top]
		sim.upgrades.set_rank(id, ranks[look])
	for id: StringName in Content.workshop_ids():
		var built: int = mini(level, Content.workshop(id).levels())
		sim.works.restore_workshop(id, built, mini(built, 1), BATCH_LONG, 400)
	for id: StringName in Content.great_work_ids():
		sim.works.great.restore(id, mini(level, Content.great_work(id).stages()))
	for i: int in 2:
		_frame(main, 0)
		await _frames()


## Has the hero at [param seat] of [param main]'s camp back with a tale; returns its id.
func _back_with_a_tale(main: Main, seat: int) -> int:
	var id: int = main.simulation.party.bench[seat].id
	main.simulation.gathering.restore(
		id, &"claypits", &"short_trip", 0, 10, true, &"", 0, &"claypits_hounds"
	)
	return id


## [param main]'s camp looked along to [param seat].
func _look_at(main: Main, seat: int) -> void:
	main.hud.shop.campsite.pan_to(CampSpots.at(CampScene.SEAT_SPOTS[seat]))
	_eased(main)
	await _frames()


## Whether [param seat]'s feet are in the part of the camp [param scene] shows.
static func _in_view(scene: CampScene, seat: int) -> bool:
	return CampTales.in_view(scene, _seat_feet(scene, seat))


## The room the figures of all the game's classes take about their feet, facing right, in sprite
## pixels: as far as any part of a sheet reaches, what goes with its hero too. With [param above],
## only of what stands higher than that over the feet; nothing at all, if none does.
static func _widest(above: int = -1) -> Rect2:
	var room := Rect2()
	for class_id: StringName in Content.hero_class_ids():
		var sheet: PixelSheet = PixelSheet.load_sheet(String(HeroLooks.sheet_for(class_id, &"")))
		for part: String in sheet.part_names:
			var image: Image = sheet.part(StringName(part)).get_image()
			var rows: int = mini(sheet.pivot.y - above, image.get_height())
			if rows <= 0:
				continue
			var top: Image = image.get_region(Rect2i(0, 0, image.get_width(), rows))
			var ink: Rect2i = top.get_used_rect()
			if ink.has_area():
				ink.position -= sheet.pivot
				room = room.merge(Rect2(ink))
	return room


## Where the feet of a hero at [param seat] of [param scene] stand, in its UI pixels.
static func _seat_feet(scene: CampScene, seat: int) -> Vector2:
	return scene.place_of(CampScene.SEAT_SPOTS[seat])


## [param widest], a room as [method _widest] gives it, about the feet of a hero at [param seat] of
## [param scene], in the scene's UI pixels: turned round where the hero faces left.
static func _room_of(scene: CampScene, seat: int, widest: Rect2) -> Rect2:
	var from: Vector2 = widest.position
	if scene.figures[seat].seat.facing < 0:
		from.x = -widest.end.x
	return Rect2(_seat_feet(scene, seat) + from * CampScene.SCALE, widest.size * CampScene.SCALE)


## Every box of [param scene] a click does something on, but for the heroes' own and the arrows'.
func _pressable(scene: CampScene) -> Array[Control]:
	var controls: Array[Control] = []
	_controls(scene, controls)
	return controls.filter(
		func(box: Control) -> bool:
			return (
				box.mouse_filter == Control.MOUSE_FILTER_STOP
				and box.is_visible_in_tree()
				and box != scene
				and not scene.figure_boxes.has(box)
				and not box is UiButton
			)
	)


## [param box] in [param scene]'s own pixels.
static func _on_scene(box: Control, scene: CampScene) -> Rect2:
	var at: Rect2 = box.get_global_rect()
	at.position -= scene.get_global_rect().position
	return at


## What stands in the camp that a click does nothing on, by its node's name.
static func _props(scene: CampScene) -> Dictionary[String, Rect2]:
	var props: Dictionary[String, Rect2] = {}
	for prop: Sprite2D in scene.tents + scene.bedrolls + [scene.logs, scene.flame]:
		props[String(prop.name)] = _inked_rect(prop, scene)
	return props


## All that [param workshop]'s keeper covers through a stroke at its work, in the scene's pixels.
func _stroke_of(main: Main, workshop: CampWorkshop) -> Rect2:
	var to_scene: Transform2D = main.hud.shop.campsite.get_global_transform().affine_inverse()
	var covers := Rect2(workshop.keeper.position, Vector2.ZERO)
	var strokes: int = 0
	for i: int in roundi(CampWorkshop.WORK_EVERY / STEP):
		_frame(main, 0)
		strokes += 1 if workshop.keeper.is_attacking() else 0
		for node: Node in workshop.keeper.find_children("*", "Sprite2D", true, false):
			var part: Sprite2D = node
			var ink := Rect2(part.texture.get_image().get_used_rect())
			if part.is_visible_in_tree() and ink.has_area():
				ink.position += part.offset
				covers = covers.merge(to_scene * part.get_global_transform() * ink)
	assert_gt(strokes, 0, "setup: %s's keeper works" % workshop.name)
	return covers


## The longest words a place can have under it, in UI pixels: a class's name, or the most that one
## of [param sim]'s heroes can come back with.
static func _longest_words(sim: Simulation) -> float:
	var longest: float = 0.0
	for class_id: StringName in Content.hero_class_ids():
		longest = maxf(longest, UiText.width(Content.hero_class(class_id).display_name))
	for area: StringName in Content.area_ids():
		var most: int = 0
		for hero: Hero in sim.party.bench:
			set_level(hero, Hero.LEVEL_CAP)
			most = maxi(most, sim.gathering.haul_for(hero.id, LONG_TRIP, area))
		var id: int = sim.party.bench[0].id
		sim.gathering.restore(id, area, LONG_TRIP, 0, most, true, &"windfall", floori(most / 2.0))
		longest = maxf(longest, UiText.width(TripTale.haul_text(sim, id)))
	return longest


## What every clock on [param branch] stands at: a figure's own, its ribbon's, its sparks', and that
## of its blinks and of whoever goes along with it.
static func _clocks_of(branch: Node) -> Array[float]:
	var clocks: Array[float] = []
	var nodes: Array[Node] = branch.find_children("*", "", true, false)
	nodes.append(branch)
	for node: Node in nodes:
		if node is UiBar:
			continue  # every bar of the game has the one clock
		for clock: String in ["_time", "_clock", "clock"]:
			if clock in node:
				var stands_at: float = node.get(clock)
				clocks.append(stands_at)
	return clocks


## How many of [param branch]'s clocks, which stood at [param before], have moved on.
static func _moved_on(branch: Node, before: Array[float]) -> int:
	var after: Array[float] = _clocks_of(branch)
	var moved: int = 0
	for i: int in after.size():
		moved += 1 if after[i] != before[i] else 0
	return moved
