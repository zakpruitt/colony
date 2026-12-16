class_name Milestones
extends Node
## Marks the biggest things a run does on the frame of the screen, with the two sizes
## of moment [UiMoment] has. It hears the world's events:
## [br]- a guardian slain gets a banner, the guardian's own sprite its picture: [code]Slime King is
## beaten[/code] over [code]New area: The Claypits[/code] when that opened an area, else
## [code]Mossy Hollow 10 is behind you[/code]. One banner, not two: the guardian's waits for the
## areas reported opened on its tick, and is queued on the next [method advance];
## [br]- an area opened with no guardian's banner to carry it gets its own, with its resource's
## icon: [code]New area: Ember Deep[/code] over [code]It gives embers[/code];
## [br]- a level sends a burst's sparks up from the hero's frame (sparks only: the frame flashes
## its own border, [method HeroFrameView.level_up]) and steps its level number up
## ([method HeroFrameView.step_level]); no banner;
## [br]- a talent point gained pulses that frame's tag ([method HeroFrameView.pulse_tag]);
## [br]- a new safe stage bursts the place panel's [code]Safe N[/code] and steps it up
## ([method PlacePanel.step_safe]); a stage no further than the safe one it knows does nothing;
## [br]- a pet found gets the grand banner, the pet's picture and its sound:
## [code]Gloop found![/code] over [code]It dropped from a Slime. Take it along at Camp.[/code];
## [br]- a charm's first find gets the grand banner with its picture: [code]Ghoul Tooth
## found![/code] over [code]It dropped from a Ghoul. Wear it on the Hero page.[/code]; a find that
## brings a new rank the banner an upgrade's milestone has, [code]Ghoul Tooth, rank 2[/code] over
## what it does at that rank; any other find none (the journal writes each).
##
## Only for what just happened: nothing starts for an event that is not recent or while the world is
## catching up ([method UiMoment.may_start]), and a catch-up clears what is running (the HUD snaps
## its hero frames on the same stall). Every burst and banner here but a find's (a pet's or a
## charm's) is quiet: each of those events has a sound of its own, and a find has none but the
## banner's. It reads the
## simulation and changes nothing in it.

static var _pictures: Dictionary[StringName, Texture2D] = {}

var _simulation: Simulation
var _world: World
var _hud: Hud
var _moment: UiMoment
## The area the events heard so far have the party in, and the safe stage known there.
var _area: StringName
var _safe: int = 1
## The guardian slain whose banner waits for its tick's other events; null for none. With it, the
## guardian's monster, the area it held and the areas its fall opened.
var _slain: SimEvent
var _slain_guardian: StringName
var _slain_area: StringName
var _opened: Array[StringName] = []
## The charms' finds as heard, which tell a first find and a new rank from one more.
var _charm_finds: CharmWords.Heard


## Hears [param world]'s events from now on, marking them on [param hud]'s frame through
## [param moment].
func setup(simulation: Simulation, world: World, hud: Hud, moment: UiMoment) -> void:
	name = "Milestones"
	_simulation = simulation
	_world = world
	_hud = hud
	_moment = moment
	_area = simulation.expedition.place
	_safe = simulation.expedition.last_stable_depth
	_charm_finds = CharmWords.Heard.new(simulation.charms)
	world.listeners.hear(_on_sim_event)


## Takes in one event, in the order the simulation reported it.
func _on_sim_event(event: SimEvent) -> void:
	if _moment == null:
		return
	if _world.catching_up():
		_clear()
	if _slain != null and event.tick != _slain.tick:
		_announce_slain()
	match event.kind:
		SimEvent.Kind.AREA_CHANGED:
			var ids: Array[StringName] = Content.area_ids()
			if event.amount >= 0 and event.amount < ids.size():
				_area = ids[event.amount]
				_safe = _simulation.expedition.travel.progress_of(_area).x
		SimEvent.Kind.GUARDIAN_SLAIN:
			_on_slain(event)
		SimEvent.Kind.AREA_OPENED:
			_on_opened(event)
		SimEvent.Kind.PET_FOUND:
			var pet: StringName = PetsTab.pet_of(event)
			if not pet.is_empty():
				_moment.announce(
					pet,
					found_text(Content.pet(pet).display_name),
					PetsTab.banner_line(PetsTab.dropper_of(event)),
					event
				)
		SimEvent.Kind.CHARM_FOUND:
			_on_charm_found(event)
		SimEvent.Kind.LEVEL_UP:
			var frame: HeroFrameView = _frame_of(event.target_id)
			if frame != null and _moment.may_start(event):
				_moment.burst(frame, event, true, true)
				frame.step_level()
		SimEvent.Kind.TALENT_POINT_GAINED:
			var frame: HeroFrameView = _frame_of(event.source_id)
			if frame != null and _moment.may_start(event):
				frame.pulse_tag()
		SimEvent.Kind.STABLE_DEPTH_REACHED:
			# The simulation tells of a stage once; one told again (after a defeat) is not new.
			var further: bool = event.amount > _safe
			_safe = maxi(_safe, event.amount)
			if further and _moment.may_start(event):
				_moment.burst(_hud.place_panel.safe_label, event, true)
				_hud.place_panel.step_safe()


## Queues the banner of a guardian slain on an earlier frame and runs the safe stage's step on by
## [param delta] seconds; while the world catches up, clears what is running instead. Its maker
## calls it every frame, after the moment ([member UiRoot.milestones]); tests call it.
func advance(delta: float) -> void:
	if _moment == null:
		return
	if _world.catching_up():
		_clear()
		return
	if _slain != null:
		_announce_slain()
	_hud.place_panel.run_step(delta)


## The picture of guardian [param monster_id] for a banner: its sprite as the world draws it
## standing still ([MonsterPortrait]), cut to what is drawn. Null for an unknown one.
static func guardian_picture(monster_id: StringName) -> Texture2D:
	if _pictures.has(monster_id):
		return _pictures[monster_id]
	var whole: Image = MonsterPortrait.image(monster_id)
	if whole == null:
		return null
	var used: Rect2i = whole.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return null
	var picture: Texture2D = ImageTexture.create_from_image(whole.get_region(used))
	_pictures[monster_id] = picture
	return picture


## A pet's or a charm's first headline: [code]Gloop found![/code].
static func found_text(pet: String) -> String:
	return "%s found!" % pet


## A guardian's headline: [code]Slime King is beaten[/code].
static func beaten_text(guardian: String) -> String:
	return "%s is beaten" % guardian


## What a guardian that opened nothing gave: [code]Mossy Hollow 10 is behind you[/code].
static func behind_text(area: StringName, stage: int) -> String:
	return "%s is behind you" % PlaceText.of(area, stage)


## That [param areas] opened: [code]New area: The Claypits[/code] (more than one, with commas).
static func opened_text(areas: Array[StringName]) -> String:
	var names := PackedStringArray()
	for area: StringName in areas:
		names.append(PlaceText.area_name(area))
	return "New area: %s" % ", ".join(names)


## What an area gives, by its resource: [code]It gives clay[/code].
static func gives_text(resource: StringName) -> String:
	return "It gives %s" % ResourceIcon.plural(resource)


## A charm was found: its first find and a new rank get a banner.
func _on_charm_found(event: SimEvent) -> void:
	var find: CharmWords.Find = _charm_finds.hear(event)
	var id: StringName = CharmWords.charm_of(event)
	if id == &"" or find == CharmWords.Find.AGAIN:
		return
	var def: CharmDef = Content.charm(id)
	if find == CharmWords.Find.FIRST:
		_moment.announce(id, found_text(def.display_name), CharmWords.banner_line(def), event)
		return
	var rank: int = CharmDef.rank_at(_charm_finds.finds(id))
	_moment.announce(id, CharmWords.rank_text(def, rank), CharmWords.does_text(def, rank), event)


## A guardian was slain: its banner waits for the areas opened on the same tick.
func _on_slain(event: SimEvent) -> void:
	if not _moment.may_start(event):
		return
	var guardian: StringName = EncounterRoll.guardian_at(Content.area(_area), event.amount)
	if Content.monster(guardian) == null:
		return
	_slain = event
	_slain_guardian = guardian
	_slain_area = _area
	_opened.clear()


## An area opened: told on the waiting guardian's banner, or with no such banner on its own.
func _on_opened(event: SimEvent) -> void:
	var ids: Array[StringName] = Content.area_ids()
	if event.amount < 0 or event.amount >= ids.size():
		return
	var area: StringName = ids[event.amount]
	if _slain != null:
		_opened.append(area)
		return
	var def: AreaDef = Content.area(area)
	_moment.announce_picture(
		ResourceIcon.texture(def.resource),
		opened_text([area] as Array[StringName]),
		gives_text(def.resource),
		event,
		true
	)


## Queues the waiting guardian's banner.
func _announce_slain() -> void:
	var line: String = behind_text(_slain_area, _slain.amount)
	if not _opened.is_empty():
		line = opened_text(_opened)
	_moment.announce_picture(
		guardian_picture(_slain_guardian),
		beaten_text(Content.monster(_slain_guardian).display_name),
		line,
		_slain,
		true
	)
	_slain = null
	_opened.clear()


## Ends the safe stage's step and forgets the banner waiting: the world is catching up (the
## moment drops its own bursts and banners, and the HUD snaps its hero frames).
func _clear() -> void:
	_slain = null
	_opened.clear()
	_hud.place_panel.stop_step()


func _frame_of(hero_id: int) -> HeroFrameView:
	for frame: HeroFrameView in _hud.frames:
		if frame.hero_id == hero_id:
			return frame
	return null
