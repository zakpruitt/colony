extends "res://tests/acceptance/hero_windows_test_base.gd"
## What the acceptance tests of the talent tab (specs 064 and 109, now on the starters' four
## abilities) share: their constants and helpers, on top of hero_windows_test_base.gd's.

const SEED_TICKS: int = 5
## Ticks the simulation runs on before the world hears of it: what it reported is long past.
const STALE_TICKS: int = 400
## A level with every talent point of a class of four abilities earned and three paragon points.
const PARAGON_LEVEL: int = 27

## The fighters and battles of spec 050's tests, built by its kit.
const Kit = preload("res://tests/unit/ability_kit_test_base.gd")

var _kit: Kit


func before_each() -> void:
	super()
	_kit = Kit.new()


func after_each() -> void:
	if _kit != null:
		_kit.free()
		_kit = null
	super()


# --- Helpers -------------------------------------------------------------------


## The main scene for [param room], the world synced a few times so its next sync is an ordinary
## frame (the first one catches up).
func _game(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	for i: int in SEED_TICKS:
		_frame(main)
	return main


## Moves the mouse onto [param control], a control on the UI layer, and lets a tooltip rest.
func _point(main: Main, control: Control) -> void:
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	main.ui.tip.advance(UiTip.DELAY + 0.1)


func _point_away(main: Main) -> void:
	mouse_move(Vector2(-1000, -1000))
	main.ui.tip.advance(0.1)
	main.hud.advance(STEP)


## The banner [param main]'s moment shows next, once it has moved on a little.
func _banner(main: Main) -> String:
	main.ui.moment.advance(0.01)
	return main.ui.moment.shown_headline()


## Lets every banner showing or waiting go.
func _clear_banners(main: Main) -> void:
	for i: int in 8:
		main.ui.moment.advance(UiMoment.BANNER_SECONDS)


## Learns node [param id] on [param tab] as a player does: a click on it, then on Learn.
func _learn(main: Main, tab: HeroAbilitiesTab, id: StringName) -> void:
	_click(main, tab.node(id))
	_click(main, tab.points.choose_button)
	_frame(main)
	main.hud.advance(AbilityNode.BOUGHT_SECONDS)  # the points line rolls to its new number


## Checks the paragon medallions of [param tab] with three points waiting and none spent: each
## large, with its picture, its rank, its name and total under it, under the four columns, and
## the points waiting beside them.
func _check_medallions(tab: HeroAbilitiesTab) -> void:
	var columns: Rect2 = tab.columns()[0]
	var bottom: float = (tab.get_global_transform() * columns.end).y
	var names: Array[String] = []
	for cell: ParagonCell in tab.points.paragon_cells:
		var def: TrainingDef = Content.training(cell.id)
		assert_true(cell.is_visible_in_tree(), "%s: a medallion" % cell.id)
		var medal: UiIcon = cell.medallion
		assert_eq(medal.size, Vector2(36, 36), "%s: large" % cell.id)
		assert_eq(medal.picture_rect.texture, UiIcon.picture(cell.id), "%s: its picture" % cell.id)
		assert_eq(medal.count_label.text, "0", "%s: its rank as the count" % cell.id)
		assert_gte(medal.get_global_rect().position.y, bottom, "%s: under the tree" % cell.id)
		assert_eq(cell.name_label.text, def.display_name, "%s: its name" % cell.id)
		assert_gt(
			cell.name_label.get_global_rect().position.y,
			medal.get_global_rect().end.y - 0.5,
			"under"
		)
		assert_gt(
			cell.total_label.get_global_rect().position.y,
			cell.name_label.get_global_rect().position.y
		)
		names.append(cell.name_label.text)
		# Beside them, the points waiting.
		var label: Rect2 = tab.points.paragon_label.get_global_rect()
		assert_false(label.intersects(cell.get_global_rect()), "beside, not over")
		assert_lt(label.position.y, medal.get_global_rect().end.y, "on the same band")
	assert_eq(names, ["Power", "Toughness", "Quickness"] as Array[String])


## Steps until no fight is under way, at most [constant LIMIT_TICKS] ticks.
func _fight_over(main: Main) -> void:
	var ticks: int = 0
	while main.simulation.expedition.battle != null and ticks < LIMIT_TICKS:
		_frame(main)
		ticks += 1


## Turns the mouse wheel over [param shown]'s scrolled part until [param control] is wholly in view
## (as a player scrolls down to the medallions), at most twenty notches.
func _into_view(main: Main, shown: HeroWindow, control: Control) -> void:
	await _frames()  # the scroll learns how tall its content has grown
	for i: int in 20:
		var seen: Rect2 = shown.scroll.get_global_rect()
		if seen.encloses(control.get_global_rect()):
			return
		var at: Vector2 = main.ui.ui_to_world(seen.get_center())
		mouse_move(at)
		mouse_button(at, true, MOUSE_BUTTON_WHEEL_DOWN)
		mouse_button(at, false, MOUSE_BUTTON_WHEEL_DOWN)
		main.hud.advance(STEP)
		await _frames()


## Loses the party's next fight and clicks the defeat note's button reading [param text]; false
## when no fight came, the party did not fall, or the note has no such button.
func _answer_defeat(main: Main, text: String) -> bool:
	var battle: Battle = _into_fight(main)
	if battle == null:
		return false
	for fighter: Combatant in battle.heroes:
		fighter.health = 0
	var ticks: int = 0
	while main.simulation.expedition.state != Expedition.State.REVIVING and ticks < LIMIT_TICKS:
		_frame(main)
		ticks += 1
	var at: int = main.hud.defeat_note.suggestions().find(text)
	if at < 0:
		return false
	_click(main, main.hud.defeat_note.buttons[at])
	return true
