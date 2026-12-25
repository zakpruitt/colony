extends CampFixture
## Spec 288: each rank of the camp gives every hero a little more XP, and the plate says so.

const LORE: StringName = &"deep_lore"


## Everything the colony's upgrades can stand as, built.
static func _raise_all(sim: Simulation) -> void:
	for id: StringName in Content.upgrade_ids():
		if Content.upgrade(id).stat != UpgradeDef.Stat.XP:
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)


func test_r1_each_rank_helps() -> void:
	assert_eq(CampRank.xp_bonus(0), 0.0, "the first gives none")
	assert_almost_eq(CampRank.xp_bonus(1), 0.02, 0.0001)
	assert_almost_eq(CampRank.xp_bonus(CampRank.NAMES.size() - 1), 0.14, 0.0001)
	var upgrades := Upgrades.new()
	assert_eq(upgrades.xp_of(1000), 1000)
	upgrades.standing = 0.14
	assert_eq(upgrades.xp_of(1000), 1140)
	upgrades.set_rank(LORE, 10)
	var lore: float = upgrades.multiplier(UpgradeDef.Stat.XP)
	assert_almost_eq(
		lore, 1.0 + 10 * Content.upgrade(LORE).per_rank, 0.0001, "Deep Lore gives what it says"
	)
	assert_eq(upgrades.xp_of(1000), roundi(1000 * lore * 1.14), "each a factor of its own")


func test_r2_it_follows_the_camp() -> void:
	var sim := Simulation.new(7)
	for i: int in CampRank.COUNT_EVERY:
		sim.step()
	assert_eq(sim.upgrades.standing, 0.0, "a new camp gives nothing")
	_raise_all(sim)
	for i: int in CampRank.COUNT_EVERY:
		sim.step()
	var rank: int = CampRank.now(sim)
	assert_gt(rank, 0, "setup: built past the first rank")
	assert_eq(sim.upgrades.standing, CampRank.xp_bonus(rank))
	var saved: Dictionary = sim.to_save()
	var loaded: Simulation = Simulation.from_save(saved)
	assert_not_null(loaded)
	assert_eq(loaded.upgrades.standing, CampRank.xp_bonus(rank), "from the first moment of a save")


func test_r3_it_says_so() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(id, 0)
	var scene: CampScene = await _opened_camp(main)
	var plate: CampRankPlate = scene.rank_plate
	plate.refresh()
	assert_eq(plate.rank, 0, "setup: the first rank")
	assert_eq(plate.gives_label.text, "", "the first says nothing of what it gives")
	_raise_all(sim)
	plate.refresh()
	var gives: int = plate.rank * 2
	assert_eq(plate.gives_label.text, "+%d%% XP" % gives)
	assert_lt(
		plate.title.position.x + WindowText.ink(plate.title), plate.gives_label.position.x, "apart"
	)
	var said: String = "\n".join(_camp_tip(main, plate))
	assert_string_contains(said, "Rank %d of %d." % [plate.rank + 1, CampRank.NAMES.size()])
	assert_string_contains(said, "Every hero earns %d%% more XP." % gives)
	var short: int = CampRank.needs(plate.rank + 1, CampRank.most()) - CampRank.points(sim)
	assert_string_contains(
		said.replace("\n", " "),
		"%d more for %s (%d%%): " % [short, CampRank.NAMES[plate.rank + 1], gives + 2]
	)
