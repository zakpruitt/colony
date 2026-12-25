class_name SkillGoals
extends RefCounted
## The goals about the party's skills: the one it goes without though quests keep asking for it
## ([method missing]), and the one nearest its next rank ([method next_rank]). [Goals] gives it the
## events and places its goals among the others.

## Quests passed for want of a skill before a goal says so, and how many of them one counts as, by
## its [enum QuestDef.Size].
const PASSES: int = 3
const COUNTS_AS: Array[int] = [1, 1, 3]

## Moves on whenever a quest is counted: what [Goals] watches.
var changes: int = 0

var _simulation: Simulation
## The quests passed for want of each skill since a hero going down last held it, by size.
var _passed: Dictionary[StringName, Array] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## Counts [param event] when it is a quest passed, or a hazard sprung, for want of a skill no hero
## going down holds.
func observe(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.QUEST_MISSED:
		return
	var ids: Array[StringName] = Content.microskill_ids()
	if event.amount < 0 or event.amount >= ids.size() or _holder(ids[event.amount]) != null:
		return
	var by_size: Array = _passed.get_or_add(ids[event.amount], [0, 0, 0])
	by_size[event.grade] += 1
	changes += 1


## The goal for the skill the party goes without that it passed the most for
## ([constant COUNTS_AS]), once that is [constant PASSES]; else null, as when no skill is
## [method doubled].
## Forgets the count of every skill a hero going down holds.
func missing() -> Goals.Goal:
	var best: StringName = &""
	var most: int = PASSES - 1
	for id: StringName in Content.microskill_ids():
		if _holder(id) != null:
			_passed.erase(id)
		var weight: int = 0
		for size: int in COUNTS_AS.size():
			weight += _count(id, size) * COUNTS_AS[size]
		if weight > most:
			most = weight
			best = id
	var spare: Hero = _spare_for(best) if best != &"" else null
	if spare == null:
		return null
	var skill: String = Content.microskill(best).display_name
	var grand: int = _count(best, QuestDef.Size.GRAND)
	var passed: int = grand
	for size: QuestDef.Size in [QuestDef.Size.PLAIN, QuestDef.Size.FINE]:
		passed += _count(best, size)
	var goal := Goals.Goal.new(
		"missing/%s" % best,
		Goals.Kind.MICROSKILL,
		(
			"Nobody is %s: %d quest%s passed"
			% [UiFormat.with_article(skill), passed, "" if passed == 1 else "s"]
		),
		-1.0,
		"%d grand" % grand if grand > 0 else "",
		"Give a hero going down %s, and quests like those are done." % skill
	)
	goal.skill = best
	goal.hero_id = spare.id
	return goal


## The goal for the skill with the least practice to go to its next rank, of those the heroes
## going down hold, the first in formation on a tie; null when all are at the last.
func next_rank() -> Goals.Goal:
	var ranks: SkillRanks = _simulation.party.skills
	var best: Hero = null
	var least: int = 0
	for hero: Hero in _simulation.party.heroes:
		var next: int = ranks.next_at(hero.skill)
		var left: int = next - ranks.practice(hero.skill)
		if next >= 0 and (best == null or left < least):
			best = hero
			least = left
	if best == null:
		return null
	var rank: int = ranks.rank(best.skill)
	var progress: Vector2i = RankWords.progress(ranks, best.skill)
	var skill: String = Content.microskill(best.skill).display_name
	var goal := Goals.Goal.new(
		"rank/%s/%d" % [best.skill, rank + 1],
		Goals.Kind.MICROSKILL,
		"%s: %d more to %s" % [skill, least, RankWords.name_of(rank + 1)],
		float(progress.x) / progress.y,
		"practice %d of %d" % [ranks.practice(best.skill), ranks.next_at(best.skill)],
		"Every quest done and gate opened by %s is practice, a bigger quest more." % skill
	)
	goal.skill = best.skill
	goal.hero_id = best.id
	goal.target = rank + 1
	goal.met = reached(best.skill, rank + 1)
	goal.done = goal.met
	return goal


## True when [param goal], one of these, asked for a rank its skill now has.
func is_reached(goal: Goals.Goal) -> bool:
	return goal.target > 0 and _simulation.party.skills.rank(goal.skill) >= goal.target


## True when two heroes of [param party] going down have learned the same skill, so one of them
## could take up a skill the party lacks; with none doubled that would leave another out.
static func doubled(party: Party) -> bool:
	return party.heroes.any(_shares.bind(party))


## [param skill_id] at [param rank], in words: [code]Lockpicker reached Adept[/code].
static func reached(skill_id: StringName, rank: int) -> String:
	return "%s reached %s" % [Content.microskill(skill_id).display_name, RankWords.name_of(rank)]


func _count(skill: StringName, size: int) -> int:
	return _passed[skill][size] if _passed.has(skill) else 0


## The first hero going down that holds [param skill], learned or not, or null.
func _holder(skill: StringName) -> Hero:
	for hero: Hero in _simulation.party.heroes:
		if hero.skill == skill:
			return hero
	return null


## The hero who could take up [param skill] with no skill left out: of those going down who share
## theirs, the one whose class's natural skill it is, or the first; null when none share.
func _spare_for(skill: StringName) -> Hero:
	var first: Hero = null
	for hero: Hero in _simulation.party.heroes:
		if not _shares(hero, _simulation.party):
			continue
		if hero.def().natural_skill() == skill:
			return hero
		if first == null:
			first = hero
	return first


## True when [param hero] and another of [param party] going down have both learned the skill it
## holds: a hero holds its class's own from the start, before it can use it.
static func _shares(hero: Hero, party: Party) -> bool:
	for other: Hero in party.heroes:
		if other != hero and other.skill == hero.skill and other.has_microskill(hero.skill):
			return hero.has_microskill(hero.skill)
	return false
