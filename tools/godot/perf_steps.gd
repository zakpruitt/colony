class_name PerfSteps
extends RefCounted
## The two largest parts of a frame, [method World.sync] and [method Hud.advance], played here
## step by step with a clock around each step, for `python tools/dev.py perf`. The game has no
## timer of its own, so these are copies of the two bodies, statement for statement, that call
## the same members in the same order: the run plays the same frames it would have played.
##
## A copy is only true while the body it copies is unchanged. [method stale] compares each
## body's text (comments and blank lines left out) with the fingerprint kept here. A body that
## has changed is stale: the run times it as one whole, by calling the game's own function, and
## leaves its steps out until its copy below is made again and its fingerprint set to the one
## the run prints.

## The script and the first line of each copied body, and the MD5 of its text as [method body]
## reads it.
const BODIES: Array[Dictionary] = [
	{
		"name": "World.sync",
		"script": "res://game/world/world.gd",
		"head": "func sync(delta: float) -> void:",
		"md5": "18388629b61889d9ee918e71fbd8e34e",
	},
	{
		"name": "Hud.advance",
		"script": "res://game/hud/hud.gd",
		"head": "func advance(delta: float) -> void:",
		"md5": "8a5168f605d5ec870aa8d5068af4cb2a",
	},
]

## Step name -> microseconds, for the frame being played.
var world_steps: Dictionary[String, int] = {}
var hud_steps: Dictionary[String, int] = {}
## Microseconds the listeners of the world's events have used so far, counted by the meter:
## the events' step leaves them out, as they are parts of their own.
var listener_usec: int = 0

var _mark: int = 0
## Each frame piece's step name, made once.
var _piece_labels: Dictionary[Object, String] = {}


## Each copied body whose text no longer matches its fingerprint, as "name", "script" and the
## "md5" it has now. A body named in [param forced] counts as changed whatever its text, so a
## test can see a stale body handled.
static func stale(forced: PackedStringArray = []) -> Array[Dictionary]:
	var found_stale: Array[Dictionary] = []
	for entry: Dictionary in BODIES:
		var script_path: String = entry["script"]
		var head: String = entry["head"]
		var body_name: String = entry["name"]
		var text: String = FileAccess.get_file_as_string(script_path)
		var found: String = body(text, head).md5_text()
		var kept: String = entry["md5"]
		if found != kept or forced.has(body_name):
			found_stale.append({"name": body_name, "script": script_path, "md5": found})
	return found_stale


## The body of the function whose first line is [param head] in [param text]: each line
## stripped, without comments, blank lines dropped, joined by newlines. Empty if not found.
static func body(text: String, head: String) -> String:
	var lines: PackedStringArray = text.split("\n")
	var kept: PackedStringArray = []
	var inside: bool = false
	for raw: String in lines:
		var line: String = raw.trim_suffix("\r")
		if not inside:
			inside = line == head
			continue
		var outside: bool = not line.begins_with("\t") and not line.begins_with(" ")
		if not line.is_empty() and outside and not line.begins_with("#"):
			break
		var code: String = line.get_slice("#", 0).strip_edges()
		if not code.is_empty():
			kept.append(code)
	return "\n".join(kept)


## The file name of the game's script [param object] runs (the first under `res://game/` in its
## script's chain), or its engine class when it has none.
static func script_of(object: Object) -> String:
	var script: Script = object.get_script() as Script
	while script != null:
		if script.resource_path.begins_with("res://game/"):
			return script.resource_path.get_file()
		script = script.get_base_script()
	return object.get_class()


## Plays [method World.sync] on [param world] for [param delta], timing each step.
func world_sync(world: World, delta: float) -> void:
	world_steps.clear()
	_start()
	if world.simulation == null or world.labyrinth_view == null:
		return
	var simulation: Simulation = world.simulation
	var now: int = simulation.tick
	world._catching_up = (world._last_tick >= 0 and now - world._last_tick > World.STALL_TICKS)
	world._snap_all = world._last_tick < 0 or world._catching_up
	world._snap_heroes = false
	world._snap_camera = false
	world._last_tick = now
	if world._snap_all:
		world._fight_moves.stop_all(world)
	if world._catching_up and world.bubbles != null:
		world.bubbles.clear()

	var events: Array[SimEvent] = simulation.drain_events()
	var arriving: bool = world._arrives_in(events)
	world.labyrinth_view.resting = not events.is_empty()
	if not arriving:
		world._catch_up_with_state(delta)
	_lap(world_steps, "state")
	var heard_before: int = listener_usec
	for event: SimEvent in events:
		world.guardians.observe(event, simulation)
		world._show(event, world.may_animate(event))
		world.crossing.heard(event)
		world.sim_event.emit(event)
	_lap(world_steps, "events", listener_usec - heard_before)
	if world.labyrinth_view.labyrinth != simulation.labyrinth:
		world._change_area()
	if arriving:
		world._catch_up_with_state(delta)
	var expedition: Expedition = simulation.expedition
	if expedition.state == Expedition.State.REVIVING and not world.fallen_party.is_telling():
		var left: float = float(expedition.revive_tick - now) / Simulation.TICKS_PER_SECOND
		world.fallen_party.wiped(Expedition.REVIVE_SECONDS - left)
	world.crossing.update(simulation, world.journey.is_shown() and not world._catching_up)
	_lap(world_steps, "state")
	world.journey.follow(delta, world._catching_up)
	_lap(world_steps, "journey")
	if world.cast.scan_due:
		world.cast.scan()
	_lap(world_steps, "state")

	world.cast.settle_heroes(world._snap_all)
	world.cast.remove_unwanted()
	_lap(world_steps, "settle and remove")
	world.class_drawers.advance(delta, world._catching_up)
	_lap(world_steps, "class drawers")
	world.bolts.advance_strikes(delta, world._catching_up)
	_lap(world_steps, "strikes")
	world.guardian_looks.settle()
	_lap(world_steps, "class drawers")
	world.camp.animate(delta)
	if world._catching_up:
		world.camp.catch_up()
		world.quest_props.catch_up()
		world.arrivals.catch_up()
	world.quest_stage.update()
	world.arrivals.advance(delta)
	_lap(world_steps, "camp and quests")
	var game_delta: float = delta * GamePace.RATE
	world._follow(game_delta)
	_lap(world_steps, "follow")
	world._act()
	_lap(world_steps, "act")
	if world.pet.busy():
		world.pet.advance(delta, world._snap_all or world._snap_heroes)
		world.journey.place_pet()
	_lap(world_steps, "pet")
	world.quest_props.animate(delta)
	world.side_props.animate(delta)
	_lap(world_steps, "camp and quests")
	world.cast.hide_unseen()
	_lap(world_steps, "hide unseen")
	if world._frozen > 0.0:
		world._frozen -= delta
		for id: int in world._sprites:
			var sprite: CharacterSprite = world._sprites[id]
			var playing: int = sprite.moves.names().size()
			sprite.moves.advance(delta)
			if sprite.moves.names().size() < playing:
				sprite.advance(0.0)
	else:
		for id: int in world._sprites:
			if not world.fallen_party.animate(id, world._sprites[id], delta):
				world._sprites[id].advance(delta)
	world.cast.show_heroes()
	_lap(world_steps, "sprites")
	world.cast.remove_finished()
	_lap(world_steps, "settle and remove")
	SpriteBounds.measure_ahead(world.cast.reach_due, World.REACH_STEPS)
	_lap(world_steps, "reaches ahead")
	world.bolts.fly(game_delta)
	world._place_party_light()
	_lap(world_steps, "bolts and light")
	var arrived: bool = world._snap_heroes or (world._snap_all and not world._catching_up)
	world.ambience.follow_party(
		simulation.expedition, world._shown, arrived, world._catching_up, now
	)
	_lap(world_steps, "ambience")
	world.eyes.watch(world.cast.waiting, delta)
	world.target_marker.follow(simulation, world.party_feet.middle(true), delta)
	_lap(world_steps, "eyes and marker")
	world._aim_camera(delta)
	_lap(world_steps, "camera")
	world.journey.light_up(delta)
	_lap(world_steps, "journey")
	if world.bubbles != null:
		world.bubbles.advance(delta)
	_lap(world_steps, "bubbles")


## Plays [method Hud.advance] on [param hud] for [param delta], timing each step; a frame piece
## is a step of its own, named for its script.
func hud_advance(hud: Hud, delta: float) -> void:
	hud_steps.clear()
	var piece_steps: Array[String] = []
	for piece: FramePiece in hud.pieces:
		if not _piece_labels.has(piece):
			_piece_labels[piece] = "piece:" + script_of(piece)
		piece_steps.append(_piece_labels[piece])
	_start()
	var simulation: Simulation = hud._simulation
	if simulation == null:
		return
	var stalled: bool = hud._seen_tick >= 0 and simulation.tick - hud._seen_tick > World.STALL_TICKS
	hud._seen_tick = simulation.tick
	var reviving: bool = simulation.expedition.state == Expedition.State.REVIVING
	var recovery: float = 0.0
	if reviving:
		var whole: float = Combatant.seconds_to_ticks(Expedition.REVIVE_SECONDS)
		var left: float = simulation.expedition.revive_tick - simulation.tick
		recovery = clampf(1.0 - left / maxf(whole, 1.0), 0.0, 1.0)
	var battle: Battle = simulation.expedition.battle
	var fighting: bool = simulation.expedition.state == Expedition.State.FIGHTING
	for hero: Hero in simulation.party.heroes:
		var frame: HeroFrameView = hud._frames_by_id.get(hero.id, null)
		if frame != null:
			frame.recovering = reviving
			frame.recovery = recovery
			frame.fighter = battle.combatant(hero.id) if fighting and battle != null else null
			frame.refresh(hero, delta)
			if stalled:
				frame.snap()
	if stalled:
		hud._gold.set_at(simulation.party.gold)
		hud._depth_emphasis = 0.0
		hud._depth = simulation.expedition.depth
	_lap(hud_steps, "hero frames")
	hud.journal.advance(delta)
	_lap(hud_steps, "journal")
	hud.goals.advance(delta)
	_lap(hud_steps, "goals")
	for index: int in hud.pieces.size():
		var piece: FramePiece = hud.pieces[index]
		piece.advance(delta)
		if stalled:
			piece.catch_up()
		_lap(hud_steps, piece_steps[index])
	hud._advance_gold(delta)
	hud._advance_depth(delta)
	_lap(hud_steps, "gold and depth")
	hud._advance_shop(delta)
	_lap(hud_steps, "shop")
	if hud.hero_windows != null:
		hud.hero_windows.advance(delta)
	_lap(hud_steps, "hero windows")
	hud.tally.advance(delta)
	_lap(hud_steps, "tally")
	hud.area_map.advance(delta)
	hud._light_area()
	_lap(hud_steps, "area map")
	if hud._frame_moved():
		hud._lay_out_frame()
	_lap(hud_steps, "layout")
	hud.defeat_note.advance(delta)
	_lap(hud_steps, "defeat note")
	hud.frame_tip.advance(delta)
	_lap(hud_steps, "tip")
	hud.veil.refresh()
	_lap(hud_steps, "veil")


func _start() -> void:
	_mark = Time.get_ticks_usec()


## Adds the time since the last mark, less [param left_out], to [param step] of [param steps].
func _lap(steps: Dictionary[String, int], step: String, left_out: int = 0) -> void:
	var now: int = Time.get_ticks_usec()
	steps[step] = steps.get(step, 0) + maxi(now - _mark - left_out, 0)
	_mark = now
