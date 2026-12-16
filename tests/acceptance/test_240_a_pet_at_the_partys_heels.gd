extends PlayFixture
## Spec 240: the fielded pet is seen, trailing the last hero with a life of its own, and its help
## in a fight is a moment worth watching.

const PETS: Array[StringName] = [&"gloop", &"wick", &"singe"]
## The kinds of passing effect a pet's help makes.
const SHOT_KINDS: Array[StringName] = [&"pet_glob", &"pet_mote", &"pet_spark"]
const FRAME: float = 1.0 / 60.0
## The most a pet's help plays, in seconds.
const HELP_SECONDS: float = 0.6

## What a test found wrong, a line each: asserted empty at its end, so a fault in every frame is
## told once.
var _wrong: PackedStringArray = []


func before_each() -> void:
	super()
	_wrong = []


func _note_fault(problem: String) -> void:
	if _wrong.size() < 6:
		_wrong.append(problem)


func _assert_no_faults(what: String) -> void:
	assert_eq(_wrong.size(), 0, "%s:\n%s" % [what, "\n".join(_wrong)])
	_wrong = []


## [param sim] with pet [param id] found and going down, applied.
static func _with_pet(sim: Simulation, id: StringName) -> Simulation:
	sim.pets.give(id)
	sim.pets.field(id)
	sim.step()
	return sim


## The pet's figure in the test's world, or null.
func _pet_figure() -> PetFigure:
	return _world.pet.figure() as PetFigure


## The last hero of the four, whom the pet trails.
func _last_hero() -> CharacterSprite:
	var heroes: Array[Hero] = _sim.party.heroes
	return _world.character(heroes[heroes.size() - 1].id)


## Plays [param seconds] of frames.
func _play_seconds(seconds: float, stepping: bool = true) -> void:
	for i: int in roundi(seconds / FRAME):
		_play_frame(stepping)


## Puts [param simulation]'s party on [param stage] at [param distance] along its course, sent to
## [param target], and shows a new world over it.
func _party_at(simulation: Simulation, stage: int, distance: float, target: int) -> void:
	var e: Expedition = simulation.expedition
	Arrival.from_save(e, simulation.tick, stage, maxi(stage, target), target, false)
	e.depth = stage
	e._place(distance)
	for index: int in simulation.labyrinth.level(stage).side_paths.size():
		e._side._opened[Vector2i(stage, index)] = simulation.tick  # its caches empty: no side path
	_show(simulation)


## The distance at which the first ladder of [param line] begins and where it ends.
static func _first_ladder(line: StageCourse) -> Vector2:
	var first: float = -1.0
	var at: float = line.start
	while at <= line.end:
		if line.on_ladder(at) and first < 0.0:
			first = at
		elif not line.on_ladder(at) and first >= 0.0:
			return Vector2(first - 0.25, at)
		at += 0.25
	return Vector2(-1.0, -1.0)


## True when the point [param at] (feet, world pixels) stands in an open tile.
func _in_the_open(at: Vector2) -> bool:
	var row: int = ceili((at.y - World.SETTLE) / TILE) - 1
	return _world.labyrinth_view.is_open(Vector2i(floori(at.x / TILE), row))


# --- R1 ------------------------------------------------------------------------


func test_r1_three_sheets() -> void:
	assert_eq(Content.pet_ids(), PETS, "the three pets")
	for id: StringName in PETS:
		var def: PetDef = Content.pet(id)
		assert_eq(def.sheet(), "res://assets/sprites/pets/%s.png" % id, "%s's sheet" % id)
		var sheet: PixelSheet = PixelSheet.load_sheet(def.sheet())
		assert_not_null(sheet, "%s has a baked sheet" % id)
		if sheet == null:
			continue
		assert_eq(sheet.category, "pet", "%s is a pet's sheet" % id)
		assert_lte(sheet.size.x, 16, "%s is at most 16 wide" % id)
		assert_lte(sheet.size.y, 16, "%s is at most 16 high" % id)
		var allowed: Array[Color] = [Deepglow.colour(&"fill")]
		for suffix: String in ["", "_hot", "_dim"]:
			assert_true(
				Deepglow.has_colour(StringName(id + suffix)), "%s%s is listed" % [id, suffix]
			)
			allowed.append(Deepglow.colour(StringName(id + suffix)))
		var image: Image = (load(def.sheet()) as Texture2D).get_image()
		var lit: Dictionary[Color, int] = {}
		var box := Rect2i()
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a < 0.5:
					continue
				var within := Vector2i(x % sheet.size.x, y)
				var dot := Rect2i(within, Vector2i.ONE)
				box = dot if box.size == Vector2i.ZERO else box.merge(dot)
				if not allowed.any(func(c: Color) -> bool: return c.is_equal_approx(pixel)):
					_note_fault("%s: %s is not black or its colour" % [id, pixel.to_html()])
				lit[pixel] = lit.get(pixel, 0) + 1
		assert_gte(lit.size(), 3, "%s: black and its colour, with its hot or dim" % id)
		assert_gte(box.size.x, 6, "%s is wide enough to read at 1x" % id)
		assert_gte(box.size.y, 8, "%s is tall enough to read at 1x" % id)
		var own: Color = Deepglow.colour(id)
		for monster: StringName in def.monsters:
			var drops: PixelSheet = PixelSheet.load_sheet(
				"res://assets/sprites/monsters/%s.png" % monster
			)
			var drops_texture: Texture2D = load("res://assets/sprites/monsters/%s.png" % monster)
			var theirs: PackedColorArray = CombatEffects.sheet_colors(drops_texture)
			assert_false(theirs.has(own), "%s's colour is not %s's" % [id, monster])
			assert_ne(drops.size, sheet.size, "%s is not drawn as %s" % [id, monster])
	_assert_no_faults("every pet is black and one colour")
	var stray: PetDef = Content.pet(&"gloop").duplicate()
	stray.id = &"no_sheet_pet"
	var problems: String = " ".join(stray.validate())
	assert_string_contains(problems, "sheet", "a pet with no sheet is refused")


# --- R2 ------------------------------------------------------------------------


func test_r2_it_follows() -> void:
	var sim: Simulation = _with_pet(winding_simulation(1), &"gloop")
	raise_party(sim, 12)
	var line: StageCourse = sim.labyrinth.level(1).course
	var ladder: Vector2 = _first_ladder(line)
	assert_gt(ladder.x, line.start, "stage 1 has a ladder on its course")
	_party_at(sim, 1, ladder.x - 4.0, 2)
	assert_not_null(_pet_figure(), "the fielded pet stands in the world")
	assert_eq(_pet_figure().get_parent(), _world.cast, "among the characters")
	assert_eq(_pet_figure().position, _world.pet.place(), "a new world shows it in its place")
	var e: Expedition = sim.expedition
	var behind: int = 0
	var steady: int = 0
	var between_floors: int = 0
	var trailing: int = 0
	var lowest_hop: float = 0.0
	for i: int in 30 * 60:
		_play_frame()
		var pet: Vector2 = _pet_figure().position
		var last: Vector2 = _last_hero().position
		if not _in_the_open(pet):
			_note_fault("the pet in the earth at %s" % pet)
		if pet != _world.pet.place():
			trailing += 1
		lowest_hop = minf(lowest_hop, _pet_figure().lifted.y)
		if e.state != Expedition.State.TRAVELLING:
			continue
		if not is_equal_approx(pet.y, last.y):
			between_floors += 1 if absf(pet.y - last.y) > 0.5 else 0
			continue
		steady += 1
		var ahead: int = PartyPlaces.world_facing(e)
		var gap: float = (last.x - pet.x) * ahead
		if gap > 0.0 and gap < 2.0 * TILE:
			behind += 1
		if e.x >= ladder.y + 6.0:
			break
	_assert_no_faults("the pet keeps to the open")
	assert_gt(steady, 50, "the pet walked a while on the last hero's floor")
	assert_gt(behind, steady * 0.8, "behind the last hero, within two tiles")
	assert_gt(between_floors, 10, "it took the ladder after the heroes")
	assert_gt(trailing, 60, "it catches up with a lag")
	assert_lt(lowest_hop, -2.0, "Gloop hops as it goes")
	assert_eq(_pet_figure().position.y, _last_hero().position.y, "on the far floor with them")

	# A turn: the party is sent back, and the pet comes round behind the last hero again.
	var facing: int = PartyPlaces.world_facing(e)
	sim.set_target_depth(1)
	e.target_depth = 1
	var turned: bool = false
	for i: int in 20 * 60:
		_play_frame()
		if PartyPlaces.world_facing(e) != facing and e.state == Expedition.State.TRAVELLING:
			turned = true
			break
	assert_true(turned, "the party turns")
	_play_seconds(2.0)
	var gap_after: float = _last_hero().position.x - _pet_figure().position.x
	assert_gt(gap_after * PartyPlaces.world_facing(e), 0.0, "behind the last hero after the turn")

	# A stall: much happens unseen, then one frame puts the pet in its place.
	for i: int in World.STALL_TICKS * 4:
		sim.step()
	_play_frame(false)
	assert_eq(_pet_figure().position, _world.pet.place(), "after a stall it is simply in its place")
	_through_a_change_of_stage()


## Each pet goes with the party to the next stage, fading as the heroes do.
func _through_a_change_of_stage() -> void:
	for id: StringName in PETS:
		var sim: Simulation = _with_pet(winding_simulation(2), id)
		var here: StageCourse = sim.labyrinth.level(2).course
		var there: StageCourse = sim.labyrinth.level(3).course
		var way_in: Vector2 = WorldPlaces.feet(there.point_at(there.entry))
		_party_at(sim, 2, here.exit - 4.0, 3)
		var e: Expedition = sim.expedition
		var hidden_in_the_dark: bool = true
		var faded: bool = false
		var crossed: bool = false
		for i: int in 20 * 60:
			_play_frame()
			if e.state != Expedition.State.CLIMBING:
				if crossed:
					break
				continue
			crossed = true
			var shown: float = _pet_figure().modulate.a if _pet_figure().visible else 0.0
			if _world.crossing.darkness() >= 1.0 and shown > 0.0:
				hidden_in_the_dark = false
			if shown > 0.0 and shown < 1.0:
				faded = true
		assert_true(crossed, "%s: the party changes stage" % id)
		assert_eq(_world.shown_stage(), 3, "%s: the world shows stage 3" % id)
		assert_true(hidden_in_the_dark, "%s: not drawn in the dark" % id)
		assert_true(faded, "%s: faded as the heroes do" % id)
		_play_seconds(1.0)
		assert_eq(_pet_figure().modulate.a, 1.0, "%s: shown on the new stage" % id)
		assert_almost_eq(_pet_figure().position.y, way_in.y, 0.5, "%s: on the doorway's floor" % id)
		assert_almost_eq(_pet_figure().position.x, way_in.x, 5.0 * TILE, "%s: by it" % id)
		if id == &"wick":
			assert_lt(_pet_figure().lifted.y, -1.0, "Wick floats a few pixels up")
		if id == &"singe":
			var parts: Dictionary[StringName, bool] = {}
			for i: int in 60:
				_play_frame()
				if _sim.expedition.state == Expedition.State.TRAVELLING:
					parts[_pet_figure().part_shown()] = true
			assert_gt(parts.size(), 1, "Singe scurries on its legs")


# --- R3 ------------------------------------------------------------------------


func test_r3_it_lives() -> void:
	for id: StringName in PETS:
		var first: Array[float] = []
		for seed_value: int in [1, 2]:
			var figure: PetFigure = PetFigure.create(id, seed_value)
			add_child_autofree(figure)
			var times: Array[float] = []
			var parts: Dictionary[StringName, bool] = {}
			var faced: Dictionary[int, bool] = {}
			var counted: int = 0
			for i: int in 40 * 60:
				figure.advance(FRAME, false)
				parts[figure.part_shown()] = true
				faced[figure.facing_drawn()] = true
				if figure.habits != counted:
					counted = figure.habits
					times.append(i * FRAME)
			assert_gte(times.size(), 3, "%s does its habit standing still" % id)
			var gaps: Dictionary[int, bool] = {}
			for i: int in range(1, times.size()):
				gaps[roundi((times[i] - times[i - 1]) * 10.0)] = true
			assert_gt(gaps.size(), 1, "%s: at uneven times" % id)
			first.append(times[0] if not times.is_empty() else -1.0)
			match id:
				&"gloop":
					assert_true(parts.has(&"squash"), "Gloop settles")
				&"wick":
					assert_true(parts.has(&"lean") and parts.has(&"dim"), "Wick leans and dims")
				&"singe":
					assert_eq(faced.size(), 2, "Singe turns about")
					assert_true(parts.has(&"spit"), "and spits")
		assert_ne(first[0], first[1], "%s: its times come from the view's seed" % id)

	# At camp it sits by the fire.
	_show(_with_pet(winding_simulation(1), &"wick"))
	_play_seconds(0.5)
	for hero: Hero in _sim.party.heroes:
		hero.health = maxi(1, hero.max_health() / 2)
	_sim.expedition._start_rest()
	_sim.step()
	_play_seconds(2.0)
	assert_true(_world.camp.is_shown(), "the party rests at its camp")
	var fire: Vector2 = _world.camp.fire_feet()
	assert_eq(_pet_figure().position.y, fire.y, "the pet on the fire's floor")
	assert_almost_eq(_pet_figure().position.x, fire.x, TILE, "by the fire")
	assert_true(_pet_figure().sitting, "sitting")

	# While the party is down it waits by the fallen.
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	_play_seconds(1.0)
	_wipe(_sim)
	assert_true(_play_until(SimEvent.Kind.PARTY_WIPED, 30), "the party falls")
	_play_seconds(2.0)
	assert_eq(_sim.expedition.state, Expedition.State.REVIVING, "it is down")
	var nearest: float = INF
	for hero: Hero in _sim.party.heroes:
		var lying: Vector2 = _world.feet_position(hero.id)
		if is_equal_approx(lying.y, _pet_figure().position.y):
			nearest = minf(nearest, absf(lying.x - _pet_figure().position.x))
	assert_lte(nearest, 2.0 * TILE, "the pet waits by the fallen")


# --- R4 ------------------------------------------------------------------------


func test_r4_its_help_is_seen() -> void:
	# A stale use starts nothing; a fresh one plays and is over within HELP_SECONDS.
	for id: StringName in PETS:
		_one_help(id)

	# A whole fight with each pet: what it does lands, nothing fails, no hero is credited.
	for id: StringName in PETS:
		_whole_fight(id)


## Pet [param id]'s help heard stale starts nothing, and heard fresh plays on the figure and
## sends its shot, all over within [constant HELP_SECONDS].
func _one_help(id: StringName) -> void:
	_show(_with_pet(winding_simulation(1), id), true)
	_play_seconds(0.5)
	var stale := SimEvent.new(SimEvent.Kind.PET_ACTED, _sim.tick - 100, PetDef.COMBATANT_ID, 1)
	stale.ability_id = id
	_world.sim_event.emit(stale)
	_play_seconds(FRAME, false)
	assert_eq(_shots(), 0, "%s: a stale use starts nothing" % id)
	assert_false(_pet_figure().is_acting(), "%s: nor moves the pet" % id)
	var fresh := SimEvent.new(SimEvent.Kind.PET_ACTED, _sim.tick, PetDef.COMBATANT_ID, 1)
	fresh.ability_id = id
	_world.sim_event.emit(fresh)
	_play_frame(false)
	assert_gt(_shots(), 0, "%s: a fresh use sends its shot" % id)
	assert_true(_pet_figure().is_acting(), "%s: and the pet moves" % id)
	_play_seconds(HELP_SECONDS, false)
	assert_eq(_shots(), 0, "%s: all of it over within %.1f s" % [id, HELP_SECONDS])
	assert_false(_pet_figure().is_acting(), "%s: the pet at rest again" % id)


## Pet effects on show in the test's world.
func _shots() -> int:
	var count: int = 0
	for node: Node2D in _world.fx.nodes(PetEffects.BUDGET):
		if node.get(&"kind") in SHOT_KINDS:
			count += 1
	return count


## Plays a fight with pet [param id] fielded, the HUD and the effects following, and checks what
## it shows and counts.
func _whole_fight(id: StringName) -> void:
	_sim = _with_pet(winding_simulation(3), id)
	raise_party(_sim, 6)
	_build_hud()
	_hear_events()
	_frame_parts = [_fx.advance, _hud.advance]
	var shots_seen: int = 0
	var marked: int = 0
	var unmarked: int = 0
	var started: bool = false
	var ended: bool = false
	for i: int in LIMIT_TICKS_3_MIN * FRAMES_PER_TICK:
		var events: Array[SimEvent] = _play_frame()
		if _has(events, SimEvent.Kind.ENCOUNTER_STARTED) and not started:
			started = true
			for monster: Combatant in _sim.expedition.battle.monsters:
				monster.max_health *= 8
				monster.health = monster.max_health
			for hero: Combatant in _sim.expedition.battle.heroes:
				hero.health = maxi(1, hero.max_health * 2 / 3)
		shots_seen = maxi(shots_seen, _shots())
		for event: SimEvent in events:
			if event.source_id != PetDef.COMBATANT_ID or not _world.may_animate(event):
				continue
			var seen: int = _marked(id, event)
			marked += maxi(seen, 0)
			unmarked += 1 if seen == 0 else 0
		if started and _has(events, SimEvent.Kind.ENCOUNTER_ENDED):
			ended = true
			break
	assert_true(ended, "%s: a fight is fought to its end" % id)
	var acted: int = 0
	var from_pet: int = 0
	var dealt: Dictionary[int, int] = {}
	var healed: Dictionary[int, int] = {}
	for event: SimEvent in _events:
		if event.kind == SimEvent.Kind.PET_ACTED:
			acted += 1
		if event.source_id == PetDef.COMBATANT_ID and event.kind != SimEvent.Kind.PET_ACTED:
			from_pet += 1
		if event.source_id < 0 or event.source_id >= Expedition.FIRST_MONSTER_ID:
			continue
		if event.kind == SimEvent.Kind.HIT and event.target_id >= Expedition.FIRST_MONSTER_ID:
			dealt[event.source_id] = dealt.get(event.source_id, 0) + event.amount
		if event.kind == SimEvent.Kind.HEALED and event.target_id < Expedition.FIRST_MONSTER_ID:
			healed[event.source_id] = healed.get(event.source_id, 0) + event.amount
	assert_gt(acted, 0, "%s helped in the fight" % id)
	assert_gt(from_pet, 0, "%s's help landed" % id)
	assert_gt(shots_seen, 0, "%s's help was seen" % id)
	assert_gt(marked, 0, "%s: what it did put its number or mark on screen" % id)
	assert_eq(unmarked, 0, "%s: every number and status of its own is shown" % id)
	var tally: Tally = _hud.tally.tally
	for hero: Hero in _sim.party.heroes:
		var damage: int = tally.value(hero.id, Tally.Measure.DAMAGE, Tally.Span.LAST_FIGHT)
		var healing: int = tally.value(hero.id, Tally.Measure.HEALING, Tally.Span.LAST_FIGHT)
		var own_damage: int = dealt.get(hero.id, 0)
		var own_healing: int = healed.get(hero.id, 0)
		assert_eq(damage, own_damage, "%s: hero %d dealt its own" % [id, hero.id])
		assert_eq(healing, own_healing, "%s: hero %d healed its own" % [id, hero.id])
	assert_push_error_count(0, "%s: nothing logged as an error" % id)
	assert_engine_error_count(0, "%s: no engine error" % id)
	_assert_no_faults("%s: its numbers and marks" % id)


## Whether what pet [param id] did in [param event] shows, the frame it is heard: Wick's heal and
## a burn's hit from Singe as a number over the one it touched (numbers are coloured by what
## they are, not by who dealt them, and join others on the same fighter), Gloop's slow as the
## slow's mark over the monster. 1 when it shows, 0 when not, -1 for an event that shows neither.
func _marked(id: StringName, event: SimEvent) -> int:
	var kind: StringName = &""
	if id == &"wick" and event.kind == SimEvent.Kind.HEALED and event.amount >= 1:
		kind = &"heal"
	elif id == &"singe" and event.kind == SimEvent.Kind.HIT:
		kind = &"damage"
	if not kind.is_empty():
		for text: FxText in _fx.texts():
			if text.over_id == event.target_id and text.kind == kind:
				return 1
		_note_fault("%s: no %s number over %d" % [id, kind, event.target_id])
		return 0
	if id == &"gloop" and event.kind == SimEvent.Kind.STATUS_BEGAN:
		# Marks are drawn on a monster in sight; this headless world leaves the fight's far end
		# in the black, so the monster is brought into sight first.
		var sprite: CharacterSprite = _world.character(event.target_id)
		if sprite != null:
			sprite.visible = true
		var marks: StatusMarks = _fx.ability_effects.marks
		marks.advance(0.0)
		if marks.shown(event.target_id).has(AbilityEffect.Status.SLOWED):
			return 1
		_note_fault("gloop: no slow mark on %d" % event.target_id)
		return 0
	return -1


# --- R5 ------------------------------------------------------------------------


func test_r5_it_comes_and_goes() -> void:
	var sim: Simulation = winding_simulation(1)
	for id: StringName in PETS:
		sim.pets.give(id)
	_show(sim)
	_play_seconds(1.0)
	assert_null(_world.pet.figure(), "none fielded: no figure")
	_assert_no_pet_nodes()

	_field(&"gloop")
	var gloop: PetFigure = _pet_figure()
	assert_not_null(gloop, "fielded, it comes")
	assert_eq(gloop.position, _world.pet.place(), "at its place")
	assert_lt(gloop.modulate.a, 1.0, "fading in")
	_play_seconds(1.0)
	assert_eq(gloop.modulate.a, 1.0, "then whole")
	var made: WeakRef = weakref(gloop)

	_field(&"wick")
	assert_eq(_world.pet.shown, &"wick", "swapped")
	assert_true(is_instance_valid(gloop) and gloop.is_inside_tree(), "Gloop is still there")
	assert_lt(gloop.modulate.a, 1.0, "fading out")
	assert_lt(_pet_figure().modulate.a, 1.0, "as Wick fades in")
	_play_seconds(1.0)
	assert_true(made.get_ref() == null, "Gloop is gone")

	var wick: WeakRef = weakref(_pet_figure())
	_field(&"")
	_play_seconds(1.0)
	assert_null(_world.pet.figure(), "sent back, no figure")
	assert_eq(_world.pet.leaving(), 0, "none fading")
	assert_true(wick.get_ref() == null, "Wick is gone")
	_assert_no_pet_nodes()

	_swap_in_a_fight()


## Gloop fights; Singe is fielded halfway. The fight keeps Gloop, whose help, still heard, plays
## nothing on Singe's figure, and nothing fails; the next fight is Singe's.
func _swap_in_a_fight() -> void:
	_sim = _with_pet(winding_simulation(3), &"gloop")
	_sim.pets.give(&"singe")
	raise_party(_sim, 6)
	_build_hud()
	_hear_events()
	_frame_parts = [_fx.advance, _hud.advance]
	var swapped: bool = false
	var after: int = 0
	for i: int in LIMIT_TICKS_3_MIN * FRAMES_PER_TICK:
		var events: Array[SimEvent] = _play_frame()
		var battle: Battle = _sim.expedition.battle
		if battle != null and not swapped and _has(events, SimEvent.Kind.PET_ACTED):
			for monster: Combatant in battle.monsters:
				monster.max_health *= 30
				monster.health = monster.max_health
			_sim.pets.field(&"singe")
			swapped = true
			_events.clear()
		elif swapped and _world.pet.shown == &"singe" and _has(events, SimEvent.Kind.PET_ACTED):
			if battle != null and battle.pet.def.id == &"gloop":
				after += 1
				assert_false(_pet_figure().is_acting(), "Gloop's help plays nothing on Singe")
		if swapped and _has(events, SimEvent.Kind.ENCOUNTER_ENDED):
			break
	assert_true(swapped, "a pet is swapped in during a fight")
	assert_eq(_world.pet.shown, &"singe", "Singe is shown")
	assert_gt(after, 0, "Gloop went on helping in the fight it began")
	assert_push_error_count(0, "a swap in a fight: nothing logged as an error")
	assert_engine_error_count(0, "a swap in a fight: no engine error")


## Fields pet [param id] (&"" for none) and plays on to the frame after the one that tells of it.
func _field(id: StringName) -> void:
	_sim.pets.field(id)
	assert_true(_play_until(SimEvent.Kind.PET_FIELDED, 2), "the pet is fielded")
	_play_frame()


## Nothing of a pet is left in the world: no figure under it, and the Characters hold only the
## cast's sprites.
func _assert_no_pet_nodes() -> void:
	assert_eq(_world.find_children("*", "PetFigure", true, false).size(), 0, "no figure node")
	var under: int = _world.cast.get_child_count()
	assert_eq(under, _world.cast.sprites.size(), "the characters are the cast's sprites alone")
