extends ColonyTest
## Acceptance test for specs/118-the-bard/spec.md, R6 (every ability is seen), with the Bard in
## the Mage's place from the start. The other requirements are in test_118_the_bard.gd.

const BARD: StringName = &"bard"
## The play each seed and path is watched for.
const SEEN_MINUTES: int = 60
const SEEDS: Array[int] = [1, 2, 3]
const FULL_MINUTES: int = 30
## The Bard's rescues, excused from the counts in play and seen in the rescue fights instead.
const RESCUES: Array[StringName] = [&"stand_fast", &"song_of_return"]
## The Ballad path, which holds both rescues.
const BALLAD: int = 2
## The rescue fight of the four classes' trees: three ogres against the party at level 14, at
## the ogres' two levels, three seeds each.
const RESCUE_FIGHT: Array[StringName] = [&"ogre", &"ogre", &"ogre"]
const RESCUE_PARTY_LEVEL: int = 14
const RESCUE_LEVELS: Array[int] = [14, 18]
const RESCUE_SEEDS: int = 3


## The ids of the abilities heroes used, with how often, in the rescue fight on
## [param seed_value] against ogres of [param monster_level], the Bard in the Mage's place
## holding Ballad and nobody else holding anything.
func _rescue_uses(seed_value: int, monster_level: int) -> Dictionary[StringName, int]:
	var party := Party.new()
	var bard: Hero = stand_in(party, BARD, MAGE_PLACE)
	var heroes: Array[Combatant] = []
	for hero: Hero in party.heroes:
		raise(hero, RESCUE_PARTY_LEVEL)
		if hero == bard:
			hero.set_talents(_tree(BARD).path(BALLAD).nodes)
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for i: int in RESCUE_FIGHT.size():
		var def: MonsterDef = Content.monster(RESCUE_FIGHT[i])
		monsters.append(Combatant.from_monster(def, monster_level, 100 + i))
	var battle := Battle.new(heroes, monsters, 0.0, 14.0, true, SimRng.new(seed_value))
	var used: Dictionary[StringName, int] = {}
	while battle.result() == Battle.Result.ONGOING and battle.tick < LIMIT_TICKS_90_S:
		battle.step()
		for e: SimEvent in battle.drain_events():
			if e.kind == SimEvent.Kind.ABILITY_USED and e.source_id == bard.id:
				used[e.ability_id] = used.get(e.ability_id, 0) + 1
	return used


# --- R6 ------------------------------------------------------------------------


func test_r6_every_ability_is_seen() -> void:
	for seed_value: int in SEEDS:
		for path: int in 3:
			var missed: PackedStringArray = _unseen_standing_in(
				BARD, seed_value, path, SEEN_MINUTES, RESCUES
			)
			assert_eq(missed, PackedStringArray(), "seen in play:\n" + "\n".join(missed))

	# The rescues fire in the fight built to need them.
	var fired: Dictionary[StringName, int] = {}
	for level: int in RESCUE_LEVELS:
		for seed_value: int in RESCUE_SEEDS:
			var used: Dictionary[StringName, int] = _rescue_uses(seed_value, level)
			for id: StringName in used:
				fired[id] = fired.get(id, 0) + used[id]
	gut.p("the rescue fights: %s" % [fired])
	for id: StringName in RESCUES:
		var times: int = fired.get(id, 0)
		assert_gt(times, 0, "%s answers a rescue: %s" % [id, fired])

	# A full tree starves no action: at level 30 with all fifteen nodes, deep in Mossy Hollow.
	var sim: Simulation = _full_party(BARD)
	assert_not_null(sim, "the full party")
	if sim == null:
		return
	var bard: Hero = sim.party.heroes[MAGE_PLACE]
	assert_eq(bard.class_id, BARD, "the Bard in the Mage's place")
	assert_eq(bard.talents().size(), 15, "holding all fifteen")
	var taken: Dictionary[String, int] = {}
	for node: StringName in bard.talents():
		taken["%d %s" % [bard.id, node]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = FULL_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, -1, taken, uses)
	gut.p("the full party: %s" % _uses_text(taken, uses))
	var unseen: PackedStringArray = _unseen_of("the full party", ticks, taken, uses, RESCUES)
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
