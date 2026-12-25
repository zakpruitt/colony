class_name AwayStory
extends RefCounted
## What the report after time away says: how long the party was away and what changed, as rows
## of a short list, each a label and a value (a number, where there is one), the first how long,
## then a gold row for each pet found, and last, in gold, what waits at the camp;
## and what was gained, the gold and each resource gathered, as numbers ([method gains]), which
## are not among the rows. A row is shown only when there is something to say, and names the part of
## the report it belongs to. [AwayWindow] draws it.

## The parts of the report: where the party went, the counts, what a hero gained, what else happened
## (a sentence) and what waits at the camp.
enum Part { WHERE, COUNT, HERO, NEWS, WAITS }

## The report's title.
const TITLE: String = "While you were away"
## Microskills learned get a row each up to this many, then one "and N more".
const MAX_LEARNED_LINES: int = 4
## The trips' finds get a row each up to this many, then one "and N more finds."
const MAX_FIND_LINES: int = 3
## The id of the gold among [method gains].
const GOLD: StringName = &"gold"


## One row of the story: its label and its value ("" for none).
class Row:
	extends RefCounted

	var label: String
	## The label's UI colour, or &"" for the list's own.
	var tone: StringName = &""
	var value: String
	## A row with a value is a count and one without is news, unless said otherwise.
	var part: Part
	## The hero a hero's row is about, else -1.
	var hero_id: int = -1
	## What a row that waits is about: what [method ShopWindow.show_thing] is given.
	var thing: StringName = &""

	func _init(label_in: String, value_in: String) -> void:
		label = label_in
		value = value_in
		part = Part.NEWS if value.is_empty() else Part.COUNT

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
	made.append(Row.new("Away", duration(report.seconds)))
	_pet_rows(report, made)
	_first_rows(report, made)
	var place := Row.new(where(report), "")
	place.part = Part.WHERE
	made.append(place)
	made.append(Row.new("Slain", UiFormat.group_thousands(report.kills)))
	if report.champions_slain > 0:
		made.append(Row.new("Champions slain", UiFormat.group_thousands(report.champions_slain)))
	if report.wipes > 0:
		var wipes: String = str(report.wipes)
		if report.wipes_out_of_time > 0:
			wipes += " (%d out of time)" % report.wipes_out_of_time
		made.append(Row.new("Wipes", wipes))
	_quest_rows(report, made)
	for hero: Hero in party.heroes:
		var gained: int = report.levels_gained.get(hero.id, 0)
		if gained <= 0:
			continue
		var word: String = "level" if gained == 1 else "levels"
		var levels: String = "+%d %s" % [gained, word]
		var row := Row.new(hero.def().display_name, levels)
		row.part = Part.HERO
		row.hero_id = hero.id
		made.append(row)
	if report.talent_points > 0:
		var plural: String = "" if report.talent_points == 1 else "s"
		var spend := Row.new("%d talent point%s to spend" % [report.talent_points, plural], "")
		spend.tone = UiColours.GOLD
		made.append(spend)
	_learned_rows(report, party, made)
	_rank_rows(report, made)
	for area: StringName in Content.area_ids():
		if report.mastery_ranks.has(area):
			made.append(Row.new(Journal.mastery_line(area, report.mastery_ranks[area]), ""))
	if report.upgrades_bought > 0:
		made.append(Row.new("Upgrades bought", str(report.upgrades_bought)))
	_works_rows(report, made)
	return made


## The trips ended and what they found, the batches fired and the draughts run out, then, in
## gold, what waits at the camp and the requests of the board done.
static func _works_rows(report: AwayReport, made: Array[Row]) -> void:
	if report.trips_ended == 1:
		made.append(Row.new("A hero came back from gathering.", ""))
	elif report.trips_ended > 1:
		var back: String = UiFormat.group_thousands(report.trips_ended)
		made.append(Row.new("%s heroes came back from gathering." % back, ""))
	_find_rows(report, made)
	for id: StringName in Content.workshop_ids():
		var count: int = report.batches_made.get(id, 0)
		if count > 0:
			made.append(
				Row.new(made_line(Content.workshop(id), count, report.material_made[id]), "")
			)
	for id: StringName in report.draughts_spent:
		var spent: DraughtDef = Content.draught(id)
		if spent != null:
			made.append(Row.new(DraughtWords.ran_out_line(spent), ""))
	for id: StringName in report.buildable_workshops:
		var build: String = "The %s can be built." % Content.workshop(id).display_name.to_lower()
		made.append(_waiting(build, id))
	for id: StringName in report.idle_workshops:
		var idle: String = "The %s stands idle." % Content.workshop(id).display_name.to_lower()
		made.append(_waiting(idle, id))
	if report.draught_waits:
		made.append(_waiting(DraughtWords.CAN_POUR, CampStrip.DRAUGHT))
	if report.trader_here:
		made.append(_waiting(TradeWords.IS_HERE, CampReadings.TRADER))
	for id: StringName in Content.great_work_ids():
		if report.stages_payable.has(id):
			var def: GreatWorkDef = Content.great_work(id)
			var next: String = def.stage_names[report.stages_payable[id]]
			made.append(_waiting("%s's %s can be built." % [def.display_name, next], id))
	if report.requests_done == 1:
		made.append(_waiting("A request on the board is done.", CampReadings.BOARD))
	elif report.requests_done > 1:
		var done: String = UiFormat.group_thousands(report.requests_done)
		made.append(_waiting("%s requests on the board are done." % done, CampReadings.BOARD))


## A row for each of the first [constant MAX_FIND_LINES] finds the trips brought
## ([method TripTale.found_text]), then one for the rest: [code]and 2 more finds.[/code]
static func _find_rows(report: AwayReport, made: Array[Row]) -> void:
	var classes: Array[StringName] = Content.hero_class_ids()
	var finds: Array[StringName] = Content.find_ids()
	var areas: Array[StringName] = Content.area_ids()
	var told: int = 0
	for found: Vector3i in report.finds:
		if told == MAX_FIND_LINES:
			break
		if found.x < 0 or found.x >= classes.size() or found.y < 0 or found.y >= finds.size():
			continue
		if found.z < 0 or found.z >= areas.size():
			continue
		var def: HeroClassDef = Content.hero_class(classes[found.x])
		made.append(Row.new(TripTale.found_text(def, finds[found.y], areas[found.z]), ""))
		told += 1
	var rest: int = report.finds.size() - told
	if rest == 1:
		made.append(Row.new("and 1 more find.", ""))
	elif rest > 1:
		made.append(Row.new("and %s more finds." % UiFormat.group_thousands(rest), ""))


## What workshop [param def] made in [param batches] batches coming to [param amount], in its own
## words: [code]The apothecary brewed 3 batches: 18 tonics.[/code]
static func made_line(def: WorkshopDef, batches: int, amount: int) -> String:
	var said: String = (
		"a batch" if batches == 1 else "%s batches" % UiFormat.group_thousands(batches)
	)
	var plural: String = Content.material(def.output).plural
	return (
		"The %s %s %s: %s %s."
		% [def.display_name.to_lower(), def.worked, said, UiFormat.group_thousands(amount), plural]
	)


## A row of [param label] alone, in gold: [param thing] waits at the camp.
static func _waiting(label: String, thing: StringName) -> Row:
	var row := Row.new(label, "")
	row.tone = UiColours.GOLD
	row.part = Part.WAITS
	row.thing = thing
	return row


## Guardians slain, quests done with how many were fine and grand and the best of them, quests
## missed, and the microskill the misses needed most;
## then the caches opened and the kind of gate passed most often for want of a microskill.
static func _quest_rows(report: AwayReport, made: Array[Row]) -> void:
	if report.guardians_slain > 0:
		made.append(Row.new("Guardians slain", UiFormat.group_thousands(report.guardians_slain)))
		var deepest: String = (
			Content.monster(report.deepest_guardian).display_name
			if report.deepest_guardian != &""
			else "?"
		)
		made.append(Row.new("Furthest guardian", deepest))
	if report.quests_done > 0:
		var done: String = UiFormat.group_thousands(report.quests_done)
		var bigger: PackedStringArray = []
		if report.quests_fine > 0:
			bigger.append("%s fine" % UiFormat.group_thousands(report.quests_fine))
		if report.quests_grand > 0:
			bigger.append("%s grand" % UiFormat.group_thousands(report.quests_grand))
		if not bigger.is_empty():
			done += " (%s)" % ", ".join(bigger)
		made.append(Row.new("Quests done", done))
		_best_find_row(report, made)
	if report.quests_missed > 0:
		made.append(Row.new("Quests missed", UiFormat.group_thousands(report.quests_missed)))
		if report.most_needed_microskill != &"":
			var skill: String = Content.microskill(report.most_needed_microskill).display_name
			made.append(Row.new("Most needed:", skill))
	if report.caches_opened > 0:
		made.append(Row.new("Caches opened", UiFormat.group_thousands(report.caches_opened)))
	var gate: GateDef = Content.gate(report.most_sealed_gate)
	if gate != null and report.gates_sealed > 0:
		made.append(Row.new(SidePathWords.passed(gate, report.gates_sealed), ""))


## The best single quest done: [code]Best find: a grand Locked Chest, 4,120 gold[/code], in gold
## when it was a grand one.
static func _best_find_row(report: AwayReport, made: Array[Row]) -> void:
	var ids: Array[StringName] = Content.quest_ids()
	var best: Vector3i = report.best_find
	if best.x < 0 or best.x >= ids.size():
		return
	var quest: QuestDef = Content.quest(ids[best.x])
	var found: String = UiFormat.with_article(Journal.sized(quest.display_name, best.y))
	var paid: String = "gold" if quest.reward == QuestDef.Reward.GOLD else "XP each"
	var row := Row.new("Best find: %s, %s %s" % [found, UiFormat.group_thousands(best.z), paid], "")
	if best.y == QuestDef.Size.GRAND:
		row.tone = UiColours.GOLD
	made.append(row)


## A row for each rank a skill reached: [code]Lockpicker reached Adept[/code].
static func _rank_rows(report: AwayReport, made: Array[Row]) -> void:
	var ids: Array[StringName] = Content.microskill_ids()
	for ranked: Vector2i in report.skill_ranks:
		if ranked.x >= 0 and ranked.x < ids.size():
			made.append(Row.new(SkillGoals.reached(ids[ranked.x], ranked.y), ""))


## A gold row for each pet found: [code]Found Wick, dropped by a Wraith[/code].
static func _pet_rows(report: AwayReport, made: Array[Row]) -> void:
	var pets: Array[StringName] = Content.pet_ids()
	var monsters: Array[StringName] = Content.monster_ids()
	for found: Vector2i in report.pets_found:
		if found.x < 0 or found.x >= pets.size() or found.y < 0 or found.y >= monsters.size():
			continue
		var row := Row.new(PetsTab.away_line(pets[found.x], monsters[found.y]), "")
		row.tone = UiColours.GOLD
		made.append(row)


## A row for each resource gathered for the first time, which the journal did not see.
static func _first_rows(report: AwayReport, made: Array[Row]) -> void:
	for id: StringName in report.resources_first:
		var from: String = PlaceText.area_name(Content.area_of_resource(id))
		var first: String = "First %s, from %s" % [ResourceIcon.plural(id), from]
		made.append(Row.new(first, ""))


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
		made.append(Row.new("%s learned %s" % [who, skill], ""))
	var rest: int = report.microskills_learned.size() - shown
	if rest > 0:
		made.append(Row.new("and %d more" % rest, ""))
