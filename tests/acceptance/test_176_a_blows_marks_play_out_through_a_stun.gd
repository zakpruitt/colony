extends ScriptedMonsterFixture
## Spec 176: the marks a monster's blow leaves (the bat's arcs, the hound's jaw streaks, the
## slime's wave) are timed on a clock of the blow's own, so they play out and go through a stun
## that stops the monster's clock. Headless Godot draws nothing a test can read as pixels, so
## these read what a script records it drew.

## Seconds of wind-up each attack here is played with, and after the blow before a stun.
const WINDUP: float = 0.5
const STUN_AFTER: float = 0.05
## Seconds a stun is watched for: longer than the longest mark's life (the Bone Lord's spikes).
const WATCHED: float = 2.5
## Seconds within which every mark is over.
const LONGEST_LIFE: float = 1.5
const CLOSE: float = 0.0001
## The frame the fingerprints are played in. No count of them is a round time, as a count of
## sixtieths is: there a mark's place sits on the edge between two pixels, and the last bit of
## a sum of frames, which is not that of a difference of two clocks, would pick the pixel.
const PRINT_FRAME: float = 0.0163
## The monsters whose script draws a mark from its blow.
const MARKED: Array[StringName] = [
	&"bone_lord",
	&"cave_bat",
	&"clay_colossus",
	&"clay_hound",
	&"crystal_beetle",
	&"deep_horror",
	&"deep_maw",
	&"fire_imp",
	&"goblin",
	&"mud_golem",
	&"ogre",
	&"skeleton",
	&"slime",
	&"slime_king",
	&"spider",
	&"wraith",
]
## Each monster's fingerprint (the hash of every pixel its script records through
## [method _attack_fingerprint]), as on `dev`.
const ON_DEV: Dictionary[StringName, int] = {
	&"bone_lord": 1932595663,
	&"cave_bat": 3834785456,
	&"clay_colossus": 3264969063,
	&"clay_hound": 3128569095,
	&"crystal_beetle": 603299845,
	&"deep_horror": 1313809068,
	&"deep_maw": 1412734230,
	&"fire_imp": 956394915,
	&"ghoul": 2876634956,
	&"goblin": 1335680136,
	&"mud_golem": 4282529861,
	&"ogre": 4245299876,
	&"skeleton": 772511436,
	&"slime": 1250509170,
	&"slime_king": 2569198776,
	&"spider": 2108622592,
	&"wraith": 1483686195,
}


func before_each() -> void:
	super()
	CharacterSprite._created = 0


# --- Helpers -------------------------------------------------------------------


## [param id]'s sprite, made as the first of the process (so two are on the same clock), on the
## frame its blow lands.
func _at_its_blow(id: StringName) -> CharacterSprite:
	CharacterSprite._created = 0
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	sprite.advance(MONSTER_FRAME)
	sprite.play_attack(WINDUP, false)
	for i: int in 120:
		sprite.advance(MONSTER_FRAME)
		if _blow_landed(sprite):
			return sprite
	fail_test("%s: its blow never landed" % id)
	return sprite


## True from the frame [param sprite]'s script is told its blow has landed, through its tail.
func _blow_landed(sprite: CharacterSprite) -> bool:
	return sprite.monster._attack == MonsterLife.Attack.AFTER


## Everything [param sprite]'s script draws now, place by place.
func _all_drawn(sprite: CharacterSprite) -> Dictionary[Vector2, Color]:
	var drawn: Dictionary[Vector2, Color] = _drawn_now(sprite.monster.moves, sprite.monster.body)
	sprite.monster.moves.recording = false
	return drawn


## True when every pixel of [param mark] is in [param drawn], in its colour.
func _holds(drawn: Dictionary[Vector2, Color], mark: Dictionary[Vector2, Color]) -> bool:
	for at: Vector2 in mark:
		if not drawn.has(at) or drawn[at] != mark[at]:
			return false
	return true


## What [param sprite]'s script draws now only because of its blow: the pixels that are not
## there, or are another colour, when no blow has landed.
func _mark(sprite: CharacterSprite) -> Dictionary[Vector2, Color]:
	var body: MonsterBody = sprite.monster.body
	var moves: MonsterMoves = sprite.monster.moves
	var with: Dictionary[Vector2, Color] = _drawn_now(moves, body)
	var struck: float = body.struck
	body.struck = INF
	var without: Dictionary[Vector2, Color] = _drawn_now(moves, body)
	body.struck = struck
	moves.recording = false
	var found: Dictionary[Vector2, Color] = {}
	for at: Vector2 in with:
		if not without.has(at) or without[at] != with[at]:
			found[at] = with[at]
	return found


## The hash of every pixel [param id]'s script records, frame by frame, through an attack and
## 1.5 s after it.
func _attack_fingerprint(id: StringName) -> int:
	CharacterSprite._created = 0
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	var moves: MonsterMoves = sprite.monster.moves
	sprite.advance(PRINT_FRAME)
	sprite.play_attack(WINDUP, false)
	var found: int = 0
	moves.recording = true
	for i: int in roundi((WINDUP + 1.5) / PRINT_FRAME) + 6:
		sprite.advance(PRINT_FRAME)
		moves.drawn.clear()
		moves.drawn_at.clear()
		moves.draw(sprite.monster.body, null)
		found = hash([found, moves.drawn_at, moves.drawn])
	moves.recording = false
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_a_blow_has_its_own_clock() -> void:
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	var body: MonsterBody = slime.monster.body
	assert_eq(body.struck, INF, "before its first blow, struck is INF")
	advance_for(slime, 0.2)
	assert_eq(body.struck, INF, "and stays so while it idles")
	slime.play_attack(WINDUP, false)
	var landed: bool = false
	for i: int in 60:
		slime.advance(MONSTER_FRAME)
		if _blow_landed(slime):
			landed = true
			break
		assert_eq(body.struck, INF, "and through its wind-up")
	assert_true(landed, "(its blow lands)")
	assert_eq(body.struck, 0.0, "0 on the frame its blow lands")
	slime.advance(MONSTER_FRAME)
	assert_almost_eq(body.struck, MONSTER_FRAME, CLOSE, "a frame on, a frame's seconds")
	advance_for(slime, STUN_AFTER)
	slime.cancel_attack()
	slime.held = true
	var clock: float = body.t
	var since: float = body.struck
	advance_for(slime, 0.5)
	assert_eq(body.t, clock, "stunned, its own clock stands still")
	assert_almost_eq(body.struck, since + 0.5, CLOSE, "and struck runs on")
	slime.monster.pace = 3.0
	slime.advance(MONSTER_FRAME)
	assert_almost_eq(
		body.struck, since + 0.5 + 3.0 * MONSTER_FRAME, CLOSE, "in the game's seconds, at its speed"
	)
	slime.monster.pace = 1.0
	slime.held = false
	slime.advance(MONSTER_FRAME)
	slime.play_attack(0.1, false)
	advance_for(slime, 0.05)
	assert_gt(body.struck, 0.5, "it runs on through the next wind-up")
	for i: int in 30:
		slime.advance(MONSTER_FRAME)
		if _blow_landed(slime):
			break
	assert_true(_blow_landed(slime), "(its next blow lands)")
	assert_eq(body.struck, 0.0, "and struck is 0 again")


# --- R2 ------------------------------------------------------------------------


func test_r2_marks_finish_through_a_stun() -> void:
	for id: StringName in MARKED:
		var sprite: CharacterSprite = _at_its_blow(id)
		var free: CharacterSprite = _at_its_blow(id)
		advance_for(sprite, STUN_AFTER)
		advance_for(free, STUN_AFTER)
		sprite.cancel_attack()
		sprite.held = true
		var clock: float = sprite.monster.body.t
		var pictures: Dictionary[int, bool] = {}
		var unlike: int = 0
		var last: int = -1
		var frames: int = roundi(WATCHED / MONSTER_FRAME)
		for i: int in frames:
			sprite.advance(MONSTER_FRAME)
			free.advance(MONSTER_FRAME)
			var mark: Dictionary[Vector2, Color] = _mark(sprite)
			if i == 0:
				assert_gt(mark.size(), 0, "%s: its mark is drawn on the stun's next frame" % id)
			if mark.is_empty():
				continue
			last = i
			pictures[hash([mark.keys(), mark.values()])] = true
			if not _blow_only(id):
				continue
			# A free one's own pieces can cross its mark, so each mark is looked for whole in
			# everything the other draws.
			var same: bool = _holds(_all_drawn(free), mark)
			same = same and _holds(_all_drawn(sprite), _mark(free))
			unlike += 0 if same else 1
		assert_eq(sprite.monster.body.t, clock, "(%s: its own clock stood still)" % id)
		assert_gt(pictures.size(), 1, "%s: its mark changes through the stun" % id)
		assert_eq(unlike, 0, "%s: frame by frame as one not stunned draws it, where it struck" % id)
		assert_gt(last, 2, "%s: for its life" % id)
		var over: float = (last + 1) * MONSTER_FRAME + STUN_AFTER
		assert_lt(over, LONGEST_LIFE, "%s: and is gone after it (%.2f s)" % [id, over])
		assert_eq(_mark(sprite).size(), 0, "%s: nothing of it for the rest of the stun" % id)


## True for a monster whose mark is drawn from its blow alone: not also from its own clock (a
## flicker) or its pose, which a stunned one and a free one do not share.
func _blow_only(id: StringName) -> bool:
	return not [&"fire_imp", &"wraith"].has(id)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_death_is_as_before() -> void:
	var bat: CharacterSprite = CharacterSprite.for_monster(&"cave_bat")
	add_child_autofree(bat)
	var moves: MonsterMoves = bat.monster.moves
	bat.play_attack(0.1, false)
	for i: int in 120:
		await wait_process_frames(1)
		if _blow_landed(bat):
			break
	assert_true(_blow_landed(bat), "(its blow lands)")
	moves.recording = true
	moves.drawn.clear()
	moves.drawn_at.clear()
	await wait_process_frames(2)
	assert_gt(moves.drawn.size(), 0, "(alive, its script draws on the canvas)")
	bat.play_death()
	await wait_process_frames(2)
	moves.drawn.clear()
	moves.drawn_at.clear()
	await wait_process_frames(4)
	assert_eq(moves.drawn.size(), 0, "killed just after its blow, its marks end with it")
	await wait_seconds(CharacterSprite.DEATH_TIME + 0.1)
	assert_false(bat.visible, "(it is gone)")
	moves.drawn.clear()
	moves.drawn_at.clear()
	await wait_process_frames(4)
	assert_eq(moves.drawn.size(), 0, "one no longer seen draws none")
	moves.recording = false


# --- R4 ------------------------------------------------------------------------


func test_r4_unstunned_marks_are_as_before() -> void:
	var found: Dictionary[StringName, int] = {}
	for id: StringName in Content.monster_ids():
		found[id] = _attack_fingerprint(id)
	for id: StringName in MARKED:
		assert_true(found.has(id), "%s is a monster" % id)
	assert_eq(found.size(), ON_DEV.size(), "a fingerprint for every monster")
	var written: Array[String] = []
	for id: StringName in found:
		var expected: int = ON_DEV.get(id, 0)
		assert_eq(found[id], expected, "%s draws through an attack as on dev" % id)
		written.append('\t&"%s": %d,' % [id, found[id]])
	if found != ON_DEV:
		gut.p("Fingerprints now:\n" + "\n".join(written))
