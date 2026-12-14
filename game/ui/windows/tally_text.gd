class_name TallyText
extends RefCounted
## What a [TallyWindow] says: the line over the bars, the fight's monsters in words, the side
## paths' lines, the open hero's abilities named and ordered, the statuses on a fighter, and the
## lines it shows, read back. It reads the simulation, the window's counting and its choice of
## measure and span; the window lays out what it answers, and it builds no node.

var _window: TallyWindow


## The words of [param window].
func _init(window: TallyWindow) -> void:
	_window = window


## The lines showing, top first: the fight's line (whole, as [method fight_text] says it, though
## the caption may show it cut), a line per hero as "<class> <number>
## <share>%" ("Knight 1,234 45%"), then the quest lines ("Rogue: 4 quests"), then
## [method side_path_rows], then [method breakdown]. Empty while closed.
func rows() -> Array[String]:
	var lines: Array[String] = []
	if not _window.is_open():
		return lines
	lines.append(_window.caption_whole)
	for i: int in _window.name_labels.size():
		var shown: String = _window.value_labels[i].text
		var named: String = _window.name_labels[i].text
		lines.append("%s %s %s" % [named, shown, _window.share_labels[i].text])
	for label: Label in _window._quest_labels:
		if label.visible:
			lines.append(label.text)
	lines.append_array(side_path_rows())
	lines.append_array(breakdown())
	return lines


## The side paths' lines showing, top first: the session's gates and caches ("Side paths: 3
## gates, 3 caches") and what the caches paid ("+360 gold, +27 clay, 120 XP"), then the same two
## for each area that has any, under its name. Empty in the last fight's span, and while closed.
func side_path_rows() -> Array[String]:
	var lines: Array[String] = []
	for label: Label in _window._side_labels:
		if _window.is_open() and label.visible:
			lines.append(label.text)
	return lines


## The open line as shown: the measure's name ("Damage"), then its lines ("Whirlwind 412"), or the
## note on the Taken tab; empty while no line is open.
func breakdown() -> Array[String]:
	var lines: Array[String] = []
	if _window.opened_hero() < 0 or not _window.is_open():
		return lines
	lines.append(_window._caption.text)
	if _window._note.visible:
		lines.append(_window._note.text)
	for line: Control in _window.ability_lines:
		var labels: Array[Node] = line.find_children("*", "Label", true, false)
		lines.append("%s %s" % [(labels[0] as Label).text, (labels[1] as Label).text])
	return lines


## Every status on fighter [param id] with the whole seconds it has left: "Shielded 6 s, Hasted
## 9 s"; empty for none.
func status_line(id: int) -> String:
	var simulation: Simulation = _window._simulation
	if simulation == null:
		return ""
	return StatusIcons.describe(_window.tally.credit.statuses.statuses_of(id), simulation.tick)


## What the fight was, for the line over the bars: "3 ogres", "2 goblins, 1 cave bat", "the Slime
## King", or "5 monsters" when the kinds were not seen or would not fit in [param room] UI pixels.
func monsters_text(room: float) -> String:
	var seen: Array[StringName] = _window._fight_kinds
	var counts: Dictionary[StringName, int] = {}
	for kind: StringName in seen:
		var def: MonsterDef = Content.monster(kind)
		if def != null and def.guardian:
			return "the %s" % def.display_name
		counts[kind] = counts.get(kind, 0) + 1
	var total: int = seen.size() if not seen.is_empty() else _window._fight_monsters.size()
	var fallback: String = "%d monster%s" % [total, "" if total == 1 else "s"]
	if counts.is_empty():
		return fallback
	var kinds: Array[StringName] = []
	kinds.assign(counts.keys())
	# The most numerous first; a stable sort keeps the order they stood in on a tie.
	var ordered: Array[StringName] = []
	for most: int in range(seen.size(), 0, -1):
		for kind: StringName in kinds:
			if counts[kind] == most:
				ordered.append(kind)
	var parts: PackedStringArray = []
	for kind: StringName in ordered:
		var count: int = counts[kind]
		var named: String = Content.monster(kind).display_name.to_lower()
		parts.append("%d %s%s" % [count, named, "s" if count > 1 else ""])
	var text: String = ", ".join(parts)
	return text if UiText.width(text) <= room else fallback


## [param words] cut to fit [param room] UI pixels: whole if they fit, else as many characters as
## fit before [code]...[/code]. Measured in one pass, a character at a time.
static func cut(words: String, room: float) -> String:
	var dots: int = UiText.width("...")
	var used: int = 0
	var fits: int = -1
	for i: int in words.length():
		var wide: int = UiText.advance(words[i])
		if fits < 0 and used + wide + dots - UiText.SPACING > room:
			fits = i
		used += wide
		if used - UiText.SPACING > room:
			return words.left(fits).strip_edges() + "..."
	return words


## The line over the bars for the span chosen: which fight, or the session.
func fight_text() -> String:
	var simulation: Simulation = _window._simulation
	if _window.spans.chosen() == Tally.Span.SESSION:
		var fights: int = _window.tally.fights()
		var played: String = Journal.clock(simulation.tick - _window._start_tick)
		return "Session: %d fight%s in %s" % [fights, "" if fights == 1 else "s", played]
	var start: int = _window._fight_start
	if start < 0:
		return "No fight yet"
	var ongoing: bool = _window._fight_end < 0
	var end: int = simulation.tick if ongoing else _window._fight_end
	var seconds: int = roundi(GamePace.real_of_ticks(end - start))
	var head: String = "This fight: " if ongoing else "Last fight: "
	var tail: String = ", %s, %d s" % [_window._fight_place, seconds]
	var room: float = 2 * TallyWindow.WIDTH - UiText.width(head + tail) - 40
	return head + monsters_text(room) + tail


## The side paths' lines for the span chosen: none in the last fight's, or with nothing counted.
func side_path_lines() -> Array[String]:
	var lines: Array[String] = []
	var counted: SidePathTally = _window.tally.side_paths
	if _window.spans.chosen() != Tally.Span.SESSION or counted.areas().is_empty():
		return lines
	var whole: Array[String] = counted.lines()
	lines.append("Side paths: " + whole[0])
	lines.append(whole[1])
	for area: StringName in counted.areas():
		var part: Array[String] = counted.lines(area)
		lines.append("%s: %s" % [PlaceText.area_name(area), part[0]])
		lines.append(part[1])
	return lines


## The lines of [param amounts] in order, largest first: the first
## [constant TallyWindow.BY_ABILITY_LINES] names, or one fewer and "Others" for the rest, whose
## amount is added to [param amounts].
static func ability_names(amounts: Dictionary[String, int]) -> Array[String]:
	var names: Array[String] = []
	names.assign(amounts.keys())
	var most: int = TallyWindow.BY_ABILITY_LINES
	if names.size() <= most:
		return names
	var others: int = 0
	for i: int in range(most - 1, names.size()):
		others += amounts[names[i]]
	names.resize(most - 1)
	names.append("Others")
	amounts["Others"] = others
	return names
