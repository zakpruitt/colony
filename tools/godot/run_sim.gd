extends SceneTree
## Runs the simulation headless for some game time and prints one JSON summary.
##
## Run: godot --headless --path . -s res://tools/godot/run_sim.gd -- --seed=1 --minutes=10
##      [--target-depth=3] [--stable-seconds=120] [--buy-upgrades=true] [--timeline=true]
##      [--area=claypits] [--spend-talents=true] [--winding=true] [--travel=true] [--series=E]
##      [--recruit=true] [--farm=mossy_hollow] [--rotate=true] [--gather=true]
##      [--save=<file>] [--write-save=<file>] [--stop-beaten=ember_deep] [--pet=gloop]
##      [--buy-looks=true] [--works=true] [--works-look=H] [--no-knacks=true] [--no-round=true]
##      [--no-trader=true] [--no-tree=true]
## or, more simply: python tools/dev.py sim --seed=1 --minutes=10
##
## With --buy-upgrades the run buys the cheapest upgrade it can afford whenever it can.
## With --timeline the summary gains "timeline": the game time in seconds of each first,
## or null for one that did not happen. "level_2" and "level_5" are when every hero had reached
## that level; "upgrade_affordable" is when the party first held the price of an upgrade.
## With --area the party is sent to that area at the start (opened for the run if it is not open),
## at the target depth's stage if one is given, else stage 1. The summary names the area
## the party is in and its stage ("area", "stage"), each area's safe and furthest stage ("areas")
## and the open areas ("open_areas"); a run that ends on the way to another area also names where
## the party will arrive ("journeying_to").
## With --spend-talents each hero spends its points as they come ([TalentSpender]): the first node
## open on each point, and every paragon point into Power. Each hero in the summary lists the nodes
## it took ("talents").
## Each hero in the summary also gives the game time it held every node ("full_at"), null if it
## never did. "slime_king_won" is the game time of the first win over the Slime King, or null, and
## "wipes_before_slime_king" counts the wipes before it (all of the run's, without one).
## The summary names the resources the party holds at the end ("resources").
## With --winding the simulation's stages are winding ones ([constant Labyrinth.Shape.WINDING]);
## the summary also counts the caches the party opened on their side paths ("caches_opened").
## With --travel the party is sent to an area's stage 1 each time that area opens.
## With --recruit each class waiting at camp is recruited as soon as the party can pay its request
## (before any upgrade is bought), and the summary lists the benched heroes ("bench"), each with
## its class, level and XP; each row of --series also lists their levels ("bench_levels").
## With --farm the party farms that area: once the last area's guardian (the Deep Maw) falls, or
## from the start when --area is given too, it is sent to the area's safe stage and stays there
## (auto-push off, --travel no longer moving it); the summary's "farm" gives the area, the real
## hours farming began and the area's kills then ("from_hours" and "kills_from", null if it never
## did).
## With --rotate, once every hero going down is at [constant Hero.LEVEL_CAP], each benched hero
## below it is sent down in place of one of them, the lowest first ([method Roster.swap]: made
## when the party next rests at camp).
## With --gather, when the party holds the gold a class waiting at camp asks but not its resource,
## or the gold of the cheapest next rank of the Colony's shelf but cannot cover its resources even
## by a swap, it goes to the safe stage of the open area that gives the resource it is shortest of
## (on to the next such area as each is covered), and once nothing is short (or another rank is the
## cheapest) it goes back to the safe stage of the area it left; the summary counts the trips
## ("gathers").
## With --save the run starts from the save in that JSON file instead of a new game (its seed is
## the save's); with --write-save it writes the save of its end there.
## With --stop-beaten the run ends at the first look (every 30 seconds of play) after that area's
## guardian first falls, the summary as it stands then: all it holds up to then is the same.
## Every summary holds, for each guardian beaten ("guardians", by id), the fights won against it,
## the damage the heroes took in them and how much of that its signature and what it left dealt.
## It holds each area's mastery ("mastery": its rank and kills, by id) and
## "milestones", the real hours each first held ([SimSeries]), "level_hours", the real hours the
## lowest hero going down first stood at each level from 1 ([member SimSeries.level_hours]), and
## "state_hash", the simulation's at the end, and "champions", how many the party met ("met") and
## killed ("slain"), and "quests", how many the party did ("done") and passed or sprang ("missed")
## and what they paid: "gold", and the "xp" each hero going down was given, and "skill_ranks", for
## each microskill by id the real hours its ranks from 2 were reached at, by rank (null for one that
## was not); with --series=E it also holds "series", a row every E game minutes.
## With --pet the colony is given that pet at the start and sends it down with the party; the
## summary's "pets" names the pet going down at the end ("fielded") and every pet found ("found").
## With --buy-looks, gold no upgrade rank is saved for buys the cheapest cosmetic not owned, then
## the next cheapest while it lasts: all the gold once every open upgrade is at its highest rank;
## else, while no rank can be paid, the gold beyond the cheapest open next rank's price (that rank
## waits on a resource, not on gold) and beyond every open next rank whose resource is held (it
## waits on gold alone), so a look never puts off a rank. The colony looks every 30 seconds of
## play. The summary gains "wardrobe_full", the real hours at which every cosmetic was owned (null
## if never), and each row of --series "looks", how many are owned.
## With --works the colony plays the camp works at a look every two real hours (--works-look=H
## changes it), as [WorksPlayer] says. The summary gains "trips" (started), "hauled" (collected,
## by resource), "salvaged" (the material the hauls collected found, by material id), "batches"
## (fired), "firebrick" (in the store at the end), "kiln_levels" and
## "beacon_stages" (the real hours each level or stage was built, null if never); each row of
## --series gains "firebrick" (in the store) and "beacon" (the stages built). It plays the camp's
## second round too, as [RoundPlayer] says, and the summary gains "finds" (by find id),
## "find_gold", "tonics" (every tonic the store took in), "apothecary_levels", "draughts" (poured,
## by id), "draught_hours" (real hours one ran), "requests" (handed in, by kind),
## "requests_dismissed", "request_gold" and "request_materials" (by material); each row of
## --series gains "tonics" (in the store) and "draught" (the one running, or empty). With
## --no-knacks no class has a knack (each hero still goes where its knack would be); with
## --no-round the run plays none of the round: no knack, no find, no apothecary, no draught, no
## hand-in or take-down. The trader is dealt with as [TraderPlayer] says, and the summary gains
## "trades" (taken, by id), "trade_materials" and "trade_paid" (given and taken by him, by
## material) and "trade_gold"; with --no-trader nothing is traded. The Elder Tree is watered as
## [TreePlayer] says, and the summary gains "tree_stages" (the real hours each was raised) and
## "tree_tonics" (given to it); with --no-tree it is not. All four are for comparing runs, and
## need --works.
## The summary is printed on one line that starts with "[sim] ".

## Ticks between two looks at the classes waiting at camp under --recruit, and at the heroes and
## the Colony's next rank under --rotate and --gather: each waits for hours, so a look every 30
## seconds of play costs the run nothing it would see.
const RECRUIT_TICKS: int = 300
## The firsts --timeline reports, in order.
const TIMELINE_KEYS: Array[String] = [
	"level_2",
	"level_5",
	"depth_2",
	"depth_5",
	"upgrade_affordable",
	"guardian_met",
	"guardian_beaten",
]


func _init() -> void:
	var options: Dictionary[String, String] = _options()
	var seed_value: int = _option(options, "seed", "1").to_int()
	var minutes: float = _option(options, "minutes", "10").to_float()
	var shape: Labyrinth.Shape = Labyrinth.Shape.FLAT
	if options.has("winding"):
		shape = Labyrinth.Shape.WINDING
	var sim: Simulation = _start(options, seed_value, shape)
	if sim == null:
		quit(1)
		return
	var pet_refused: bool = (
		options.has("pet") and not _field_pet(sim, StringName(_option(options, "pet", "")))
	)
	if pet_refused:
		quit(1)
		return
	if options.has("stable-seconds"):
		sim.expedition.stable_seconds = _option(options, "stable-seconds", "").to_float()
	if options.has("target-depth"):
		sim.set_target_depth(_option(options, "target-depth", "").to_int())
	if options.has("area"):
		var area := StringName(_option(options, "area", ""))
		if Content.area(area) == null:
			push_error("run_sim: unknown area '%s'" % area)
			quit(1)
			return
		sim.expedition.travel.open[area] = true
		sim.set_destination(area, maxi(_option(options, "target-depth", "1").to_int(), 1))
	var farm := StringName(_option(options, "farm", ""))
	if options.has("farm") and Content.area(farm) == null:
		push_error("run_sim: unknown area '%s' to farm" % farm)
		quit(1)
		return
	var farm_from: Variant = null
	var farm_kills: Variant = null
	if options.has("farm") and options.has("area"):
		farm_from = _farm(sim, farm)
		farm_kills = sim.expedition.mastery.kills(farm)
	var buying: bool = options.has("buy-upgrades")
	var spending: bool = options.has("spend-talents")
	var travelling: bool = options.has("travel")
	var recruiting: bool = options.has("recruit")
	var rotating: bool = options.has("rotate")
	var gather: GatherPlayer = GatherPlayer.new() if options.has("gather") else null
	# dev.py refuses a look of no time; one under a tick here is a look every tick.
	var works: WorksPlayer = null
	if options.has("works"):
		var playing: bool = not options.has("no-round")
		var look: float = _option(options, "works-look", "2").to_float()
		works = WorksPlayer.new(
			look, rotating, playing, not options.has("no-trader"), not options.has("no-tree")
		)
		if options.has("no-knacks") or not playing:
			RoundPlayer.leave_out_knacks()
		if not playing:
			RoundPlayer.leave_out_finds()
	var stop_beaten := StringName(_option(options, "stop-beaten", ""))
	var span: float = _option(options, "series", "0").to_float()
	if options.has("series") and span <= 0.0:
		push_error("run_sim: --series must be above 0 game minutes")
		quit(1)
		return
	var looking: bool = options.has("buy-looks")
	var series := SimSeries.new(sim, span, recruiting or rotating, looking)
	var king_won: Variant = null
	var wipes_before_king: int = 0
	var firsts: Dictionary[String, float] = {}
	var guardian_fight: bool = false
	var guardians := GuardianBook.new()
	var skills: Dictionary[String, Dictionary] = _skill_ranks(sim)

	var won: int = 0
	var lost: int = 0
	var wipes: int = 0
	var caches: int = 0
	var champions: Dictionary[String, int] = {"met": 0, "slain": 0}
	var quests: Dictionary[String, int] = {"done": 0, "missed": 0, "gold": 0, "xp": 0}
	var kills: Dictionary[String, int] = {}
	var full_at: Dictionary[int, float] = {}
	var ticks: int = roundi(minutes * 60.0 * Simulation.TICKS_PER_SECOND)
	var timing: bool = options.has("timeline")
	var cheapest_price: int = _cheapest_price(sim)
	var spend_due: bool = true
	for i: int in ticks:
		# A battle can end within the step, so remember it to name the dead.
		var fight: Battle = sim.expedition.battle
		if i % RECRUIT_TICKS == 0:
			if stop_beaten != &"" and sim.expedition.travel.guardians_beaten.has(stop_beaten):
				break
			if recruiting:
				_recruit(sim)
			if rotating:
				_rotate(sim)
			if gather != null:
				gather.look(sim)
		# The camp applies an upgrade before the works a step, so on a step the kiln is asked to
		# be built no upgrade is asked for: the gold the look saw stays the kiln's.
		var building: bool = works != null and i % works.look_ticks == 0 and works.look(sim)
		# No upgrade is bought while the gold is under every next rank's price, and no point is
		# spent but after a level gained or a hero sent down: the asks are skipped then, which
		# leaves the run as it would be.
		if buying and not building and sim.party.gold >= cheapest_price:
			var cheapest: StringName = sim.upgrades.cheapest_affordable(sim.party)
			if cheapest != &"":
				sim.camp.buy_upgrade(cheapest)
		if looking and i % RECRUIT_TICKS == 0:
			_buy_looks(sim)
		if spending and spend_due:
			TalentSpender.spend(sim)
		spend_due = false
		sim.step()
		var now: float = sim.seconds()
		if timing and not firsts.has("upgrade_affordable"):
			if sim.upgrades.cheapest_affordable(sim.party) != &"":
				_first(firsts, "upgrade_affordable", now)
		var events: Array[SimEvent] = sim.drain_events()
		series.hear(events)
		if works != null:
			works.hear(sim, events, series)
		for event: SimEvent in events:
			guardians.hear(event, sim.expedition.battle)
			match event.kind:
				SimEvent.Kind.UPGRADE_BOUGHT:
					cheapest_price = _cheapest_price(sim)
				SimEvent.Kind.HERO_FIELDED:
					spend_due = true
				SimEvent.Kind.AREA_OPENED:
					if travelling and farm_from == null:
						sim.set_destination(Content.area_ids()[event.amount], 1)
				SimEvent.Kind.ENCOUNTER_STARTED:
					guardian_fight = _holds_guardian(sim.expedition)
					if guardian_fight:
						_first(firsts, "guardian_met", now)
				SimEvent.Kind.GUARDIAN_SLAIN:
					_first(firsts, "guardian_beaten", now)
					var last: StringName = Content.area_ids().back()
					var maw: bool = sim.expedition.travel.is_beaten(last)
					if options.has("farm") and farm_from == null and maw:
						farm_from = _farm(sim, farm)
						farm_kills = sim.expedition.mastery.kills(farm)
					var slain: Combatant = fight.combatant(event.source_id) if fight else null
					if king_won == null and slain != null and slain.def_id == &"slime_king":
						king_won = now
				SimEvent.Kind.DEPTH_CHANGED:
					if event.amount == 2 or event.amount == 5:
						_first(firsts, "depth_%d" % event.amount, now)
				SimEvent.Kind.LEVEL_UP:
					spend_due = true
					var lowest: int = _lowest_level(sim.party)
					if lowest >= 2:
						_first(firsts, "level_2", now)
					if lowest >= 5:
						_first(firsts, "level_5", now)
				SimEvent.Kind.ENCOUNTER_ENDED:
					if event.flag:
						won += 1
					else:
						lost += 1
				SimEvent.Kind.PARTY_WIPED:
					wipes += 1
					if king_won == null:
						wipes_before_king += 1
				SimEvent.Kind.CACHE_OPENED:
					caches += 1
				SimEvent.Kind.QUEST_DONE:
					quests["done"] += 1
					quests[_quest_pays(event)] += event.amount
				SimEvent.Kind.QUEST_MISSED:
					quests["missed"] += 1
				SimEvent.Kind.SKILL_RANKED:
					var skill := String(Content.microskill_ids()[event.target_id])
					skills[skill][str(event.amount)] = _hours(sim)
				SimEvent.Kind.CHAMPION_MET:
					champions["met"] += 1
				SimEvent.Kind.CHAMPION_SLAIN:
					champions["slain"] += 1
				SimEvent.Kind.TALENT_TAKEN:
					_note_talent(sim.party.hero(event.source_id), now, full_at)
				SimEvent.Kind.DIED:
					var dead: Combatant = fight.combatant(event.source_id) if fight else null
					if dead != null and dead.team == Combatant.Team.MONSTERS:
						var kind: String = String(dead.def_id)
						var so_far: int = kills.get(kind, 0)
						kills[kind] = so_far + 1

	var heroes: Array[Dictionary] = []
	for hero: Hero in sim.party.heroes:
		var talents: Array[String] = []
		for node: StringName in hero.talents():
			talents.append(String(node))
		(
			heroes
			. append(
				{
					"class": String(hero.class_id),
					"level": hero.level,
					"xp": hero.xp,
					"talents": talents,
					"full_at": full_at.get(hero.id, null),
				}
			)
		)
	var sorted_kills: Dictionary = {}
	var kill_ids: Array[String] = []
	kill_ids.assign(kills.keys())
	kill_ids.sort()
	for id: String in kill_ids:
		sorted_kills[id] = kills[id]
	var summary: Dictionary = {
		"seed": seed_value,
		"minutes": minutes,
		"final_depth": sim.expedition.depth,
		"last_stable_depth": sim.expedition.last_stable_depth,
		"target_depth": sim.expedition.target_depth,
		"deepest_depth": sim.expedition.deepest_depth,
		"battles_won": won,
		"battles_lost": lost,
		"wipes": wipes,
		"gold": sim.party.gold,
		"heroes": heroes,
		"kills": sorted_kills,
		"upgrades": SimSeries.upgrade_ranks(sim),
		"resources": SimSeries.resource_counts(sim),
		# The area the party stands in and its stage; on its way elsewhere, the area it left.
		"area": String(sim.expedition.place),
		"stage": sim.expedition.depth,
		"areas": _areas(sim),
		"open_areas": _open_areas(sim),
		"slime_king_won": king_won,
		"wipes_before_slime_king": wipes_before_king,
		"mastery": _mastery(sim),
		"milestones": series.milestones(),
		"level_hours": series.level_hours,
		"state_hash": sim.state_hash(),
		"champions": champions,
		"quests": quests,
		"guardians": guardians.won,
		"skill_ranks": skills,
	}
	if options.has("series"):
		summary["series"] = series.rows
	if options.has("winding"):
		summary["caches_opened"] = caches
	if looking:
		summary["wardrobe_full"] = series.wardrobe_full
	if options.has("pet"):
		var found: Array[String] = []
		for id: StringName in sim.pets.found():
			found.append(String(id))
		summary["pets"] = {"fielded": String(sim.pets.fielded), "found": found}
	if options.has("farm"):
		summary["farm"] = {"area": String(farm), "from_hours": farm_from, "kills_from": farm_kills}
	if gather != null:
		summary["gathers"] = gather.trips
	if works != null:
		works.tell(sim, summary)
	if options.has("write-save"):
		var file := FileAccess.open(_option(options, "write-save", ""), FileAccess.WRITE)
		if file == null:
			push_error("run_sim: cannot write the save")
			quit(1)
			return
		file.store_string(JSON.stringify(sim.to_save()))
		file.close()
	if recruiting or rotating:
		var bench: Array[Dictionary] = []
		for hero: Hero in sim.party.bench:
			bench.append({"class": String(hero.class_id), "level": hero.level, "xp": hero.xp})
		summary["bench"] = bench
	var travel: AreaTravel = sim.expedition.travel
	if sim.expedition.state == Expedition.State.JOURNEYING:
		var stage: int = travel.journey_stage(sim.expedition)
		summary["journeying_to"] = {"area": String(sim.expedition.area), "stage": stage}
	if options.has("timeline"):
		var timeline: Dictionary = {}
		for key: String in TIMELINE_KEYS:
			timeline[key] = firsts.get(key, null)
		summary["timeline"] = timeline
	print("[sim] " + JSON.stringify(summary))
	quit(0)


## A new game of [param seed_value], or with --save the save in that file; null, with an error,
## when the file cannot be read or the save has problems.
func _start(
	options: Dictionary[String, String], seed_value: int, shape: Labyrinth.Shape
) -> Simulation:
	if not options.has("save"):
		return Simulation.new(seed_value, shape)
	var path: String = _option(options, "save", "")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("run_sim: '%s' holds no save" % path)
		return null
	var data: Dictionary = parsed
	var problems: PackedStringArray = Simulation.save_problems(data)
	if not problems.is_empty():
		push_error("run_sim: the save has problems: %s" % "; ".join(problems))
		return null
	return Simulation.from_save(data, shape)


## Gives [param sim]'s colony pet [param id] and sends it down with the party from the first
## step; false, with an error, for an unknown pet.
func _field_pet(sim: Simulation, id: StringName) -> bool:
	if Content.pet(id) == null:
		push_error("run_sim: unknown pet '%s'" % id)
		return false
	sim.pets.give(id)
	sim.pets.field(id)
	return true


## What the quest of [param event], a QUEST_DONE, paid in: "gold" or "xp".
func _quest_pays(event: SimEvent) -> String:
	var def: QuestDef = Content.quest(Content.quest_ids()[event.target_id])
	return "xp" if def.reward == QuestDef.Reward.XP else "gold"


## Each microskill, by id, to the real hours each rank past the first was reached at, by rank: the
## hour now for one [param sim]'s party has already, null for the others.
func _skill_ranks(sim: Simulation) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for id: StringName in Content.microskill_ids():
		var hours: Dictionary = {}
		for rank: int in range(2, SkillRanks.TOP + 1):
			var reached: Variant = null
			if sim.party.skills.rank(id) >= rank:
				reached = _hours(sim)
			hours[str(rank)] = reached
		found[String(id)] = hours
	return found


## The real hours [param sim] has lasted, to two decimals.
func _hours(sim: Simulation) -> float:
	return roundf(GamePace.real(sim.seconds()) / 36.0) / 100.0


## Once every hero of [param sim]'s four is at the cap, asks for each benched hero below it to go
## down in place of one of them, the lowest benched first; nothing while a swap waits.
func _rotate(sim: Simulation) -> void:
	if not sim.roster.waiting().is_empty():
		return
	for hero: Hero in sim.party.heroes:
		if not hero.at_cap():
			return
	var rising: Array[Hero] = []
	for hero: Hero in sim.party.bench:
		if not hero.at_cap():
			rising.append(hero)
	rising.sort_custom(func(a: Hero, b: Hero) -> bool: return a.level < b.level)
	var capped: Array[Hero] = sim.party.heroes.duplicate()
	for i: int in mini(rising.size(), capped.size()):
		sim.roster.swap(rising[i].id, capped[i].id)


## The least gold any upgrade's next rank costs, open or not; past every price when each is at
## its highest rank.
func _cheapest_price(sim: Simulation) -> int:
	var least: int = -1
	for id: StringName in Content.upgrade_ids():
		var price: int = sim.upgrades.cost(id)
		if price >= 0 and (least < 0 or price < least):
			least = price
	return least if least >= 0 else 1 << 62


## Asks to buy, for the gold no upgrade rank is saved for, the cheapest cosmetic not owned and
## then the next cheapest while that gold lasts (see the script's description). Nothing while an
## upgrade can be paid: that gold is the rank's.
func _buy_looks(sim: Simulation) -> void:
	var free: int = sim.party.gold
	if free <= 0 or sim.upgrades.cheapest_affordable(sim.party) != &"":
		return
	var cheapest: int = -1
	var covered: int = 0
	for id: StringName in Content.upgrade_ids():
		var price: int = sim.upgrades.cost(id)
		if price < 0 or not sim.upgrades.is_open(id):
			continue
		cheapest = price if cheapest < 0 else mini(cheapest, price)
		if sim.upgrades.has_resource_for(id, sim.party):
			covered = maxi(covered, price)
	free -= maxi(cheapest, covered)
	var wanted: Array[CosmeticDef] = []
	for id: StringName in Content.cosmetic_ids():
		if not sim.wardrobe.owns(id):
			wanted.append(Content.cosmetic(id))
	# Stable on equal prices: content order.
	wanted.sort_custom(func(a: CosmeticDef, b: CosmeticDef) -> bool: return a.price < b.price)
	for def: CosmeticDef in wanted:
		if def.price > free:
			return
		sim.wardrobe.buy(def.id)
		free -= def.price


## Asks to recruit each class waiting at camp whose request [param sim]'s party can pay.
func _recruit(sim: Simulation) -> void:
	for class_id: StringName in sim.roster.waiting_at_camp():
		if sim.roster.can_recruit(class_id):
			sim.roster.recruit(class_id)


## Each area's safe and furthest stage, by id.
func _areas(sim: Simulation) -> Dictionary:
	var areas: Dictionary = {}
	for id: StringName in Content.area_ids():
		var kept: Vector2i = sim.expedition.travel.progress_of(id)
		areas[String(id)] = {"safe": kept.x, "furthest": kept.y}
	return areas


## Each area's mastery, by id: its rank and its kills.
func _mastery(sim: Simulation) -> Dictionary:
	var each: Dictionary = {}
	for id: StringName in Content.area_ids():
		var mastery: AreaMastery = sim.expedition.mastery
		each[String(id)] = {"rank": mastery.rank(id), "kills": mastery.kills(id)}
	return each


## Sends [param sim]'s party to stay in area [param farm] at its safe stage, auto-push off;
## returns the real hours now, when the farming began.
func _farm(sim: Simulation, farm: StringName) -> float:
	sim.set_auto_push(false)
	var safe: int = maxi(sim.expedition.travel.progress_of(farm).x, 1)
	if farm == sim.expedition.area:
		sim.set_target_depth(sim.expedition.last_stable_depth)
	else:
		sim.expedition.travel.open[farm] = true
		sim.set_destination(farm, safe)
	return GamePace.real(sim.seconds()) / 3600.0


## The open areas' ids, in area order.
func _open_areas(sim: Simulation) -> Array[String]:
	var open: Array[String] = []
	for id: StringName in Content.area_ids():
		if sim.expedition.travel.is_open(id):
			open.append(String(id))
	return open


## Records [param seconds] as when [param hero] first held every node of its class, unless that
## already happened.
func _note_talent(hero: Hero, seconds: float, full_at: Dictionary[int, float]) -> void:
	if hero == null or full_at.has(hero.id):
		return
	if AbilityTree.open(hero.def(), hero.talents()).is_empty():
		full_at[hero.id] = seconds


## Records [param seconds] as the time of [param key] unless that first already happened.
func _first(firsts: Dictionary[String, float], key: String, seconds: float) -> void:
	if not firsts.has(key):
		firsts[key] = seconds


## The level of the party's lowest hero.
func _lowest_level(party: Party) -> int:
	var lowest: int = party.heroes[0].level
	for hero: Hero in party.heroes:
		lowest = mini(lowest, hero.level)
	return lowest


## True if the fight just started is against a guardian.
func _holds_guardian(expedition: Expedition) -> bool:
	if expedition.battle == null:
		return false
	for monster: Combatant in expedition.battle.monsters:
		if Content.monster(monster.def_id).guardian:
			return true
	return false


## The --name=value options after the "--" on the command line.
func _options() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			found[parts[0]] = parts[1]
	return found


func _option(options: Dictionary[String, String], name: String, fallback: String) -> String:
	var value: String = options.get(name, fallback)
	return value


## What the heroes took in the guardian fights they won, by the guardian's id.
class GuardianBook:
	## By id: "won" (fights), "taken" (damage that got through) and "by_signature" (the part of it
	## dealt by an ability or by a status the guardian left).
	var won: Dictionary[String, Dictionary] = {}
	var _credit: AbilityCredit = AbilityCredit.new()
	## The guardian being fought and what was taken so far, "" and nothing outside such a fight.
	var _id: String = ""
	var _taken: int = 0
	var _by_signature: int = 0

	## Hears [param event], drained with [param battle] as the step left it.
	func hear(event: SimEvent, battle: Battle) -> void:
		_credit.observe(event)
		match event.kind:
			SimEvent.Kind.ENCOUNTER_STARTED:
				_id = ""
				_taken = 0
				_by_signature = 0
				if battle != null and Content.monster(battle.monsters[0].def_id).guardian:
					_id = String(battle.monsters[0].def_id)
			SimEvent.Kind.HIT:
				if _id == "" or event.target_id >= Expedition.FIRST_MONSTER_ID:
					return
				_taken += event.amount
				if _credit.key() != "":
					_by_signature += event.amount
			SimEvent.Kind.ENCOUNTER_ENDED:
				if _id != "" and event.flag:
					var row: Dictionary = won.get(_id, {"won": 0, "taken": 0, "by_signature": 0})
					row["won"] += 1
					row["taken"] += _taken
					row["by_signature"] += _by_signature
					won[_id] = row
				_id = ""


## The --gather player: where it went to gather, and what for.
class GatherPlayer:
	## How many times the party went to gather.
	var trips: int = 0
	## What the party is gathering for, a Colony upgrade's id or a waiting class's; empty when it
	## is not.
	var _for: StringName = &""
	## The area it left to gather, to go back to; empty once it is back.
	var _home: StringName = &""
	## The area the party was last sent to gather in.
	var _at: StringName = &""

	## Sends [param sim]'s party to gather, or back, as a waiting recruit or the cheapest next
	## Colony rank asks.
	func look(sim: Simulation) -> void:
		var run: Expedition = sim.expedition
		var need: Array[StringName] = _need(sim)
		if _for != &"":
			if need.is_empty() or need[0] != _for:
				sim.set_destination(_home, maxi(run.travel.progress_of(_home).x, 1))
				_for = &""
				return
			var still: StringName = _area_of(sim, need[1])
			if still != &"" and still != _at:
				_at = still
				sim.set_destination(still, maxi(run.travel.progress_of(still).x, 1))
			return
		if _home != &"" and run.place == _home and run.state != Expedition.State.JOURNEYING:
			_home = &""
		if need.is_empty():
			return
		var area: StringName = _area_of(sim, need[1])
		if area == &"" or area == run.area:
			return
		# An area the party has never stood in is one it moves on to, not one it comes back from.
		if run.travel.progress_of(area).y == 0:
			return
		_for = need[0]
		if _home == &"":
			_home = run.area
		trips += 1
		_at = area
		sim.set_destination(area, maxi(run.travel.progress_of(area).x, 1))

	## What the party holds the gold for but is short of a resource for, and that resource: a
	## class waiting at camp first, then the cheapest next Colony rank; empty for nothing.
	static func _need(sim: Simulation) -> Array[StringName]:
		for class_id: StringName in sim.roster.waiting_at_camp():
			var lacks: Vector2i = sim.roster.lacks(class_id)
			if lacks.x == 0 and lacks.y > 0:
				return [class_id, Content.hero_class(class_id).recruit_resource]
		var next: StringName = _next_colony_rank(sim)
		if next == &"" or sim.upgrades.cost(next) > sim.party.gold:
			return []
		if sim.upgrades.has_resource_for(next, sim.party):
			return []
		return [next, _shortest(sim, next)]

	## The open Colony upgrade whose next rank costs the least gold; empty when every one is at
	## its highest rank or shut.
	static func _next_colony_rank(sim: Simulation) -> StringName:
		var best: StringName = &""
		var best_cost: int = -1
		for id: StringName in Content.upgrade_ids():
			var def: UpgradeDef = Content.upgrade(id)
			var price: int = sim.upgrades.cost(id)
			if def.shelf != UpgradeDef.Shelf.COLONY or price < 0 or not sim.upgrades.is_open(id):
				continue
			if best_cost < 0 or price < best_cost:
				best = id
				best_cost = price
		return best

	## The resource the next rank of [param id] asks the most more of than the party holds.
	static func _shortest(sim: Simulation, id: StringName) -> StringName:
		var needed: int = sim.upgrades.resource_cost(id)
		var def: UpgradeDef = Content.upgrade(id)
		var most: StringName = &""
		var most_short: int = 0
		for resource: StringName in Content.resource_ids():
			if not def.every_resource and resource != def.resource:
				continue
			var short: int = needed - sim.party.resource(resource)
			if short > most_short:
				most = resource
				most_short = short
		return most

	## The open area whose resource is [param resource]; empty for none.
	static func _area_of(sim: Simulation, resource: StringName) -> StringName:
		for id: StringName in Content.area_ids():
			if Content.area(id).resource == resource and sim.expedition.travel.is_open(id):
				return id
		return &""


## The --works player: a look at the camp's works every so many real hours, as a player who looks
## in that often, and what it counted. At each look every benched hero back is collected (one due
## back on the step the look's commands take effect counts as back) and every benched hero with
## no trip is sent, on the longest trip no longer than the look (the short trip for a look of two
## hours), to the open area of the resource the kiln's next batch is shortest of, else of the one
## the Colony's next rank is shortest of, else of the one the party holds least of. Under --rotate
## a benched hero below the cap is kept at camp once the four going down are capped, so the
## rotation can send it down. Then the kiln's next level is built if it can be paid, its queue
## filled, and the Beacon's next stages raised while the store pays them. The camp's second round
## is played at the same look by [member second_round] ([RoundPlayer]), which also sends a hero
## to its knack area where that area's resource is short.
class WorksPlayer:
	const KILN: StringName = &"kiln"
	const BEACON: StringName = &"beacon"

	## Ticks between two looks.
	var look_ticks: int
	## Trips started.
	var trips: int = 0
	## What the hauls collected brought, by resource id.
	var hauled: Dictionary[String, int] = {}
	## What the salvage the hauls collected found brought, by material id.
	var salvaged: Dictionary[String, int] = {}
	## Batches the kiln fired.
	var batches: int = 0
	## The real hours each level of the kiln was built, null until it is.
	var kiln_levels: Array = []
	## The real hours each stage of the Beacon was raised, null until it is.
	var beacon_stages: Array = []
	## The second round's play and counts.
	var second_round: RoundPlayer
	## The material a salvage find collected at the last look went to: hauls are only collected
	## at a look, and a workshop built on its step is built after them.
	var _salvage: StringName = &""
	## The trip each hero is sent on.
	var _trip: StringName = &""
	var _rotating: bool = false
	## How many of the --series rows have been given the works' columns.
	var _rows: int = 0

	func _init(
		look_hours: float, rotating: bool, playing: bool, trades: bool, waters: bool
	) -> void:
		look_ticks = maxi(GamePace.ticks_in(look_hours * 3600.0), 1)
		_rotating = rotating
		second_round = RoundPlayer.new(playing, trades, waters)
		for id: StringName in Content.trip_ids():
			if _trip == &"" or Content.trip(id).ticks() <= look_ticks:
				_trip = id
		for id: StringName in Content.resource_ids():
			hauled[String(id)] = 0
		for id: StringName in Content.material_ids():
			salvaged[String(id)] = 0
		kiln_levels.resize(Content.workshop(KILN).levels())
		beacon_stages.resize(Content.great_work(BEACON).stages())

	## Collects, builds, queues, raises, plays the round and sends, as the class says; true when
	## the kiln's or the apothecary's next level is asked for.
	func look(sim: Simulation) -> bool:
		var gathering: Gathering = sim.gathering
		_salvage = TripRules.salvaged(sim.works)
		# What the party will hold once this look's hauls are collected, before the kiln is fed.
		var held: Dictionary[StringName, int] = {}
		for resource: StringName in Content.resource_ids():
			held[resource] = sim.party.resource(resource)
		var free: Array[Hero] = []
		for hero: Hero in sim.party.bench:
			var state: Gathering.State = gathering.state_of(hero.id)
			if state == Gathering.State.OUT and gathering.ticks_left(hero.id) > 1:
				continue
			if state != Gathering.State.NONE:
				gathering.collect(hero.id)
				held[Content.area(gathering.area_of(hero.id)).resource] += gathering.haul_of(
					hero.id
				)
			free.append(hero)
		var works: Works = sim.works
		var building: bool = works.can_build(KILN)
		var kiln_gold: int = 0
		if building:
			kiln_gold = Content.workshop(KILN).level_gold[works.level(KILN)]
			works.build(KILN)
		if second_round.build(sim, kiln_gold):
			building = true
		_feed(sim, held, KILN)
		if second_round.playing:
			_feed(sim, held, RoundPlayer.APOTHECARY)
		for i: int in Content.great_work(BEACON).stages() - works.stage(BEACON):
			works.raise(BEACON)
		second_round.play(sim)
		var area: StringName = _area(sim, held)
		var next: StringName = GatherPlayer._next_colony_rank(sim)
		for hero: Hero in free:
			if _kept_for_rotation(sim, hero):
				continue
			var to: StringName = second_round.area_for(sim, hero, held, area, next)
			if to != &"":
				gathering.send(hero.id, to, _trip)
		return building

	## Fills workshop [param id]'s queue from [param held], and takes what the batches cost out
	## of it.
	static func _feed(sim: Simulation, held: Dictionary[StringName, int], id: StringName) -> void:
		var level: int = sim.works.level(id)
		if level == 0:
			return
		var shop: WorkshopDef = Content.workshop(id)
		for i: int in shop.level_holds[level - 1] - sim.works.held(id):
			for resource: StringName in shop.inputs:
				if held[resource] < shop.inputs[resource]:
					return
			for resource: StringName in shop.inputs:
				held[resource] -= shop.inputs[resource]
			sim.works.queue(id)

	## Counts what [param events], drained after a step, tell of the works, and gives each new
	## row of [param series] the store's firebrick and the Beacon's stage.
	func hear(sim: Simulation, events: Array[SimEvent], series: SimSeries) -> void:
		for event: SimEvent in events:
			match event.kind:
				SimEvent.Kind.TRIP_STARTED:
					trips += 1
				SimEvent.Kind.TRIP_COLLECTED:
					hauled[String(Content.resource_ids()[event.target_id])] += event.amount
				SimEvent.Kind.TRIP_FIND:
					var find: FindDef = Content.find(Content.find_ids()[event.target_id])
					if find.kind == FindDef.Kind.MATERIAL:
						salvaged[String(_salvage)] += event.amount
				SimEvent.Kind.BATCH_FIRED:
					if Content.workshop_ids()[event.source_id] == KILN:
						batches += 1
				SimEvent.Kind.WORKSHOP_BUILT:
					if Content.workshop_ids()[event.source_id] == KILN:
						kiln_levels[event.amount - 1] = _hours(sim)
				SimEvent.Kind.GREAT_WORK_RAISED:
					if Content.great_work_ids()[event.source_id] == BEACON:
						beacon_stages[event.amount - 1] = _hours(sim)
		second_round.hear(sim, events, series, _salvage)
		while _rows < series.rows.size():
			series.rows[_rows]["firebrick"] = sim.works.material(_firebrick())
			series.rows[_rows]["beacon"] = sim.works.stage(BEACON)
			_rows += 1

	## Adds what the works did to [param summary].
	func tell(sim: Simulation, summary: Dictionary) -> void:
		summary["trips"] = trips
		summary["hauled"] = hauled
		summary["salvaged"] = salvaged
		summary["batches"] = batches
		summary["firebrick"] = sim.works.material(_firebrick())
		summary["kiln_levels"] = kiln_levels
		summary["beacon_stages"] = beacon_stages
		second_round.tell(summary)

	## The open area the bench is sent to (see the class), [param held] being what the party
	## holds once the look's hauls are in and the kiln fed; empty with none open.
	static func _area(sim: Simulation, held: Dictionary[StringName, int]) -> StringName:
		if sim.works.level(KILN) > 0:
			var kiln: WorkshopDef = Content.workshop(KILN)
			var most: StringName = &""
			var most_short: int = 0
			for resource: StringName in kiln.inputs:
				var short: int = kiln.inputs[resource] - held[resource]
				if short > most_short:
					most = resource
					most_short = short
			var for_kiln: StringName = GatherPlayer._area_of(sim, most) if most != &"" else &""
			if for_kiln != &"":
				return for_kiln
		var next: StringName = GatherPlayer._next_colony_rank(sim)
		if next != &"":
			var short_of: StringName = GatherPlayer._shortest(sim, next)
			var for_rank: StringName = (
				GatherPlayer._area_of(sim, short_of) if short_of != &"" else &""
			)
			if for_rank != &"":
				return for_rank
		var least: StringName = &""
		for id: StringName in Content.area_ids():
			if not sim.expedition.travel.is_open(id):
				continue
			if least == &"" or held[Content.area(id).resource] < held[Content.area(least).resource]:
				least = id
		return least

	## True when, under --rotate, [param hero] is one the rotation would send down now.
	func _kept_for_rotation(sim: Simulation, hero: Hero) -> bool:
		if not _rotating or hero.at_cap():
			return false
		for fielded: Hero in sim.party.heroes:
			if not fielded.at_cap():
				return false
		return true

	static func _firebrick() -> StringName:
		return Content.great_work(BEACON).material

	static func _hours(sim: Simulation) -> float:
		return roundf(GamePace.real(sim.seconds()) / 36.0) / 100.0
