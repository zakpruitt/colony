class_name AwayStory
extends RefCounted
## What the report after time away says: how long the party was away and what changed, as rows
## of a short list, each a label and a value (a number, where there is one), the first how long;
## and what was gained, the gold and each resource gathered, as numbers ([method gains]), which
## are not among the rows. A row is shown only when there is something to say. [AwayWindow] draws
## it. A row's colour says no state: gold for what was gained, [code]soft[/code] for a loss or a
## miss, whose words say so, a hero's name in its class's colour.

## The report's title.
const TITLE: String = "While you were away"
## Microskills learned get a row each up to this many, then one "and N more".
const MAX_LEARNED_LINES: int = 4
## The id of the gold among [method gains].
const GOLD: StringName = &"gold"


## One row of the story: its label, its value ("" for none) and its colour.
class Row:
	extends RefCounted

	var label: String
	var value: String
	var colour: StringName
	## The label's own colour, where it is not the row's: a hero's name in its class's.
	var label_colour: StringName

	func _init(
		label_in: String, value_in: String, colour_in: StringName, named_in: StringName = &""
	) -> void:
		label = label_in
		value = value_in
		colour = colour_in
		label_colour = colour_in if named_in == &"" else named_in

	## The row as one line of text: the label, then the value.
	func text() -> String:
		return label if value.is_empty() else "%s %s" % [label, value]


## One thing gained: gold ([constant GOLD]) or a resource's id, and how much.
class Gain:
	extends RefCounted

	var id: StringName
	var count: int

	func _init(id_in: StringName, count_in: int) -> void:
		id = id_in
		count = count_in


## What [param report] says was gained, in the purse's order: the gold, then each resource
## gathered (none of a resource that was not).
static func gains(report: AwayReport) -> Array[Gain]:
	var made: Array[Gain] = [Gain.new(GOLD, report.gold_gained)]
	for id: StringName in Content.resource_ids():
		var gained: int = report.resources_gained.get(id, 0)
		if gained > 0:
			made.append(Gain.new(id, gained))
	return made


## Where the party was and is: "Mossy Hollow 3", "Mossy Hollow 3 to 5", or "Mossy
## Hollow 5 to The Claypits 1".
static func where(report: AwayReport) -> String:
	var after: String = PlaceText.of(report.area_after, report.depth_after)
	if report.area_after != report.area_before:
		return "%s to %s" % [PlaceText.of(report.area_before, report.depth_before), after]
	if report.depth_after == report.depth_before:
		return after
	return "%s to %d" % [PlaceText.of(report.area_before, report.depth_before), report.depth_after]


## [param seconds] as hours and minutes: "8h 0m", "1h 5m", "30m".
static func duration(seconds: float) -> String:
	var minutes: int = floori(seconds / 60.0)
	if minutes < 60:
		return "%dm" % minutes
	return "%dh %dm" % [minutes / 60, minutes % 60]


## The rows telling of [param report], in order; [param party] names the heroes.
static func rows(report: AwayReport, party: Party) -> Array[Row]:
	var made: Array[Row] = []
	var gold: StringName = UiColours.GOLD
	var bone: StringName = UiColours.BONE
	made.append(Row.new("Away", duration(report.seconds), bone))
	_first_rows(report, made)
	made.append(Row.new(where(report), "", bone))
	made.append(Row.new("Slain", UiFormat.group_thousands(report.kills), bone))
	made.append(Row.new("Wipes", str(report.wipes), UiColours.SOFT))
	_quest_rows(report, made)
	for hero: Hero in party.heroes:
		var gained: int = report.levels_gained.get(hero.id, 0)
		var word: String = "level" if gained == 1 else "levels"
		var colour: StringName = gold if gained > 0 else UiColours.SOFT
		var levels: String = "+%d %s" % [gained, word]
		made.append(Row.new(hero.def().display_name, levels, colour, ClassTint.of(hero)))
	_learned_rows(report, party, made)
	if report.upgrades_bought > 0:
		made.append(Row.new("Upgrades bought", str(report.upgrades_bought), bone))
	return made


## Guardians slain, quests done and missed, and the microskill the misses needed most;
## then the caches opened and the kind of gate passed most often for want of a microskill.
static func _quest_rows(report: AwayReport, made: Array[Row]) -> void:
	var gold: StringName = UiColours.GOLD
	var soft: StringName = UiColours.SOFT
	if report.guardians_slain > 0:
		made.append(
			Row.new("Guardians slain", UiFormat.group_thousands(report.guardians_slain), gold)
		)
		var deepest: String = (
			Content.monster(report.deepest_guardian).display_name
			if report.deepest_guardian != &""
			else "?"
		)
		made.append(Row.new("Furthest guardian", deepest, gold))
	if report.quests_done > 0:
		made.append(Row.new("Quests done", UiFormat.group_thousands(report.quests_done), gold))
	if report.quests_missed > 0:
		made.append(Row.new("Quests missed", UiFormat.group_thousands(report.quests_missed), soft))
		if report.most_needed_microskill != &"":
			var skill: String = Content.microskill(report.most_needed_microskill).display_name
			made.append(Row.new("Most needed:", skill, soft))
	if report.caches_opened > 0:
		made.append(Row.new("Caches opened", UiFormat.group_thousands(report.caches_opened), gold))
	var gate: GateDef = Content.gate(report.most_sealed_gate)
	if gate != null and report.gates_sealed > 0:
		made.append(Row.new(SidePathWords.passed(gate, report.gates_sealed), "", soft))


## A row for each resource gathered for the first time, which the journal did not see.
static func _first_rows(report: AwayReport, made: Array[Row]) -> void:
	for id: StringName in report.resources_first:
		var from: String = PlaceText.area_name(Content.area_of_resource(id))
		var first: String = "First %s, from %s" % [ResourceIcon.plural(id), from]
		made.append(Row.new(first, "", UiColours.GOLD))


## One row per microskill learned, at most [constant MAX_LEARNED_LINES], then "and N more".
static func _learned_rows(report: AwayReport, party: Party, made: Array[Row]) -> void:
	var ids: Array[StringName] = Content.microskill_ids()
	var shown: int = mini(report.microskills_learned.size(), MAX_LEARNED_LINES)
	for i: int in shown:
		var learned: Vector2i = report.microskills_learned[i]
		var hero: Hero = party.hero(learned.x)
		var who: String = hero.def().display_name if hero != null else "A hero"
		var skill: String = (
			Content.microskill(ids[learned.y]).display_name
			if learned.y >= 0 and learned.y < ids.size()
			else "?"
		)
		var tint: StringName = ClassTint.of(hero) if hero != null else UiColours.GOLD
		made.append(Row.new("%s learned %s" % [who, skill], "", UiColours.GOLD, tint))
	var rest: int = report.microskills_learned.size() - shown
	if rest > 0:
		made.append(Row.new("and %d more" % rest, "", UiColours.SOFT))
