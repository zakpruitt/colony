class_name CrowdedFightFixture
extends PlayFixture
## A test of the words over a fight: the names of abilities and the numbers of the blows.
##
## For a crowded one, [method _grown] raises any four heroes and brings them to four monsters or
## more, and [method _count_crossings] plays it frame by frame and counts the names that lie over
## one another and over numbers; the counts add up over fights until [method _count_anew]. For one
## name alone, [method _name_alone] tells it and [method _number_on] lays a number on it.

const KNIGHT: int = 1
const LEVEL: int = 34
## The fights the words are counted in: one alone is as crowded as its dice have it.
const COUNTED_SEEDS: Array[int] = [4, 5, 6, 7, 8, 9]
const FIGHT_TICKS: int = 260
## The share of the smaller of two boxes that counts as covering it.
const COVERED: float = 0.1

## What [method _count_crossings] counted: frames with a name showing beside a number, and those
## in which two names, or a name and a number, lay over one another.
var _looked: int = 0
var _names_crossed: int = 0
var _numbers_crossed: int = 0
var _named: int = 0
## The longest one name lay over another without a break, in seconds.
var _longest_crossed: float = 0.0
## The furthest above its fighter's head a name's foot was as it appeared, in pixels.
var _furthest: float = 0.0

# --- A crowded fight -----------------------------------------------------------


## A party of [param classes], one hero for each role, at LEVEL with their talents spent, in a fight
## of four monsters or more.
func _grown(seed_value: int, classes: Array[StringName] = Party.STARTING_CLASSES) -> Simulation:
	var sim := Simulation.new(seed_value)
	for class_id: StringName in classes:
		if not sim.party.has_class(class_id):
			stand_in(sim.party, class_id)
	for hero: Hero in sim.party.heroes:
		hero.gain_xp(Hero.xp_for_level(LEVEL) - hero.xp)
	TalentSpender.spend(sim)
	for hero: Hero in sim.party.heroes:
		hero.health = hero.max_health()
	sim.expedition.travel.open[&"old_crypt"] = true
	sim.set_auto_push(false)
	sim.set_destination(&"old_crypt", 3)
	for i: int in 40000:
		sim.step()
		var battle: Battle = sim.expedition.battle
		if sim.expedition.area == &"old_crypt" and battle != null and battle.monsters.size() >= 4:
			break
	sim.drain_events()
	return sim


## What is counted from here on is counted from nothing.
func _count_anew() -> void:
	_looked = 0
	_names_crossed = 0
	_numbers_crossed = 0
	_named = 0
	_longest_crossed = 0.0
	_furthest = 0.0


## Plays FIGHT_TICKS and counts, each frame, the words that lie over one another.
func _count_crossings() -> void:
	# Frames on end in which two names have lain over one another, by the pair's orders.
	var together: Dictionary[Vector2i, int] = {}
	for i: int in FIGHT_TICKS * FRAMES_PER_TICK:
		_play_frame()
		var names: Array[FxText] = _names_showing()
		if names.is_empty():
			together.clear()
			continue
		_named += 1
		for text: FxText in names:
			var fighter: CharacterSprite = _world.character(text.follow_id)
			if fighter != null and text.age < 0.05:
				var head: float = SpriteBounds.body_rect(fighter).position.y
				_furthest = maxf(_furthest, head - text.rect().end.y)
		var before: Dictionary[Vector2i, int] = together
		together = {}
		for a: int in names.size():
			for b: int in a:
				if _covers(names[a], names[b]):
					var pair := Vector2i(names[a].order, names[b].order)
					together[pair] = before.get(pair, 0) + 1
					_longest_crossed = maxf(_longest_crossed, together[pair] * STEP)
		_names_crossed += int(not together.is_empty())
		var numbers: Array[FxText] = _fx.texts().filter(
			func(text: FxText) -> bool: return text.kind in [&"damage", &"heal"]
		)
		if numbers.is_empty():
			continue
		_looked += 1
		var crossed: bool = false
		for text: FxText in names:
			for number: FxText in numbers:
				crossed = crossed or _covers(text, number)
		_numbers_crossed += int(crossed)


func _covers(one: FxText, other: FxText) -> bool:
	var a: Rect2 = one.rect()
	var b: Rect2 = other.rect()
	return a.intersection(b).get_area() > COVERED * minf(a.get_area(), b.get_area())


# --- One name ------------------------------------------------------------------


## The name over the Knight as it uses its first ability now, every other name and every number
## taken away first.
func _name_alone() -> FxText:
	for node: Node2D in _world.fx.nodes(&"ability_name") + _world.fx.nodes(&"combat_text"):
		_world.fx.remove(node)
	_name_over(KNIGHT)
	return _names_showing()[0]


## A text of [param kind] that stands still on the middle of [param box] for [param seconds].
func _number_on(box: Rect2, seconds: float, kind: StringName = &"damage") -> FxText:
	var number: FxText = _fx.new_text(kind)
	number.text = "138"
	number.scale_factor = 2
	number.life = seconds
	number.start(Vector2(box.get_center().x, box.end.y))
	_fx.show_text(number)
	return number
