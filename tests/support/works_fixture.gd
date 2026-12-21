class_name WorksFixture
extends MainFixture
## A test of the Camp window's Works tab ([WorksTab]): the main scene played on far enough that an
## event can be too old to animate, the works given the state the test needs as a save would give
## it, and the Camp opened on the tab and played a frame at a time.

const GLOWCAPS: StringName = &"glowcaps"
const OLD_BONES: StringName = &"old_bones"
const CLAY: StringName = &"clay"
const EMBERS: StringName = &"embers"


## A main scene in [param room], played on far enough that an event can be too old to animate,
## caught up, the party holding no gold and none of the four resources the workshops take; the
## areas in [param open] opened.
func _works_game(room: Vector2i, open: Array[StringName]) -> Main:
	var main: Main = _main(room)
	for i: int in World.ANIMATE_TICKS * 3:
		main.simulation.step()
	_frame(main, 1)
	_frame(main, 1)
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	for id: StringName in [GLOWCAPS, OLD_BONES, CLAY, EMBERS]:
		sim.party.set_resource(id, 0)
	for area: StringName in open:
		sim.expedition.travel.open[area] = true
	return main


## The Camp of [param main] open on its Works tab, laid out.
func _open_tab(main: Main) -> WorksTab:
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main.hud.shop.works


## The texts of [param tab]'s row, as its buttons stand.
static func _row_texts(tab: WorksTab) -> Array[String]:
	var texts: Array[String] = []
	for button: UiButton in tab.work_buttons:
		if button.is_visible_in_tree():
			texts.append(button.text)
	return texts


## The button of [param work] in [param tab]'s row; null when it is not offered.
static func _button_of(tab: WorksTab, work: StringName) -> UiButton:
	var at: int = tab.works_offered().find(work)
	return tab.work_buttons[at] if at >= 0 else null


## The words of each of [param rows], in order.
static func _away_texts(rows: Array[AwayStory.Row]) -> Array[String]:
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	return texts
