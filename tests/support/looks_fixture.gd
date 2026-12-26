class_name LooksFixture
extends HeroWindowFixture
## A test of what a hero can be made to wear (a skin, a hat, an effect): the nodes a look adds,
## where a hat sits on a head, and whether a picture is lit in the wearer's own colours. What a
## test has measured of the figures' sheets is forgotten after it.

## The brightest channel, as a byte, at or under which a pixel is dark: not lit.
const DARK_BYTE: int = 127

var _reaches: KeptReaches


func before_each() -> void:
	super()
	_reaches = KeptReaches.new()


func after_each() -> void:
	_reaches.give_back()
	super()


# --- Helpers -------------------------------------------------------------------


## [param class_id]'s own sheet, as the hero sheets are baked.
static func _hero_sheet(class_id: StringName) -> String:
	return "%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]


## Every node under [param node], itself first.
static func _nodes_under(node: Node) -> Array[Node]:
	var found: Array[Node] = [node]
	found.append_array(node.find_children("*", "", true, false))
	return found


## Asserts every lit pixel of [param texture] is one of [param tone]'s three, its colour among
## them, and none the stand-in's.
func _assert_lit_in(texture: Texture2D, tone: DeepglowTone, what: String) -> void:
	assert_not_null(texture, "%s: a picture" % what)
	if texture == null:
		return
	var lit: Array[String] = []
	for html: String in Pictures.colours(texture):
		var colour := Color(html)
		if maxi(maxi(colour.r8, colour.g8), colour.b8) > DARK_BYTE:
			lit.append(html)
	var allowed: Array[String] = [
		tone.colour.to_html(false), tone.hot.to_html(false), tone.dim.to_html(false)
	]
	assert_true(lit.has(allowed[0]), "%s: lit in the wearer's colour (%s)" % [what, lit])
	for html: String in lit:
		assert_true(html in allowed, "%s: %s is one of the wearer's three" % [what, html])
	var stood_in: DeepglowTone = Deepglow.of_colourway(HeroHat.STAND_IN)
	for colour: Color in [stood_in.colour, stood_in.hot, stood_in.dim]:
		assert_false(lit.has(colour.to_html(false)), "%s: no stand-in left" % what)


## Where [param sprite]'s head, on [param class_id]'s own sheet, draws its crown pixel's corner, and
## where its hat draws its pivot pixel's corner, in the sprite's parent's pixels.
static func _crown_and_hat(sprite: CharacterSprite, class_id: StringName) -> Array[Vector2]:
	var head: Sprite2D = sprite_part(sprite, &"head")
	var crown := Vector2(HeroHat.crown_of(_hero_sheet(class_id)))
	var hat: Sprite2D = sprite.look.crowned.node
	var hat_sheet: PixelSheet = HeroHat.sheet_of(sprite.look.hat)
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var to_parent: Transform2D = sprite.transform * mirror.transform
	to_parent = to_parent * rig_of(sprite).transform * head.transform
	var crown_at: Vector2 = to_parent * (head.offset + crown)
	var hat_at: Vector2 = to_parent * hat.transform * (hat.offset + Vector2(hat_sheet.pivot))
	return [crown_at, hat_at]
