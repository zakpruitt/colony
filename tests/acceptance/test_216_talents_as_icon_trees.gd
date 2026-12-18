extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 216, the talents as icon trees: each ability a cluster, its icon large over its name and
## its augments as small icons branching under it, joined by lines that light as the hero takes
## them; a node's state is its frame, its words on its card.

## Heights including ability summaries and progress marks, without and with paragon medallions.
const DEV_HEIGHT: float = 309.0
const DEV_HEIGHT_WITH_MEDALLIONS: float = 414.0
## UI pixels clear under the lowest node, to the window's edge.
const FOOT: float = 8.0
## UI pixels between the centres of two augments side by side, by the content's width (spec 220).
const APART: Dictionary[float, float] = {720.0: 64.0, 960.0: 76.0}
## Every augment in data/abilities/.
const AUGMENTS: int = 160
## Frames a resting page is watched for.
const QUIET_FRAMES: int = 60
## Where in a blink the shared clock is set before a count of draws against it: this many
## places across one blink, each just short of an eighth.
const BLINK_PHASES: int = 8
## Frames a page with points is watched for from each of those places (the clock run on a tenth
## of its round a frame: three turns at least).
const BLINK_FRAMES: int = 16
## The pictures of R1, by kind.
const KINDS: Array[StringName] = [
	&"augment_strike",
	&"augment_strikes",
	&"augment_burst",
	&"augment_bursts",
	&"augment_heal",
	&"augment_push",
	&"augment_revive",
	&"augment_stunned",
	&"augment_taunting",
	&"augment_shielded",
	&"augment_burning",
	&"augment_bleeding",
	&"augment_mending",
	&"augment_hasted",
	&"augment_slowed",
	&"augment_mighty",
	&"augment_weakened",
	&"augment_marked",
	&"augment_nimble",
	&"augment_untouchable",
	&"augment_chilled",
	&"augment_wider",
]

# --- Helpers -------------------------------------------------------------------


## The knight's window of [param main], opened on its Talents page and brought up to date.
func _knight_talents(main: Main) -> HeroWindow:
	var knight: Hero = main.simulation.party.heroes[0]
	main.hud.hero_windows.open(knight.id, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	return main.hud.hero_windows.window_of(knight.id)


## What [param page] painted itself when next drawn, each stroke as [rect, colour].
func _page_strokes(page: Control) -> Array[Array]:
	page.queue_redraw()
	await _frames()
	var strokes: Array[Array] = []
	var got: Array = page.get(&"painted")
	strokes.assign(got)
	return strokes


## The augments of [param ability] that need nothing, in its order, and those that need one.
static func _firsts(ability: AbilityDef) -> Array[AugmentDef]:
	var found: Array[AugmentDef] = []
	for each: AugmentDef in ability.augments:
		if each.needs == &"":
			found.append(each)
	return found


static func _seconds(ability: AbilityDef) -> Array[AugmentDef]:
	var found: Array[AugmentDef] = []
	for each: AugmentDef in ability.augments:
		if each.needs != &"":
			found.append(each)
	return found


## The node of [param augment] of [param ability_id] on [param tab].
static func _augment_node(
	tab: HeroAbilitiesTab, ability_id: StringName, augment: AugmentDef
) -> AbilityNode:
	return tab.node(AbilityTree.node_of(ability_id, augment.id))


## The frame colours [param node]'s icon is drawn in over the next frames, one a draw.
func _frames_drawn(node: AbilityNode) -> Array[StringName]:
	var seen: Array[StringName] = []
	var record: Callable = func() -> void: seen.append(node.icon.frame_colour())
	node.icon.draw.connect(record)
	node.icon.queue_redraw()
	await _frames()
	node.icon.draw.disconnect(record)
	return seen


## True when [param strokes] hold [param rect] painted in the UI colour [param colour].
static func _painted(strokes: Array[Array], rect: Rect2, colour: StringName) -> bool:
	for stroke: Array in strokes:
		if stroke[0] == rect and stroke[1] == UiColours.colour(colour):
			return true
	return false


## The join of [param tab] from [param needed] to [param dependant], or [] for none.
static func _join(tab: HeroAbilitiesTab, needed: AbilityNode, dependant: AbilityNode) -> Array:
	for join: Array in tab.joins():
		if join[0] == needed and join[1] == dependant:
			return join
	return []


## Checks that join [param join] of [param tab] is told and painted in [param colours], one a part.
func _check_join(
	strokes: Array[Array], join: Array, colours: Array[StringName], what: String
) -> void:
	assert_eq(join.size(), 4, "%s: a join tells its colours" % what)
	if join.size() != 4:
		return
	var parts: Array = join[2]
	var named: Array = join[3]
	assert_eq(parts.size(), colours.size(), "%s: its parts" % what)
	for i: int in mini(parts.size(), colours.size()):
		var told: StringName = named[i]
		var rect: Rect2 = parts[i]
		assert_eq(told, colours[i], "%s: part %d told %s" % [what, i, colours[i]])
		assert_true(
			_painted(strokes, rect, colours[i]), "%s: part %d painted %s" % [what, i, colours[i]]
		)


## Takes [param id] for [param hero] by the simulation's command and shows it.
func _take_shown(main: Main, shown: HeroWindow, hero: Hero, id: StringName) -> void:
	main.simulation.training.take_talent(hero.id, id)
	main.simulation.step()
	shown.advance(0.0)


## A made-up augment of id [param id] whose first added effect is [param effect] (none: it adds
## nothing and widens).
static func _made(id: StringName, effect: AbilityEffect) -> AugmentDef:
	var made := AugmentDef.new()
	made.id = id
	made.display_name = String(id).capitalize()
	if effect == null:
		made.widens = 1.0
	else:
		made.adds.append(effect)
	return made


static func _effect(
	does: AbilityEffect.Does, lands: AbilityEffect.Lands = AbilityEffect.Lands.TARGET
) -> AbilityEffect:
	var made := AbilityEffect.new()
	made.does = does
	made.lands = lands
	return made


# --- R1 ------------------------------------------------------------------------


func test_r1_every_augment_has_a_picture() -> void:
	var count: int = 0
	for ability_id: StringName in Content.ability_ids():
		for augment: AugmentDef in Content.ability(ability_id).augments:
			count += 1
			var picture: StringName = AugmentPicture.of(augment)
			assert_true(
				UiIcon.has_picture(picture), "%s: '%s' is a picture" % [augment.id, picture]
			)
	assert_eq(count, AUGMENTS, "every augment")
	# One of each kind.
	var made: Dictionary[StringName, AugmentDef] = {}
	var does: Dictionary[StringName, AbilityEffect.Does] = {
		&"augment_heal": AbilityEffect.Does.HEAL,
		&"augment_push": AbilityEffect.Does.PUSH,
		&"augment_revive": AbilityEffect.Does.REVIVE,
	}
	made[&"augment_strike"] = _made(&"made_strike", _effect(AbilityEffect.Does.DAMAGE))
	var twice: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE)
	twice.repeats = 3
	made[&"augment_strikes"] = _made(&"made_strikes", twice)
	for kind: StringName in does:
		made[kind] = _made(StringName("made_%s" % kind), _effect(does[kind]))
	for key: String in AbilityEffect.Status.keys():
		var status: AbilityEffect = _effect(AbilityEffect.Does.STATUS)
		status.status = AbilityEffect.Status[key]
		made[StringName("augment_%s" % key.to_lower())] = _made(StringName("made_%s" % key), status)
	made[&"augment_wider"] = _made(&"made_wider", null)
	for kind: StringName in made:
		assert_eq(AugmentPicture.of(made[kind]), kind, "%s: its kind's picture" % kind)
	for lands: AbilityEffect.Lands in [
		AbilityEffect.Lands.AROUND_TARGET,
		AbilityEffect.Lands.ALLIES,
		AbilityEffect.Lands.ENEMIES,
		AbilityEffect.Lands.GROUND,
	]:
		var burst: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE, lands)
		assert_eq(
			AugmentPicture.of(_made(&"made_burst", burst)), &"augment_burst", "lands %d" % lands
		)
		burst.repeats = 2
		assert_eq(
			AugmentPicture.of(_made(&"made_bursts", burst)), &"augment_bursts", "repeats %d" % lands
		)
	# Twenty-two pictures, each its own and 16x16.
	assert_eq(KINDS.size(), 22, "twenty-two pictures")
	var seen: Dictionary[String, StringName] = {}
	for kind: StringName in KINDS:
		assert_true(UiIcon.has_picture(kind), "%s: in UiIcon's sheets" % kind)
		var texture: Texture2D = UiIcon.picture(kind)
		if texture == null:
			continue
		assert_eq(Vector2(texture.get_size()), Vector2(16, 16), "%s: 16x16" % kind)
		var key: String = Marshalls.raw_to_base64(texture.get_image().get_data())
		assert_false(seen.has(key), "%s is not %s" % [kind, seen.get(key, &"")])
		seen[key] = kind
	# An augment with a picture of its own id shows that one.
	# An augment with a picture of its own id, in the augments' sheet or a class's, shows that one.
	var own: AugmentDef = _made(&"skyfall", _effect(AbilityEffect.Does.DAMAGE))
	assert_eq(AugmentPicture.of(own), &"skyfall", "its own picture first")
	var kind: AugmentDef = _made(&"augment_heal", _effect(AbilityEffect.Does.DAMAGE))
	assert_eq(AugmentPicture.of(kind), &"augment_heal", "one in the augments' sheet too")
	# A picture of the same id in any other sheet (an upgrade, a microskill, an artifact) is a
	# stranger's: the augment keeps its kind's.
	for stranger: StringName in [&"fat_purse", &"lockpicker", &"rangers_whistle", &"power"]:
		assert_true(UiIcon.has_picture(stranger), "setup: %s has a picture" % stranger)
		var named: AugmentDef = _made(stranger, _effect(AbilityEffect.Does.DAMAGE))
		assert_eq(AugmentPicture.of(named), &"augment_strike", "%s: not a stranger's" % stranger)


# --- R2 ------------------------------------------------------------------------


func test_r2_four_clusters() -> void:
	var ids: Array[StringName] = tree_class_ids()
	assert_gte(ids.size(), 8, "setup: eight classes with trees")
	for group: Array in [ids.slice(0, 4), ids.slice(4, 8)]:
		var classes: Array[StringName] = []
		classes.assign(group)
		var main: Main = _party_of(classes, ROOM_LARGE)
		for hero: Hero in main.simulation.party.heroes:
			main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)
			main.hud.advance(STEP)
			await _frames()
			var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
			_check_clusters(shown.abilities, hero)
			shown.close()
		main.queue_free()
		await _frames()


## The four clusters of [param hero]'s [param tab], as R2 places them.
func _check_clusters(tab: HeroAbilitiesTab, hero: Hero) -> void:
	var what: String = String(hero.class_id)
	var columns: Array[Rect2] = tab.columns()
	var heads: Array[AbilityNode] = tab.heads()
	assert_eq(heads.size(), 4, "%s: four heads" % what)
	var names: Array[String] = []
	for i: int in heads.size():
		var head: AbilityNode = heads[i]
		var ability: AbilityDef = Content.ability(hero.def().abilities[i])
		var column: Rect2 = _on_layer(tab, columns[i])
		var middle: float = column.get_center().x
		var icon: Rect2 = head.get_global_rect()
		var says: String = "%s/%s" % [what, ability.id]
		assert_eq(icon.get_center().x, middle, "%s: the icon centred" % says)
		assert_eq(icon.size, Vector2(52, 52), "%s: large" % says)
		assert_not_null(head.icon, "%s: a UiIcon" % says)
		if head.icon == null:
			continue
		assert_eq(head.icon.outline().size(), 4, "%s: square" % says)
		assert_eq(
			head.icon.picture_rect.texture, UiIcon.picture(ability.id), "%s: its picture" % says
		)
		var named: Label = head.name_label
		assert_eq(named.text, ability.display_name, "%s: its name on one line" % says)
		assert_eq(named.get_theme_font(&"font"), UiText.font(true), "%s: bold" % says)
		var ink: Rect2 = _text_rect(named)
		assert_almost_eq(ink.get_center().x, middle, 1.0, "%s: the name centred" % says)
		assert_gte(ink.position.y, icon.end.y, "%s: the name under the icon" % says)
		var tint: StringName = ClassTint.of(hero) if i == 0 else UiColours.SOFT
		assert_eq(_colour(named), UiColours.colour(tint), "%s: the name %s" % [says, tint])
		var firsts: Array[AugmentDef] = _firsts(ability)
		assert_eq(firsts.size(), 3, "%s: three first augments" % says)
		var centres: Array[float] = []
		for augment: AugmentDef in firsts:
			var shown: AbilityNode = _augment_node(tab, ability.id, augment)
			var room: Rect2 = shown.get_global_rect()
			assert_eq(room.size, Vector2(36, 36), "%s: a 36x36 frame" % augment.id)
			assert_eq(shown.icon.outline().size(), 8, "%s: cut corners" % augment.id)
			assert_eq(
				shown.icon.picture_rect.texture,
				UiIcon.picture(AugmentPicture.of(augment)),
				"%s: its picture" % augment.id
			)
			assert_gt(room.position.y, ink.end.y, "%s: under the name" % augment.id)
			assert_eq(
				room.position.y,
				_augment_node(tab, ability.id, firsts[0]).get_global_rect().position.y,
				"%s: in a row" % augment.id
			)
			centres.append(room.get_center().x)
		if centres.size() == 3:
			var apart: float = APART.get(columns[3].end.x, 0.0)
			assert_eq(centres[1] - centres[0], apart, "%s: %d apart" % [says, apart])
			assert_eq(centres[2] - centres[1], apart, "%s: %d apart" % [says, apart])
			assert_eq(centres[1], middle, "%s: about the column's middle" % says)
		for augment: AugmentDef in _seconds(ability):
			var shown: AbilityNode = _augment_node(tab, ability.id, augment)
			var need: Rect2 = (
				tab.node(AbilityTree.node_of(ability.id, augment.needs)).get_global_rect()
			)
			var room: Rect2 = shown.get_global_rect()
			assert_eq(room.size, Vector2(36, 36), "%s: a 36x36 frame" % augment.id)
			assert_eq(room.get_center().x, need.get_center().x, "%s: straight under" % augment.id)
			assert_gt(room.position.y, need.end.y, "%s: under its need" % augment.id)
		for augment: AugmentDef in ability.augments:
			names.append(augment.display_name)
	var labels: Array[Label] = []
	_labels(tab, labels)
	for label: Label in labels:
		assert_false(
			names.has(label.text), "%s: no augment's name written: %s" % [what, label.text]
		)
		for line: String in label.text.split("\n"):
			assert_false(names.has(line), "%s: no augment's name written: %s" % [what, line])


# --- R3 ------------------------------------------------------------------------


func test_r3_lines_light_as_nodes_are_taken() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	var shown: HeroWindow = _knight_talents(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var tint: StringName = ClassTint.of(knight)
	var edge: StringName = UiColours.EDGE
	var abilities: Array[StringName] = knight.def().abilities
	assert_eq(tab.joins().size(), 4 * 5, "five lines an ability")
	var strokes: Array[Array] = await _page_strokes(tab)
	for join: Array in tab.joins():
		var needed: AbilityNode = join[0]
		var what: String = "level 1: %s>%s" % [needed.node_id, (join[1] as AbilityNode).node_id]
		var colours: Array[StringName] = []
		for i: int in (join[2] as Array).size():
			var stem: bool = needed.head and i == 0 and needed.node_id == abilities[0]
			colours.append(tint if stem else edge)
		_check_join(strokes, join, colours, what)
	# A first augment taken: its line and the shared stretch lit, its second's still edge.
	var ability: AbilityDef = Content.ability(abilities[0])
	var first: AugmentDef = null
	for each: AugmentDef in _firsts(ability):
		for other: AugmentDef in _seconds(ability):
			if other.needs == each.id and first == null:
				first = each
	var second: AugmentDef = null
	for other: AugmentDef in _seconds(ability):
		if other.needs == first.id:
			second = other
	raise(knight, 3)
	_take_shown(main, shown, knight, AbilityTree.node_of(ability.id, first.id))
	var head: AbilityNode = tab.node(ability.id)
	var first_node: AbilityNode = _augment_node(tab, ability.id, first)
	var second_node: AbilityNode = _augment_node(tab, ability.id, second)
	strokes = await _page_strokes(tab)
	var lit: Array[StringName] = []
	for part: Variant in _join(tab, head, first_node)[2]:
		lit.append(tint)
	_check_join(strokes, _join(tab, head, first_node), lit, "the first augment's line")
	for each: AugmentDef in _firsts(ability):
		if each == first:
			continue
		var other: Array = _join(tab, head, _augment_node(tab, ability.id, each))
		var colours: Array[StringName] = [tint]  # the shared stretch
		for i: int in range(1, (other[2] as Array).size()):
			colours.append(edge)
		_check_join(strokes, other, colours, "%s: the shared stretch alone" % each.id)
	_check_join(strokes, _join(tab, first_node, second_node), [edge], "the second still edge")
	# The second taken: its line lit too.
	_take_shown(main, shown, knight, AbilityTree.node_of(ability.id, second.id))
	strokes = await _page_strokes(tab)
	_check_join(strokes, _join(tab, first_node, second_node), [tint], "the second's line lit")
	# Another ability's lines stay edge until it is known.
	var next: AbilityNode = tab.node(abilities[1])
	var next_first: AugmentDef = _firsts(Content.ability(abilities[1]))[0]
	var unlit: Array = _join(tab, next, _augment_node(tab, abilities[1], next_first))
	var all_edge: Array[StringName] = []
	for part: Variant in unlit[2]:
		all_edge.append(edge)
	_check_join(strokes, unlit, all_edge, "an unknown ability's line")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_nodes_state_is_its_frame() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	var shown: HeroWindow = _knight_talents(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var tint: StringName = ClassTint.of(knight)
	var ability: AbilityDef = Content.ability(knight.def().abilities[0])
	var open: AbilityNode = _augment_node(tab, ability.id, _firsts(ability)[0])
	var closed: AbilityNode = _augment_node(tab, ability.id, _seconds(ability)[0])
	var known: AbilityNode = tab.node(ability.id)
	# Level 1, no point: open with a soft border, the picture whole; closed dark with its lock.
	assert_eq(open.state(), AbilityNode.State.OPEN_NO_POINT, "setup: open, no point")
	assert_eq(
		await _frames_drawn(open), [UiColours.SOFT] as Array[StringName], "open, no point: soft"
	)
	assert_eq(open.icon.picture_rect.modulate, Color.WHITE, "its picture whole")
	assert_false(open.icon.has_lock(), "no lock")
	assert_eq(closed.state(), AbilityNode.State.CLOSED, "setup: closed")
	assert_true(closed.icon.has_lock(), "closed: the padlock")
	assert_eq(closed.icon.picture_rect.modulate, UiIcon.CLOSED_TINT, "closed: the picture dark")
	assert_eq(known.state(), AbilityNode.State.TAKEN, "the first ability taken from the start")
	assert_eq(await _frames_drawn(known), [tint] as Array[StringName], "taken: the class's colour")
	assert_eq(known.icon.fill_colour(), UiColours.over(tint, UiIcon.TINT_SHARE), "washed in it")
	assert_eq(known.icon.picture_rect.modulate, Color.WHITE, "its picture whole")
	# With no point nothing on the page blinks.
	var nodes: Array[AbilityNode] = _page_nodes(tab, knight)
	var draws: Array[int] = [0]
	var count: Callable = func() -> void: draws[0] += 1
	for each: AbilityNode in nodes:
		each.icon.draw.connect(count)
	to_blink_whole()
	shown.advance(STEP)
	to_blink_dim()
	shown.advance(STEP)
	await _frames()
	assert_eq(draws[0], 0, "no point: nothing blinks")
	for each: AbilityNode in nodes:
		each.icon.draw.disconnect(count)
		assert_ne(each.icon.frame_colour(), UiColours.GOLD, "%s: not gold" % each.node_id)
	# A point: what can be taken now has a gold border that blinks, and nothing else is gold.
	raise(knight, 2)
	shown.advance(STEP)
	assert_eq(open.state(), AbilityNode.State.OPEN, "setup: can be taken")
	to_blink_whole()
	shown.advance(STEP)
	assert_eq(await _frames_drawn(open), [UiColours.GOLD] as Array[StringName], "gold")
	assert_eq(open.icon.picture_rect.modulate, Color.WHITE, "its picture whole")
	var turned: Array[StringName] = []
	var record: Callable = func() -> void: turned.append(open.icon.frame_colour())
	open.icon.draw.connect(record)
	to_blink_dim()
	shown.advance(STEP)
	await _frames()
	open.icon.draw.disconnect(record)
	assert_eq(turned, [UiIcon.READY_DIM] as Array[StringName], "the border blinks as it turns")
	to_blink_whole()
	shown.advance(STEP)
	for each: AbilityNode in nodes:
		var gold: bool = each.icon.frame_colour() == UiColours.GOLD
		assert_eq(gold, each.state() == AbilityNode.State.OPEN, "%s: gold only open" % each.node_id)
	# Taken: the class's colour and its wash.
	_take_shown(main, shown, knight, open.node_id)
	assert_eq(open.state(), AbilityNode.State.TAKEN, "setup: taken")
	assert_eq(await _frames_drawn(open), [tint] as Array[StringName], "taken: the class's colour")
	assert_eq(open.icon.fill_colour(), UiColours.over(tint, UiIcon.TINT_SHARE), "washed in it")


## Every node of [param hero]'s [param tab]: its heads, then each ability's augments.
func _page_nodes(tab: HeroAbilitiesTab, hero: Hero) -> Array[AbilityNode]:
	var found: Array[AbilityNode] = tab.heads()
	for ability_id: StringName in hero.def().abilities:
		found.append_array(tab.rows(ability_id))
	return found


# --- R5 ------------------------------------------------------------------------


func test_r5_pointing_and_clicking() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 2)
	var shown: HeroWindow = _knight_talents(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var tip: UiTip = main.ui.tip
	var ability: AbilityDef = Content.ability(knight.def().abilities[0])
	var augment: AugmentDef = _firsts(ability)[0]
	var open: AbilityNode = _augment_node(tab, ability.id, augment)
	# Pointing: the node brightens and its card shows, with its picture.
	mouse_move(main.ui.ui_to_world(open.get_global_rect().get_center()))
	tip.advance(UiTip.DELAY + 0.1)
	assert_true(open.icon.is_lit(), "the node under the pointer brightens")
	assert_true(tip.card_shown(), "its card shows")
	assert_eq(
		tip.card_picture.texture, UiIcon.picture(AugmentPicture.of(augment)), "with its picture"
	)
	assert_true(tip.card_picture.visible, "shown")
	assert_eq(tip.card_title.text, augment.display_name, "its name")
	assert_eq(_colour(tip.card_title), UiColours.colour(ClassTint.of(knight)), "in the class's")
	assert_eq(tip.card_kind.text, "Augment of %s" % ability.display_name, "its kind")
	assert_eq(tip.card_body.text.replace("\n", " "), augment.description, "its description")
	assert_eq(tip.card_stand.text, "Click to learn", "how it stands")
	# An ability's name under its icon shows the ability's card, as the icon does.
	var next: AbilityNode = tab.node(knight.def().abilities[1])
	var named: Rect2 = next.name_label.get_global_rect()
	assert_false(named.intersects(next.get_global_rect()), "setup: the name outside the icon")
	mouse_move(main.ui.ui_to_world(named.get_center()))
	tip.advance(UiTip.DELAY + 0.1)
	assert_true(tip.card_shown(), "the name's card shows")
	var ability_card: String = Content.ability(next.node_id).display_name
	assert_eq(tip.card_title.text, ability_card, "the ability's card")
	assert_eq(tip.card_picture.texture, UiIcon.picture(next.node_id), "with its picture")
	assert_eq(tip.card_kind.text, HeroAbilitiesTab.kind_text(next.node_id), "and its kind")
	mouse_move(main.ui.ui_to_world(next.get_global_rect().get_center()))
	tip.advance(UiTip.DELAY + 0.1)
	assert_eq(tip.card_title.text, ability_card, "the same card as the icon's")
	# A click on a closed node or a taken one asks nothing.
	_click(main, _augment_node(tab, ability.id, _seconds(ability)[0]))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "closed: nothing asked")
	_click(main, tab.node(ability.id))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "taken: nothing asked")
	await _frames()
	assert_eq(open.ring_painted.a, 0.0, "setup: no ring before the question")
	# A click on one that can be taken asks, and its border is gold_hot until answered.
	_click(main, open)
	assert_eq(tab.asking(), TalentPoints.Ask.LEARN, "asked")
	assert_eq(tab.points.ask_label.text, "Learn %s?" % augment.display_name, "in the top row")
	assert_eq(tab.points.choose_button.text, "Learn", "answered Learn")
	assert_eq(tab.points.not_yet_button.text, "Not yet", "or Not yet")
	mouse_move(Vector2(-1000, -1000))
	tip.advance(0.1)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	assert_false(open.icon.is_lit(), "setup: the pointer gone")
	assert_eq(open.ring_painted, UiColours.colour(&"gold_hot"), "the node asked about: gold_hot")
	_click(main, tab.points.not_yet_button)
	main.hud.advance(STEP)
	await _frames()
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "Not yet: the question gone")
	assert_eq(open.ring_painted.a, 0.0, "the border back")
	assert_eq(await _frames_drawn(open), [UiColours.GOLD] as Array[StringName], "gold, as it was")


# --- R6 ------------------------------------------------------------------------


func test_r6_buying_is_felt_on_the_node() -> void:
	assert_eq(AbilityNode.BOUGHT_SECONDS, 0.4, "a buy is felt over 0.4 s")
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 5)
	var shown: HeroWindow = _knight_talents(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var tint: StringName = ClassTint.of(knight)
	var ability: AbilityDef = Content.ability(knight.def().abilities[0])
	var firsts: Array[AugmentDef] = _firsts(ability)
	var bought: AbilityNode = _augment_node(tab, ability.id, firsts[0])
	var other: AbilityNode = _augment_node(tab, ability.id, firsts[1])
	var head: AbilityNode = tab.node(ability.id)
	tab.press_node(bought.node_id)
	tab.confirm()
	main.simulation.step()  # a talent is taken at the next step
	shown.advance(0.0)
	assert_eq(bought.state(), AbilityNode.State.TAKEN, "setup: bought")
	var strokes: Array[Array] = await _page_strokes(tab)
	var hot: Color = UiColours.colour(&"gold_hot")
	var rest: Color = UiColours.colour(tint)
	assert_eq(bought.ring_painted, hot, "its frame flashes gold_hot")
	var lit: Array[StringName] = []
	for part: Variant in _join(tab, head, bought)[2]:
		lit.append(tint)
	_check_join(strokes, _join(tab, head, bought), lit, "its line, the next frame")
	assert_eq(other.ring_painted.a, 0.0, "no other node flashes")
	shown.advance(AbilityNode.BOUGHT_SECONDS / 2.0)
	await _frames()
	var half: Color = rest.lerp(hot, 0.5)
	var now: Color = bought.ring_painted
	var apart: float = Vector3(now.r, now.g, now.b).distance_to(Vector3(half.r, half.g, half.b))
	assert_lt(apart, 0.02, "half way: half gold_hot (%s)" % now)
	shown.advance(AbilityNode.BOUGHT_SECONDS / 2.0)
	await _frames()
	assert_eq(bought.ring_painted.a, 0.0, "after 0.4 s the flash is over")
	assert_eq(
		await _frames_drawn(bought), [tint] as Array[StringName], "at rest: the class's colour"
	)
	# Taken while the page was hidden: shown at once, no flash.
	shown.pages.choose(HeroWindow.Page.HERO)
	shown.advance(0.0)
	main.simulation.training.take_talent(knight.id, other.node_id)
	main.simulation.step()
	shown.advance(0.0)
	shown.pages.choose(HeroWindow.Page.TALENTS)
	shown.advance(0.0)
	await _frames()
	assert_eq(other.state(), AbilityNode.State.TAKEN, "setup: taken while hidden")
	assert_eq(other.ring_painted.a, 0.0, "no flash")
	# Asked and answered on the page, hidden before the take lands: no flash when it shows again.
	var third: AbilityNode = _augment_node(tab, ability.id, firsts[2])
	tab.press_node(third.node_id)
	tab.confirm()
	shown.pages.choose(HeroWindow.Page.HERO)
	shown.advance(0.0)
	main.simulation.step()  # the take lands while the page is hidden
	shown.advance(0.0)
	shown.pages.choose(HeroWindow.Page.TALENTS)
	shown.advance(0.0)
	await _frames()
	assert_eq(third.state(), AbilityNode.State.TAKEN, "setup: bought, landed while hidden")
	assert_eq(third.ring_painted.a, 0.0, "no flash for a take landed while hidden")
	# Taken by a command while the page shows: at once, no flash.
	var next: AbilityNode = tab.node(knight.def().abilities[1])
	main.simulation.training.take_talent(knight.id, next.node_id)
	main.simulation.step()
	shown.advance(0.0)
	await _frames()
	assert_eq(next.state(), AbilityNode.State.TAKEN, "setup: taken by a command")
	assert_eq(next.ring_painted.a, 0.0, "no flash for a take the page did not ask")


# --- R7 ------------------------------------------------------------------------


func test_r7_it_fits() -> void:
	var ids: Array[StringName] = tree_class_ids()
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		for medallions: bool in [false, true]:
			for group: Array in [ids.slice(0, 4), ids.slice(4, 8)]:
				var classes: Array[StringName] = []
				classes.assign(group)
				var main: Main = _party_of(classes, room)
				for hero: Hero in main.simulation.party.heroes:
					if medallions:
						raise(hero, TalentPoints.last_paying_level(hero.def()) + 3)
						hero.set_talents(AbilityTree.nodes(hero.def()))
					var what: String = (
						"%dx%d %s%s"
						% [room.x, room.y, hero.class_id, " with medallions" if medallions else ""]
					)
					await _check_fit(main, hero, medallions, what)
				main.queue_free()
				await _frames()


## Checks [param hero]'s Talents page in [param main] fits as R7 says.
func _check_fit(main: Main, hero: Hero, medallions: bool, what: String) -> void:
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	var tab: HeroAbilitiesTab = shown.abilities
	var tall: float = tab.points.height_for(hero, tab.base_height())
	assert_lte(tab.base_height(), DEV_HEIGHT, "%s: no taller than on dev" % what)
	if medallions:
		assert_true(tab.points.paragon_cells[0].is_visible_in_tree(), "%s: setup" % what)
		assert_lte(tall, DEV_HEIGHT_WITH_MEDALLIONS, "%s: no taller than on dev" % what)
	if shown.scrolls():
		shown.scroll.scroll_vertical = int(shown.scroll.get_v_scroll_bar().max_value)
		await _frames()
	var placed: Array[Rect2] = []
	var told: Array[String] = []
	var columns: Array[Rect2] = tab.columns()
	var lowest: float = 0.0
	for i: int in hero.def().abilities.size():
		var ability_id: StringName = hero.def().abilities[i]
		var column: Rect2 = _on_layer(tab, columns[i])
		var head: AbilityNode = tab.node(ability_id)
		var ink: Rect2 = _text_rect(head.name_label)
		var named: String = Content.ability(ability_id).display_name
		assert_eq(head.name_label.text, named, "%s: '%s' whole on one line" % [what, named])
		assert_true(column.encloses(ink), "%s: '%s' in its column" % [what, named])
		var summary: Label = tab._summaries[i]
		var block: Rect2 = summary.get_global_rect()
		assert_eq(summary.text.replace("\n", " "), Content.ability(ability_id).description, what)
		assert_true(column.encloses(block), "%s: description in column" % what)
		assert_lte(block.end.y, ink.end.y + HeroAbilitiesTab.STEM_GAP - 10, what)
		placed.append(block)
		told.append(named + " summary")
		placed.append(ink)
		told.append(named)
		var nodes: Array[AbilityNode] = [head]
		nodes.append_array(tab.rows(ability_id))
		for each: AbilityNode in nodes:
			var room: Rect2 = each.get_global_rect()
			assert_true(column.encloses(room), "%s: %s in its column" % [what, each.node_id])
			placed.append(room)
			told.append(String(each.node_id))
			lowest = maxf(lowest, room.end.y)
	for cell: ParagonCell in tab.points.paragon_cells:
		if cell.is_visible_in_tree():
			lowest = maxf(lowest, cell.get_global_rect().end.y)
			for node_room: Rect2 in placed:
				assert_false(cell.get_global_rect().intersects(node_room), "%s: medallion" % what)
	for a: int in placed.size():
		for b: int in range(a + 1, placed.size()):
			assert_false(
				placed[a].intersects(placed[b]), "%s: %s clear of %s" % [what, told[a], told[b]]
			)
	for line: Rect2 in tab.hairlines():
		var hairline: Rect2 = _on_layer(tab, line)
		for a: int in placed.size():
			assert_false(
				hairline.intersects(placed[a]), "%s: %s clear of a hairline" % [what, told[a]]
			)
	var under: float = shown.get_global_rect().end.y - lowest
	assert_gte(under, FOOT, "%s: 8 pixels clear under the lowest" % what)
	shown.close()
	main.hud.advance(STEP)


# --- R8 ------------------------------------------------------------------------


func test_r8_a_resting_page_draws_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	assert_eq(knight.talent_points(), 0, "setup: nothing to spend")
	var shown: HeroWindow = _knight_talents(main)
	var tab: HeroAbilitiesTab = shown.abilities
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	var counted: Dictionary[CanvasItem, int] = await _draws_over(main, tab, false)
	var total: int = 0
	for item: CanvasItem in counted:
		total += counted[item]
	assert_eq(total, 0, "no point: nothing drawn at rest: %s" % [counted])
	# With points: only the nodes that can be taken redraw, as the blink turns.
	raise(knight, 3)
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	var worded: int = tab.worded
	for phase: int in BLINK_PHASES:
		to_blink_whole()
		UiBar.tick(_blink_phase(phase))
		var turns: Array[int] = [0]
		counted = await _draws_over(main, tab, true, turns, BLINK_FRAMES)
		var at: String = "phase %d of %d" % [phase, BLINK_PHASES]
		assert_gt(turns[0], 1, "setup: the blink turned (%s)" % at)
		var takeable: int = 0
		for item: CanvasItem in counted:
			if counted[item] == 0:
				continue
			var icon: UiIcon = item as UiIcon
			var node: AbilityNode = item.get_parent() as AbilityNode if icon != null else null
			assert_not_null(node, "%s drew: only a node's frame (%s)" % [item.name, at])
			if node == null:
				continue
			assert_eq(
				node.state(),
				AbilityNode.State.OPEN,
				"%s drew: it can be taken (%s)" % [node.node_id, at]
			)
			assert_lte(
				counted[item], turns[0], "%s: only as the blink turns (%s)" % [node.node_id, at]
			)
			takeable += 1
		assert_gt(takeable, 0, "the nodes that can be taken redraw (%s)" % at)
	assert_eq(tab.worded, worded, "nothing worded in a frame")


## Seconds past the start of the blink's whole half for its [param phase]th place: each just
## short of an eighth of the blink, so one place in four is a moment before a turn.
static func _blink_phase(phase: int) -> float:
	var blink: float = UiBar.SHIMMER_SECONDS * FramePiece.BLINK_STEPS / UiBar.SHIMMER_STEPS
	return (phase + 1) * blink / BLINK_PHASES - 0.01


## How often each canvas item on [param tab]'s branch draws over [param frames] frames
## of [param main]; with [param blink] the shared clock is run on so the blink turns, counted in
## [param turns]. A frame is played first, uncounted, so the drawers have seen the clock where
## it stands, and a turn is read where they read the clock (each frame's advance, before
## [UiRoot] runs the clock on by the frame's own time): the turns and the draws are counted
## from the same frame.
func _draws_over(
	main: Main, tab: Control, blink: bool, turns: Array[int] = [0], frames: int = QUIET_FRAMES
) -> Dictionary[CanvasItem, int]:
	main.hud.advance(STEP)
	var dim: bool = FramePiece.blink_dim()
	await get_tree().process_frame
	var items: Array[CanvasItem] = []
	_items(tab, items)
	var counted: Dictionary[CanvasItem, int] = {}
	var hooks: Dictionary[CanvasItem, Callable] = {}
	for item: CanvasItem in items:
		counted[item] = 0
		hooks[item] = func() -> void: counted[item] += 1
		item.draw.connect(hooks[item])
	for i: int in frames:
		if blink:
			UiBar.tick(UiBar.SHIMMER_SECONDS / 10.0)
		main.hud.advance(STEP)
		if FramePiece.blink_dim() != dim:
			dim = not dim
			turns[0] += 1
		await get_tree().process_frame
	for item: CanvasItem in items:
		item.draw.disconnect(hooks[item])
	return counted
