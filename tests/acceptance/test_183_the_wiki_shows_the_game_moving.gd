extends ColonyTest
## Acceptance test for spec 183 (the wiki shows the game moving), requirement R2: a showcase
## moment can be played with its caption hidden, so a clip or shot of it shows only the game.
## The other requirements are tools and pages: tools/tests/test_183_wiki_media.py.

const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"
const STEP: float = 1.0 / 30.0
## A moment with a caption, and the one whose fighters the showcase labels as well.
const MOMENT: StringName = &"crit"
const LABELLED: StringName = &"statuses"
const LABELLED_SECONDS: float = 3.0


func _played(hidden: bool) -> Showcase:
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	showcase.captions_hidden = hidden
	add_child_autofree(showcase)
	showcase.set_process(false)
	return showcase


## The showcase's own labels that are on screen with something to say.
func _captions_seen(showcase: Showcase) -> Array[String]:
	var labels: Array[Label] = []
	_collect_labels(showcase.get_node("Caption"), labels)
	var said: Array[String] = []
	for label: Label in labels:
		if label.is_visible_in_tree() and label.text != "":
			said.append(label.text)
	return said


func test_r2_the_switch_is_off_unless_asked() -> void:
	var showcase: Showcase = _played(false)
	var fresh: Showcase = Showcase.new()
	assert_false(fresh.captions_hidden, "off by default")
	fresh.free()
	showcase.skip_to(MOMENT)
	showcase.advance(STEP)
	var said: Array[String] = _captions_seen(showcase)
	assert_eq(said.size(), 1, "one caption shows")
	assert_string_contains(said[0] if not said.is_empty() else "", Showcase.caption(MOMENT))


func test_r2_a_showcase_with_the_switch_on_shows_no_caption() -> void:
	var showcase: Showcase = _played(true)
	showcase.skip_to(MOMENT)
	showcase.advance(STEP)
	assert_eq(showcase.moment(), MOMENT, "the moment plays all the same")
	assert_eq(
		_captions_seen(showcase), [] as Array[String], "nothing of the showcase's is on screen"
	)


func test_r2_the_switch_can_be_turned_while_it_plays() -> void:
	var showcase: Showcase = _played(false)
	showcase.skip_to(MOMENT)
	showcase.advance(STEP)
	showcase.captions_hidden = true
	showcase.advance(STEP)
	assert_eq(_captions_seen(showcase), [] as Array[String], "hidden once turned on")
	showcase.captions_hidden = false
	showcase.advance(STEP)
	assert_eq(_captions_seen(showcase).size(), 1, "and back once turned off")


func test_r2_the_labels_under_the_fighters_are_hidden_too() -> void:
	for hidden: bool in [false, true]:
		var showcase: Showcase = _played(hidden)
		showcase.skip_to(LABELLED)
		var waited: float = 0.0
		while not showcase.evidence.get(LABELLED, false) and waited < Showcase.GIVE_UP_SECONDS:
			showcase.advance(STEP)
			waited += STEP
		assert_true(showcase.evidence.get(LABELLED, false) as bool, "every status is on a fighter")
		if hidden:
			assert_eq(_captions_seen(showcase), [] as Array[String], "no label under a fighter")
		else:
			assert_gt(
				_captions_seen(showcase).size(), 1, "the caption and a label under each fighter"
			)
		showcase.free()
