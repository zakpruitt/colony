extends DrawnAbilitiesFixture
## Acceptance tests for specs/406-the-shellback/spec.md: a figure is lent whole, a frame at a time
## (R8).

const SEED: int = 406
## How far a figure is squeezed here, across and down.
const SQUEEZED := Vector2(0.6, 0.4)
## Monsters that stand on the floor, float over it and guard an area.
const MONSTERS: Array[StringName] = [&"goblin", &"cave_bat", &"slime_king"]


func before_all() -> void:
	super()
	_of_class(&"knight", SEED)


# --- R8 ------------------------------------------------------------------------


func test_r8_a_figure_is_lent_whole() -> void:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var figures: Array[CharacterSprite] = []
	for class_id: StringName in Content.hero_class_ids():
		figures.append(CharacterSprite.for_hero(class_id))
	for monster_id: StringName in MONSTERS:
		figures.append(CharacterSprite.for_monster(monster_id))
	for sprite: CharacterSprite in figures:
		sprite.set_process(false)
		holder.add_child(sprite)
		for facing: int in [1, -1]:
			sprite.set_facing(facing)
			sprite.advance(0.5)
			_check_it_is_not_drawn(sprite)
			_check_it_is_squeezed(sprite)
			_check_it_is_moved(sprite)
		_check_it_is_whole_at_once(sprite)
	_check_its_marks_and_place_stay()
	assert_push_error_count(0)


## In the frames in which somebody asks nothing of [param sprite] is drawn, and in the first in
## which nobody does, all of it is that was.
func _check_it_is_not_drawn(sprite: CharacterSprite) -> void:
	var whole: Array[CanvasItem] = _seen_of(sprite)
	assert_gt(whole.size(), 3, "(%s is drawn)" % sprite.name)
	for i: int in 3:
		sprite.loans.hide_figure()
		assert_eq(_seen_of(sprite), [] as Array[CanvasItem], "%s isn't drawn" % sprite.name)
		sprite.advance(0.0)
		assert_eq(_seen_of(sprite), [] as Array[CanvasItem], "%s: all the frame" % sprite.name)
	assert_true(sprite.visible, "%s is there all the same" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_seen_of(sprite), whole, "%s: nobody asks, and all of it is back" % sprite.name)


## Squeezed it is as much lower and narrower as asked, about its own feet, which one that floats
## has over the floor: the last who asks has it, and in the first frame nobody does it is as it was.
func _check_it_is_squeezed(sprite: CharacterSprite) -> void:
	var whole: Rect2i = _box_over(sprite)
	var feet := Vector2(0.0, -SpriteBounds.hover(sprite))
	var corner: Vector2 = feet + (Vector2(whole.position) - feet) * SQUEEZED
	for i: int in 3:
		sprite.loans.squeeze(Vector2.ONE * 0.1)
		sprite.loans.squeeze(SQUEEZED)
		sprite.advance(0.0)
		var small: Rect2i = _box_over(sprite)
		var size: Vector2 = Vector2(whole.size) * SQUEEZED
		assert_almost_eq(Vector2(small.position), corner, Vector2.ONE * 2.0, sprite.name)
		assert_almost_eq(Vector2(small.size), size, Vector2.ONE * 2.0, sprite.name)
		assert_eq(small.end.y == 1, whole.end.y == 1, "%s: on the floor still" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_box_over(sprite), whole, "%s: nobody asks, and it is whole" % sprite.name)


## Moved, it is drawn that many pixels from its place. Turned a quarter turn it lies on its back,
## its head away from the way it faced, and on the floor, one that floats once it is let down to it.
## In the first frame nobody asks it stands where it stood.
func _check_it_is_moved(sprite: CharacterSprite) -> void:
	var whole: Rect2i = _box_over(sprite)
	var away := Vector2i(3, -5)
	for i: int in 2:
		sprite.loans.move_figure(away)
		sprite.advance(0.0)
		var moved := Rect2i(whole.position + away, whole.size)
		assert_eq(_box_over(sprite), moved, "%s: moved" % sprite.name)
	var down := Vector2(0.0, SpriteBounds.hover(sprite))
	# A drone is at a Tinker's back, and a bat's wings reach further than they do at rest.
	var wide: bool = sprite.look.hero_class == &"tinker" or down.y > 0.0
	for i: int in 2:
		sprite.loans.move_figure(down, PI / 2.0)
		sprite.advance(0.0)
		var lies: Rect2i = _box_over(sprite)
		assert_eq(lies.size, Vector2i(whole.size.y, whole.size.x), "%s: over" % sprite.name)
		assert_almost_eq(lies.end.y, 1, 4 if wide else 1, "%s: on the floor" % sprite.name)
		var back: int = signi(lies.get_center().x)
		assert_eq(back, -sprite.seat.facing, "%s: on its back" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_box_over(sprite), whole, "%s: nobody asks, and it stands" % sprite.name)


## Whatever it was lent for, it is whole at once as it falls, and lies as itself; and as it goes out
## of sight.
func _check_it_is_whole_at_once(sprite: CharacterSprite) -> void:
	var whole: Array[CanvasItem] = _seen_of(sprite)
	sprite.loans.hide_figure()
	sprite.visible = false
	sprite.visible = true
	assert_eq(_seen_of(sprite), whole, "%s: out of sight, and seen again" % sprite.name)
	sprite.held = true
	sprite.loans.squeeze(SQUEEZED)
	sprite.advance(0.0)
	var squeezed: int = _box_over(sprite).size.y
	sprite.advance(0.0)
	assert_gt(_box_over(sprite).size.y, squeezed, "%s: stunned, it is whole too" % sprite.name)
	sprite.held = false

	for i: int in 2:
		sprite.loans.move_figure(Vector2(40, 0), PI / 2.0 * i)
		sprite.play_death()
		assert_lt(absi(_box_over(sprite).get_center().x), 20, "%s falls in place" % sprite.name)
		sprite.revive()
	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
	sprite.play_death()
	assert_false(_seen_of(sprite).is_empty(), "%s is seen to fall" % sprite.name)
	var falls: Rect2i = _box_over(sprite)
	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
	sprite.loans.move_figure(Vector2(40, 0))
	assert_false(_seen_of(sprite).is_empty(), "%s: nobody has it as it falls" % sprite.name)
	assert_eq(_box_over(sprite), falls, "%s: nor squeezes it" % sprite.name)


## In a fight, a hero and a champion, both under a shield and stunned: what is drawn over them and
## where they stand is the same while they are not.
func _check_its_marks_and_place_stay() -> void:
	_fight()
	var foe: Combatant = _battle.monsters[0]
	var crowned: ChampionMark = ChampionMark.put_on(_world.character(foe.id), foe, _world)
	for status: AbilityEffect.Status in [
		AbilityEffect.Status.SHIELDED, AbilityEffect.Status.STUNNED
	]:
		var effect := AbilityEffect.new()
		effect.does = AbilityEffect.Does.STATUS
		effect.status = status
		effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
		effect.amount = 0.5
		effect.seconds = 60.0
		for fighter: Combatant in [_fighter(), foe]:
			BattleStatuses.apply(_battle, _fighter(), fighter, effect, &"")
	_frame(1)
	_frame(0)
	var marks: StatusMarks = _fx.ability_effects.marks
	for id: int in [_user, foe.id]:
		var sprite: CharacterSprite = _world.character(id)
		var worn: Array[int] = marks.shown(id)
		var stood: Vector2 = sprite.position
		var box: Rect2 = SpriteBounds.body_rect(sprite)
		assert_eq(worn.size(), 2, "(%s wears two marks)" % sprite.name)
		for squeezes: bool in [false, true]:
			for i: int in 4:
				if squeezes:
					sprite.loans.squeeze(SQUEEZED)
				else:
					sprite.loans.hide_figure()
				_frame(0)
				assert_eq(_seen_of(sprite).is_empty(), not squeezes, "%s in a fight" % sprite.name)
			assert_eq(marks.shown(id), worn, "%s: its marks stay" % sprite.name)
			assert_eq(sprite.position, stood, "%s: its place stays" % sprite.name)
			assert_eq(SpriteBounds.body_rect(sprite), box, "%s: and its box" % sprite.name)
			assert_true(crowned.bar_shown(), "a champion's bar stays")
			_frame(0)
			assert_false(_seen_of(sprite).is_empty(), "%s: back in a fight" % sprite.name)


## All that is drawn of [param sprite], itself and a champion's mark left out.
static func _seen_of(sprite: CharacterSprite) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	for node: Node in sprite.find_children("*", "CanvasItem", true, false):
		var item: CanvasItem = node as CanvasItem
		var mark: bool = sprite.champion != null and sprite.champion.is_ancestor_of(item)
		if item.is_visible_in_tree() and item != sprite.champion and not mark:
			found.append(item)
	return found


## The box of pixels [param sprite]'s figure covers, from where it stands; what hovers beside it
## (the drone) is none of it.
static func _box_over(sprite: CharacterSprite) -> Rect2i:
	var box := Rect2i()
	var home: Node2D = sprite.get_parent() as Node2D
	for pixel: Vector2i in Pictures.covered_by(sprite, home, HeroLife.DRONE):
		var spot := Rect2i(pixel - Vector2i(sprite.position), Vector2i.ONE)
		box = box.merge(spot) if box.has_area() else spot
	return box
