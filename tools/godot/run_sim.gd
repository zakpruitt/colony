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


func _init() -> void:
	var options: Dictionary[String, String] = _options()
	var shape: Labyrinth.Shape = Labyrinth.Shape.FLAT
	if options.has("winding"):
		shape = Labyrinth.Shape.WINDING
	var sim: Simulation = _start(options, _option(options, "seed", "1").to_int(), shape)
	if sim == null or not _set_out(sim, options):
		quit(1)
		return
	var summary: Dictionary = _run(sim, _player(sim, options), options)
	if not _write_save(sim, _option(options, "write-save", "")):
		quit(1)
		return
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


## Readies [param sim] as [param options] say: its pet, its first target and the area it begins in.
## False, with an error, for a pet or an area there is none of.
func _set_out(sim: Simulation, options: Dictionary[String, String]) -> bool:
	for named: String in ["area", "farm"]:
		if options.has(named) and Content.area(StringName(options[named])) == null:
			push_error("run_sim: unknown area '%s' (--%s)" % [options[named], named])
			return false
	if options.has("pet") and not _field_pet(sim, StringName(_option(options, "pet", ""))):
		return false
	if options.has("stable-seconds"):
		sim.expedition.stable_seconds = _option(options, "stable-seconds", "").to_float()
	if options.has("target-depth"):
		sim.set_target_depth(_option(options, "target-depth", "").to_int())
	if options.has("area"):
		var area := StringName(_option(options, "area", ""))
		sim.expedition.travel.open[area] = true
		sim.set_destination(area, maxi(_option(options, "target-depth", "1").to_int(), 1))
	return true


## Gives [param sim]'s colony pet [param id] and sends it down with the party from the first
## step; false, with an error, for an unknown pet.
func _field_pet(sim: Simulation, id: StringName) -> bool:
	if Content.pet(id) == null:
		push_error("run_sim: unknown pet '%s'" % id)
		return false
	sim.pets.give(id)
	sim.pets.field(id)
	return true


## The player [param options] ask for.
func _player(sim: Simulation, options: Dictionary[String, String]) -> RunPlayer:
	var player := RunPlayer.new(sim)
	player.buys_upgrades = options.has("buy-upgrades")
	player.buys_looks = options.has("buy-looks")
	player.spends_talents = options.has("spend-talents")
	player.travels = options.has("travel")
	player.recruits = options.has("recruit")
	player.rotates = options.has("rotate")
	player.farm = StringName(_option(options, "farm", ""))
	if options.has("farm") and options.has("area"):
		player.start_farming()
	if options.has("gather"):
		player.gather = GatherPlayer.new()
	if options.has("works"):
		var rounds: bool = not options.has("no-round")
		player.works = (
			WorksPlayer
			. new(
				# dev.py refuses a look of no time; one under a tick here is a look every tick.
				_option(options, "works-look", "2").to_float(),
				player.rotates,
				rounds,
				not options.has("no-trader"),
				not options.has("no-tree")
			)
		)
		if options.has("no-knacks") or not rounds:
			RoundPlayer.leave_out_knacks()
		if not rounds:
			RoundPlayer.leave_out_finds()
	return player


## Plays [param sim] for the time [param options] give it, and says what came of it.
func _run(sim: Simulation, player: RunPlayer, options: Dictionary[String, String]) -> Dictionary:
	var minutes: float = _option(options, "minutes", "10").to_float()
	var span: float = _option(options, "series", "0").to_float()
	var stop_beaten := StringName(_option(options, "stop-beaten", ""))
	var benched: bool = player.recruits or player.rotates
	var series := SimSeries.new(sim, span, benched, player.buys_looks)
	var book := RunBook.new(sim)
	var seed_value: int = _option(options, "seed", "1").to_int()
	for index: int in roundi(minutes * 60.0 * Simulation.TICKS_PER_SECOND):
		if stop_beaten != &"" and index % RunPlayer.LOOK_TICKS == 0:
			if sim.expedition.travel.guardians_beaten.has(stop_beaten):
				break
		player.play(index)
		var fight: Battle = sim.expedition.battle
		sim.step()
		if options.has("timeline"):
			book.note_affordable(sim)
		var events: Array[SimEvent] = sim.drain_events()
		series.hear(events)
		if player.works != null:
			player.works.hear(sim, events, series)
		for event: SimEvent in events:
			book.hear(sim, event, fight)
			player.hear(event)
	var summary: Dictionary = {"seed": seed_value, "minutes": minutes}
	book.tell(summary)
	_tell_state(sim, book, summary)
	summary["milestones"] = series.milestones()
	summary["level_hours"] = series.level_hours
	if options.has("series"):
		summary["series"] = series.rows
	if options.has("timeline"):
		summary["timeline"] = book.timeline()
	if options.has("winding"):
		summary["caches_opened"] = book.caches
	if options.has("pet"):
		summary["pets"] = {"fielded": sim.pets.fielded, "found": sim.pets.found()}
	if player.buys_looks:
		summary["wardrobe_full"] = series.wardrobe_full
	if benched:
		summary["bench"] = sim.party.bench.map(_hero_row)
	player.tell(summary)
	return summary


## Adds to [param summary] what [param sim] holds as the run ends.
func _tell_state(sim: Simulation, book: RunBook, summary: Dictionary) -> void:
	var run: Expedition = sim.expedition
	var heroes: Array[Dictionary] = []
	for hero: Hero in sim.party.heroes:
		var row: Dictionary = _hero_row(hero)
		row["talents"] = hero.talents()
		row["full_at"] = book.full_at.get(hero.id, null)
		heroes.append(row)
	summary["heroes"] = heroes
	summary["final_depth"] = run.depth
	summary["last_stable_depth"] = run.last_stable_depth
	summary["target_depth"] = run.target_depth
	summary["deepest_depth"] = run.deepest_depth
	summary["gold"] = sim.party.gold
	summary["upgrades"] = SimSeries.upgrade_ranks(sim)
	summary["resources"] = SimSeries.resource_counts(sim)
	# The area the party stands in and its stage; on its way elsewhere, the area it left.
	summary["area"] = String(run.place)
	summary["stage"] = run.depth
	summary["areas"] = _areas(sim)
	summary["open_areas"] = _open_areas(sim)
	summary["mastery"] = _mastery(sim)
	summary["state_hash"] = sim.state_hash()
	if run.state == Expedition.State.JOURNEYING:
		var stage: int = run.travel.journey_stage(run)
		summary["journeying_to"] = {"area": String(run.area), "stage": stage}


## Writes the save of [param sim] in the file at [param path], if one is asked for; false, with an
## error, when it cannot.
func _write_save(sim: Simulation, path: String) -> bool:
	if path == "":
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("run_sim: cannot write the save")
		return false
	file.store_string(JSON.stringify(sim.to_save()))
	file.close()
	return true


func _hero_row(hero: Hero) -> Dictionary:
	return {"class": String(hero.class_id), "level": hero.level, "xp": hero.xp}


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


## The open areas' ids, in area order.
func _open_areas(sim: Simulation) -> Array[String]:
	var open: Array[String] = []
	for id: StringName in Content.area_ids():
		if sim.expedition.travel.is_open(id):
			open.append(String(id))
	return open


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
