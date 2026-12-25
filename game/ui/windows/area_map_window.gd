class_name AreaMapWindow
extends WindowContent
## The area map as a window on the UI layer: where the party can go. One
## [AreaMapRow] per area in order, an [code]edge[/code] hairline between two: its name, its
## monsters and guardian in a landscape (named on hover, the guardian ticked once beaten), the level
## of its first stage, the party's safe and furthest stage there, its resource with the count
## held, the party's mastery of it with a bar to the next rank (its tooltip what a rank gives and
## the kills), and [code]Party is here[/code], [code]Travel[/code], what a journey asked for waits
## for ([code]Leaving after this fight[/code]) or [code]On the way, 7 s[/code].
## A shut area's row is faint and says, as a goal, which guardian opens it, and what it gives.
##
## Choosing an open row ([method choose], or a click on it) shows the stage chooser at the foot,
## after a hairline: the stage, starting at that area's safe stage, between quiet [code]-[/code]
## and [code]+[/code] (1 to one past its furthest), judged by the ladder's rule by that area's
## levels with that word beside it, and a [code]Go[/code] button that offers, whose text says
## what it will do
## ([code]Travel to The Claypits 3[/code], [code]Set target: stage 4[/code]). Go ([method go]) asks
## for the journey ([method Simulation.set_destination]) or, for the area the party is in, sets the
## target as the ladder does; a dangerous Go writes the ladder's warning in the journal, and one
## that must wait for the party says for what; then the map closes, which forgets the choice.
##
## [kbd]W[/kbd], the bar's Map button or a click on the area's name in the place panel ([member
## PlacePanel.area_button], which the [Hud] connects) opens and closes it. When an area opens, the
## bar's Map button carries a mark until the map has been opened, and the goals tracker shows a
## goal to visit it ([member news]). Everything that depends on the order of events is kept by
## [AreaNews]. It moves only in [method advance], so a test can step it, and words and draws
## nothing in a frame where nothing it shows has changed.

## Go set the target of the area the party is in to [param stage], as a click on the stage list
## does: the [Hud] shows it at once.
signal target_asked(stage: int)

## The window's id and title (its key is its entry's, in [WindowBook]).
const ID: StringName = &"map"
const TITLE: String = "Area map"
## What the stage chooser's number and the place before it say under the mouse.
const STAGE_TIP: String = "The stage to go to: - and + change it, up to one past the furthest."
## What the foot says while no area is chosen.
const CHOOSE_HINT: String = "Click an open area to choose where the party goes."
## UI pixels between the rows and the foot's hairline, and between the foot's lines.
const FOOT_GAP: int = 6
const LINE_GAP: int = 3

## One row per area, in area order.
var rows: Array[AreaMapRow] = []
## The foot: the chosen area's name, the stage between - and +, how the stage looks, and Go.
var place_label: Label
var minus_button: UiButton
var stage_label: Label
var plus_button: UiButton
var risk_label: Label
var go_button: UiButton
var choose_label: Label
## The hairline between the rows and the foot.
var foot_rule: ColorRect
## What the map and its goal know, in the order of the events.
var news: AreaNews
## The tooltips of the rows and the foot, given by [method add_tips]; null until then.
var tip: UiTip
## The box a dangerous stage's tick was last drawn in after the risk's word, in the chooser's
## pixels (no area while the stage is not dangerous), and the colour it was drawn in.
var tick_drawn: Rect2 = Rect2()
var tick_colour: Color = Color.TRANSPARENT
## How many times it has worded its rows, its foot and its tooltips: a still map words nothing.
var worded: int = 0

var _listeners: WorldListeners
var _compact: bool = false
var _simulation: Simulation
## What the foot's tick last looked like (none, lit, dim) and the risk's words it stood after.
var _tick_look: int = 0
var _tick_text: String = ""
## The stage list whose target Go reads, and the journal a dangerous Go writes in; null for a
## window on its own.
var _ladder: StageList
var _journal: Journal
var _chooser: HBoxContainer
var _chosen: StringName = &""
var _stage: int = 0
## The last Go, as "area/stage", and the simulation's tick then.
var _asked: String = ""
var _asked_tick: int = -1
## The area of the destination asked for and not left for yet, &"" for none, and the simulation's
## tick when the map first saw it asked for.
var _pending: StringName = &""
var _pending_tick: int = -1
## What the rows, the foot and the tooltips were last made from.
var _seen: ShownValues = ShownValues.new()


func _init() -> void:
	super()
	name = "AreaMapWindow"
	add_theme_constant_override(&"separation", 0)


## Call once, before the first advance. [param world] may be null; [param ladder] and
## [param journal] are the stage list and the journal Go speaks to (null for none).
func setup(
	simulation: Simulation, world: World, ladder: StageList = null, journal: Journal = null
) -> void:
	_simulation = simulation
	_ladder = ladder
	_journal = journal
	news = AreaNews.new(simulation, world)
	if world != null:
		_listeners = world.listeners
	var scale_top: int = _stage_scale()
	for id: StringName in Content.area_ids():
		var made := AreaMapRow.new(id)
		made.clicked.connect(choose.bind(id))
		if not rows.is_empty():
			add_child(_rule())
		add_child(made)
		rows.append(made)
		_show_row(made, scale_top)
	_build_foot()
	advance(0.0)


## Even a closed window needs its final height when the layer places its neighbours.
func _ready() -> void:
	var holder: UiWindow = window()
	if holder != null:
		holder.open_changed.connect(_on_open_changed)
	var layer: UiRoot = _layer()
	if layer != null:
		layer.frame.resized.connect(_fit)
		_fit()


## Closing the map forgets what was chosen, at once: it can be opened again while it still eases
## shut.
func _on_open_changed(holder: UiWindow) -> void:
	if not holder.is_open():
		_chosen = &""
		_stage = 0


func _fit() -> void:
	var layer: UiRoot = _layer()
	if layer == null:
		return
	var compact: bool = layer.room().y < 600
	if compact == _compact:
		return
	_compact = compact
	for each_row: AreaMapRow in rows:
		each_row.fit_room(compact)
	window().fit_size()


func _earned(event: SimEvent) -> void:
	if not is_open():
		return
	var layer: UiRoot = _layer()
	var mastery: bool = event.kind == SimEvent.Kind.MASTERY_GAINED
	var i: int = event.target_id if mastery else event.amount
	if layer == null or layer.moment == null or i < 0 or i >= rows.size():
		return
	var label: Label = rows[i].mastery_label if mastery else rows[i].name_label
	layer.moment.burst(label, event, true, true)


## Gives every control its tooltip: the rows, the sprites and the foot (the area's
## name has its own, on the frame of the screen). Call once, after the map is in its window.
func add_tips(tips: UiTip) -> void:
	tip = tips
	tip.attach(minus_button, "One stage back.")
	tip.attach(plus_button, "One stage further.")
	_tip_now()


## Brings the rows, the foot and the bar's mark up to date. Called every frame by the HUD;
## tests call it. The rows, the foot and the tooltips are worded only when something they show
## has changed.
func advance(_delta: float) -> void:
	if _simulation == null:
		return
	_note_asked()
	_show_badge(news.unseen if has_mark() else 0)
	if not is_open():
		return
	if _changed():
		worded += 1
		var scale_top: int = _stage_scale()
		for each_row: AreaMapRow in rows:
			_show_row(each_row, scale_top)
		_show_foot()
		_tip_now()
	_show_tick()


## True when anything the rows, the foot or the tooltips show differs from the last look.
func _changed() -> bool:
	var e: Expedition = _simulation.expedition
	var journeying: bool = e.state == Expedition.State.JOURNEYING
	_seen.begin()
	_seen.see(journeying)
	_seen.see(e.area)
	_seen.see(news.here)
	_seen.see(_chosen)
	_seen.see(_stage)
	_seen.see(PartyLevels.lowest(_simulation.party))
	_seen.see(_pending)
	# The tag's parts, not the tag: joining its words here would make a string a frame.
	var waiting: bool = _is_waiting(_pending)
	_seen.see(waiting)
	_seen.see(_doing() if waiting else "")
	var left: int = maxi(e.travel.arrive_tick - _simulation.tick, 0) if journeying else 0
	_seen.see(ceili(GamePace.real_of_ticks(left)))
	for each_row: AreaMapRow in rows:
		var id: StringName = each_row.area_id
		_seen.see(e.travel.is_open(id))
		_seen.see(e.travel.progress_of(id))
		_seen.see(news.is_beaten(id))
		_seen.see(e.travel.beaten_stage(id))
		_seen.see(_simulation.party.resource(Content.area(id).resource))
		_seen.see(e.mastery.rank(id))
		_seen.see(_mastery_filled(each_row))
	_seen.see(tip != null)
	return _seen.changed()


## Chooses area [param area_id]: its stage shows, starting at its safe stage. A closed or unknown
## area is not chosen, and nothing changes.
func choose(area_id: StringName) -> void:
	if _simulation == null or Content.area(area_id) == null:
		return
	if not _simulation.expedition.travel.is_open(area_id):
		return
	_chosen = area_id
	_stage = clampi(_simulation.expedition.travel.progress_of(area_id).x, 1, stage_limit(area_id))
	advance(0.0)


## The area chosen, or &"" for none.
func chosen() -> StringName:
	return _chosen


## The stage shown for the chosen area, or 0 when none is chosen.
func stage_shown() -> int:
	return _stage if _chosen != &"" else 0


## Moves the stage shown by [param by], between 1 and one past the chosen area's furthest stage.
func step_stage(by: int) -> void:
	if _chosen == &"":
		return
	_stage = clampi(_stage + by, 1, stage_limit(_chosen))
	advance(0.0)


## The deepest stage that can be chosen in area [param area_id]: one past its furthest.
func stage_limit(area_id: StringName) -> int:
	return maxi(_simulation.expedition.travel.progress_of(area_id).y + 1, 1)


## Sends the party to the stage shown of the chosen area and closes the map. For the area the
## party is in (or, on a journey, is going to) it sets the target as the depth ladder does, and
## calls off a journey elsewhere that waits for a fight to end; otherwise it asks for the journey,
## which on the way turns it. A dangerous choice that changes something writes the ladder's warning
## in the journal, once, and so does a journey that must wait, saying for what: one line for both.
func go() -> void:
	if _simulation == null or _chosen == &"" or not _simulation.expedition.travel.is_open(_chosen):
		return
	var e: Expedition = _simulation.expedition
	# Warned once per change of where the party is going: not when it is
	# already headed there, nor for a second Go before the simulation has taken the first.
	var asked: String = "%s/%d" % [_chosen, _stage]
	var changed: bool = asked != _heading()
	if _asked == asked and _asked_tick == _simulation.tick:
		changed = false
	_asked = asked
	_asked_tick = _simulation.tick
	if _chosen == e.area:
		_simulation.cancel_destination()  # one that waits for a fight to end would win over this
		_simulation.set_target_depth(_stage)
		target_asked.emit(_stage)
	else:
		_simulation.set_destination(_chosen, _stage)
	_note_asked()
	if changed:
		_tell_go(_chosen != e.area)
	close()


## What Go will do, as its button says it: "Travel to The Claypits 3" for another area, "Set
## target: stage 4" for the one the party is in; "Go" while none is chosen.
func go_text() -> String:
	if _chosen == &"" or _simulation == null:
		return "Go"
	if _chosen == _simulation.expedition.area:
		return "Set target: stage %d" % _stage
	return "Travel to %s" % PlaceText.of(_chosen, _stage)


## How [param stage] of area [param area_id] looks for this party, by the ladder's rule judged
## by that area's levels: safe at or above a safe stage the party has held there,
## within reach while the level the stage is judged by ([method StageRisk.level_of]) is at most the
## party's lowest level plus one, dangerous beyond.
func risk(area_id: StringName, stage: int) -> DepthLadder.Risk:
	var travel: AreaTravel = _simulation.expedition.travel
	var progress: Vector2i = travel.progress_of(area_id)
	var level: int = StageRisk.level_of(travel, area_id, stage)
	var lowest: int = PartyLevels.lowest(_simulation.party)
	return StageRisk.judge(stage, progress.x, level, lowest, progress.y)


## The row of area [param area_id], or null.
func row(area_id: StringName) -> AreaMapRow:
	for each: AreaMapRow in rows:
		if each.area_id == area_id:
			return each
	return null


## True while the bar's Map button carries its mark: an area has opened since the map was opened.
func has_mark() -> bool:
	return news != null and news.unseen > 0 and not is_open()


func _shown() -> void:
	if _listeners != null:
		_listeners.hear(_earned, [SimEvent.Kind.AREA_OPENED, SimEvent.Kind.MASTERY_GAINED])
	if news != null:
		news.seen()
		news.watching = true
	advance(0.0)


func _hidden() -> void:
	if _listeners != null:
		_listeners.stop(_earned)
	if news != null:
		news.watching = false


## Where the party is headed now, as "area/stage": a destination asked for, the journey's, or
## the target in the area it is in.
func _heading() -> String:
	var e: Expedition = _simulation.expedition
	if e.travel.pending_area != &"":
		return "%s/%d" % [e.travel.pending_area, e.travel.pending_stage]
	if e.state == Expedition.State.JOURNEYING:
		return "%s/%d" % [e.area, e.travel.arrival_target(e)]
	var target: int = _ladder.shown_target() if _ladder != null else e.target_depth
	return "%s/%d" % [e.area, target]


## Notes the tick a destination was first seen asked for, or that none is.
func _note_asked() -> void:
	var asked: StringName = _simulation.expedition.travel.pending_area
	if asked != _pending:
		_pending = asked
		_pending_tick = _simulation.tick


## True while a journey to area [param area_id] waits: it was asked for, and the simulation still
## holds it after a step. When a party may leave is the simulation's rule, not known here.
func _is_waiting(area_id: StringName) -> bool:
	return area_id != &"" and area_id == _pending and _simulation.tick > _pending_tick


## What the party is doing, as the words for what a waiting journey waits for; "" for anything
## with no words of its own.
func _doing() -> String:
	var e: Expedition = _simulation.expedition
	match e.state:
		Expedition.State.FIGHTING:
			return AreaMapRow.AFTER_FIGHT
		Expedition.State.REVIVING:
			return AreaMapRow.WHEN_STANDING
		Expedition.State.WORKING:
			return AreaMapRow.AFTER_QUEST if e.work.quest() != &"" else AreaMapRow.AFTER_GATE
	# On its way to a quest it has found.
	return AreaMapRow.AFTER_QUEST if e.work.found().y >= 0 else ""


## The tag of an area a journey waits to leave for: "Leaving after this fight", or "Leaving soon".
func _waiting_tag() -> String:
	var doing: String = _doing()
	return AreaMapRow.LEAVING + (AreaMapRow.SOON if doing.is_empty() else doing)


## Writes in the journal, on one line, what a Go that changed something should say: what a journey
## to another area ([param away]) waits for, and that the stage is dangerous.
func _tell_go(away: bool) -> void:
	if _journal == null:
		return
	var doing: String = _doing() if away else ""
	var warning: String = ""
	if risk(_chosen, _stage) == DepthLadder.Risk.DANGEROUS:
		warning = ": dangerous for level %d heroes" % PartyLevels.lowest(_simulation.party)
	var place: String = PlaceText.of(_chosen, _stage)
	if not doing.is_empty():
		if warning.is_empty():
			place = PlaceText.area_name(_chosen)
		_journal.announce("Leaving for %s %s%s" % [place, doing, warning])
	elif not warning.is_empty():
		_journal.announce("Target set to %s%s" % [place, warning])


# --- Building ------------------------------------------------------------------


## The foot under the rows, after a hairline: the hint while none is chosen, else the stage
## chooser, over Go, which is off until an area is chosen. Both lines always keep their height,
## so choosing never moves the window's edge.
func _build_foot() -> void:
	add_child(_gap(FOOT_GAP))
	foot_rule = _rule()
	foot_rule.name = "FootRule"
	add_child(foot_rule)
	add_child(_gap(FOOT_GAP))
	var first := HBoxContainer.new()
	first.name = "Chooser"
	first.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first.add_theme_constant_override(&"separation", 4)
	first.custom_minimum_size.y = UiTheme.BUTTON_HEIGHT
	add_child(first)
	choose_label = UiText.label(CHOOSE_HINT, UiColours.SOFT)
	choose_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	choose_label.size_flags_vertical = Control.SIZE_FILL
	first.add_child(choose_label)
	_chooser = HBoxContainer.new()
	_chooser.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chooser.add_theme_constant_override(&"separation", 4)
	_chooser.draw.connect(_draw_tick)
	first.add_child(_chooser)
	place_label = _foot_label("Place", UiColours.BONE, true)
	minus_button = _foot_button("Minus", "-")
	minus_button.pressed.connect(step_stage.bind(-1))
	stage_label = _foot_label("Stage", UiColours.BONE, true)
	stage_label.custom_minimum_size.x = UiText.width("000", true)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus_button = _foot_button("Plus", "+")
	plus_button.pressed.connect(step_stage.bind(1))
	risk_label = _foot_label("Risk", UiColours.SOFT)
	add_child(_gap(LINE_GAP))
	var second := HBoxContainer.new()
	second.name = "GoLine"
	second.mouse_filter = Control.MOUSE_FILTER_IGNORE
	second.alignment = BoxContainer.ALIGNMENT_END
	second.custom_minimum_size.y = UiTheme.BUTTON_HEIGHT
	add_child(second)
	go_button = UiButton.new("Go")
	go_button.name = "Go"
	go_button.toggle_mode = false
	go_button.offers = true
	go_button.pressed.connect(go)
	second.add_child(go_button)


## A one-pixel [code]edge[/code] hairline across the window.
static func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = UiColours.colour(UiColours.EDGE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	return line


## [param tall] UI pixels of empty space.
static func _gap(tall: int) -> Control:
	var made := Control.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.custom_minimum_size.y = tall
	return made


func _foot_label(label_name: String, colour: StringName, bold: bool = false) -> Label:
	var made: Label = UiText.label("", colour, bold)
	made.name = label_name
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.size_flags_vertical = Control.SIZE_FILL
	_chooser.add_child(made)
	return made


func _foot_button(button_name: String, text: String) -> UiButton:
	var made := UiButton.new(text)
	made.name = button_name
	made.toggle_mode = false
	made.quiet = true
	made.custom_minimum_size.x = UiTheme.BUTTON_HEIGHT
	_chooser.add_child(made)
	return made


# --- Showing -------------------------------------------------------------------


## Each area uses the same scale, rounded up to a group of five stages.
func _stage_scale() -> int:
	var furthest: int = 1
	for id: StringName in Content.area_ids():
		if _simulation.expedition.travel.is_open(id):
			furthest = maxi(furthest, _simulation.expedition.travel.progress_of(id).y)
	return ceili(furthest / 5.0) * 5


func _show_row(shown: AreaMapRow, scale_top: int) -> void:
	var id: StringName = shown.area_id
	var def: AreaDef = Content.area(id)
	if def == null:
		return
	var e: Expedition = _simulation.expedition
	var is_open_now: bool = _simulation.expedition.travel.is_open(id)
	var tag: String = AreaMapRow.TRAVEL if is_open_now else ""
	var tag_colour: StringName = UiColours.SOFT
	var journeying: bool = e.state == Expedition.State.JOURNEYING
	if journeying and id == e.area:
		var left: int = ceili(
			GamePace.real_of_ticks(maxi(e.travel.arrive_tick - _simulation.tick, 0))
		)
		tag = AreaMapRow.ON_THE_WAY % left
	elif not journeying and id == news.here:
		tag = AreaMapRow.HERE
		tag_colour = UiColours.BONE
	elif _is_waiting(id):
		tag = _waiting_tag()
	var level: String = "Stage 1 is level %d" % def.level_at(1)
	var progress: Vector2i = _simulation.expedition.travel.progress_of(id)
	var stages: String = "Not visited yet"
	if progress.y > 0:
		stages = "Safe %d, furthest %d" % [progress.x, progress.y]
	if not is_open_now:
		var opener: AreaDef = Content.area(def.opened_by)
		var guardian: MonsterDef = Content.monster(opener.guardian) if opener != null else null
		if guardian != null:
			stages = level
			level = AreaMapRow.opens_by(guardian, opener)
	shown.show_area(is_open_now, tag, tag_colour, level, stages, news.is_beaten(id))
	shown.show_stages(progress, scale_top)
	shown.show_resource(_simulation.party.resource(def.resource))
	shown.show_mastery(e.mastery.rank(id), _mastery_filled(shown))
	shown.chosen = id == _chosen


## The pixels of [param shown]'s mastery bar the kills toward the area's next rank fill: all of it
## at the last rank.
func _mastery_filled(shown: AreaMapRow) -> int:
	return shown.mastery_bar.pixels_of(_simulation.expedition.mastery.share(shown.area_id))


func _show_foot() -> void:
	var chosen_now: bool = _chosen != &""
	choose_label.visible = not chosen_now
	_chooser.visible = chosen_now
	go_button.disabled = not chosen_now
	if go_button.text != go_text():
		go_button.text = go_text()
	if not chosen_now:
		return
	place_label.text = "%s, stage" % PlaceText.area_name(_chosen)
	stage_label.text = str(_stage)
	minus_button.disabled = _stage <= 1
	plus_button.disabled = _stage >= stage_limit(_chosen)
	risk_label.text = _risk_text(_chosen, _stage)


## A dangerous stage's tick blinks: the foot is drawn again only as its look changes.
func _show_tick() -> void:
	if _chosen == &"":
		return
	var look: int = 0
	if risk(_chosen, _stage) == DepthLadder.Risk.DANGEROUS:
		look = 2 if FramePiece.blink_dim() else 1
	if look != _tick_look or risk_label.text != _tick_text:
		_tick_look = look
		_tick_text = risk_label.text
		_chooser.queue_redraw()


## A dangerous stage's tick after its word in the foot, bone and blinking as the stage list's
## does; noted in [member tick_drawn].
func _draw_tick() -> void:
	tick_drawn = Rect2()
	if _chosen == &"" or risk(_chosen, _stage) != DepthLadder.Risk.DANGEROUS:
		return
	var colour: Color = FramePiece.blinking(UiColours.BONE)
	var wide: float = StageList.TICK[0].length()
	var top: float = floorf((risk_label.size.y - UiText.LINE_HEIGHT) / 2.0)
	top += risk_label.position.y + UiText.ASCENT - UiText.CAP_HEIGHT
	var at := Vector2(risk_label.position.x + WindowText.ink(risk_label) + StageList.TICK_GAP, top)
	for y: int in StageList.TICK.size():
		if StageList.TICK[y][0] == "#":
			_chooser.draw_rect(Rect2(at.x, at.y + y, wide, 1.0), colour)
	tick_drawn = Rect2(at, Vector2(wide, StageList.TICK.size()))
	tick_colour = colour


## The word for how [param stage] of [param area_id] looks: "Safe", "Within reach" or
## "Dangerous" (its tooltip says the levels).
func _risk_text(area_id: StringName, stage: int) -> String:
	match risk(area_id, stage):
		DepthLadder.Risk.REACHABLE:
			return "Within reach"
		DepthLadder.Risk.DANGEROUS:
			return "Dangerous"
	return "Safe"


# --- Tooltips ------------------------------------------------------------------


## Gives the rows, the sprites, the stage and Go the tooltips their state calls for now.
func _tip_now() -> void:
	if tip == null:
		return
	for each_row: AreaMapRow in rows:
		for thumb: MonsterThumb in each_row.thumbs:
			tip.attach(thumb, thumb.display_name())
		if each_row.guardian_thumb != null:
			tip.attach(each_row.guardian_thumb, _guardian_tip(each_row))
		tip.attach(
			each_row.stage_track, "Safe stages glow. The pale marker shows the furthest visit."
		)
		tip.attach(each_row.mastery_label, _mastery_tip.bind(each_row.area_id))
		tip.attach(each_row, _row_tip(each_row))
	var stage_tip: String = STAGE_TIP
	tip.attach(stage_label, stage_tip)
	tip.attach(place_label, stage_tip)
	tip.attach(go_button, _go_tip())
	tip.attach(risk_label, _level_tip())


## What an area's mastery gives and the kills behind it, read as the tip shows: "Each rank adds
## 4% to the gold and clay found here. 2,200 monsters slain here; rank 6 at 2,700".
func _mastery_tip(area_id: StringName) -> String:
	var mastery: AreaMastery = _simulation.expedition.mastery
	var resource: String = ResourceIcon.plural(Content.area(area_id).resource)
	var gives: String = (
		"Each rank adds %d%% to the gold and %s found here. "
		% [roundi(AreaMastery.SHARE * 100.0), resource]
	)
	var slain: String = UiFormat.group_thousands(mastery.kills(area_id))
	if mastery.next_at(area_id) <= 0:
		return gives + "%s monsters slain here; every rank earned" % slain
	var next: String = UiFormat.group_thousands(mastery.next_at(area_id))
	return (
		gives + "%s monsters slain here; rank %d at %s" % [slain, mastery.rank(area_id) + 1, next]
	)


func _row_tip(shown: AreaMapRow) -> String:
	var def: AreaDef = Content.area(shown.area_id)
	if shown.is_open:
		return "Click to choose %s, then Go to send the party." % def.display_name
	return "Closed. %s." % shown.level_label.text


func _guardian_tip(shown: AreaMapRow) -> String:
	var who: String = shown.guardian_thumb.display_name()
	if shown.guardian_thumb.beaten:
		return "%s, the guardian: beaten" % who
	return "%s, the guardian: not beaten yet" % who


## The levels behind the risk word: "Stage 6 is level 9; the heroes are level 6 at the lowest.",
## or, of a stage judged by its guardian, "The Clay Colossus on stage 5 is level 22; ...".
func _level_tip() -> String:
	if _chosen == &"":
		return ""
	var travel: AreaTravel = _simulation.expedition.travel
	var guardian: MonsterDef = StageRisk.guardian_ahead(travel, _chosen, _stage)
	var what: String = "Stage %d" % _stage
	if guardian != null:
		what = "The %s on stage %d" % [guardian.display_name, _stage]
	return (
		"%s is level %d; the heroes are level %d at the lowest."
		% [
			what,
			StageRisk.level_of(travel, _chosen, _stage),
			PartyLevels.lowest(_simulation.party),
		]
	)


func _go_tip() -> String:
	if _chosen == &"":
		return ""
	var place: String = PlaceText.of(_chosen, _stage)
	if _chosen == _simulation.expedition.area:
		return "Set the party's target to %s." % place
	var safe: int = _simulation.expedition.travel.progress_of(_chosen).x
	if safe < _stage:
		return (
			(
				"Send the party to %s: %d seconds on the way. It arrives at stage %d, "
				+ "its safe stage there, and heads for stage %d."
			)
			% [PlaceText.area_name(_chosen), AreaMapRow.journey_seconds(), safe, _stage]
		)
	return "Send the party to %s: %d seconds on the way." % [place, AreaMapRow.journey_seconds()]
