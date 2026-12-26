class_name GoalsFixture
extends HudFixture
## A test of the goals the HUD shows: the party put where goals of its own stand, and heroes strong
## enough to have no goal but the one asked for.

## A level at which a hero has learned every microskill its class teaches.
const STRONG_LEVEL: int = 40


## Puts the party on stage [param depth], [param deepest] the deepest it has been and
## [param stable] the last it holds, auto-push on, and lets any goal finished by the jump have its
## moment and go.
func _situation(depth: int, deepest: int, stable: int) -> void:
	put_on_stage(_sim, depth, deepest, stable)
	_sim.expedition.auto_push = true
	_hud.advance(STEP)
	_past_celebration()


## Lets a goal that has just been reached have its moment and go.
func _past_celebration() -> void:
	_hud.advance(STEP)
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)


## The first hero whose class learns a microskill above level 1, and the lowest such level.
func _learner() -> Array:
	for hero: Hero in _sim.party.heroes:
		var above: Array[int] = hero.def().microskill_levels.filter(
			func(level: int) -> bool: return level > 1
		)
		if not above.is_empty():
			return [hero, above.min()]
	return []
