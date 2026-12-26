class_name RecordedGames
extends RefCounted
## The games whose course is recorded in tests/recorded_games.json, a state hash every
## [constant EVERY] ticks: the one place that says the simulation plays as it did.
##
## A change that is meant to play otherwise records them again, with
## python tools/dev.py record-games, which says which games moved and from which tick on; the
## commit says why. A new rule, command or piece of content that no game meets gets a place in one
## of them, most often as something the busy colony's player asks for ([method _ask_everything]).

const PATH: String = "res://tests/recorded_games.json"
const EVERY: int = 1500
## A save the game wrote at stage 3 of a winding game, before it had pets, cosmetics or a Camp.
const OLD_SAVE: String = "res://tests/support/old_save.json"
## Mossy Hollow's stage where a full party ([method ColonyTest.full_party]) is hard pressed.
const HARD_STAGE: int = 26
## The busy colony begins on the Slime King's stage, strong enough for him.
const KING_STAGE: int = 5
const BUSY_LEVEL: int = 30
## Ticks between two looks of the busy colony's player.
const LOOK: int = 500

const FLAT: Labyrinth.Shape = Labyrinth.Shape.FLAT
const WINDING: Labyrinth.Shape = Labyrinth.Shape.WINDING


## A game to record.
class Game:
	extends RefCounted

	var name: String
	## Makes its [Simulation].
	var start: Callable
	var ticks: int
	## Called with the simulation before each step; empty for a game nobody touches.
	var player: Callable

	func _init(
		name_in: String, start_in: Callable, ticks_in: int, player_in: Callable = Callable()
	) -> void:
		name = name_in
		start = start_in
		ticks = ticks_in
		player = player_in


static func all() -> Array[Game]:
	var games: Array[Game] = [
		Game.new("flat 3", _new_game.bind(3, FLAT), 12_000),
		Game.new("flat 7", _new_game.bind(7, FLAT), 12_000),
		Game.new("winding 3", _new_game.bind(3, WINDING), 12_000),
		Game.new("winding 8", _new_game.bind(8, WINDING), 12_000),
		Game.new("every gate shut", _unskilled, 6000),
		Game.new("an old save", _from_old_save, 3000),
	]
	for classes: Array in ColonyTest.class_parties():
		games.append(Game.new(" ".join(classes), _full.bind(classes), 4500))
	for area: StringName in Content.area_ids():
		games.append(Game.new("the guardian of %s" % area, _at_the_guardian.bind(area), 4500))
	games.append(Game.new("a busy colony", busy_colony, 12_000, _ask_everything))
	return games


## What [param game] comes to: its state hash every [constant EVERY] ticks. The kinds of event it
## meets are added to [param met].
static func play(game: Game, met: Dictionary[SimEvent.Kind, bool] = {}) -> Array[int]:
	var sim: Simulation = game.start.call()
	var hashes: Array[int] = []
	for i: int in game.ticks:
		if game.player.is_valid():
			game.player.call(sim)
		sim.step()
		for event: SimEvent in sim.drain_events():
			met[event.kind] = true
		if i % EVERY == EVERY - 1:
			hashes.append(sim.state_hash())
	return hashes


## The hashes on record, by the game's name.
static func recorded() -> Dictionary[String, Array]:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var hashes: Dictionary[String, Array] = {}
	for game: String in read:
		var numbers: Array = read[game]
		hashes[game] = numbers.map(func(number: float) -> int: return int(number))
	return hashes


## [param played], hashes by the game's name, as the record holds it: a game a line.
static func written(played: Dictionary[String, Array]) -> String:
	var lines: PackedStringArray = []
	for game: String in played:
		lines.append(' "%s": %s' % [game, JSON.stringify(played[game])])
	return "{\n%s\n}\n" % ",\n".join(lines)


## The tick by which [param game], come to [param now], had left the course [param record] holds of
## it; 0 when it kept to it.
static func moved_by(record: Dictionary[String, Array], game: String, now: Array) -> int:
	var before: Array = record.get(game, [])
	for i: int in maxi(before.size(), now.size()):
		if i >= before.size() or i >= now.size() or before[i] != now[i]:
			return (i + 1) * EVERY
	return 0


## A colony on the Slime King's stage with means for everything: gold and goods, every pet and
## every class's artifact found, two areas open that the king does not open; and something about
## to come of each part of the Camp, one [constant LOOK] in.
static func busy_colony() -> Simulation:
	var data: Dictionary = _new_game(380, WINDING).to_save()
	for field: String in ["last_stable_depth", "deepest_depth", "target_depth"]:
		data[field] = KING_STAGE
	var sim: Simulation = Simulation.from_save(data, WINDING)
	for hero: Hero in sim.party.heroes:
		ColonyTest.raise(hero, BUSY_LEVEL)
	sim.party.gold = 100_000_000
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 100_000)
	for id: StringName in Content.material_ids():
		sim.works.restore_material(id, 1000)
	for id: StringName in Content.microskill_ids():
		sim.party.skills.train(id, SkillRanks.RANK_AT[0] - 1)
	for id: StringName in Content.pet_ids():
		sim.pets.give(id)
	for id: StringName in Content.hero_class_ids():
		if not sim.party.has_class(id):
			sim.party.artifacts.append(id)
	for area: StringName in [&"old_crypt", &"ember_deep"]:
		sim.expedition.travel.open[area] = true
	_restore_camp(sim)
	return sim


static func _new_game(seed_value: int, shape: Labyrinth.Shape) -> Simulation:
	return Simulation.new(seed_value, shape)


## Heroes who never come to know a microskill, so that no gate opens to them.
static func _unskilled() -> Simulation:
	var sim: Simulation = _new_game(3, WINDING)
	for hero: Hero in sim.party.heroes:
		hero.xp = -10_000_000
	return sim


static func _from_old_save() -> Simulation:
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD_SAVE))
	return Simulation.from_save(saved, WINDING)


## A party of [param classes] with every node, where it is hard pressed.
static func _full(classes: Array) -> Simulation:
	var four: Array[StringName] = []
	four.assign(classes)
	return ColonyTest.full_party(four, HARD_STAGE)


## A party walking in on the guardian of [param area], at the level one first beats it and with the
## stage before its own held.
static func _at_the_guardian(area: StringName) -> Simulation:
	var def: AreaDef = Content.area(area)
	var sim: Simulation = _new_game(4, FLAT)
	ColonyTest.raise_party(sim, def.guardian_level)
	if area != sim.expedition.place:
		sim.expedition.travel.open[area] = true
		sim.set_destination(area, 1)
		while sim.expedition.place != area or sim.expedition.state == Expedition.State.JOURNEYING:
			sim.step()
	ColonyTest.before_guardian(sim, def.guardian_stage, 0.0, true, true)
	return sim


static func _restore_camp(sim: Simulation) -> void:
	var here: StringName = sim.expedition.area
	var trip: StringName = Content.trip_ids()[0]
	var out: Hero = ColonyTest.bench_hero(sim, Content.hero_class(&"tinker"), BUSY_LEVEL)
	sim.gathering.restore(out.id, here, trip, LOOK, 50, false)
	var back: Hero = ColonyTest.bench_hero(sim, Content.hero_class(&"bard"), BUSY_LEVEL)
	sim.gathering.restore(back.id, here, trip, 0, 50, true, Content.find_ids()[0], 5)
	sim.works.restore_workshop(&"kiln", 1, 1, LOOK, 0)
	sim.draughts.restore(Content.draught_ids()[0], LOOK)
	var offers: Array[StringName] = [&"", &"", &""]
	sim.trader.restore(false, LOOK, offers, [false, false, false] as Array[bool])
	for id: StringName in Content.request_ids():
		var asked: RequestDef = Content.request(id)
		if asked.kind == RequestDef.Kind.KILLS:
			sim.requests.restore(0, id, here, asked.count - 1, 0)


## The busy colony's player: every [constant LOOK] ticks it asks for everything there is to ask
## for, another choice of each at each look.
static func _ask_everything(sim: Simulation) -> void:
	if sim.tick % LOOK != 0:
		return
	var look: int = sim.tick / LOOK
	_ask_of_the_party(sim, look)
	_ask_of_the_camp(sim, look)


static func _ask_of_the_party(sim: Simulation, look: int) -> void:
	sim.set_pace(look % Expedition.Pace.size() as Expedition.Pace)
	sim.set_side_paths(look % Expedition.SidePaths.size() as Expedition.SidePaths)
	if look % 6 == 5:
		sim.set_destination(_pick(sim.expedition.travel.open.keys(), look), 1)
	var out: Hero = sim.party.heroes[look % sim.party.heroes.size()]
	sim.training.reset_talents(out.id)
	TalentSpender.spend(sim)
	for hero: Hero in sim.party.heroes:
		sim.set_skill(hero.id, _pick(Content.microskill_ids(), look))
	for hero: Hero in sim.party.bench:
		match sim.gathering.state_of(hero.id):
			Gathering.State.BACK:
				sim.gathering.collect(hero.id)
			Gathering.State.OUT:
				sim.gathering.call_home(hero.id)
			_ when look % 2 == 0:
				sim.roster.swap(hero.id, out.id)
			_:
				var area: StringName = _pick(sim.expedition.travel.open.keys(), look)
				sim.gathering.send(hero.id, area, _pick(Content.trip_ids(), look))


static func _ask_of_the_camp(sim: Simulation, look: int) -> void:
	sim.camp.set_auto_buy(look % 4 == 3)
	sim.camp.buy_upgrade(_pick(Content.upgrade_ids(), look))
	for class_id: StringName in sim.roster.waiting_at_camp():
		sim.roster.recruit(class_id)
	sim.pets.field(_pick(Content.pet_ids(), look))
	var bought: StringName = _pick(Content.cosmetic_ids(), look)
	sim.wardrobe.buy(bought)
	for hero: Hero in sim.party.roster():
		for worn: StringName in sim.wardrobe.worn_by(hero.class_id).values():
			sim.wardrobe.take_off(hero.class_id, worn)
		sim.wardrobe.wear(hero.class_id, bought)
	for id: StringName in Content.workshop_ids():
		sim.works.build(id)
		sim.works.queue(id)
	sim.works.raise(_pick(Content.great_work_ids(), look))
	if sim.draughts.running() == &"":
		sim.draughts.pour(_pick(Content.draught_ids(), look))
	for place: int in Requests.PLACES:
		sim.requests.hand_in(place)
		sim.trader.trade(place)
	if look % 4 == 3:
		sim.requests.dismiss(Requests.PLACES - 1)


static func _pick(from: Array, look: int) -> StringName:
	return from[look % from.size()]
