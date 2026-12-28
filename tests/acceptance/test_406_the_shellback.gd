extends HeroCardsFixture
## Acceptance tests for specs/406-the-shellback/spec.md: what its cards say is so in a fight (R2), a
## figure is lent whole, a frame at a time (R8), and it gives back only what it has (R9). R1 is
## test_380_every_class with the Shellback's table, R6 and R7 the tests over every hero, and R5 the
## tables of `dev.py parties` in the pull request.

const SEED: int = 406
const GIVE: StringName = &"give_it_back"
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Shellback deals 10, each hero has 1,000 health, and the enemies stand 1,
## 3 and 6 tiles from it, the last the strongest ([method _make_ready]).
const SEEN: Dictionary[StringName, Array] = {
	&"duck_in":
	[
		[
			"0.0 shellback shielded 300.00",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback shielded 200.00",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 shellback shielded no more",
		],
		[
			"0.0 rogue shielded 200.00",
			"0.0 shellback mending 40.00",
			"0.0 shellback shielded 300.00",
			"0.5 shellback hits enemy 1 for 6",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback heals shellback by 40",
			"1.0 shellback shielded 200.00",
			"1.5 shellback hits enemy 1 for 6",
			"2.0 shellback heals shellback by 40",
			"2.5 shellback hits enemy 1 for 6",
			"3.0 shellback heals shellback by 40",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 enemy 1 is moved +1.5",
			"3.0 rogue shielded no more",
			"3.0 shellback mending no more",
			"3.0 shellback shielded no more",
			"3.2 shellback shielded 200.00",
			"6.2 shellback shielded no more",
		],
	],
	&"rollout":
	[
		[
			"0.4 shellback hits enemy 1 for 15",
			"0.4 shellback hits enemy 2 for 15",
			"0.4 shellback hits enemy 3 for 15",
			"1.1 shellback hits enemy 1 for 15",
			"1.1 shellback hits enemy 2 for 15",
			"1.1 shellback hits enemy 3 for 15",
		],
		[
			"0.4 shellback hits enemy 1 for 21",
			"0.4 shellback hits enemy 2 for 21",
			"0.4 shellback hits enemy 3 for 21",
			"0.4 enemy 1 slowed 1.40",
			"0.4 enemy 1 stunned",
			"0.4 enemy 2 slowed 1.40",
			"0.4 enemy 2 stunned",
			"0.4 enemy 3 slowed 1.40",
			"0.4 enemy 3 stunned",
			"1.1 shellback hits enemy 1 for 21",
			"1.1 shellback hits enemy 2 for 21",
			"1.1 shellback hits enemy 3 for 21",
			"1.1 enemy 1 marked 1.15",
			"1.1 enemy 2 marked 1.15",
			"1.1 enemy 3 marked 1.15",
			"1.4 enemy 1 stunned no more",
			"1.4 enemy 2 stunned no more",
			"1.4 enemy 3 stunned no more",
			"1.8 shellback hits enemy 1 for 23",
			"1.8 shellback hits enemy 2 for 23",
			"1.8 shellback hits enemy 3 for 23",
			"4.4 enemy 1 slowed no more",
			"4.4 enemy 2 slowed no more",
			"4.4 enemy 3 slowed no more",
			"5.1 enemy 1 marked no more",
			"5.1 enemy 2 marked no more",
			"5.1 enemy 3 marked no more",
		],
	],
	&"slick":
	[
		[
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 2 slowed 1.40",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"4.0 enemy 1 slowed no more",
			"4.0 enemy 2 slowed no more",
		],
		[
			"0.0 bard mending 15.00",
			"0.0 cleric mending 15.00",
			"0.0 enemy 1 blinded 0.30",
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 blinded 0.30",
			"0.0 enemy 2 slowed 1.40",
			"0.0 rogue mending 15.00",
			"0.0 shellback mending 15.00",
			"1.0 shellback heals shellback by 15",
			"1.0 shellback heals rogue by 15",
			"1.0 shellback heals bard by 15",
			"1.0 shellback heals cleric by 15",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"1.5 shellback hits enemy 1 for 8",
			"1.5 enemy 1 stunned no more",
			"2.0 shellback heals shellback by 15",
			"2.0 shellback heals rogue by 15",
			"2.0 shellback heals bard by 15",
			"2.0 shellback heals cleric by 15",
			"2.3 shellback hits enemy 1 for 8",
			"3.0 shellback heals shellback by 15",
			"3.0 shellback heals rogue by 15",
			"3.0 shellback heals bard by 15",
			"3.0 shellback heals cleric by 15",
			"3.1 shellback hits enemy 1 for 8",
			"4.0 shellback heals shellback by 15",
			"4.0 shellback heals rogue by 15",
			"4.0 shellback heals bard by 15",
			"4.0 shellback heals cleric by 15",
			"4.0 enemy 1 blinded no more",
			"4.0 enemy 2 blinded no more",
			"4.0 enemy 2 slowed no more",
			"4.5 shellback hits enemy 1 for 15",
			"5.0 shellback heals shellback by 15",
			"5.0 shellback heals rogue by 15",
			"5.0 shellback heals bard by 15",
			"5.0 shellback heals cleric by 15",
			"5.0 bard mending no more",
			"5.0 cleric mending no more",
			"5.0 rogue mending no more",
			"5.0 shellback mending no more",
			"8.0 enemy 1 slowed no more",
		],
	],
	&"give_it_back":
	[
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
		],
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
			"0.3 shellback heals shellback by 16",
			"0.3 shellback heals rogue by 16",
			"0.3 shellback heals bard by 16",
			"0.3 shellback heals cleric by 16",
			"0.3 enemy 1 blinded 0.50",
			"0.3 enemy 2 blinded 0.50",
			"0.3 enemy 3 blinded 0.50",
			"0.5 shellback hits enemy 3 for 160",
			"0.5 bard shielded 16.00",
			"0.5 cleric shielded 16.00",
			"0.5 rogue shielded 16.00",
			"0.5 shellback shielded 16.00",
			"0.9 shellback hits enemy 1 for 80",
			"0.9 shellback hits enemy 2 for 80",
			"0.9 shellback hits enemy 3 for 80",
			"3.3 enemy 1 blinded no more",
			"3.3 enemy 2 blinded no more",
			"3.3 enemy 3 blinded no more",
			"5.5 bard shielded no more",
			"5.5 cleric shielded no more",
			"5.5 rogue shielded no more",
			"5.5 shellback shielded no more",
		],
	],
}
## How far a figure is squeezed here, across and down.
const SQUEEZED := Vector2(0.6, 0.4)
## Monsters that stand on the floor, float over it and guard an area.
const MONSTERS: Array[StringName] = [&"goblin", &"cave_bat", &"slime_king"]


func before_all() -> void:
	super()
	_of_class(&"shellback", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(SEEN)


## Enemies stand within 2 tiles, within 4 and further off, everybody is hurt, the Rogue the most,
## and the Shellback has kept two blows of 100, half of the second in a shield.
func _make_ready(ability: StringName) -> void:
	for i: int in 3:
		_battle.monsters[i].x = _fighter().x + [1.0, 3.0, 6.0][i]
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400
	if ability == GIVE:
		_strike(_battle.monsters[0], _fighter(), 100)
		_shielded(_fighter(), 50)
		_strike(_battle.monsters[0], _fighter(), 100)


## A blow comes while it hides.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == &"duck_in" and ticks == 9:
		_strike(_battle.monsters[0], _fighter(), 100)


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

	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
	sprite.play_death()
	assert_false(_seen_of(sprite).is_empty(), "%s is seen to fall" % sprite.name)
	var falls: Rect2i = _box_over(sprite)
	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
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


# --- R9 ------------------------------------------------------------------------


## However long Give It Back has been ready, below its share of kept damage it does something else;
## at it, it is used. What a shield took of a blow is kept too.
func test_r9_it_waits_for_something_to_give() -> void:
	_fight()
	var gives: AbilityDef = Content.ability(GIVE)
	assert_eq(gives.condition, AbilityDef.Condition.KEPT_AT_LEAST, "it waits for what it keeps")
	var enough: int = roundi(gives.condition_share * 1000)
	for kept: int in [0, enough - 1, enough]:
		_calm()
		if kept > 0:
			_shielded(_fighter(), enough / 2)
			_strike(_battle.monsters[0], _fighter(), kept)
		var begun: StringName = _first_begun(GIVE)
		assert_true(_four.has(begun), "with %d of %d kept it begins one" % [kept, enough])
		assert_eq(begun == GIVE, kept == enough, "with %d of %d kept: %s" % [kept, enough, begun])


## The ability the hero begins next with all four ready, [param longest] the longest.
func _first_begun(longest: StringName) -> StringName:
	_fighter().ready_tick = _battle.tick
	_fighter().swung_since_action = true
	for ability: StringName in _four:
		var since: int = 2 if ability == longest else 1
		_fighter().action_ready_tick[ability] = _battle.tick - since
	_heard.clear()
	for i: int in USE_LIMIT:
		_play_tick()
		for event: SimEvent in _heard:
			if event.kind == SimEvent.Kind.ABILITY_STARTED and event.source_id == _user:
				_hush()
				return event.ability_id
	return &""
