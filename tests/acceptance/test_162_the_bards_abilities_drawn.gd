extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/162-the-bards-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation whose third
## hero is a Bard holding the nodes the test names, steps it into a real fight of five monsters
## that cannot fall and barely hurt, quiets the other heroes' abilities, and lets the Bard use one
## of its four abilities in that fight. It plays on six frames a tick, so each landing comes at
## the tick the data gives it and the drawer's acts age by the simulation's seconds, and reads
## the drawer's acts, notes, sparks and recorded pixels. Only landings that reach no one are told
## by hand: a real fight never lands one beside such a blow.

const SEED: int = 162
const FIGHT_LIMIT: int = 20_000
const BARD: StringName = &"bard"
const BALLAD: StringName = &"ballad"
const CRESCENDO: StringName = &"crescendo"
const EARWORM: StringName = &"earworm"
const BASSLINE: StringName = &"bassline"
const FOUR: Array[StringName] = [BALLAD, CRESCENDO, EARWORM, BASSLINE]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 45
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6

var _bard: int = -1
## Every event the world told since the fight was built.
var _heard: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A real fight of five monsters that cannot fall, the Bard holding its four abilities and
## [param augments] (augment ids of any of the four); every other hero's abilities quieted and
## every hero whole.
func _bard_fight(augments: Array[StringName]) -> void:
	var data: Dictionary = Simulation.new(SEED).to_save()
	var saved: Dictionary = data["heroes"][MAGE_PLACE]
	saved["class"] = String(BARD)
	data["artifacts"] = [String(BARD)]
	_sim = Simulation.from_save(_through_json(data))
	var hero: Hero = _sim.party.heroes[MAGE_PLACE]
	_bard = hero.id
	var nodes: Array[StringName] = FOUR.duplicate()
	for augment: StringName in augments:
		for ability: StringName in FOUR:
			for each: AugmentDef in Content.ability(ability).augments:
				if each.id == augment:
					nodes.append(AbilityTree.node_of(ability, augment))
	hero.set_talents(nodes)
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	step_until(_sim, five, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
	for fighter: Combatant in battle.heroes:
		fighter.max_health = 1_000_000
		fighter.health = fighter.max_health
		if fighter.id != _bard:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_quiet_bard()
	for i: int in 90:  # a use already begun comes and goes, its later landings too
		_frame(1)
		_quiet_bard()
	_bd().clear()
	_heard.clear()
	if not _world.sim_event.is_connected(_listen):
		_world.sim_event.connect(_listen)


func _listen(event: SimEvent) -> void:
	_heard.append(event)


func _bd() -> BardDrawer:
	return _world.class_drawers.drawer(BARD) as BardDrawer


func _pink() -> DeepglowTone:
	return Deepglow.of_class(BARD)


## The Bard uses none of its four abilities from now on.
func _quiet_bard() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_bard)
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


func _tick_on() -> void:
	_frame(1)
	for i: int in FRAMES_A_TICK - 1:
		_frame(0)


func _on_to(tick: int) -> void:
	while _sim.tick < tick:
		_tick_on()


func _play_frames(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The Bard uses [param ability] in the fight: played on until its ABILITY_USED is heard (the
## frame of that tick). Returns that event, or null.
func _bard_uses(ability: StringName) -> SimEvent:
	var fighter: Combatant = _sim.expedition.battle.combatant(_bard)
	_quiet_bard()
	fighter.action_ready_tick[ability] = _sim.expedition.battle.tick
	var from: int = _heard.size()
	for i: int in 200:
		_frame(1)
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability:
				_quiet_bard()
				return event
		for f: int in FRAMES_A_TICK - 1:
			_frame(0)
	assert_true(false, "the Bard used %s" % ability)
	return null


## The fighters the Bard struck at tick [param tick].
func _bard_struck(tick: int) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		var by: bool = event.kind == SimEvent.Kind.HIT and event.source_id == _bard
		if by and event.tick == tick and not found.has(event.target_id):
			found.append(event.target_id)
	return found


func _allies_standing() -> Array[int]:
	var found: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			found.append(hero.id)
	return found


## The tick a landing of [param effect] (k counting from 0) is due on, used at [param used].
static func _due_tick(effect: AbilityEffect, used: int, k: int = 0) -> int:
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return used + Combatant.seconds_to_ticks(effect.delay) + k * every


## The first effect [param augment] adds to [param ability] (&"": its own first).
static func _held_effect(ability: StringName, augment: StringName = &"") -> AbilityEffect:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		return def.effects[0]
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return each.adds[0]
	return null


## The drawer draws once more and is read: every pixel it put, by place.
func _drawn_now() -> Dictionary[Vector2i, Color]:
	var drawer: BardDrawer = _bd()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box] (of one of [param colours], if given).
static func _pixels_in(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color] = []
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colours.is_empty() or colours.has(drawn[place])):
			found += 1
	return found


## The farthest x of [param drawn] in [param box] from [param x], the way [param way] says.
static func _farthest(drawn: Dictionary[Vector2i, Color], box: Rect2i, x: int, way: int) -> int:
	var far: int = -1
	for place: Vector2i in drawn:
		if box.has_point(place):
			far = maxi(far, (place.x - x) * way)
	return far


func _bard_acts(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _bd().acts():
		if act.look == look:
			found.append(act)
	return found


func _one_act(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _bard_acts(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _floor_y_now() -> int:
	return roundi(WorldPlaces.fight_line(_sim.expedition))


func _feet_of(id: int) -> Vector2:
	return _world.character(id).position


## How many notes in the air stand within [param box].
func _notes_in(box: Rect2) -> int:
	var notes: BardNotes = _bd().notes()
	var found: int = 0
	for i: int in notes.count():
		found += 1 if box.has_point(notes.place(i)) else 0
	return found


## A note over each living ally's head, other than the Bard's own.
func _note_over_allies(what: String) -> void:
	for id: int in _allies_standing():
		var head: Vector2 = _bd().head_of(id)
		var box := Rect2(head.x - 4.0, head.y - 14.0, 8.0, 14.0)
		assert_gt(_notes_in(box), 0, "%s: a note over %d" % [what, id])


## Every monster falls now: the fight ends on the next tick.
func _all_fall() -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0


func _sparks_near(at: Vector2, within: float) -> int:
	var drawer: BardDrawer = _bd()
	var found: int = 0
	for i: int in drawer.sparks():
		found += 1 if drawer._spark_at[i].distance_to(at) <= within else 0
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	var augments: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			augments.append(each.id)
	_bard_fight(augments)
	assert_eq(_bd().abilities(), FOUR, "the Bard's drawer takes its four")
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
		var drawn: int = _bd().drawn(id)
		var particles: int = 0
		var ringed: int = 0
		var heavy: int = 0
		var marked: int = 0
		var bursts: int = 0
		var used: SimEvent = _bard_uses(id)
		if used == null:
			continue
		for i: int in WATCH_TICKS:
			_tick_on()
			particles += spells.live()
			ringed += rings.rings().size()
			for particle: FxParticle in rings.all_particles():
				heavy += 1 if particle.kind == &"heavy" else 0
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
		assert_gt(_bd().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_lte(_bd().drawn(id) - drawn, 4, "%s: a full-tree use begins at most 4 acts" % id)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(heavy, 0, "%s: no heavy particle" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_ballad() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(BALLAD)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"song")
	if act == null:
		return
	var song: BardBallad.Song = _bd().shape_of(act) as BardBallad.Song
	var target: int = used.target_id
	var from: Vector2 = BardDrawer.instrument(_feet_of(_bard), act.facing)
	var way: int = roundi(act.facing)
	var long: int = absi(roundi(song.aim.x - from.x))
	var box := Rect2i(
		mini(roundi(from.x), roundi(song.aim.x)) - 12, _floor_y_now() - 50, long + 24, 48
	)
	var leaving: Dictionary[Vector2i, Color] = await _drawn_now()
	var near: int = _farthest(leaving, box, roundi(from.x), way)
	assert_gt(near, -1, "an arc between the Bard and the target from the use")
	assert_lt(near, long / 2, "near the Bard at first")
	for i: int in 3:
		_tick_on()
	var later: Dictionary[Vector2i, Color] = await _drawn_now()
	assert_gt(_farthest(later, box, roundi(from.x), way), long * 2 / 3, "nearer the target")
	var own: AbilityEffect = _held_effect(BALLAD)
	var last: int = _due_tick(own, used.tick, own.repeats - 1)
	for k: int in own.repeats:
		var due: int = _due_tick(own, used.tick, k)
		_on_to(due - 1)
		var halos: int = song.halos
		if k == own.repeats - 1:
			assert_gte(song.launched, floori((act.age - 0.05) / BardBallad.APART), "still leaving")
		_tick_on()
		assert_eq(song.halos, halos + 1, "a halo at landing %d" % k)
		var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
		var middle: Vector2 = _bd().middle_of(target)
		var halo_box := Rect2i(roundi(middle.x) - 11, roundi(middle.y) - 6, 23, 13)
		assert_gt(_pixels_in(drawn, halo_box), 4, "drawn on the target")
	var launched: int = song.launched
	assert_eq(launched, floori(song.last / BardBallad.APART) + 1, "arcs left until the last")
	_on_to(last + 3)
	assert_eq(song.launched, launched, "none after")
	_play_frames(1.0)
	assert_false(_bd().acts().has(act), "and the song is gone")


# --- R3 ------------------------------------------------------------------------


func test_r3_ballads_augments() -> void:
	_bard_fight([&"third_verse", &"encore", &"marching_beat", &"rousing_chorus"])
	var used: SimEvent = _bard_uses(BALLAD)
	if used == null:
		return
	_note_over_allies("Rousing Chorus")
	var act: ClassDrawer.Act = _one_act(&"song")
	if act == null:
		return
	var song: BardBallad.Song = _bd().shape_of(act) as BardBallad.Song
	assert_true(song.verse, "Third Verse held")
	_play_frames(0.6)
	var from: Vector2 = BardDrawer.instrument(_feet_of(_bard), act.facing)
	var lo: float = minf(from.x, song.aim.x) + 4.0
	var between := Rect2(lo, _floor_y_now() - 50.0, absf(song.aim.x - from.x) - 8.0, 48.0)
	assert_gt(_notes_in(between), 0, "Third Verse: notes among the arcs")
	var encore: AbilityEffect = _held_effect(BALLAD, &"encore")
	var last: int = _due_tick(encore, used.tick, encore.repeats - 1)
	for k: int in encore.repeats:
		var due: int = _due_tick(encore, used.tick, k)
		_on_to(due - 1)
		var halos: int = song.halos
		_tick_on()
		assert_eq(song.halos, halos + 1, "Encore: a halo at its landing %d" % k)
	assert_almost_eq(song.last, BardLook.last_after(encore), 0.001, "until Encore's last")
	assert_gte(act.age, song.last, "the song has reached Encore's last")
	assert_gt(song.launched * BardBallad.APART, song.last, "arcs left until Encore's last")
	assert_eq(_sim.tick, last, "the loop ran to Encore's last landing")


# --- R4 ------------------------------------------------------------------------


func test_r4_crescendo() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(CRESCENDO)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"waves")
	if act == null:
		return
	var waves: BardCrescendo.Waves = _bd().shape_of(act) as BardCrescendo.Waves
	assert_eq(waves.count, 3, "three waves")
	var distance: float = absf(waves.aim.x - waves.from.x)
	for k: int in waves.count:
		assert_eq(waves.thick[k], k + 1, "wave %d is %d deep" % [k, k + 1])
		if k > 0:
			assert_gt(waves.starts[k], waves.starts[k - 1] + 0.1, "wave %d starts after" % k)
			assert_gt(waves.speeds[k], waves.speeds[k - 1], "and faster")
		var reaches: float = waves.starts[k] + (distance - 4.0) / waves.speeds[k]
		var due: float = _effect_of(k).delay
		assert_between(reaches, due - 0.1, due + 0.001, "wave %d reaches the target as due" % k)
	var notes: int = _bd().notes().count()
	_play_frames(waves.starts[1] - act.age + 0.03)
	assert_gte(_bd().notes().count(), notes + 1, "notes off the Bard as a wave starts")
	for k: int in waves.count:
		var due: int = used.tick + Combatant.seconds_to_ticks(_effect_of(k).delay)
		_on_to(due - 1)
		_frame(1)
		var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
		var at := Rect2i(roundi(waves.aim.x) - 4, roundi(waves.from.y) - 4, 9, 9)
		assert_gt(_pixels_in(drawn, at), 0, "wave %d at the target in its landing's tick" % k)
		for f: int in FRAMES_A_TICK - 1:
			_frame(0)
		if k < waves.count - 1:
			assert_eq(waves.burst_since, -INF, "no burst at wave %d" % k)
	assert_gt(waves.burst_since, -INF, "the loudest bursts")
	assert_gte(_bd().notes().count(), BardCrescendo.BURST_NOTES, "notes thrown up")
	_play_frames(0.1)
	var burst: Dictionary[Vector2i, Color] = await _drawn_now()
	var floor_y: int = _floor_y_now()
	var wave_box := Rect2i(roundi(waves.burst_x) - 20, floor_y - 2, 41, 2)
	assert_gt(_pixels_in(burst, wave_box), 2, "a wave along the floor under the target")
	# A second Crescendo whose loudest wave's landing reaches no one: its target falls first.
	_play_frames(1.0)
	_bard_fight([])
	used = _bard_uses(CRESCENDO)
	act = _one_act(&"waves")
	if act == null:
		return
	waves = _bd().shape_of(act) as BardCrescendo.Waves
	var second: int = used.tick + Combatant.seconds_to_ticks(_effect_of(1).delay)
	_on_to(second - 1)
	_sim.expedition.battle.combatant(used.target_id).health = 1
	_on_to(used.tick + Combatant.seconds_to_ticks(_effect_of(2).delay) + 3)
	assert_not_null(_sim.expedition.battle, "the fight goes on")
	assert_eq(waves.burst_since, -INF, "a wave whose landing reached no one makes no burst")


func _effect_of(k: int) -> AbilityEffect:
	var def: AbilityDef = Content.ability(CRESCENDO)
	return def.effects[k] if k < def.effects.size() else _held_effect(CRESCENDO, &"fortissimo")


# --- R5 ------------------------------------------------------------------------


func test_r5_crescendos_augments() -> void:
	var all: Array[StringName] = [
		&"fortissimo", &"resonance", &"deafen", &"standing_ovation", &"echo"
	]
	_bard_fight(all)
	var used: SimEvent = _bard_uses(CRESCENDO)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"waves")
	if act == null:
		return
	var waves: BardCrescendo.Waves = _bd().shape_of(act) as BardCrescendo.Waves
	assert_eq(waves.count, 4, "Fortissimo: four waves")
	assert_eq(waves.thick[3], 4, "the fourth the thickest")
	var resonance: AbilityEffect = _held_effect(CRESCENDO, &"resonance")
	var ring: int = _due_tick(resonance, used.tick)
	_on_to(ring - 1)
	var stood: Dictionary[int, Vector2] = {}
	for monster: Combatant in _sim.expedition.battle.monsters:
		stood[monster.id] = _bd().middle_of(monster.id)
	_frame(1)
	assert_eq(waves.burst_since, -INF, "no burst at the third wave")
	var struck: Array[int] = _bard_struck(ring)
	var beside: int = 0
	var away: int = 0
	for id: int in stood:
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_gt(_sparks_near(stood[id], 4.0), 0, "Resonance: a spark on %d, struck" % id)
			continue
		var clear: bool = true
		for other: int in struck:
			clear = clear and absf(stood[other].x - stood[id].x) > 12.0
		if clear:
			away += 1
			assert_eq(_sparks_near(stood[id], 4.0), 0, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(away, 0, "and one out of reach")
	_on_to(_due_tick(_effect_of(3), used.tick))
	assert_gt(waves.burst_since, -INF, "the burst at the fourth")
	assert_almost_eq(waves.burst_half, resonance.radius * World.TILE, 0.5, "across the radius")
	var ovation: int = _due_tick(_held_effect(CRESCENDO, &"standing_ovation"), used.tick)
	assert_eq(_sim.tick, ovation, "Standing Ovation lands with the fourth wave")
	_note_over_allies("Standing Ovation")
	_on_to(_due_tick(_held_effect(CRESCENDO, &"echo"), used.tick))
	assert_gt(waves.echo_since, -INF, "Echo's wave at its landing")
	assert_gt(waves.echo_half, waves.burst_half, "wider than the burst's")
	_play_frames(0.4)
	var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
	var wide := Rect2i(roundi(waves.echo_x) - 40, _floor_y_now() - 2, 81, 2)
	var far: int = _farthest(drawn, wide, roundi(waves.echo_x), 1)
	assert_gt(far, roundi(waves.burst_half), "drawn past the burst's reach")


# --- R6 ------------------------------------------------------------------------


func test_r6_earworm() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(EARWORM)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"staff")
	if act == null:
		return
	var target: int = used.target_id
	var stands: Vector2 = _feet_of(target)
	var look: BardEarworm = _bd()._looks[EARWORM] as BardEarworm
	var staff: BardEarworm.Staff = _bd().shape_of(act) as BardEarworm.Staff
	var short: float = look.reach(staff, act.age).y
	_play_frames(0.2)
	assert_gt(look.reach(staff, act.age).y, short, "the staff longer a moment later")
	_play_frames(0.3)
	var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
	var mid: int = roundi((staff.from.x + staff.to.x) * 0.5)
	var rows: Dictionary[int, Color] = {}
	for place: Vector2i in drawn:
		if place.x == mid and place.y > staff.from.y - 12 and place.y < staff.from.y + 12:
			rows[place.y] = drawn[place]
	var middles: int = 0
	for y: int in rows:
		if rows[y] == _pink().colour and rows.get(y - 3, Color.BLACK) == _pink().dim:
			middles += 1 if rows.get(y + 3, Color.BLACK) == _pink().dim else 0
	assert_eq(middles, 1, "three lines across the way, the middle brighter: %s" % [rows])
	var head: Vector2 = _bd().head_of(target)
	var head_box := Rect2i(roundi(head.x) - 15, roundi(head.y) - 12, 31, 16)
	assert_gt(_pixels_in(drawn, head_box), 8, "notes circling the target's head")
	var own: AbilityEffect = _held_effect(EARWORM)
	for k: int in own.repeats:
		_on_to(_due_tick(own, used.tick, k) - 1)
		var rings: int = staff.rings
		var notes: int = _bd().notes().count()
		_tick_on()
		assert_eq(staff.rings, rings + 1, "a ring under the target at landing %d" % k)
		assert_gt(_bd().notes().count(), notes, "a note off it")
		if k < own.repeats - 1:
			assert_eq(staff.pulled, INF, "the staff stands")
	var halo: Dictionary[Vector2i, Color] = await _drawn_now()
	assert_lt(staff.pulled, INF, "pulled back at the last")
	var feet := Rect2i(roundi(stands.x) - 12, _floor_y_now() - 10, 25, 10)
	assert_gt(_pixels_in(halo, feet), 4, "a halo and a ring at the target's feet")
	assert_gte(_bd().notes().count(), BardEarworm.END_NOTES, "notes thrown out")
	_play_frames(BardEarworm.PULL + 0.03)
	var gone: Dictionary[Vector2i, Color] = await _drawn_now()
	var along := Rect2i(mid - 20, roundi(staff.from.y) - 8, 41, 16)
	assert_eq(_pixels_in(gone, along, [_pink().dim] as Array[Color]), 0, "the staff gone")
	assert_eq(_feet_of(target), stands, "the target's sprite not moved")


# --- R7 ------------------------------------------------------------------------


func test_r7_earworms_augments() -> void:
	_bard_fight([&"stuck_in_the_head", &"catchy"])
	var used: SimEvent = _bard_uses(EARWORM)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"staff")
	if act == null:
		return
	var staff: BardEarworm.Staff = _bd().shape_of(act) as BardEarworm.Staff
	var weakened: Array[int] = []
	for event: SimEvent in _heard:
		var weak: bool = event.kind == SimEvent.Kind.STATUS_BEGAN and event.source_id == _bard
		weak = weak and event.status == AbilityEffect.Status.WEAKENED
		if weak and event.target_id != used.target_id:
			weakened.append(event.target_id)
	var beside: int = 0
	var away: int = 0
	for monster: Combatant in _sim.expedition.battle.monsters:
		var feet: Vector2 = _feet_of(monster.id)
		var box := Rect2(feet.x - 5.0, feet.y - 24.0, 10.0, 10.0)
		if weakened.has(monster.id):
			beside += 1
			assert_gt(_notes_in(box), 0, "Catchy: a note off %d, weakened" % monster.id)
		elif monster.id != used.target_id:
			var clear: bool = absf(feet.x - _feet_of(used.target_id).x) > 12.0
			for other: int in weakened:
				clear = clear and absf(_feet_of(other).x - feet.x) > 12.0
			if clear:
				away += 1
				assert_eq(_notes_in(box), 0, "none off %d, out of reach" % monster.id)
	assert_gt(beside, 0, "a second enemy weakened")
	assert_gt(away, 0, "and one out of reach")
	var catchy: AbilityEffect = _held_effect(EARWORM, &"catchy")
	assert_almost_eq(staff.ring_half, catchy.radius * World.TILE, 0.5, "Catchy: a wider ring")
	var stuck: AbilityEffect = _held_effect(EARWORM, &"stuck_in_the_head")
	var sixth: int = _due_tick(stuck, used.tick, stuck.repeats - 1)
	assert_eq(staff.last_tick, sixth, "Stuck in the Head: until the sixth landing")
	_on_to(sixth - 1)
	assert_true(_bd().acts().has(act), "the staff stands at the fifth")
	assert_eq(staff.pulled, INF, "not pulled back")
	assert_eq(staff.rings, 5, "a ring at each of five")
	_tick_on()
	assert_lt(staff.pulled, INF, "pulled back at the sixth")


# --- R8 ------------------------------------------------------------------------


func test_r8_bassline() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"bars")
	if act == null:
		return
	var bars: BardBassline.Bars = _bd().shape_of(act) as BardBassline.Bars
	var floor_y: int = _floor_y_now()
	var way: int = roundi(bars.way)
	var row := Rect2i(
		mini(roundi(bars.x0), roundi(bars.x1)) - 4,
		floor_y - 18,
		absi(roundi(bars.x1 - bars.x0)) + 16,
		17
	)
	_play_frames(0.1)
	var early: Dictionary[Vector2i, Color] = await _drawn_now()
	var first: int = _tallest(early, row, floor_y)
	_play_frames(0.2)
	var later: Dictionary[Vector2i, Color] = await _drawn_now()
	var second: int = _tallest(later, row, floor_y)
	assert_gt((second - first) * way, 4, "the tallest bar moves toward the target")
	for place: Vector2i in later:
		if row.has_point(place) and _bar_high(later, place.x, floor_y) > 0:
			assert_lt(place.y, floor_y, "on the floor")
	var highest: int = 0
	for i: int in bars.count:
		highest = maxi(highest, BardBassline.bar_height(bars, i, act.age))
	assert_between(highest, 13, roundi(BardBassline.BAR_HIGH), "the front's bars up to 15 tall")
	var top: int = floor_y - _bar_high(later, second, floor_y)
	assert_lte(floor_y - top, highest + 1, "as drawn (a kicked spark may sit on one)")
	var top_colour: Color = later.get(Vector2i(second, top), Color.BLACK)
	assert_eq(top_colour, _pink().hot, "its top hot")
	var due: int = _due_tick(_held_effect(BASSLINE), used.tick)
	_on_to(due)
	assert_gt(bars.boom_since, -INF, "a wave at the landing")
	assert_gte(_bd().notes().count(), BardBassline.BOOM_NOTES, "notes thrown up")
	_play_frames(0.1)
	var boom: Dictionary[Vector2i, Color] = await _drawn_now()
	var wave := Rect2i(roundi(bars.boom_x) - 30, floor_y - 2, 61, 2)
	assert_gt(_pixels_in(boom, wave), 2, "drawn on the floor at the target")
	_play_frames(BardBassline.FALL - 0.1)
	var fallen: Dictionary[Vector2i, Color] = await _drawn_now()
	var upper := Rect2i(row.position.x, floor_y - 18, row.size.x, 15)
	assert_eq(_pixels_in(fallen, upper), 0, "the bars gone 0.6 s later")
	# A Bassline told by hand whose landing reaches no one: the bars fall with no wave.
	var foe: int = used.target_id
	var told := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, _bard, foe)
	told.ability_id = BASSLINE
	_world.sim_event.emit(told)
	_frame(0)
	var alone: ClassDrawer.Act = _bd().find(&"bars", _bard)
	var empty: BardBassline.Bars = _bd().shape_of(alone) as BardBassline.Bars
	_play_frames(0.5)
	var landing: SimEvent = _effect_landed(
		_sim, _bard, BASSLINE, 0, _sim.expedition.battle.combatant(foe).x
	)
	landing.radius = 1.5
	_world.sim_event.emit(landing)
	_frame(0)
	_frame(0)
	assert_eq(empty.boom_since, -INF, "no wave when the landing reached no one")
	_play_frames(BardBassline.FALL + 0.15)
	assert_false(_bd().acts().has(alone), "and the bars fell")


## The column of the tallest bar of [param drawn] in [param box], standing on [param floor_y]
## (a run of pixels up from the floor, so a spark over it is not counted).
static func _tallest(drawn: Dictionary[Vector2i, Color], box: Rect2i, floor_y: int) -> int:
	var best: int = -1
	var tallest: int = 0
	for x: int in range(box.position.x, box.end.x):
		var high: int = _bar_high(drawn, x, floor_y)
		if high > tallest:
			tallest = high
			best = x
	return best


## How tall the bar standing on [param floor_y] in column [param x] of [param drawn] is.
static func _bar_high(drawn: Dictionary[Vector2i, Color], x: int, floor_y: int) -> int:
	var high: int = 0
	while drawn.has(Vector2i(x, floor_y - 1 - high)):
		high += 1
	return high


# --- R9 ------------------------------------------------------------------------


func test_r9_basslines_augments() -> void:
	_bard_fight([&"sub_bass", &"reverb", &"groove"])
	var used: SimEvent = _bard_uses(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"bars")
	if act == null:
		return
	var bars: BardBassline.Bars = _bd().shape_of(act) as BardBassline.Bars
	var own: AbilityEffect = _held_effect(BASSLINE)
	_on_to(_due_tick(own, used.tick))
	assert_almost_eq(bars.boom_half, (own.radius + 1.0) * World.TILE, 0.5, "Sub Bass: wider")
	_note_over_allies("Groove")
	var reverb: AbilityEffect = _held_effect(BASSLINE, &"reverb")
	_on_to(_due_tick(reverb, used.tick) - 1)
	assert_eq(bars.reverb_since, -INF, "no Reverb before its landing")
	_tick_on()
	assert_gt(bars.reverb_since, -INF, "Reverb at its landing")
	_play_frames(0.2)
	var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
	var floor_y: int = _floor_y_now()
	var half: int = roundi(bars.reverb_half)
	var round_boom := Rect2i(roundi(bars.reverb_x) - half, floor_y - 12, half * 2 + 1, 10)
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if round_boom.has_point(place):
			columns[place.x] = true
	assert_gt(columns.size(), half, "bars rise round the boom's place")


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(BALLAD)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"song")
	var song: BardBallad.Song = _bd().shape_of(act) as BardBallad.Song
	var foe: int = used.target_id
	var x: float = _sim.expedition.battle.combatant(foe).x
	var shot := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, _bard, foe, 0)
	var own_shot := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _bard, foe, 5)
	_sim._events.append_array([shot, _effect_landed(_sim, _bard, BALLAD, 0, x), own_shot])
	_frame(0)
	_frame(0)
	assert_eq(song.halos, 0, "a landing with only the Bard's own shot after it: none")
	_sim._events.append(_effect_landed(_sim, _bard, BALLAD, 0, x))
	_frame(0)
	_frame(0)
	assert_eq(song.halos, 0, "nor one with nothing after it")
	var weak := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, _bard, foe)
	weak.ability_id = BALLAD
	_sim._events.append_array([_effect_landed(_sim, _bard, BALLAD, 0, x), weak])
	_frame(0)
	assert_eq(song.halos, 1, "while one a status of its own follows is drawn")
	_killing_landing()
	await _killing_bassline()
	await _ends_with_fight(EARWORM)
	await _ends_with_fight(BALLAD)
	await _ends_with_fight(BASSLINE)


## Crescendo's loudest wave kills the last monster and ends the fight: its burst is drawn.
func _killing_landing() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(CRESCENDO)
	if used == null:
		return
	var waves: BardCrescendo.Waves = _bd().shape_of(_one_act(&"waves")) as BardCrescendo.Waves
	_on_to(used.tick + Combatant.seconds_to_ticks(_effect_of(2).delay) - 1)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 1 if monster.id == used.target_id else 0
		if monster.id != used.target_id:
			monster.state = Combatant.State.DEAD
	_tick_on()
	assert_null(_sim.expedition.battle, "the landing ended the fight")
	assert_gt(waves.burst_since, -INF, "and its burst is drawn")


## Bassline's landing kills the last monster and ends the fight: its bars still fall.
func _killing_bassline() -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _one_act(&"bars")
	var bars: BardBassline.Bars = _bd().shape_of(act) as BardBassline.Bars
	_on_to(_due_tick(Content.ability(BASSLINE).effects[0], used.tick) - 1)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 1 if monster.id == used.target_id else 0
		if monster.id != used.target_id:
			monster.state = Combatant.State.DEAD
	_tick_on()
	assert_null(_sim.expedition.battle, "Bassline's landing ended the fight")
	assert_gt(bars.boom_since, -INF, "and its boom is drawn")
	_play_frames(0.1)
	var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
	var floor_y: int = _floor_y_now()
	var lo: int = mini(roundi(bars.x0), roundi(bars.x1))
	var row := Rect2i(lo, floor_y - 12, absi(roundi(bars.x1 - bars.x0)) + 1, 8)
	assert_true(_bd().acts().has(act), "the bars are kept")
	assert_gt(_pixels_in(drawn, row), 0, "its bars still fall 0.1 s after, under its notes")


## The fight ends while [param ability]'s use waits on it.
func _ends_with_fight(ability: StringName) -> void:
	_bard_fight([])
	var used: SimEvent = _bard_uses(ability)
	if used == null:
		return
	match ability:
		EARWORM:
			_on_to(used.tick + 2)
			_all_fall()
			_tick_on()
			assert_eq(_bard_acts(&"staff").size(), 0, "the staff ends with the fight")
		BALLAD:
			_on_to(used.tick + 2)
			var song: BardBallad.Song = _bd().shape_of(_one_act(&"song")) as BardBallad.Song
			_all_fall()
			_tick_on()
			var launched: int = song.launched
			_play_frames(0.3)
			assert_eq(song.launched, launched, "the arcs stop leaving with the fight")
			_play_frames(0.3)
			assert_eq(_bard_acts(&"song").size(), 0, "and those in the air play out")
		BASSLINE:
			var act: ClassDrawer.Act = _one_act(&"bars")
			var bars: BardBassline.Bars = _bd().shape_of(act) as BardBassline.Bars
			_all_fall()
			_tick_on()
			assert_null(_sim.expedition.battle, "the fight is over")
			assert_true(_bd().acts().has(act), "the wave at the Bard's feet plays out")
			var drawn: Dictionary[Vector2i, Color] = await _drawn_now()
			var floor_y: int = _floor_y_now()
			var lo: int = mini(roundi(bars.x0), roundi(bars.x1))
			var upper := Rect2i(lo, floor_y - 18, absi(roundi(bars.x1 - bars.x0)), 15)
			assert_eq(_pixels_in(drawn, upper), 0, "but the racing bars end")
			var feet := Rect2i(roundi(bars.feet_x) - 14, floor_y - 2, 29, 2)
			assert_gt(_pixels_in(drawn, feet), 0, "the wave at the Bard's feet is drawn")
			_play_frames(BardBassline.SMALL_LIFE)
			assert_false(_bd().acts().has(act), "and is gone")
