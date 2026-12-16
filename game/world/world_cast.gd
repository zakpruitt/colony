class_name WorldCast
extends Node2D
## Who stands in the [World]: a sprite for every hero going down and for every monster waiting in
## a built level or fighting. The cast makes them, hides those the black still covers, kills them
## and takes them away; the world moves and poses them.
##
## It is the world's Characters node: its children are the sprites, drawn in order. The sprites
## made for the stage ahead and those of the stage left are [member ahead]'s, outside the tree
## until taken or freed.

## Character [param id] is no longer the world's to move.
signal forgotten(id: int)

## Seconds between checks for chambers that have refilled.
const SCAN_SECONDS: float = 0.25
## Where, from a monster's feet, the cast asks whether the black still hides it.
const UNSEEN_PROBE: Vector2 = Vector2(0, -4)

## Every sprite the world moves, by its hero's or monster's id. Read it; the cast changes it.
## This, [member goals] and [member monsters] are never replaced, only changed: [World] keeps
## them as its own for its loops.
var sprites: Dictionary[int, CharacterSprite] = {}
## Where each sprite is heading this frame, in world pixels. The world sets each as it follows.
var goals: Dictionary[int, Vector2] = {}
## Each character's attack range in tiles, to tell a ranged attack from a melee one.
var ranges: Dictionary[int, float] = {}
## Each monster's combatant (the simulation's own, never changed here) and its feet's pixel row.
var monsters: Dictionary[int, Combatant] = {}
var floors: Dictionary[int, float] = {}
## Monsters waiting in built levels at the last scan: true for one that is its stage's guardian.
var waiting: Dictionary[int, bool] = {}
## The sheets of the sprites made whose reach a fight will ask for, measured a little each sync.
var reach_due: Array[String] = []
## The sprites of the stage ahead's waiting monsters, and those of the stage left.
var ahead: StageCast = StageCast.new()
## True when the built levels are to be looked over for waiting monsters at the next chance.
var scan_due: bool = true
## A change of the four going down was heard: hero sprites are looked over for one not going down.
var party_changed: bool = false

var _world: World
## Monsters that have died, with the depth they died on: never shown again. Forgotten when that
## level is freed, as its dead are never asked about again.
var _gone: Dictionary[int, int] = {}
## The combatant each of those was. A chamber refilled often enough hands its ids out again, to
## new combatants: a monster is only kept hidden while it is the very one that died.
var _gone_as: Dictionary[int, Combatant] = {}
var _built: Array[int] = []
var _scan_in: float = 0.0


func setup(world: World) -> void:
	_world = world
	name = "Characters"
	position = World.FEET_LIFT
	world.looks.changed.connect(_dress)


## Brings the cast up to the simulation's state with [param built] the levels built around the
## party: the heroes, the waiting monsters (looked for when due, or [param snap]), one more
## sprite of the stage ahead, and the fighters.
func catch_up(delta: float, built: Array[int], snap: bool) -> void:
	if built != _built:
		_built = built
		for dead: int in _gone.keys():
			if not _built.has(_gone[dead]):
				_gone.erase(dead)
				_gone_as.erase(dead)
		scan_due = true
	_scan_in -= delta
	_ensure_heroes()
	if scan_due or snap or _scan_in <= 0.0:
		scan()
	# After the scan, which takes the sprites made for the stage just shown.
	var view: LabyrinthView = _world.labyrinth_view
	var next: int = view.ahead if view.ahead != _world.shown_stage() else 0
	if not view.resting:
		_note_reach(ahead.prepare(_world.simulation, next, view.area))
	_ensure_fighters()


## Finds the monsters waiting in every built level and gives each new one a sprite; the props
## look over the same levels after.
func scan() -> void:
	scan_due = false
	_scan_in = SCAN_SECONDS
	waiting.clear()
	var simulation: Simulation = _world.simulation
	var expedition: Expedition = simulation.expedition
	for depth: int in _built:
		var level: LabyrinthLevel = simulation.labyrinth.level(depth)
		var holder: StringName = expedition.chambers.guardian_of(depth)
		var lair: int = ChamberRules.way_on_room(level.course) if holder != &"" else -1
		for chamber_index: int in level.chambers.size():
			if not expedition.chambers.is_populated(depth, chamber_index):
				continue
			var floor_pixels: float = WorldPlaces.floor_line(level.chambers[chamber_index])
			for monster: Combatant in expedition.chambers.monsters_in(depth, chamber_index):
				waiting[monster.id] = chamber_index == lair and monster.def_id == holder
				_add_monster(monster, floor_pixels)
	_world.quest_props.scan(_built)
	_world.side_props.scan(_built)


## Heroes go down when the simulation has them down, even with no event to say so (a wipe outside
## a fight), and stand again when they are alive (the revival, or a rest that heals the fallen).
## With [param snap] nothing is acted out: the picture is put where it stands.
func settle_heroes(snap: bool) -> void:
	var expedition: Expedition = _world.simulation.expedition
	var fallen_party: FallenParty = _world.fallen_party
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = sprites.get(hero.id, null)
		if sprite == null or fallen_party.is_standing(hero.id):
			continue
		var alive: bool = hero.is_alive()
		if expedition.state == Expedition.State.FIGHTING and expedition.battle != null:
			alive = _in_fight(hero.id)
		elif expedition.state == Expedition.State.REVIVING:
			alive = false
		if not alive and not sprite.is_dead():
			_kill(sprite, not snap)
		elif alive and sprite.is_dead() and fallen_party.is_lying(hero.id):
			# Fallen in a fight won, healed by the rest: it gets up where it lies, or, seen late,
			# is simply up.
			if expedition.state == Expedition.State.RESTING and not snap:
				fallen_party.rise_at_camp(hero.id)
			else:
				fallen_party.let_go(hero.id, sprite)
				sprite.revive()
		elif alive and sprite.is_dead() and not sprite.visible:
			sprite.revive()


## Monsters that are neither waiting in a built level nor fighting go, unless they are dying; so
## does a hero no longer going down, handed to [member World.arrivals] to fade when it fades.
func remove_unwanted() -> void:
	for id: int in monsters.keys():
		if sprites[id].is_dead() or waiting.has(id) or _in_fight(id):
			continue
		remove(id)
	if not party_changed:
		return
	party_changed = false
	var heroes: Array[Hero] = _world.simulation.party.heroes
	for hero: Hero in heroes:
		if sprites.has(hero.id):
			sprites[hero.id].look.beat = HeroEffects.beat_of(heroes.find(hero))
	for id: int in sprites.keys():
		if monsters.has(id) or _goes_down(id):
			continue
		_world.fallen_party.let_go(id, sprites[id])
		var sprite: CharacterSprite = _forget(id)
		if not _world.arrivals.take_leaving(id, sprite):
			remove_child(sprite)
			sprite.free()


## A monster shows nothing while it stands where the stage is still black: no figure, glow, bit
## or piece, and its script is not run ([UnseenEyes] shows its eyes).
## It is judged just over its feet, in its room's open floor rows, never by its body: a bat
## floating up into a low room's ceiling rock is still in its room.
func hide_unseen() -> void:
	var ambience: Ambience = _world.ambience
	for id: int in monsters:
		var sprite: CharacterSprite = sprites[id]
		if not sprite.is_dead():
			sprite.visible = not ambience.hides(sprite.position + UNSEEN_PROBE)


## Heroes go into the doorway and out of it on a change of stage, and so does the pet.
func show_heroes() -> void:
	var simulation: Simulation = _world.simulation
	var door: Vector2 = _world.party_feet.door()
	for hero: Hero in simulation.party.heroes:
		var sprite: CharacterSprite = sprites.get(hero.id, null)
		if sprite != null:
			var gap: float = sprite.position.distance_to(door)
			var shown: float = ZoneCrossing.hero_shown(simulation, gap)
			sprite.modulate.a = shown * _world.arrivals.shown(hero.id)
	if _world.pet.busy():
		_show_pets(door)


## Monsters whose death has played out go, and pets that have faded out.
func remove_finished() -> void:
	for id: int in monsters.keys():
		if sprites[id].is_dead() and not sprites[id].visible:
			remove(id)
	if _world.pet.busy():
		for figure: PetFigure in _world.pet.gone():
			if figure.get_parent() == self:
				remove_child(figure)
			figure.free()


## Fighter [param id] has died: a monster is never shown again while it is the one that died,
## and its sprite collapses ([param animate]) or, seen late, is simply gone; a hero's, down.
func fell(id: int, animate: bool) -> void:
	if id >= Expedition.FIRST_MONSTER_ID:
		_gone[id] = _world.simulation.expedition.depth
		var battle: Battle = _world.simulation.expedition.battle
		var fallen: Combatant = battle.combatant(id) if battle != null else null
		_gone_as[id] = fallen if fallen != null else monsters.get(id, null)
	var dying: CharacterSprite = sprites.get(id, null)
	if dying == null or dying.is_dead():
		return
	if animate:
		dying.play_death()
	elif id >= Expedition.FIRST_MONSTER_ID:
		remove(id)
	else:
		_kill(dying, false)


## Takes character [param id]'s sprite out of the world and frees it.
func remove(id: int) -> void:
	var sprite: CharacterSprite = _forget(id)
	remove_child(sprite)
	sprite.free()


## The world shows another stage: none of the last one's monsters are left (their sprites are
## freed a few a sync), and the levels are looked over again. With [param for_good] it shows
## another area: they are freed at once, and the dead and the built levels are forgotten.
func leave(for_good: bool) -> void:
	for id: int in monsters.keys():
		if for_good:
			remove(id)
		else:
			var sprite: CharacterSprite = _forget(id)
			remove_child(sprite)
			ahead.leave(sprite)
	waiting.clear()
	scan_due = true
	if for_good:
		_gone.clear()
		_gone_as.clear()
		_built = []


## Dresses every hero of class [param class_id] showing in the skin, the colourway, the hat and
## the effect it wears now; a skin or a hat changes how far the figure reaches, which is measured
## ahead again.
func _dress(class_id: StringName) -> void:
	var skin: StringName = _world.looks.skin_of(class_id)
	var worn: StringName = _world.looks.colourway_of(class_id)
	var hat: StringName = _world.looks.hat_of(class_id)
	var heroes: Array[Hero] = _world.simulation.party.heroes
	for hero: Hero in heroes:
		var sprite: CharacterSprite = sprites.get(hero.id, null)
		if hero.class_id == class_id and sprite != null:
			var before: String = SpriteBounds.reach_key(sprite)
			sprite.look.skin = skin
			sprite.look.colourway = worn
			sprite.look.beat = HeroEffects.beat_of(heroes.find(hero))
			sprite.look.effect = _world.looks.effect_of(class_id)
			sprite.look.hat = hat
			_note_reach(sprite, before)


## Adds each pet figure to show that is not yet among the characters, over those already there
## (a hero's ward or cloak would hide so small a figure), and shows it as far as it has faded in,
## into the crossing's doorway as a hero goes ([param door]) and gone while the screen is dark
## (trailing, it may come to the doorway after the dark). Like a hero, and unlike a monster, it
## is never hidden by the black: it keeps to the party's light.
func _show_pets(door: Vector2) -> void:
	var simulation: Simulation = _world.simulation
	var dark: bool = _world.crossing.darkness() >= 1.0
	for index: int in _world.pet.figure_count():
		var figure: PetFigure = _world.pet.figure_at(index)
		if figure.get_parent() != self:
			add_child(figure)
		var gap: float = figure.position.distance_to(door)
		var crossing: float = 0.0 if dark else ZoneCrossing.hero_shown(simulation, gap)
		figure.modulate.a = figure.shown * crossing
		figure.visible = figure.modulate.a > 0.0


func _add_sprite(id: int, sprite: CharacterSprite, at: Vector2) -> void:
	add_child(sprite)
	sprite.set_process(false)
	sprite.position = at
	sprites[id] = sprite
	goals[id] = at
	_note_reach(sprite)


## Notes the sheet of [param sprite] (null: none) as one whose reach is to be measured ahead;
## [param before], the reach key it had before its looks changed, answers for it meanwhile.
func _note_reach(sprite: CharacterSprite, before: String = "") -> void:
	var due: String = SpriteBounds.reach_due(sprite, before) if sprite != null else ""
	if not due.is_empty() and not reach_due.has(due):
		reach_due.append(due)


func _ensure_heroes() -> void:
	# The front of the formation is drawn last, on top of the heroes behind it.
	var heroes: Array[Hero] = _world.simulation.party.heroes.duplicate()
	heroes.reverse()
	for hero: Hero in heroes:
		if sprites.has(hero.id):
			continue
		var sprite: CharacterSprite = CharacterSprite.create(_world.looks.sheet_of(hero.class_id))
		if sprite == null:
			continue
		# Dressed first, so the rim with the area's light is made once, in the colourway.
		sprite.look.colourway = _world.looks.colourway_of(hero.class_id)
		sprite.look.hat = _world.looks.hat_of(hero.class_id)
		sprite.look.beat = HeroEffects.beat_of(_world.simulation.party.heroes.find(hero))
		sprite.look.effect = _world.looks.effect_of(hero.class_id)
		sprite.area = _world.labyrinth_view.area
		ranges[hero.id] = hero.def().attack_range
		_add_sprite(hero.id, sprite, _world.party_feet.of_hero(hero.id))
		sprite.set_facing(PartyPlaces.world_facing(_world.simulation.expedition))


func _add_monster(monster: Combatant, floor_pixels: float) -> void:
	if _gone.has(monster.id) and _gone_as.get(monster.id, null) != monster:
		_gone.erase(monster.id)  # its id handed out again, to a new monster
		_gone_as.erase(monster.id)
	if sprites.has(monster.id) and monster.champion:
		ChampionMark.put_on(sprites[monster.id], monster, _world)  # crowned after it was made
	if sprites.has(monster.id) or _gone.has(monster.id):
		return
	var sprite: CharacterSprite = ahead.take(monster)
	if sprite == null:
		sprite = CharacterSprite.for_monster(monster.def_id)
	if sprite == null:
		return
	sprite.area = _world.labyrinth_view.area
	monsters[monster.id] = monster
	floors[monster.id] = floor_pixels
	ranges[monster.id] = monster.attack_range
	_add_sprite(monster.id, sprite, Vector2(monster.x * World.TILE, floor_pixels))
	if monster.champion:
		ChampionMark.put_on(sprite, monster, _world)


## Gives a sprite to every living monster in the fight that has none (after a stall, say).
func _ensure_fighters() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null:
		return
	var floor_pixels: float = WorldPlaces.fight_line(_world.simulation.expedition)
	for monster: Combatant in battle.monsters:
		if monster.is_alive():
			_add_monster(monster, floor_pixels)


func _in_fight(id: int) -> bool:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null:
		return false
	var fighter: Combatant = battle.combatant(id)
	return fighter != null and fighter.is_alive()


func _kill(sprite: CharacterSprite, animate: bool) -> void:
	sprite.play_death()
	if not animate:
		# Play the whole collapse at once: hidden now, with nothing left to show.
		sprite.advance(CharacterSprite.DEATH_TIME)


## Character [param id] is no longer the world's to move; returns its sprite, still drawn.
func _forget(id: int) -> CharacterSprite:
	var sprite: CharacterSprite = sprites[id]
	sprites.erase(id)
	goals.erase(id)
	ranges.erase(id)
	monsters.erase(id)
	floors.erase(id)
	forgotten.emit(id)
	return sprite


func _goes_down(id: int) -> bool:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.id == id:
			return true
	return false
