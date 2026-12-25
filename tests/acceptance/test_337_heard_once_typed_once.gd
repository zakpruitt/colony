extends "res://tests/acceptance/talent_tree_test_base.gd"
## Spec 337, heard once, typed once: a paragon point's flash is started by the hero windows alone,
## and the share of health the Orders panel names is the simulation's own.

const PACES: Array[Expedition.Pace] = [
	Expedition.Pace.CAUTIOUS, Expedition.Pace.STEADY, Expedition.Pace.BOLD
]
## Today's words for each pace, a %d for the percentage: on its card, over the row, in its tooltip.
const CARDS: String = "Rests below %d%% health"
const OVER_ROW: Array[String] = [
	"Cautious: the party rests when any hero drops below %d%% health.",
	"Steady: the party rests when any hero drops below %d%% health.",
	"Bold: the party rests only when a hero drops below %d%% health.",
]
const TOOLTIPS: Array[String] = [
	"Safest: the party rests when any hero drops below %d%% health.",
	"The usual: the party rests when any hero drops below %d%% health.",
	"Fastest but riskier: the party rests only when a hero drops below %d%% health.",
]


## A paragon cell that counts the flashes started on it.
class CountingCell:
	extends ParagonCell
	var started: int = 0

	func start_flash() -> void:
		started += 1
		super()


# --- Helpers -------------------------------------------------------------------


## [param shown]'s first paragon cell (Power), replaced by one that counts its flashes.
func _counting(shown: HeroWindow) -> CountingCell:
	var old: ParagonCell = shown.points.paragon_cells[0]
	var made := CountingCell.new(old.id, 0)
	made.position = old.position
	old.add_sibling(made)
	shown.points.paragon_cells[0] = made
	old.free()
	return made


# --- R1 ------------------------------------------------------------------------


func test_r1_a_point_is_heard_once() -> void:
	var main: Main = _game()
	var knight: Hero = _hero(main, &"knight")
	raise(knight, AbilityTree.last_paying_level() + 9)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	var power: CountingCell = _counting(shown)
	main.hud.advance(STEP)
	assert_true(power.is_visible_in_tree(), "setup: the medallion shows")

	# In play: one flash, and the medallion bursts with it.
	var bursts: int = main.ui.moment.bursts_seen()
	shown.points.spend_paragon(0)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 1, "the point went in")
	assert_eq(power.started, 1, "one flash")
	assert_gt(power.flash(), 0.0, "under way")
	assert_eq(_colour(power.total_label), UiColours.colour(&"gold"), "its total gold")
	assert_eq(main.ui.moment.bursts_seen(), bursts + 1, "and one burst")
	main.hud.advance(ParagonCell.FLASH_SECONDS)
	assert_eq(power.flash(), 0.0, "for an instant")

	# A point into another stat is not this cell's.
	shown.points.spend_paragon(1)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 1, "another stat's point")
	assert_eq(power.started, 1, "flashes its own cell")

	# On another tab the point still flashes its cell, with no burst.
	bursts = main.ui.moment.bursts_seen()
	main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	shown.pages.choose(HeroWindow.Page.HERO)
	_frame(main)
	assert_eq(power.started, 2, "one flash under the Hero tab")
	assert_eq(main.ui.moment.bursts_seen(), bursts, "no burst there")

	# Long ago, or heard as the world catches up: none.
	shown.pages.choose(HeroWindow.Page.TALENTS)
	main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	_frame(main, STALE_TICKS)
	assert_eq(power.started, 2, "none for a point spent long ago")
	for i: int in STALE_TICKS:
		main.simulation.step()
	main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 4, "both went in")
	assert_eq(power.started, 2, "nor while catching up")


func test_r1_the_frame_does_not_listen_for_it() -> void:
	var main: Main = _game()
	var frame_hears: Array[SimEvent.Kind] = main.world.listeners.kinds_of(main.hud._on_sim_event)
	assert_has(frame_hears, SimEvent.Kind.HIT, "the frame listens")
	assert_does_not_have(frame_hears, SimEvent.Kind.PARAGON_SPENT, "but not for a paragon point")
	assert_has(
		main.world.listeners.kinds_of(main.hud.hero_windows._on_sim_event),
		SimEvent.Kind.PARAGON_SPENT,
		"the hero windows do"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_share_of_health_is_the_rules() -> void:
	var main: Main = _game()
	main.ui.windows.open_window(UiRoot.ORDERS)
	var orders: OrdersPanel = main.ui.windows.window(UiRoot.ORDERS).content as OrdersPanel
	for pace: Expedition.Pace in PACES:
		var percent: int = roundi(PartyOrders.rest_below(pace) * 100.0)
		var card: OrdersPanel.OrderCard = orders.choice_buttons[PartyOrders.PACE][pace]
		var what: String = card.text
		assert_eq(card.does, CARDS % percent, "%s: on its card" % what)
		assert_eq(main.ui.tip.text_for(card), TOOLTIPS[pace] % percent, "%s: its tooltip" % what)
		card.mouse_entered.emit()
		assert_eq(
			orders.line_labels[PartyOrders.PACE].text,
			OVER_ROW[pace] % percent,
			"%s: over the row" % what
		)
		card.mouse_exited.emit()
		assert_eq(
			orders.line_labels[PartyOrders.PACE].text,
			OrdersPanel.ASKS[PartyOrders.PACE],
			"%s: and back" % what
		)
