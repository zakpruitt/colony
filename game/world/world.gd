class_name World
extends Node2D
## The running simulation on screen: the labyrinth around the party, a sprite for every hero and
## for every monster waiting in a built level, fights acted out from the simulation's events, and
## the camera on the party.
##
## The world only reads the simulation. Each frame [method sync] drains its events, acts them out
## and emits each as [signal sim_event], then eases every sprite toward where the simulation says
## it is. Sprite animation and the camera are advanced from [method sync] too (their own
## [code]_process[/code] is turned off), so a test that calls [method sync] sees exactly what a
## frame would show.
##
## Children, in draw order: the labyrinth view, the ambience, SideProps, QuestProps, the Camp
## (the party's while it rests), Characters,
## Effects and the camera; and FallenParty, which keeps the fallen on screen and tells a wipe,
## ZoneCrossing, which dims the screen between places, Journey, the passage walked to another area,
## and UnseenEyes, the eyes of the monsters
## waiting in the black; and RosterArrivals, which fades a hero out and another in when the four
## going down change. A hero not going down has no sprite of the world's. The pet going down with
## the party is [member pet]'s; its figure stands among the Characters. Beside them it keeps a
## QuestStage (not a node): who works a quest, where, and who sits and watches.
##
## The world shows one stage at a time, as its own place ([member LabyrinthView.zoned]).
## The party never climbs on screen: it walks into a doorway, the screen dims, the world changes
## to the stage it is going to while it is dark ([method ZoneCrossing.stage_shown]) and opens on
## the party stepping out of a doorway there. Nothing on screen moves up or down between stages.

## Every simulation event, once, in order, in the frame it happened. A listener under `game/`
## connects to [member listeners], not here.
signal sim_event(event: SimEvent)

const TILE: float = LabyrinthView.TILE
## How high above its feet a character is aimed at, in pixels: bolts fly at this height.
const AIM_HEIGHT: float = 12.0
## Events at most this many ticks old (half a second at one game second a second, as long in real
## time at the pace, rounded up) start animations; older events, seen after a stall, only bring
## the picture up to date.
const ANIMATE_TICKS: int = ceili(Simulation.TICKS_PER_SECOND / 2 * GamePace.RATE)
## More ticks than this between two syncs is a stall: every sprite jumps to its place.
const STALL_TICKS: int = ANIMATE_TICKS
## The party's walking speed, in pixels per second.
const WALK_SPEED: float = Expedition.PARTY_SPEED * TILE
## The fastest a sprite runs to a new place (lining up, regrouping, onto the ladder).
const RUN_SPEED: float = 3.0 * WALK_SPEED
## How fast a sprite closes on its simulation position: each second it covers all but e^-rate of
## the gap, so in steady walking it trails by about WALK_SPEED / FOLLOW_RATE pixels and moves on
## every frame. Capped at RUN_SPEED.
const FOLLOW_RATE: float = 8.0
## Closer than this many pixels, a sprite settles exactly on its place.
const SETTLE: float = 0.1
## Further than this many pixels from its place, a sprite walks to it.
const MOVING_GAP: float = 2.0
## How far ahead of the party the camera looks, and how far above its feet, in pixels.
const LOOK_AHEAD: float = 3.0 * TILE
const LOOK_ABOVE: float = 3.0 * TILE
## A sprite's pivot pixel is the bottom row of its feet, drawn just below the node's position.
## The characters are lifted by that one row, so feet stand on the floor line instead of sinking
## one pixel into it, while every position (and [method feet_position]) is the floor pixel itself.
const FEET_LIFT: Vector2 = Vector2(0, -1)
## The effects layer's absolute z: over the ambience's darkness and glow.
const EFFECTS_Z: int = 110
## A Deepglow character's absolute z: over the darkness (100) and flame glow (101), under the
## veil (103), so the cave does not dim it and an unseen room still hides it.
const DEEPGLOW_Z: int = 102
## What lies about a fight, the coins spilt in it: over the darkness, behind every figure.
const SPILT_Z: int = 101
## How far above the feet the party's light sits, in pixels.
const PARTY_LIGHT_HEIGHT: float = 14.0
## The poses of [method SpriteBounds.reach] played each sync for the sheets not yet measured:
## about a millisecond of them, so a sheet is known a fifth of a second after it is first seen.
const REACH_STEPS: int = 30

## Set before entering the tree.
var simulation: Simulation
## What colour each hero is drawn in ([Main]'s); one is made from the simulation's wardrobe as the
## world enters the tree without one. Set before entering the tree.
var looks: HeroLooks
## Who hears each kind of [signal sim_event]: every listener under `game/` connects here, saying
## the kinds it hears ([method WorldListeners.hear]).
var listeners: WorldListeners = WorldListeners.new()

var labyrinth_view: LabyrinthView
var camera: WorldCamera
## World-space parent for effects, drawn above characters.
var effects_layer: Node2D
## Every passing effect on [member effects_layer], made and freed through it.
var fx: FxPool
## The blurred picture of what glows, added over the world; set by [Main], null without it.
var glow: WorldGlow
## Which fighters are guardians, kept from the events.
var guardians: GuardianRecord = GuardianRecord.new()
## Light, darkness and decoration around the labyrinth view.
var ambience: Ambience
## The arrow over the party pointing toward its target depth.
var target_marker: TargetMarker
## The quests waiting in chambers, and the work on one.
var quest_props: QuestProps
## The gates and caches of the side paths.
var side_props: SideProps
## The party's camp while it rests.
var camp: CampView
## Who works a quest and who sits and watches.
var quest_stage: QuestStage
## The fallen heroes, and the story of a wipe.
var fallen_party: FallenParty
## The dimming and the title between places.
var crossing: ZoneCrossing
## The passage walked on the way to another area.
var journey: JourneyView
## The eyes of the monsters waiting where the party has not seen.
var eyes: UnseenEyes
## The heroes fading in and out as the four going down change.
var arrivals: RosterArrivals
## The pet going down with the party, trailing the last hero.
var pet: PetView = PetView.new()
## Each class's drawer of its abilities' looks, beside the effects layer.
var class_drawers: ClassDrawers
## The guardians' own moves on screen, a look for each.
var guardian_looks: GuardianLooks
## Who stands in the world: its Characters node, the sprites under it, and those made ahead.
var cast: WorldCast
## The shots and heals in flight.
var bolts: Bolts
## Where the party's feet are.
var party_feet: PartyFeet
## The motes of the draught running, at the heroes' feet.
var draught_motes: DraughtMotes
## The bubbles on the UI layer that characters speak in, set by [Main]; null in a world with no UI
## layer, where [method say] does nothing. The world moves them on at the end of each sync.
var bubbles: SpeechBubbles:
	set(value):
		bubbles = value
		if value != null:
			value.world = self

## Attacks winding up: attacker id to Vector2i(target id, the tick it strikes on).
var _windups: Dictionary[int, Vector2i] = {}
## The simulation tick at the last sync, or -1 before the first.
var _last_tick: int = -1
## True for the sync in progress when it is to put every sprite (or only the heroes) in place.
var _snap_all: bool = false
var _snap_heroes: bool = false
## True for the sync in progress when it catches up on a stall.
var _catching_up: bool = false
## Seconds left in which character animation stands still (a crit's hit-stop).
var _frozen: float = 0.0
## When each hero's foot comes down as it walks.
var _footfalls := Footfalls.new()
## Heroes kept out of a fighting guardian's body.
var _spacing := GuardianSpacing.new()
## The heroes' moves, started and ended from the events.
var _fight_moves := FightMoves.new()
## True for the sync in progress when the camera is to jump to the party.
var _snap_camera: bool = false
## The stage shown, or 0 before the first.
var _shown: int = 0
## The ladders a hero may climb on the level shown, its side paths' among them; made once a level.
var _ladders: Array[Rect2i] = []
var _ladders_of: LabyrinthLevel
## The cast's own sprites, goals and monsters by id (the same dictionaries, which it never
## replaces), read many times a frame: held here so a frame's loops do not ask the cast for them.
var _sprites: Dictionary[int, CharacterSprite]
var _goals: Dictionary[int, Vector2]
var _monsters: Dictionary[int, Combatant]


func _init() -> void:
	sim_event.connect(listeners.tell)  # first, so the listeners here hear before any other


func _ready() -> void:
	# After the SimDriver (priority 0), so a frame shows the ticks it stepped.
	process_priority = 1
	if looks == null:
		looks = HeroLooks.new(simulation.wardrobe)
	# First, so whatever else hears these events this frame finds the hero dressed.
	listeners.hear(looks.hear, [SimEvent.Kind.COSMETIC_WORN, SimEvent.Kind.COSMETIC_TAKEN_OFF])
	labyrinth_view = LabyrinthView.new()
	labyrinth_view.name = "LabyrinthView"
	labyrinth_view.labyrinth = simulation.labyrinth
	labyrinth_view.zoned = true
	labyrinth_view.area = simulation.expedition.place
	add_child(labyrinth_view)
	# After the view and before the characters, so props draw behind the heroes.
	ambience = Ambience.new()
	ambience.name = "Ambience"
	ambience.process_priority = 2  # after this node has placed the party's light
	add_child(ambience)
	ambience.setup(labyrinth_view)
	ambience.beacon.setup(simulation, listeners)
	ambience.drift.setup(simulation, listeners)
	# Props stand on the floor behind the characters.
	side_props = SideProps.new()
	side_props.name = "SideProps"
	add_child(side_props)
	side_props.setup(self, simulation)
	quest_props = QuestProps.new()
	quest_props.name = "QuestProps"
	add_child(quest_props)
	quest_props.setup(self, simulation)
	camp = CampView.new()
	camp.name = "Camp"
	add_child(camp)
	camp.setup(self, simulation)
	quest_stage = QuestStage.new()
	quest_stage.setup(self, simulation)
	cast = WorldCast.new()
	cast.setup(self)
	cast.forgotten.connect(func(id: int) -> void: _windups.erase(id))  # no wind-up of one gone
	add_child(cast)
	_sprites = cast.sprites
	_goals = cast.goals
	_monsters = cast.monsters
	party_feet = PartyFeet.new(self)
	effects_layer = Node2D.new()
	effects_layer.name = "Effects"
	# Above the darkness and glow, so bolts, numbers and sparks keep their true colours.
	effects_layer.z_index = EFFECTS_Z
	effects_layer.z_as_relative = false
	add_child(effects_layer)
	fx = FxPool.new()
	fx.setup(effects_layer)
	draught_motes = DraughtMotes.new()
	add_child(draught_motes)
	draught_motes.setup(self)
	bolts = Bolts.new(self)
	class_drawers = ClassDrawers.new()
	class_drawers.setup(self)
	guardian_looks = GuardianLooks.new()
	guardian_looks.setup(self)
	guardians.note(simulation)
	target_marker = TargetMarker.new()
	target_marker.z_index = EFFECTS_Z
	target_marker.z_as_relative = false
	add_child(target_marker)
	camera = WorldCamera.new()
	camera.name = "WorldCamera"
	add_child(camera)
	camera.set_process(false)
	fallen_party = FallenParty.new()
	fallen_party.name = "FallenParty"
	add_child(fallen_party)
	fallen_party.setup(self)
	crossing = ZoneCrossing.new()
	crossing.name = "ZoneCrossing"
	add_child(crossing)
	journey = JourneyView.new()
	journey.name = "Journey"
	add_child(journey)
	journey.setup(self)
	eyes = UnseenEyes.new()
	add_child(eyes)
	eyes.setup(self)
	arrivals = RosterArrivals.new()
	arrivals.name = "RosterArrivals"
	add_child(arrivals)
	arrivals.setup(self)
	pet.setup(self)
	sync(0.0)


func _process(delta: float) -> void:
	sync(delta)


func _exit_tree() -> void:
	SpriteBounds.drop_unfinished()
	cast.ahead.clear()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = KeyBook.fresh_key(event)
	if key == null or camera == null:
		return
	if key.keycode == KEY_Z:
		toggle_zoom()
		get_viewport().set_input_as_handled()


## Switches between the normal view and the close one, eased by the camera.
func toggle_zoom() -> void:
	camera.set_zoom_level(2 if camera.zoom_level() == 1 else 1)


## The world [param node] hangs in, or null: a figure shown in a window has none. It climbs the
## tree, so ask as the node enters it.
static func above(node: Node) -> World:
	var over: Node = node.get_parent()
	while over != null and not over is World:
		over = over.get_parent()
	return over as World


## The sprite of a hero going down (ids below 100) or monster (ids from 100), or null.
func character(id: int) -> CharacterSprite:
	return _sprites.get(id, null)


## Pixel position of that character's feet, or Vector2.ZERO if there is none. A hero lying on its
## back has its feet on the floor under it.
func feet_position(id: int) -> Vector2:
	var sprite: CharacterSprite = character(id)
	return fallen_party.feet_of(id, sprite.position) if sprite != null else Vector2.ZERO


## True when [param event] may start a move, an effect, a sound or a flash: it is recent and the
## world is not catching up. Every listener to [signal sim_event] asks this and nothing else.
func may_animate(event: SimEvent) -> bool:
	return is_recent(event) and not catching_up()


## False for an event so old (after a stall) that it should start no animation or effect.
func is_recent(event: SimEvent) -> bool:
	return simulation != null and simulation.tick - event.tick <= ANIMATE_TICKS


## True during a sync that catches up on a stall (many ticks in one frame; not the world's first
## picture, which has nothing running to catch up on, nor a move to another stage or area, which
## clears its own): it starts nothing, only brings the picture up to date. What clears its running
## effects then reads it; what starts one asks [method may_animate].
func catching_up() -> bool:
	return _catching_up


## Shows [param text] in a bubble over [param speaker]: a hero or monster id, or a Callable that
## returns a point in the world, matched by identity: to replace its line, say again with the
## same Callable, not a new one that returns the same point. [param seconds] of 0 or less holds
## it for a time by its length ([method SpeechBubbles.hold_for]). A new line for the same speaker
## replaces the one showing.
func say(speaker: Variant, text: String, seconds: float = 0.0) -> void:
	if bubbles != null:
		bubbles.show_line(speaker, text, seconds)


## [method say] for a listener to [signal sim_event]: only when [param event] may start something
## ([method may_animate]).
func say_for(event: SimEvent, speaker: Variant, text: String, seconds: float = 0.0) -> void:
	if may_animate(event):
		say(speaker, text, seconds)


## Holds every character's animation still for [param seconds] (a hit-stop): [method sync] goes on
## following the simulation, but does not advance the sprites' animation until it is over. A
## shorter freeze does not cut a longer one short.
func freeze(seconds: float) -> void:
	_frozen = maxf(_frozen, seconds)


## Brings the picture up to date with the simulation. Called every frame after the driver; tests
## call it.
func sync(delta: float) -> void:
	if simulation == null or labyrinth_view == null:
		return
	var now: int = simulation.tick
	_catching_up = _last_tick >= 0 and now - _last_tick > STALL_TICKS
	_snap_all = _last_tick < 0 or _catching_up
	_snap_heroes = false
	_snap_camera = false
	_last_tick = now
	if _snap_all:
		_fight_moves.stop_all(self)  # a stall leaves every body at rest
	if _catching_up and bubbles != null:
		bubbles.clear()  # what was said before a stall is long past

	# When the party has arrived by a journey, the events from before its arrival are shown in
	# the area it left first, and the world changes area when it reaches AREA_CHANGED (monster
	# ids do not name the area, so a death from before must not touch the new area's monsters).
	var events: Array[SimEvent] = simulation.drain_events()
	var arriving: bool = _arrives_in(events)
	labyrinth_view.resting = not events.is_empty()  # a frame with events to show makes nothing
	if not arriving:
		_catch_up_with_state(delta)
	for event: SimEvent in events:
		guardians.observe(event, simulation)
		_show(event, may_animate(event))
		crossing.heard(event)
		sim_event.emit(event)
	if labyrinth_view.labyrinth != simulation.labyrinth:
		_change_area()  # no AREA_CHANGED heard: a world made after the arrival
	if arriving:
		_catch_up_with_state(delta)
	var expedition: Expedition = simulation.expedition
	if expedition.state == Expedition.State.REVIVING and not fallen_party.is_telling():
		# Down with no wipe heard (the world made after time away): the story starts part way.
		var left: float = float(expedition.revive_tick - now) / Simulation.TICKS_PER_SECOND
		fallen_party.wiped(Expedition.REVIVE_SECONDS - left)
	crossing.update(simulation, journey.is_shown() and not _catching_up)
	journey.follow(delta, _catching_up)
	if cast.scan_due:
		cast.scan()

	cast.settle_heroes(_snap_all)
	cast.remove_unwanted()
	class_drawers.advance(delta, _catching_up)
	bolts.advance_strikes(delta, _catching_up)  # after the drawers: an ability has its hero first
	guardian_looks.settle()  # before the sprites move: a swing at nobody stops here
	camp.animate(delta)  # before the heroes are given their places: a rest's are the camp's
	if _catching_up:
		camp.catch_up()
		quest_props.catch_up()
		arrivals.catch_up()
	quest_stage.update()  # before the heroes are given their places: the workers' are its
	arrivals.advance(delta)  # a hero come in stands at its place before the others are moved
	var game_delta: float = delta * GamePace.RATE
	_follow(game_delta)
	_act()
	if pet.busy():
		pet.advance(delta, _snap_all or _snap_heroes)  # after the heroes: it trails the last
		journey.place_pet()
	quest_props.animate(delta)
	side_props.animate(delta)
	cast.hide_unseen()
	if _frozen > 0.0:
		_frozen -= delta
		for id: int in _sprites:
			# A hit-stop holds the pose, not a move's blow; a move that ends in it lets go at once.
			var sprite: CharacterSprite = _sprites[id]
			var playing: int = sprite.moves.names().size()
			sprite.moves.advance(delta)
			if sprite.moves.names().size() < playing:
				sprite.advance(0.0)
	else:
		for id: int in _sprites:
			if not fallen_party.animate(id, _sprites[id], delta):
				_sprites[id].advance(delta)
	cast.show_heroes()
	cast.remove_finished()
	SpriteBounds.measure_ahead(cast.reach_due, REACH_STEPS)
	bolts.fly(game_delta)
	_place_party_light()
	var arrived: bool = _snap_heroes or (_snap_all and not _catching_up)
	ambience.follow_party(simulation.expedition, _shown, arrived, _catching_up, now)
	eyes.watch(cast.waiting, delta)
	target_marker.follow(simulation, party_feet.middle(true), delta)
	_aim_camera(delta)
	journey.light_up(delta)
	if bubbles != null:
		bubbles.advance(delta)  # after the camera: a bubble is placed through it


## True when the party arrives by a journey in [param events], the area it left included (that is
## the same labyrinth, its rooms filled anew), or has arrived with nothing to say so.
func _arrives_in(events: Array[SimEvent]) -> bool:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.AREA_CHANGED:
			return true
	return labyrinth_view.labyrinth != simulation.labyrinth


## Brings the view up to the simulation's state before its events are shown: the levels built
## around the party, the heroes, the waiting monsters and the fighters.
func _catch_up_with_state(delta: float) -> void:
	var stage: int = ZoneCrossing.stage_shown(simulation, _shown)
	if stage != _shown:
		if _shown > 0:
			_change_stage()
		_shown = stage
		camera.rows = WorldCamera.rows_of(simulation.labyrinth, stage)
	labyrinth_view.ahead = cast.ahead.stage_wanted(simulation, labyrinth_view.ahead)
	# Only the row says which stage it is.
	labyrinth_view.set_focus(Vector2(0.0, simulation.labyrinth.level(_shown).floor_y))
	cast.catch_up(delta, labyrinth_view.built_depths(), _snap_all)


# --- Characters ----------------------------------------------------------------


## Centres the party's light on the heroes that are showing.
func _place_party_light() -> void:
	var feet: Vector2 = party_feet.middle()
	if feet.is_finite():
		ambience.party_light_position = feet - Vector2(0, PARTY_LIGHT_HEIGHT)


## The stage the world shows: the party's, or the one it is crossing to once the
## screen is dark.
func shown_stage() -> int:
	return _shown


# --- Events --------------------------------------------------------------------


## Acts out one event. Older events ([param animate] false) only change what is shown.
func _show(event: SimEvent, animate: bool) -> void:
	var age: float = float(simulation.tick - event.tick) / Simulation.TICKS_PER_SECOND
	match event.kind:
		SimEvent.Kind.HERO_FIELDED:
			cast.party_changed = true
		SimEvent.Kind.ATTACK_STARTED:
			_windups[event.source_id] = Vector2i(event.target_id, event.tick + event.amount)
			var attacker: CharacterSprite = character(event.source_id)
			if animate and attacker != null and not bolts.wind_up(event):
				var windup: float = float(event.amount) / Simulation.TICKS_PER_SECOND
				var reach: float = cast.ranges.get(event.source_id, 0.0)
				var left: float = GamePace.real(maxf(windup - age, 0.0))
				attacker.play_attack(left, reach > Battle.MELEE_REACH)
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			_struck(event.source_id, event.tick)
			if animate:
				bolts.launch(event, age)
		SimEvent.Kind.HIT:
			_struck(event.source_id, event.tick)
			var target: CharacterSprite = character(event.target_id)
			if animate and target != null:
				target.play_hit()
		SimEvent.Kind.DIED:
			fallen_party.fell(event.source_id)  # one rising after a revive lies again
			_lose_aim(event.source_id)
			cast.fell(event.source_id, animate)
		SimEvent.Kind.ENCOUNTER_STARTED:
			cast.scan_due = true
		SimEvent.Kind.AREA_CHANGED:
			_change_area()
		SimEvent.Kind.QUEST_DONE, SimEvent.Kind.QUEST_MISSED:
			cast.scan_due = true  # a cleared quest's prop goes at once
		SimEvent.Kind.ENCOUNTER_ENDED:
			_cut_short_everything()
			cast.scan_due = true
		SimEvent.Kind.PARTY_WIPED:
			fallen_party.wiped(age)
		SimEvent.Kind.REVIVED:
			fallen_party.stand(event.target_id)  # a fallen hero stands up in the fight
		SimEvent.Kind.PARTY_REVIVED:
			# A revival seen as it happens is acted out whole; one heard late, from where it has got to.
			_snap_camera = not fallen_party.revived(0.0 if animate else age)
			_snap_heroes = true
	_fight_moves.heard(self, event, animate)
	bolts.heard(event)


## A wind-up of [param attacker] that struck by [param tick] is over.
func _struck(attacker: int, tick: int) -> void:
	if _windups.has(attacker) and _windups[attacker].y <= tick:
		_windups.erase(attacker)


## Fighter [param id] has fallen: no wind-up of its or at it goes on.
func _lose_aim(id: int) -> void:
	_windups.erase(id)
	for attacker: int in _windups.keys():
		var windup: Vector2i = _windups[attacker]
		if windup.x != id:
			continue
		# The killing blow's wind-up was already ended by its HIT, so every wind-up still aimed here
		# is one the simulation cancelled, even one due on this very tick.
		var attacking: CharacterSprite = character(attacker)
		if attacking != null:
			attacking.cancel_attack()
		_windups.erase(attacker)


## The party arrived by a journey: the world shows the labyrinth of the area it is in from now
## on, built anew even if it is the one shown, with no monster, prop or bolt from before, and every
## sprite and the camera jump to their places.
func _change_area() -> void:
	_cut_short_everything()
	if bubbles != null:
		bubbles.clear()
	cast.leave(true)
	quest_props.clear()
	side_props.clear()
	labyrinth_view.show_labyrinth(simulation.labyrinth)
	labyrinth_view.area = simulation.expedition.place
	for sprite: CharacterSprite in _sprites.values():
		sprite.area = labyrinth_view.area
	_shown = 0  # the next catch-up shows the stage it arrived on
	_snap_all = true


## The world shows another stage: none of the last one's monsters or bolts are left,
## and every sprite and the camera jump to their places on the new one, out of sight in the dark.
func _change_stage() -> void:
	_cut_short_everything()
	if bubbles != null:
		bubbles.clear()
	cast.leave(false)
	_snap_all = true


## The fight is over: wind-ups and moves still pending stop, and bolts in flight vanish.
func _cut_short_everything() -> void:
	_fight_moves.stop_all(self)
	for attacker: int in _windups:
		var sprite: CharacterSprite = character(attacker)
		if sprite != null:
			sprite.cancel_attack()
	_windups.clear()
	bolts.clear()


# --- Movement and poses --------------------------------------------------------


func _follow(delta: float) -> void:
	var climbing: bool = simulation.expedition.state == Expedition.State.CLIMBING
	var level: LabyrinthLevel = simulation.labyrinth.level(maxi(_shown, 1))
	if level != _ladders_of:
		_ladders_of = level
		_ladders = level.ladders + level.side_ladders()
	var floors: Dictionary[int, float] = cast.floors
	for id: int in _sprites:
		var goal: Vector2
		if _monsters.has(id):
			goal = Vector2(_monsters[id].x * TILE, floors[id])
		elif journey.is_shown():
			goal = journey.place_of(id)
		else:
			var working: Vector2 = quest_stage.goal_for(
				id, quest_props.goal_for(id, party_feet.of_hero(id))
			)
			goal = fallen_party.goal_for(id, camp.goal_for(id, working))
		_goals[id] = goal
	_spacing.space(self, _goals)
	for id: int in _sprites:
		var goal: Vector2 = _goals[id]
		var sprite: CharacterSprite = _sprites[id]
		if _snap_all or ((_snap_heroes or journey.is_shown()) and not _monsters.has(id)):
			sprite.position = goal
		elif _walks_the_stage(id):
			sprite.position = walked(sprite.position, goal, delta)
		else:
			sprite.position = LadderRoute.step(sprite.position, goal, delta, climbing)
	_spacing.hold_back(self)


## Where one that walks the stage shown is after a frame's move from [param from] toward
## [param goal], feet in world pixels, over [param delta] seconds of game time: by the stage's
## ladders, or in one step where it has none. For the heroes and whoever follows them, once
## [method sync] has begun to place the heroes: the ladders are that frame's.
func walked(from: Vector2, goal: Vector2, delta: float) -> Vector2:
	if not _ladders.is_empty():
		return LadderRoute.eased(_ladders, from, goal, delta)
	var climbing: bool = simulation.expedition.state == Expedition.State.CLIMBING
	return LadderRoute.step(from, goal, delta, climbing)


## True for a hero on its feet: one that goes from floor to floor by the stage's ladders. A
## monster keeps to its room's floor, and a fallen or rising hero is lifted where it lies.
func _walks_the_stage(id: int) -> bool:
	var floored: bool = _monsters.has(id)
	return not (floored or fallen_party.is_lying(id) or fallen_party.is_standing(id))


## Walking or standing, and facing, for every character, from the simulation's state.
func _act() -> void:
	var expedition: Expedition = simulation.expedition
	var fighting: bool = expedition.state == Expedition.State.FIGHTING and expedition.battle != null
	var ahead: int = PartyPlaces.world_facing(expedition)
	var party_at: float = PartyPlaces.anchor(expedition).x * TILE
	var camping: bool = expedition.state == Expedition.State.RESTING and camp.is_shown()
	for id: int in _sprites:
		var sprite: CharacterSprite = _sprites[id]
		if sprite.is_dead():
			continue
		var gap: Vector2 = _goals[id] - sprite.position
		var moving: bool = gap.length() > MOVING_GAP
		var facing: int = ahead
		var walking: bool = moving
		var sits: bool = false
		if fighting and expedition.battle.combatant(id) != null:
			var fighter: Combatant = expedition.battle.combatant(id)
			walking = moving or fighter.state == Combatant.State.MOVING
			facing = bolts.facing_of(id, _toward(sprite, fighter.target_id, 0))
			if facing == 0:
				facing = ahead
		elif _monsters.has(id):
			# Waiting: facing the side the party is on.
			facing = 1 if party_at >= sprite.position.x else -1
		else:
			facing = quest_stage.facing_of(id, camp.facing_of(id, ahead))
			match expedition.state:
				Expedition.State.TRAVELLING, Expedition.State.CLIMBING:
					walking = true
				Expedition.State.REVIVING:
					walking = false
				Expedition.State.JOURNEYING:
					walking = moving or journey.is_shown()
			if absf(gap.x) > MOVING_GAP:
				facing = 1 if gap.x > 0.0 else -1
			# At its place by the fire, or watching the work on a quest.
			sits = not moving and ((camping and camp.sits(id)) or quest_stage.sits(id))
		sprite.sitting = sits
		if _snap_all:
			sprite.seat.snap()
		sprite.set_facing(facing)
		if not _monsters.has(id) and _footfalls.falls(id, sprite.position, walking):
			if sprite.visible and not _catching_up and not journey.is_shown():
				ambience.tread(_shown, sprite.position, facing)
		if walking:
			sprite.play_walk()
		else:
			sprite.play_idle()


## 1 or -1 toward the sprite of [param target_id], or [param otherwise] if there is none.
func _toward(sprite: CharacterSprite, target_id: int, otherwise: int) -> int:
	var target: CharacterSprite = character(target_id)
	if target == null or target == sprite or is_equal_approx(target.position.x, sprite.position.x):
		return otherwise
	return 1 if target.position.x > sprite.position.x else -1


## Where the camera aims to show a party whose front hero's feet are at [param feet], facing
## [param facing] in the world (1 right, -1 left): ahead of it and above it.
func camera_target(feet: Vector2, facing: int) -> Vector2:
	# The look-ahead is a share of the view, so the closer view stays centred on the party.
	var look := Vector2(facing * LOOK_AHEAD, -LOOK_ABOVE) / camera.zoom.x
	return feet + look.round()


func _aim_camera(delta: float) -> void:
	var leader_id: int = party_feet.leader_id()
	var leader: CharacterSprite = character(leader_id)
	var at: Vector2 = leader.position if leader != null else party_feet.of_hero(leader_id)
	camera.target = camera_target(at, PartyPlaces.world_facing(simulation.expedition))
	if fallen_party.aims_camera(camera, delta, _snap_all):
		return
	var riding: bool = journey.is_shown()  # with the party, step for step; a zoom still eases
	if _snap_all or _snap_camera or riding:
		camera.snap_to(camera.target)
	if riding or not (_snap_all or _snap_camera):
		camera._process(delta)
