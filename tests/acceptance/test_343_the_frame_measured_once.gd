extends "res://tests/support/main_fixture.gd"
## Spec 343: a frame laid out again asks for the ticker's kept width, and what the frame knows of
## the area the events are in follows one lookup.

## A line as long as the ticker gets.
const LONG_LINE: String = "The Knight reached level 6 and learned the Shield Wall now"
## How often the frame is laid out under one line.
const LAYOUTS: int = 200
## A width no measuring of the line gives: seen on the plate, it was read, not measured.
const PLANTED: float = 123.0
## The plate's width beyond its line's ink.
const AROUND: float = Ticker.PAD.x * 2.0 + 1.0


## The frame's kept widths are shared by every test in the process: none planted here stays.
func after_each() -> void:
	FrameInk._plain.erase(LONG_LINE)
	super()


func test_r1_the_tickers_line_is_measured_once() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	# The list starts over once full: begun empty, it keeps the planted width whatever ran before.
	FrameInk._plain.clear()
	hud.journal.announce(LONG_LINE)
	hud.advance(0.0)
	assert_true(hud.ticker.visible, "the line shows")
	assert_eq(hud.ticker.label.text, LONG_LINE, "that line")
	assert_true(FrameInk._plain.has(LONG_LINE), "its width is asked of FrameInk, which keeps it")
	FrameInk._plain[LONG_LINE] = PLANTED
	var before: int = hud.layouts
	var measured: int = 0
	for i: int in LAYOUTS:
		hud._lay_out_frame()
		if hud.ticker.size.x != PLANTED + AROUND:
			measured += 1
	assert_eq(hud.layouts, before + LAYOUTS, "the frame was laid out each time")
	assert_eq(measured, 0, "no layout measured the line again")
	main.free()


func test_r2_the_frame_follows_the_area_at_an_index() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	var tally := SidePathTally.new()
	var ids: Array[StringName] = Content.area_ids()
	var known: StringName = ids[0]
	for index: int in [1, -1, ids.size(), 0, ids.size() - 1, ids.size() + 5]:
		if index >= 0 and index < ids.size():
			known = ids[index]
		var event := SimEvent.new(SimEvent.Kind.AREA_CHANGED, main.simulation.tick, -1, -1, index)
		hud.defeat_note._on_sim_event(event)
		main.ui.milestones._on_sim_event(event)
		tally.observe(event)
		assert_eq(hud.defeat_note._area_now, known, "%d: the defeat note's area" % index)
		assert_eq(main.ui.milestones._area, known, "%d: the milestones' area" % index)
		assert_eq(tally.area, known, "%d: the side paths' area" % index)
	main.free()


func test_r4_the_ticker_is_as_wide_as_its_line() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	for line: String in [LONG_LINE, "Gate open", LONG_LINE]:
		hud.journal.announce(line)
		hud.advance(0.0)
		var ink: float = UiText.width(line) - UiText.SPACING
		assert_eq(hud.ticker.size, Vector2(ink + AROUND, Ticker.HEIGHT), "round '%s'" % line)
	main.free()
