extends CrowdedFightFixture
## Acceptance tests for specs/296-a-fight-you-can-read/spec.md, one per requirement.
##
## R1 to R3 play a grown party's fights in Old Crypt frame by frame, with the effects on them; R4
## works the glow's sum out from the shader's own words, as no picture is drawn headless.

const SEED: int = 7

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
	var first: FxText = _name_alone()
	var place: Rect2 = first.rect()
	_world.fx.remove(first)
	var number: FxText = _number_on(place, 1.0)
	assert_true(number.rect().intersects(place), "setup: a number where the name would be")
	_name_over(KNIGHT)
	var again: FxText = _names_showing()[0]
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
