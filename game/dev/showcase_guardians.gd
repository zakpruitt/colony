class_name ShowcaseGuardians
extends RefCounted
## The guardians' moves of the [Showcase], a moment each: the party is put before the guardian
## that has the move and walks in; [constant SETTLE_SECONDS] into the fight the move is made ready,
## so its wind-up, its landing and what it leaves are seen without the wait for its cooldown.
## Nobody falls while it is watched. Seen once the move has landed. Its rows in
## [constant Showcase.ROWS] name &"guardians", which the showcase hands here rather than to
## [ShowcaseMoments].

## How many levels over the guardian's stage the party is: nobody falls to one landing.
const LEVELS_OVER: int = 8
## Seconds of the fight before the move is made ready: the front is at its place by then.
const SETTLE_SECONDS: float = 0.8

var _move: StringName = &""
var _met_at: float = -1.0
var _made_ready: bool = false


## Puts the party before the guardian whose move is [param move].
func begin(moments: ShowcaseMoments, move: StringName) -> void:
	_move = move
	_met_at = -1.0
	_made_ready = false
	var area: AreaDef = area_of(move)
	moments.cuts.settle_now()
	moments.cuts.cut_to_area(area.id)
	for hero: Hero in moments.main.simulation.party.heroes:
		moments.cuts.set_level(hero, area.level_at(area.guardian_stage) + LEVELS_OVER)
	moments.cuts.cut_to_depth(area.guardian_stage, area.guardian_stage + 1)
	moments.cuts.cut_to_guardian()


## True once the move has landed, told of [param event] (null: the frame's state),
## [param moment_time] the seconds the moment has shown.
func watch(moments: ShowcaseMoments, event: SimEvent, moment_time: float) -> bool:
	if event != null:
		return event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == _move
	var guardian: Combatant = GuardianSpacing.fighting_guardian(moments.main.simulation)
	if guardian == null:
		return false
	if _met_at < 0.0:
		_met_at = moment_time
	var battle: Battle = moments.main.simulation.expedition.battle
	guardian.health = guardian.max_health
	for hero: Combatant in battle.heroes:
		if hero.is_alive():
			hero.health = hero.max_health
	if not _made_ready and moment_time - _met_at >= SETTLE_SECONDS:
		_made_ready = true
		guardian.action_ready_tick[_move] = battle.tick
	return false


## The area whose guardian has the move [param move], or null.
static func area_of(move: StringName) -> AreaDef:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		if Content.monster(area.guardian).abilities.has(move):
			return area
	return null
