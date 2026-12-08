extends "res://tests/colony_test.gd"
## Acceptance tests for specs/189-room-in-the-simulation/spec.md (R6 is shown by the caps' test
## in tools/tests/, R7 by the timings in the pull request, R8 is read).

const SEED: int = 7
## R1's run: 20 game minutes, its hash taken every 600 ticks.
const RUN_TICKS: int = 12_000
const HASH_EVERY: int = 600
## The level R1's heroes start at: every talent point earned, and six paragon points.
const RUN_LEVEL: int = 30
## R1's run as it was recorded on dev before the change: the state hash every 600 ticks, how many
## events, and an md5 of their kinds and ticks and of the save (its keys sorted).
const HASHES: Array[int] = [
	545924122,
	909799491,
	1862071009,
	2955774546,
	1226340762,
	2193137285,
	4117691891,
	3983301629,
	2111655571,
	4066944775,
	1585545742,
	1581435520,
	3531651017,
	1910521470,
	3557526078,
	875463050,
	497341500,
	443014433,
	3676347561,
	819249191,
]
const EVENT_COUNT: int = 3740
const EVENTS_MD5: String = "ffd70fe2fd1bac8b33a5bec10d82ff2c"
const SAVE_MD5: String = "b2263a2582ff98b2e371c1f7c0d136b1"


## R1's commands, given on fixed ticks or on the first tick after one that finds the party in or
## out of a fight.
func _command(sim: Simulation, t: int, done: Dictionary[String, bool]) -> void:
	var fighting: bool = sim.expedition.battle != null
	var first: Hero = sim.party.heroes[0]
	var second: Hero = sim.party.heroes[1]
	if t == 100 or t == 8000:
		sim.buy_upgrade(Content.upgrade_ids()[0])
		sim.buy_upgrade(Content.upgrade_ids()[0])
		sim.buy_upgrade(&"no_such_upgrade")
	if t == 300 or t == 5000:
		for hero: Hero in sim.party.heroes:
			sim.take_talent(hero.id, AbilityTree.open(hero.def(), hero.talents())[0])
	if t == 600:
		sim.set_auto_buy(true)
	if t == 3000:
		sim.set_auto_buy(false)
	if t > 1000 and fighting and not done.has("paragon in"):
		done["paragon in"] = true
		sim.spend_paragon(first.id, TrainingDef.Stat.POWER)
		sim.spend_paragon(second.id, TrainingDef.Stat.TOUGHNESS)
	if t > 2000 and not fighting and not done.has("paragon out"):
		done["paragon out"] = true
		sim.spend_paragon(first.id, TrainingDef.Stat.QUICKNESS)
	if t > 4000 and fighting and not done.has("reset in"):
		done["reset in"] = true
		sim.reset_talents(second.id)
	if t > 4000 and not fighting and not done.has("reset out"):
		done["reset out"] = true
		sim.reset_talents(first.id)
		sim.take_talent(first.id, AbilityTree.open(first.def(), first.talents())[0])


func test_r1_a_run_with_every_command_is_as_recorded() -> void:
	var sim: Simulation = winding_simulation(SEED)
	raise_party(sim, RUN_LEVEL)
	sim.party.gold = 20_000
	var done: Dictionary[String, bool] = {}
	var hashes: Array[int] = []
	var told: PackedStringArray = []
	var counts: Dictionary[int, int] = {}
	for t: int in RUN_TICKS:
		_command(sim, t, done)
		sim.step()
		for event: SimEvent in sim.drain_events():
			told.append("%d:%d" % [event.kind, event.tick])
			counts[event.kind] = counts.get(event.kind, 0) + 1
		if sim.tick % HASH_EVERY == 0:
			hashes.append(sim.state_hash())
	assert_eq(done.size(), 4, "every command was given")
	var bought: int = counts.get(SimEvent.Kind.UPGRADE_BOUGHT, 0)
	var spent: int = counts.get(SimEvent.Kind.PARAGON_SPENT, 0)
	var resets: int = counts.get(SimEvent.Kind.TALENTS_RESET, 0)
	var taken: int = counts.get(SimEvent.Kind.TALENT_TAKEN, 0)
	assert_gt(bought, 4, "upgrades bought, by hand and by auto-buy")
	assert_eq(spent, 3, "three paragon points spent")
	assert_eq(resets, 1, "one fresh start, out of a fight")
	assert_eq(taken, 9, "nodes taken")
	var events_md5: String = "\n".join(told).md5_text()
	var save_md5: String = JSON.stringify(sim.to_save(), "", true).md5_text()
	assert_eq(hashes, HASHES, "the state hash every 600 ticks")
	assert_eq(told.size(), EVENT_COUNT, "as many events")
	assert_eq(events_md5, EVENTS_MD5, "the same kinds on the same ticks")
	assert_eq(save_md5, SAVE_MD5, "the same save")
