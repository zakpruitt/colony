extends HudFixture
## The target stage the HUD and its stage list show: the one asked for until the simulation
## applies it or lets it go, then the simulation's own.

const ASKED: int = 7


func _target_shown() -> String:
	return _hud.place_panel.target_label.text


func test_a_target_let_go_by_a_journey_is_no_longer_shown() -> void:
	_make_hud(Simulation.new(1))
	var own: String = _target_shown()
	_hud.ladder.click_depth(ASKED)
	_hud.advance(STEP)
	assert_ne(_target_shown(), own, "the target asked for shows at once")
	assert_eq(_hud.ladder.shown_target(), ASKED)
	_sim.expedition.travel.open[&"claypits"] = true
	_sim.set_destination(&"claypits", 1)
	_sim.step()
	_hud.advance(STEP)
	assert_eq(_sim.expedition.state, Expedition.State.JOURNEYING, "the party left for elsewhere")
	assert_eq(_hud.ladder.shown_target(), _sim.expedition.target_depth, "the list lets it go")
	assert_eq(_target_shown(), own, "and so does the panel")
