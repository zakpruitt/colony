extends PlayFixture
## Acceptance tests for specs/296-a-fight-you-can-read/spec.md, one per requirement.
##
## R1 to R3 play a grown party's fights in Old Crypt frame by frame, with the effects on them; R4
## works the glow's sum out from the shader's own words, as no picture is drawn headless.

const SEED: int = 7
## The fights the words are counted in: one alone is as crowded as its dice have it.
const COUNTED_SEEDS: Array[int] = [4, 5, 6, 7, 8, 9]
const LEVEL: int = 34
const KNIGHT: int = 1
const FIGHT_TICKS: int = 260
## The share of the smaller of two boxes that counts as covering it.
const COVERED: float = 0.1

## What [method _count_crossings] counted: frames with a name showing beside a number, and those
## in which two names, or a name and a number, lay over one another.
var _looked: int = 0
var _names_crossed: int = 0
var _numbers_crossed: int = 0
var _named: int = 0
## The furthest above its fighter's head a name's foot was as it appeared, in pixels.
var _furthest: float = 0.0


## The Knight, the Rogue, the Mage and the Cleric, whose fights the shares below were measured in,
## at LEVEL with their talents spent, in a fight of four monsters or more.
func _grown(seed_value: int = SEED) -> Simulation:
	var sim := Simulation.new(seed_value)
	stand_in(sim.party, &"mage", BARD_PLACE)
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


## Plays FIGHT_TICKS and counts, each frame, the words that lie over one another.
func _count_crossings() -> void:
	for i: int in FIGHT_TICKS * FRAMES_PER_TICK:
		_play_frame()
		var names: Array[FxText] = []
		names.assign(_world.fx.nodes(&"ability_name"))
		if names.is_empty():
			continue
		_named += 1
		for text: FxText in names:
			var fighter: CharacterSprite = _world.character(text.follow_id)
			if fighter != null and text.age < 0.05:
				var head: float = SpriteBounds.body_rect(fighter).position.y
				_furthest = maxf(_furthest, head - text.rect().end.y)
		var crossed: bool = false
		for a: int in names.size():
			for b: int in a:
				crossed = crossed or _covers(names[a], names[b])
		_names_crossed += int(crossed)
		var numbers: Array[FxText] = _fx.texts().filter(
			func(text: FxText) -> bool: return text.kind in [&"damage", &"heal"]
		)
		if numbers.is_empty():
			continue
		_looked += 1
		crossed = false
		for text: FxText in names:
			for number: FxText in numbers:
				crossed = crossed or _covers(text, number)
		_numbers_crossed += int(crossed)


func _covers(one: FxText, other: FxText) -> bool:
	var a: Rect2 = one.rect()
	var b: Rect2 = other.rect()
	return a.intersection(b).get_area() > COVERED * minf(a.get_area(), b.get_area())


# --- R1, R2 --------------------------------------------------------------------


func test_r1_r2_words_apart() -> void:
	var asked: int = 0
	var lost: int = 0
	for seed_value: int in COUNTED_SEEDS:
		_show(_grown(seed_value), true)
		_count_crossings()
		asked += _fx.numbers.asked
		lost += _fx.numbers.lost
	assert_gt(_named, 300 * COUNTED_SEEDS.size(), "abilities were named")
	assert_gt(_looked, 200 * COUNTED_SEEDS.size(), "beside numbers")
	assert_lte(_names_crossed * 50, _named, "R1: no name covers another past a moment")
	assert_lte(_numbers_crossed * 3, _looked, "R2: nor, most of the time, a number")
	assert_lte(_furthest, 56.0, "and each name stays by its fighter's head")
	assert_lte(lost * 50, asked, "and the blows still have numbers")


func test_r2_a_name_starts_beside_a_number() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	for node: Node2D in _world.fx.nodes(&"ability_name") + _world.fx.nodes(&"combat_text"):
		_world.fx.remove(node)
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, KNIGHT, KNIGHT, 0)
	used.ability_id = Content.hero_class(&"knight").abilities[0]
	_world.sim_event.emit(used)
	var first := _world.fx.nodes(&"ability_name")[0] as FxText
	var place: Rect2 = first.rect()
	_world.fx.remove(first)
	var number: FxText = _fx.new_text(&"damage")
	number.text = "138"
	number.scale_factor = 2
	number.life = 1.0
	number.start(Vector2(place.get_center().x, place.end.y))
	_fx.show_text(number)
	assert_true(number.rect().intersects(place), "setup: a number where the name would be")
	_world.sim_event.emit(used)
	var again := _world.fx.nodes(&"ability_name")[0] as FxText
	assert_false(again.rect().intersects(number.rect()), "the name starts clear of it")


# --- R3 ------------------------------------------------------------------------


func test_r3_coins_behind_the_fighters() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.GOLD_GAINED), "gold is won")
	var coins: Array[FxCoin] = _fx.coins()
	assert_gt(coins.size(), 0, "and spills as coins")
	if coins.is_empty():
		return
	var coin: FxCoin = coins[0]
	assert_lt(_absolute_z(coin), World.DEEPGLOW_Z, "a spilt coin is behind every figure")
	assert_gt(_absolute_z(coin), Ambience.DARKNESS_Z, "over the darkness")
	var rested: bool = false
	for i: int in 240:
		if coin.phase == FxCoin.Phase.FLY:
			break
		if coin.phase == FxCoin.Phase.REST:
			rested = true
			assert_lt(_absolute_z(coin), World.DEEPGLOW_Z, "and as it rests")
		_play_frame(false)
	assert_true(rested, "it rested")
	assert_eq(coin.phase, FxCoin.Phase.FLY, "then it flies")
	assert_eq(_absolute_z(coin), World.EFFECTS_Z, "in front of them")


func _absolute_z(item: Node2D) -> int:
	if not item.z_as_relative:
		return item.z_index
	return item.z_index + (item.get_parent() as CanvasItem).z_index


# --- R4 ------------------------------------------------------------------------


func test_r4_much_light_gives_way() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	var pictures: Array[Node] = main.world.glow.find_children("Glow", "Sprite2D", true, false)
	var picture: Sprite2D = pictures[0] as Sprite2D if pictures.size() == 1 else null
	assert_not_null(picture, "the glow is added by a picture")
	if picture == null:
		return
	var adding := picture.material as ShaderMaterial
	var knee: float = adding.get_shader_parameter(&"knee")
	var limit: float = adding.get_shader_parameter(&"limit")
	assert_eq(knee, WorldGlow.KNEE, "it is told the knee")
	assert_eq(limit, WorldGlow.LIMIT, "and the limit")
	assert_lt(WorldGlow.KNEE, WorldGlow.LIMIT, "light over the knee has room to grow")
	assert_lt(WorldGlow.LIMIT, 0.7, "and the most there is leaves a black figure dark")
	assert_string_contains(adding.shader.code, "peak > knee", "light under the knee is as it was")
