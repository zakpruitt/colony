class_name TallyText
extends RefCounted
## What a [TallyWindow] says: the line over the bars, the fight's monsters in words, the side
## paths' lines, the open hero's abilities named and ordered, the statuses on a fighter, and the
## lines it shows, read back; and it words the window's caption and numbers, each only when what
## it says changes. It reads the simulation, the window's counting and its choice of measure and
## span; the window lays out what it answers, and it builds no node.

## What the tally says while a measure has nothing counted, in [enum Tally.Measure] order, and
## before the first fight.
const EMPTY_WORDS: Array[String] = ["No damage yet", "No healing yet", "No hits taken"]
const NO_FIGHT: String = "No fight yet"
## The sizes of a quest in words, in [enum QuestDef.Size] order.
const SIZES: Array[String] = ["plain", "fine", "grand"]

## The whole of the caption's line, as [method fight_text] last said it; and the caption's
## box, which keeps it to its own pixels.
var caption: String = ""
var caption_box: StyleBoxEmpty = StyleBoxEmpty.new()
## How many times it has worded the caption or a hero's number: a still window words nothing.
var worded: int = 0

var _window: TallyWindow
## Each row's number as it rolls, the number it rolls to, and the whole number it shows.
var _rolls: Array[EasedValue] = []
var _amounts: Array[int] = []
var _numbers: Array[int] = []
## What the rows were last made from, and what the caption was.
var _rows_from: ShownValues = ShownValues.new()
var _caption_from: ShownValues = ShownValues.new()
## How many blows and heals the open hero has been credited with: one of nothing (a heal at full
## health) adds a line to its abilities though no number moves.
var _credited: int = 0


## The words of [param window].
func _init(window: TallyWindow) -> void:
	_window = window


## The lines showing, top first: the fight's line (whole, as [method fight_text] says it, though
## the caption may show it cut), a line per hero as "<class> <number>
## <share>%" ("Knight 1,234 45%"), then [method quest_lines], then
## [method side_path_rows], then [method breakdown]. Empty while closed.
func rows() -> Array[String]:
	var lines: Array[String] = []
	if not _window.is_open():
		return lines
	lines.append(caption)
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
	for parts: LineParts in _window._line_parts:
		lines.append("%s %s" % [parts.named.text, parts.number.text])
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
## fit before [code]...[/code], or nothing if those would not hold the first word. Measured in one
## pass, a character at a time.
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
			var first: int = words.find(" ")
			if fits < (first if first >= 0 else words.length()):
				return ""
			return words.left(fits).strip_edges().trim_suffix(",") + "..."
	return words


## [param words] shortened to fit [param room] UI pixels: whole if they fit, else as many of
## their leading parts as do ([code]2 cave bats[/code] of [code]2 cave bats, Mossy Hollow 1, 4
## s[/code]; [code]12 fights[/code] of [code]12 fights in 4:10[/code]), so no word is broken;
## cut ([method cut]) only when the first part alone is too long.
static func shortened(words: String, room: float) -> String:
	if UiText.width(words) - UiText.SPACING <= room:
		return words
	var kept: String = ""
	for mark: String in [", ", " in "]:
		var from: int = 0
		while true:
			var at: int = words.find(mark, from)
			if at < 0:
				break
			var part: String = words.left(at)
			if part.length() > kept.length() and UiText.width(part) - UiText.SPACING <= room:
				kept = part
			from = at + mark.length()
	return kept if not kept.is_empty() else cut(words, room)


## What [param window] says while nothing is counted: [constant NO_FIGHT] on the last fight's
## span before the first, else that the open tab has nothing.
static func empty_words(window: TallyWindow) -> String:
	if window.spans.chosen() == Tally.Span.LAST_FIGHT and window._fight_start < 0:
		return NO_FIGHT
	return EMPTY_WORDS[window.measures.chosen()]


## The line over the bars for the span chosen: which fight, or the session.
func fight_text() -> String:
	var simulation: Simulation = _window._simulation
	if _window.spans.chosen() == Tally.Span.SESSION:
		var fights: int = _window.tally.fights()
		var played: String = Journal.clock(simulation.tick - _window._start_tick)
		return "Session: %d fight%s in %s" % [fights, "" if fights == 1 else "s", played]
	var start: int = _window._fight_start
	if start < 0:
		return NO_FIGHT
	var ongoing: bool = _window._fight_end < 0
	var end: int = simulation.tick if ongoing else _window._fight_end
	var seconds: int = roundi(GamePace.real_of_ticks(end - start))
	var head: String = "This fight: " if ongoing else "Last fight: "
	var tail: String = ", %s, %d s" % [_window._fight_place, seconds]
	var room: float = 2 * TallyWindow.WIDTH - UiText.width(head + tail) - 40
	return head + monsters_text(room) + tail


## The quests of [param window]'s session, a line for each hero who has done any, by size once one
## was more than plain ([code]Rogue: 4 quests (2 plain, 1 fine, 1 grand)[/code]); then, once the
## party has practised any skill, each skill's rank ([code]Lockpicker: Adept[/code]). None in the
## last fight's span.
static func quest_lines(window: TallyWindow) -> Array[String]:
	var lines: Array[String] = []
	if window.spans.chosen() != Tally.Span.SESSION:
		return lines
	var party: Party = window._simulation.party
	for hero: Hero in party.heroes:
		var count: int = window.tally.quests(hero.id)
		if count <= 0:
			continue
		var parts: PackedStringArray = []
		for size: int in SIZES.size():
			var of_size: int = window.tally.quests(hero.id, size)
			if of_size > 0:
				parts.append("%d %s" % [of_size, SIZES[size]])
		var split: String = " (%s)" % ", ".join(parts)
		if window.tally.quests(hero.id, QuestDef.Size.PLAIN) == count:
			split = ""
		var noun: String = "quest" if count == 1 else "quests"
		lines.append("%s: %d %s%s" % [hero.def().display_name, count, noun, split])
	if party.skills.any():
		for id: StringName in Content.microskill_ids():
			var rank: String = RankWords.name_of(party.skills.rank(id))
			lines.append("%s: %s" % [Content.microskill(id).display_name, rank])
	return lines


## Has [param values] see all that [method quest_lines] words for [param window].
static func see_quests(values: ShownValues, window: TallyWindow) -> void:
	values.see(window.spans.chosen())
	for hero: Hero in window._simulation.party.heroes:
		values.see(hero.id)
		values.see(window.tally.quests(hero.id))
	var skills: SkillRanks = window._simulation.party.skills
	values.see(skills.any())
	for id: StringName in Content.microskill_ids():
		values.see(skills.rank(id))


## Shows [method quest_lines] on [param labels] when [param values], what they were last made
## from, have changed.
static func show_quests(labels: Array[Label], values: ShownValues, window: TallyWindow) -> void:
	values.begin()
	see_quests(values, window)
	if values.changed():
		show_lines(labels, quest_lines(window))


## Shows [param lines] on [param labels], a line each, and hides the labels left over.
static func show_lines(labels: Array[Label], lines: Array[String]) -> void:
	for i: int in labels.size():
		labels[i].visible = i < lines.size()
		if i < lines.size():
			labels[i].text = lines[i]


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


## True when anything the rows show differs from the last look: the choices, the open hero, the
## heroes and their numbers, their quests, the skills' ranks and the side paths.
func changed() -> bool:
	var measure: Tally.Measure = _window.measures.chosen() as Tally.Measure
	var span: Tally.Span = _window.spans.chosen() as Tally.Span
	_rows_from.begin()
	_rows_from.see(measure)
	_rows_from.see(_window.opened_hero())
	for hero: Hero in _window._simulation.party.heroes:
		_rows_from.see(_window.tally.value(hero.id, measure, span))
	see_quests(_rows_from, _window)
	_rows_from.see(_window.tally.side_paths.changes)
	_rows_from.see(_credited)
	return _rows_from.changed()


## Counts [param event] in the window's [Tally], and notes a blow or heal by the open hero.
func observe(event: SimEvent) -> void:
	_window.tally.observe(event)
	var credited: bool = event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.HEALED
	if credited and event.source_id == _window.opened_hero() and event.source_id >= 0:
		_credited += 1


## Words the span's caption when what it says has changed (the span, the fight, its monsters and
## its whole seconds, or the session's), or when [param again]: what follows the span's name, which
## the lit button over it says, shortened to the window's width ([method shortened]), on its own
## line under the switch; the whole line in its tooltip.
func show_caption(again: bool) -> void:
	if not _caption_changed() and not again:
		return
	worded += 1
	caption = fight_text()
	var label: Label = _window.caption_label
	var named: int = caption.find(": ")
	var after: String = caption.substr(named + 2) if named >= 0 else caption
	# Worded in place: the label keeps the room its row gives it, which sizing it to shorter
	# words would take away.
	var shown: String = shortened(after, label.size.x)
	if label.text != shown:
		label.text = shown
	if _window.tip != null:
		_window.tip.attach(label, caption)


## Counts [param amount] for row [param row]: shown at once when [param at_once] (a new measure,
## span or hero), else rolled to over [constant TallyWindow.ROLL_SECONDS] by [method roll].
func count_row(row: int, amount: int, at_once: bool) -> void:
	while _rolls.size() <= row:
		_rolls.append(EasedValue.new(TallyWindow.ROLL_SECONDS))
		_amounts.append(0)
		_numbers.append(0)
	worded += 1
	_amounts[row] = amount
	if at_once:
		_rolls[row].snap(float(amount))
		_show_number(row, amount)


## Rolls each row's number [param delta] seconds on toward its count; a label is worded only
## when its whole number changes.
func roll(delta: float) -> void:
	for i: int in _rolls.size():
		_rolls[i].advance(float(_amounts[i]), delta)
		_show_number(i, roundi(_rolls[i].value))


## The width of the abilities' name column: the longest name a line can have, an ability's,
## a status's, or a strike's, a heal's or the others' line.
static func ability_name_width() -> int:
	var widest: int = UiText.width("Others")
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		widest = maxi(widest, UiText.width(ability.display_name))
	for named: String in [AbilityCredit.STRIKES, AbilityCredit.HEALS]:
		widest = maxi(widest, UiText.width(named))
	for kind: int in AbilityEffect.Status.size():
		widest = maxi(widest, UiText.width(ShownStatus.status_name(kind)))
	return widest


func _caption_changed() -> bool:
	var simulation: Simulation = _window._simulation
	var span: int = _window.spans.chosen()
	_caption_from.begin()
	_caption_from.see(span)
	_caption_from.see(_window._fight_start)
	_caption_from.see(_window._fight_end)
	_caption_from.see(_window._fight_monsters.size())
	var lasts: int = 0
	if _window._fight_start >= 0 and _window._fight_end < 0:
		lasts = roundi(GamePace.real_of_ticks(simulation.tick - _window._fight_start))
	_caption_from.see(lasts)
	if span == Tally.Span.SESSION:
		_caption_from.see(_window.tally.fights())
		_caption_from.see(floori(GamePace.real_of_ticks(simulation.tick - _window._start_tick)))
	return _caption_from.changed()


## Shows row [param row]'s number as [param shown]: [code]faint[/code] while the hero has none.
func _show_number(row: int, shown: int) -> void:
	if _numbers[row] == shown or row >= _window.value_labels.size():
		return
	_numbers[row] = shown
	var label: Label = _window.value_labels[row]
	label.text = UiFormat.group_thousands(shown)
	var none: bool = shown == 0 and _amounts[row] == 0
	WindowText.set_colour(label, UiColours.FAINT if none else UiColours.BONE)


## The two labels and the bar of an ability's line, found once, as the line is made.
class LineParts:
	extends RefCounted
	var named: Label
	var number: Label
	var bar: UiBar

	## The parts of [param line], as [method TallyParts.ability_line] made it: its children, in
	## this order.
	func _init(line: Control) -> void:
		named = line.get_child(0) as Label
		number = line.get_child(1) as Label
		bar = line.get_child(2) as UiBar

	## Shows [param amount] by [param ability], the bar against the [param largest] line's.
	func fill(ability: String, amount: int, largest: int) -> void:
		named.text = ability
		number.text = UiFormat.group_thousands(amount)
		bar.fraction = float(amount) / largest if largest > 0 else 0.0
