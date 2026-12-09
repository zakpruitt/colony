extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/199-room-in-the-frame/spec.md, one per requirement (R4 is in
## tools/tests/, R5 in the pull request's perf tables, R6 is read): what a hero's frame shows and
## the stage list's scrolling and places are classes of their own, and nothing either shows
## changes.

const SEED: int = 7
## The two rooms each walk is played in.
const ROOMS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720)]
## The fingerprint of each walk in each room, as on `dev` before the change.
const FRAMES_ON_DEV: Dictionary[Vector2i, int] = {
	Vector2i(960, 540): 3823063061,
	Vector2i(1280, 720): 3608304321,
}
const LIST_ON_DEV: Dictionary[Vector2i, int] = {
	Vector2i(960, 540): 1154224543,
	Vector2i(1280, 720): 380076223,
}
## The hero walk: ticks a frame on the way to the first fight and the most frames it may take;
## the most frames of the fight; the fight's frames at which a hero is brought low and one falls.
const WALK_TICKS: int = 5
const WALK_FRAMES: int = 2000
const FIGHT_FRAMES: int = 900
const LOW_AT_FRAME: int = 6
const FALL_AT_FRAME: int = 12
## The places of the hero brought low and the hero who falls.
const LOW_PLACE: int = 1
const FALL_PLACE: int = 2
## The id a first recruit takes, and the Knight's, whose place it takes.
const RECRUIT: int = 5
const KNIGHT: int = 1
## Frames in which the camp sets up before the swap is asked, and frames after it.
const SETTLE_FRAMES: int = 40
const AFTER_SWAP: int = 30
## The stage list's walk: the party's stage past the list's length, the furthest it has been and
## the stage held; the stage a goal flashes.
const DEEP: int = 23
const DEEPEST: int = 26
const HELD: int = 21
const FLASHED: int = 3
## How many times R2 asks each question.
const ASKED: int = 1000

## The lines noted on the walk under way, and the states it has reached.
var _lines: PackedStringArray = []
var _reached: Dictionary[String, bool] = {}


func before_each() -> void:
	super()
	_lines = []
	_reached = {}
	CharacterSprite._created = 0
	to_blink_whole()


# --- R1 ------------------------------------------------------------------------


func test_r1_a_heros_frame_shows_what_it_did() -> void:
	for room: Vector2i in ROOMS:
		_lines = []
		_reached = {}
		_frames_walk(room)
		for state: String in ["hit", "low", "fallen", "levelling", "benched"]:
			assert_true(_reached.has(state), "%s: a frame shows a hero %s" % [room, state])
		var found: int = "\n".join(_lines).hash()
		assert_eq(found, FRAMES_ON_DEV[room], "%s: as on dev (%d lines)" % [room, _lines.size()])
		if found != FRAMES_ON_DEV[room]:
			gut.p("Fingerprint now, %s: %d" % [room, found])


func test_r1_the_stage_list_shows_what_it_did() -> void:
	for room: Vector2i in ROOMS:
		_lines = []
		_reached = {}
		await _list_walk(room)
		var states: Array[String] = [
			"stage 1",
			"deep",
			"scrolled",
			"following again",
			"flashing",
			"guardian",
			"target",
			"pointer on a rung",
			"pointer on a mark",
		]
		for state: String in states:
			assert_true(_reached.has(state), "%s: the walk reaches %s" % [room, state])
		var found: int = "\n".join(_lines).hash()
		assert_eq(found, LIST_ON_DEV[room], "%s: as on dev (%d lines)" % [room, _lines.size()])
		if found != LIST_ON_DEV[room]:
			gut.p("Fingerprint now, %s: %d" % [room, found])


# --- R2 ------------------------------------------------------------------------


func test_r2_what_is_shown_builds_no_node() -> void:
	_quiet_hud(Simulation.new(SEED), ROOMS[0])
	_hud.frames[0].hit()
	_hud.advance(STEP)
	_ask_frames()
	await _frames()
	var nodes: int = roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans: int = roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i: int in ASKED:
		_ask_frames()
	await _frames()
	assert_eq(roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), nodes, "no node")
	var left: int = roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert_eq(left, orphans, "none left out of the tree")


## Asks every question of what each hero frame shows once.
func _ask_frames() -> void:
	for frame: HeroFrameView in _hud.frames:
		var shown: HeroFrameShown = frame.shown
		shown.icon_part()
		shown.shown_health()
		shown.is_low()
		shown.health_color()
		shown.shown_xp()
		shown.flash()
		shown.is_dimmed()
		shown.level_pulse()
		shown.edge_colour()
		shown.fill_colour()
		shown.box_colour()
		shown.box_colour(true)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_scroll_steps_and_follows() -> void:
	var sim := Simulation.new(SEED)
	_quiet_hud(sim, ROOMS[0])
	var list: StageList = _ladder()
	var scroll: StageScroll = list.scroll
	_settle()
	assert_eq(scroll.first(), 1, "the party on stage 1: stage 1 at the top")
	scroll.by(-1)
	_settle()
	assert_eq(scroll.first(), 1, "it does not scroll above stage 1")
	_hunting_on(DEEP, HELD)
	sim.expedition.deepest_depth = DEEPEST
	_settle()
	assert_true(scroll.is_following(), "setup: following")
	assert_eq(scroll.first(), DEEP - StageList.ABOVE, "the party's row in view")
	scroll.by(2)
	_settle()
	assert_false(scroll.is_following(), "scrolled by hand: no longer following")
	assert_eq(scroll.first(), DEEP - StageList.ABOVE + 2, "two rows deeper")
	assert_true(scroll.points_up(), "the party above the view: the arrow points up")
	assert_true(list.layout.arrow_rect().has_area(), "and shows")
	scroll.by(-6)
	_settle()
	assert_false(scroll.points_up(), "the party below the view: the arrow points down")
	scroll.follow()
	_settle()
	assert_true(scroll.is_following(), "follow() follows again")
	assert_eq(scroll.first(), DEEP - StageList.ABOVE, "the party's row in view again")
	assert_false(list.layout.arrow_rect().has_area(), "no arrow while following")
	var end: int = DEEPEST + StageList.BELOW_DEEPEST - StageList.RUNGS + 1
	scroll.by(100)
	_settle()
	assert_eq(scroll.first(), end, "the list's end")
	scroll.by(1)
	_settle()
	assert_eq(scroll.first(), end, "it does not scroll past its end")


func test_r3_the_layout_finds_what_it_places() -> void:
	var sim := Simulation.new(SEED)
	_quiet_hud(sim, ROOMS[0])
	var list: StageList = _ladder()
	_hunting_on(DEEP, HELD)
	sim.expedition.deepest_depth = DEEPEST
	for scrolled: int in [0, 3, -9]:
		list.scroll.by(scrolled)
		_settle()
		var first: int = list.scroll.first()
		for depth: int in range(first, first + StageList.RUNGS):
			var middle: Vector2 = list.layout.rung_rect(depth).get_center()
			assert_eq(
				list.layout.depth_at(middle), depth, "scrolled %d: row %d" % [scrolled, depth]
			)
		assert_eq(list.layout.depth_at(Vector2(-1.0, 40.0)), 0, "off the list: none")


# --- The hero frames' walk -------------------------------------------------------


## Plays a party in [param room] to its first fight and through it, one hero hit, one brought
## low, one fallen and all levelling, then rests it and benches the Knight for a recruit, noting
## the four frames on the way.
func _frames_walk(room: Vector2i) -> void:
	var class_id: StringName = add_recruit_class()
	var sim := Simulation.new(SEED)
	_quiet_hud(sim, room)
	sim.party.gold = 100_000
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, class_id, KNIGHT)
	_frame(1)
	sim.roster.recruit(class_id)
	_frame(1)
	for hero: Hero in sim.party.heroes:
		hero.xp = Hero.xp_for_level(hero.level + 1) - 1  # the first kill levels each
	_note_frames("start")
	var fought: bool = false
	for i: int in WALK_FRAMES:
		_frame(WALK_TICKS)
		if i % 10 == 0:
			_note_frames("walk %d" % i)
		if _fighting():
			fought = true
			break
	assert_true(fought, "%s: setup: a fight" % room)
	for i: int in FIGHT_FRAMES:
		if not _fighting():
			break
		var battle: Battle = sim.expedition.battle
		if i == LOW_AT_FRAME:
			var low: Combatant = battle.combatant(sim.party.heroes[LOW_PLACE].id)
			low.health = maxi(low.max_health / 10, 1)
		if i == FALL_AT_FRAME:
			battle.combatant(sim.party.heroes[FALL_PLACE].id).health = 0
		_frame(1)
		if i % 2 == 0:
			_note_frames("fight %d" % i)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(1)
	_note_frames("resting")
	sim.roster.swap(RECRUIT, KNIGHT)
	for i: int in AFTER_SWAP:
		_frame(1)
		_note_frames("swapped %d" % i)


## Notes each hero frame, in both halves of the blink, then leaves the blink whole.
func _note_frames(moment: String) -> void:
	for half: int in [0, FramePiece.DIM_FROM]:
		to_bar_step(half)
		_hud.advance(0.0)
		for frame: HeroFrameView in _hud.frames:
			_lines.append("%s %d %s" % [moment, half, _frame_line(frame)])
			_see_frame(frame, half)
	to_blink_whole()
	_hud.advance(0.0)


## Everything [param frame] answers and everything its draw paints from.
func _frame_line(frame: HeroFrameView) -> String:
	var answers: String = (
		"hero %d health %.2f low %s colour %s xp %.2f flash %.2f down %s pulse %.2f"
		% [
			frame.hero_id,
			frame.shown.shown_health(),
			frame.shown.is_low(),
			frame.shown.health_color().to_html(),
			frame.shown.shown_xp(),
			frame.shown.flash(),
			frame.shown.is_dimmed(),
			frame.shown.level_pulse(),
		]
	)
	var colours: String = (
		"edge %s fill %s box %s border %s icon %s bar %.2f"
		% [
			frame.shown.edge_colour().to_html(),
			frame.shown.fill_colour().to_html(),
			frame.shown.box_colour().to_html(),
			frame.shown.box_colour(true).to_html(),
			frame.shown.icon_part(),
			frame._bar_fraction(),
		]
	)
	var words: PackedStringArray = []
	for label: Label in [frame.name_label, frame.level_label, frame.health_label]:
		words.append(
			(
				"'%s' %s %s %s"
				% [
					label.text,
					_colour(label).to_html(),
					Vector2i(label.position.round()),
					label.visible
				]
			)
		)
	var marker: UiBadge = frame.marker
	var tag: String = (
		"tag %s %d %s %.2f marks %s step %.2f pulse %.2f title '%s' tip '%s'"
		% [
			marker.visible,
			marker.count,
			Vector2i(marker.position.round()),
			marker.scale.x,
			frame.status_icons.kinds,
			frame.level_step,
			frame.tag_pulse,
			frame.tip_title(),
			frame.tip(),
		]
	)
	var place: String = _rect_text(frame.get_global_rect())
	return "%s | %s | %s | %s | %s" % [answers, colours, " ".join(words), tag, place]


## Notes which states [param frame] is seen in, with a plain check of what it shows in each.
func _see_frame(frame: HeroFrameView, half: int) -> void:
	if frame.shown.flash() > 0.0 and not frame.shown.is_dimmed():
		_reached["hit"] = true
		assert_eq(
			frame.shown.edge_colour(), UiColours.colour(UiColours.WHITE), "a hit: a white edge"
		)
	if frame.shown.is_low():
		_reached["low"] = true
		var tint: StringName = ClassTint.of_look(frame.shown.icon_part())
		var dimmed: Color = UiColours.over(tint, FramePiece.DIM_SHARE, UiColours.MID)
		var low: Color = dimmed if half == FramePiece.DIM_FROM else UiColours.colour(tint)
		assert_eq(frame.shown.health_color(), low, "low: the bar blinks dim in the dim half")
	if frame.shown.is_dimmed():
		_reached["fallen"] = true
		assert_eq(frame.shown.icon_part(), &"skull", "fallen: a skull")
		if frame.level_label.text != "Recovering":
			assert_eq(frame.level_label.text, "Down", "fallen: Down")
		assert_eq(frame.health_label.text, "", "fallen: no number")
	if frame.shown.level_pulse() > 0.0:
		_reached["levelling"] = true
		assert_eq(frame.shown.shown_xp() < 0.5, true, "levelling: the XP line starts again")
	if frame.hero_id == RECRUIT:
		_reached["benched"] = true
		assert_eq(frame.name_label.text, "Test Recruit", "the recruit in the Knight's frame")


# --- The stage list's walk -------------------------------------------------------


## Puts the party on stage 1, then deep, scrolls the list by hand both ways, brings it back,
## flashes a stage, and rests the pointer on a rung and on a mark, noting the list on the way.
func _list_walk(room: Vector2i) -> void:
	var sim := Simulation.new(SEED)
	_quiet_hud(sim, room)
	var list: StageList = _ladder()
	_settle()
	await _note_list("stage 1")
	_reached["stage 1"] = list.scroll.first() == 1 and list.marks(1).has(&"party")
	_hunting_on(DEEP, HELD)
	sim.expedition.deepest_depth = DEEPEST
	sim.expedition.target_depth = DEEP + 2
	for i: int in 12:
		_hud.advance(STEP)
		await _note_list("going deep %d" % i)
	_settle()
	await _note_list("deep")
	_reached["deep"] = list.scroll.first() == DEEP - StageList.ABOVE
	list._notification(Control.NOTIFICATION_MOUSE_ENTER)
	for notch: int in [1, 1, 1, -1]:
		_notch(list, notch > 0, Vector2(StageList.WIDTH / 2.0, StageList.RUNGS_TOP + 5.0))
		for i: int in 6:
			_hud.advance(STEP)
			await _note_list("scrolled %d %d" % [notch, i])
	_settle()
	await _note_list("scrolled")
	_reached["scrolled"] = not list.scroll.is_following() and list.layout.arrow_rect().has_area()
	assert_true(list.scroll.points_up(), "scrolled deeper: the arrow points up to the party")
	for i: int in 20:
		_notch(list, false, Vector2(StageList.WIDTH / 2.0, StageList.RUNGS_TOP + 5.0))
	_settle()
	await _note_list("scrolled to the end")
	for i: int in 40:
		_notch(list, true, Vector2(StageList.WIDTH / 2.0, StageList.RUNGS_TOP + 5.0))
	_settle()
	await _note_list("scrolled to the top")
	_click_ladder(list.layout.arrow_rect().get_center())
	for i: int in 8:
		_hud.advance(STEP)
		await _note_list("following %d" % i)
	_settle()
	await _note_list("following again")
	_reached["following again"] = (
		list.scroll.is_following() and not list.layout.arrow_rect().has_area()
	)
	list.flash(FLASHED)
	for i: int in 20:
		_hud.advance(STEP * 3.0)
		await _note_list("flashing %d" % i)
		if list.is_flashing(FLASHED):
			_reached["flashing"] = true
	list.scroll.follow()
	_settle()
	await _note_list("back")
	var first: int = list.scroll.first()
	for depth: int in range(first, first + StageList.RUNGS):
		if list.layout.mark_rect(depth, &"name").has_area():
			_reached["guardian"] = true
		if list.layout.mark_rect(depth, &"target").has_area():
			_reached["target"] = true
	var rung: Vector2 = list.layout.rung_rect(DEEP + 1).get_center()
	_move_pointer(list, rung)
	for i: int in 50:
		_hud.advance(STEP)
		if i % 5 == 0:
			await _note_list("on a rung %d" % i)
	_reached["pointer on a rung"] = list.hint_text() == list.hover_text(DEEP + 1)
	var mark: Vector2 = list.layout.mark_rect(DEEP + 2, &"target").get_center()
	_move_pointer(list, mark)
	for i: int in 50:
		_hud.advance(STEP)
		if i % 5 == 0:
			await _note_list("on a mark %d" % i)
	_reached["pointer on a mark"] = list.hint_text() == list.hover_text(DEEP + 2)
	list._notification(Control.NOTIFICATION_MOUSE_EXIT)
	_settle()
	await _note_list("left")


## Notes the stage list, after a draw, in both halves of the blink.
func _note_list(moment: String) -> void:
	var list: StageList = _ladder()
	for half: int in [0, FramePiece.DIM_FROM]:
		to_bar_step(half)
		_hud.advance(0.0)
		await _frames()
		_lines.append("%s %d %s" % [moment, half, _list_line(list)])
		for depth: int in range(list.scroll.first() - 1, list.scroll.first() + StageList.RUNGS + 1):
			_lines.append(_rung_line(list, depth))
		_lines.append(_drawn_line(list))
		_note_labels(list, list)
	to_blink_whole()
	_hud.advance(0.0)


## The stage list's answers about itself.
func _list_line(list: StageList) -> String:
	return (
		"shown %s first %d following %s up %s arrow %s target %d hovered %d hint '%s' %s %s"
		% [
			list.is_shown(),
			list.scroll.first(),
			list.scroll.is_following(),
			list.scroll.points_up(),
			_rect_text(list.layout.arrow_rect()),
			list.shown_target(),
			list.hovered,
			list.hint_text(),
			_rect_text(list.hint.get_rect()),
			_rect_text(list.get_global_rect()),
		]
	)


## The list's answers about the row of [param depth].
func _rung_line(list: StageList, depth: int) -> String:
	var rect: Rect2 = list.layout.rung_rect(depth)
	var marks: PackedStringArray = []
	for mark: StringName in [&"target", &"party", &"diamond", &"name"]:
		marks.append("%s %s" % [mark, _rect_text(list.layout.mark_rect(depth, mark))])
	return (
		"  %d %s at %d risk %d marks %s flashing %s '%s' %s"
		% [
			depth,
			_rect_text(rect),
			list.layout.depth_at(rect.get_center()),
			list.risk(depth),
			list.marks(depth),
			list.is_flashing(depth),
			list.hover_text(depth),
			" ".join(marks),
		]
	)


## What the list's last draws put where, and in which colours.
func _drawn_line(list: StageList) -> String:
	var parts: PackedStringArray = []
	var kinds: Array[StringName] = list.drawn.keys()
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for kind: StringName in kinds:
		var rects: PackedStringArray = []
		for rect: Rect2 in list.drawn[kind]:
			rects.append(_rect_text(rect))
		parts.append("%s [%s]" % [kind, ", ".join(rects)])
	var colours: Array[StringName] = list.drawn_colours.keys()
	colours.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for kind: StringName in colours:
		parts.append("%s %s" % [kind, list.drawn_colours[kind].to_html()])
	return "  drawn %s" % " ".join(parts)


## Every label under [param node]: its place in the list, what it says, its colour and place.
func _note_labels(root: Node, node: Node) -> void:
	for child: Node in node.get_children():
		if child is Label:
			var label: Label = child as Label
			(
				_lines
				. append(
					(
						"  %s '%s' %s %s %s"
						% [
							_path_of(root, label),
							label.text,
							_colour(label).to_html(),
							_rect_text(label.get_rect()),
							label.visible,
						]
					)
				)
			)
		_note_labels(root, child)


## [param node]'s path from [param root], a node named by the engine by its class and place
## among its siblings instead.
static func _path_of(root: Node, node: Node) -> String:
	var parts: PackedStringArray = []
	var at: Node = node
	while at != root and at != null:
		var named: String = String(at.name)
		if named.begins_with("@"):
			named = "%s#%d" % [at.get_class(), at.get_index()]
		parts.insert(0, named)
		at = at.get_parent()
	return "/".join(parts)


## A rectangle to a tenth of a pixel.
static func _rect_text(rect: Rect2) -> String:
	return "(%.1f, %.1f, %.1f, %.1f)" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


## One notch of the wheel over [param list] at [param at] (its own coordinates): down is deeper.
func _notch(list: StageList, down: bool, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		event.pressed = pressed
		event.position = at
		list._gui_input(event)


## The mouse moved over [param list] to [param at], its own coordinates.
func _move_pointer(list: StageList, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	list._gui_input(event)


# --- Building ------------------------------------------------------------------


## The HUD over [param sim] in [param room], its UI layer's clock and tips stopped so nothing
## blinks or shows between one note and the next.
func _quiet_hud(sim: Simulation, room: Vector2i) -> void:
	_make_hud(sim, true, room)
	_ui.set_process(false)
	_ui.tip.set_process(false)
	to_blink_whole()
