class_name Paragon
extends RefCounted
## One hero's paragon points: the points its level earns, those it has put into each
## [enum TrainingDef.Stat], and the factor each stat's points give. A field of [Hero].

## The hero these points are of, held weakly: the hero holds this, and a strong reference both
## ways would keep the two alive for ever.
var _hero: WeakRef
var _def: HeroClassDef
## The points spent, by [enum TrainingDef.Stat]; stats with none left out.
var _ranks: Dictionary[int, int] = {}
## The factor of each stat in [member _ranks], worked out as its points change.
var _factors: Dictionary[int, float] = {}


## The paragon points of [param hero], none spent.
func _init(hero: Hero) -> void:
	_hero = weakref(hero)
	_def = hero.def()


## The paragon points the hero has earned and not spent; 0, with an error, once the hero is gone.
func points() -> int:
	var hero: Hero = _hero.get_ref()
	if hero == null:
		push_error("Paragon.points: its hero is gone")
		return 0
	var spent: int = 0
	for stat: int in _ranks:
		spent += _ranks[stat]
	return maxi(TalentRules.paragon_at(_def, hero.level) - spent, 0)


## The points the hero has put into [param stat].
func rank(stat: TrainingDef.Stat) -> int:
	return _ranks.get(stat, 0)


## Puts up to [param count] unspent points into [param stat]. Returns how many went in.
func spend(stat: TrainingDef.Stat, count: int = 1) -> int:
	var spent: int = mini(points(), count)
	if spent <= 0 or TalentRules.stat_def(stat) == null:
		return 0
	_ranks[stat] = rank(stat) + spent
	_count(stat)
	return spent


## Sets the points in [param stat] directly (loading a save, tests), with no checks but that a
## rank below 1 is none.
func set_rank(stat: TrainingDef.Stat, to: int) -> void:
	if to <= 0:
		_ranks.erase(stat)
	else:
		_ranks[stat] = to
	_count(stat)


## The factor the points in [param stat] give: 1 plus each point's [member TrainingDef.per_rank];
## 1.0 with none.
func multiplier(stat: TrainingDef.Stat) -> float:
	return _factors.get(stat, 1.0)


## True while no point is spent.
func is_empty() -> bool:
	return _ranks.is_empty()


## Works out the factor of [param stat] from its points, after they change.
func _count(stat: TrainingDef.Stat) -> void:
	var stat_rank: int = rank(stat)
	var def_of_stat: TrainingDef = TalentRules.stat_def(stat)
	if stat_rank == 0 or def_of_stat == null:
		_factors.erase(stat)
	else:
		_factors[stat] = 1.0 + stat_rank * def_of_stat.per_rank
