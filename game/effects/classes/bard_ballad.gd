class_name BardBallad
extends BardLook
## Ballad ("song"). From the use until the last landing the Bard holds for it, an arc of sound
## leaves the Bard's instrument every [constant APART] and travels to the target's middle in
## [constant FLIGHT]: a short arc spanning the way to the target, growing as it travels, hot as it
## leaves and blinking out as it arrives; a mote rises off the Bard with each. At each landing that
## reaches the target a halo stands on it for [constant DrawerEffects.HALO_LIFE] and the note passes
## through it: a deep arc opens out of its far side for [constant BEAT_LIFE].
##
## Its haste raises a note over each ally and sends a chevron forward at its feet: one picture on
## each, however many of the song's hastes reach it. With Marching Beat held it is three chevrons,
## and with Held Note it plays [constant HELD_TIMES] times.
##
## Third Verse and Encore keep the arcs leaving until their last landing, a halo at each; with
## Third Verse held a note rides out among the arcs every [constant VERSE_APART]. Rousing Chorus
## raises pipes at each ally's shoulders. Arcs stop leaving when the target falls or the fight
## ends; an arc in the air, a halo and the notes play out.


## What one Ballad shows as it goes.
class Song:
	extends Pulse.Host
	## The target's middle, followed while it stands.
	var aim: Vector2 = Vector2.ZERO
	## Seconds from the use to the last landing held: arcs leave until then.
	var last: float = 0.0
	## The act's age arcs stopped leaving at (the target fell or the fight ended), or INF.
	var stopped: float = INF
	## How many arcs have left.
	var launched: int = 0
	## Whether Third Verse is held, and game seconds of its notes owed.
	var verse: bool = false
	var encore_from: float = INF
	var shed: float = 0.0
	## The picture of its haste on each ally ([method BardLook._chord]), and how often it plays.
	var haste: StringName = ID
	var haste_times: int = 1
	## The halos standing: where and from what age, the first [member halos].
	var halo_at := PackedVector2Array()
	var halo_since := PackedFloat32Array()
	var halos: int = 0


const ID: StringName = &"ballad"
## Seconds between arcs, and each one's flight.
const APART: float = 0.13
const FLIGHT: float = 0.4
## An arc: its radius as it leaves and as it arrives, its half-span in degrees, its height each
## side at most, the share of its flight it is hot for and the share after which it blinks out.
const ARC_FROM: float = 3.0
const ARC_TO: float = 14.0
const ARC_HALF: float = 46.0
const ARC_TALL: float = 11.0
const ARC_HOT: float = 0.3
const ARC_BLINK: float = 0.75
## The arc out of the target at a landing: its seconds, its radius from and to, its depth.
const BEAT_LIFE: float = 0.26
const BEAT_FROM: float = 7.0
const BEAT_TO: float = 22.0
const BEAT_DEEP: int = 4
## Third Verse's notes: seconds apart and pixels a second toward the target.
const VERSE_APART: float = 0.26
const VERSE_SPEED: float = 78.0
## How often the haste's picture plays with Held Note held.
const HELD_TIMES: int = 2


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var song := Song.new()
	song.aim = drawer.middle_of(event.target_id)
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later() and effect.does == AbilityEffect.Does.DAMAGE:
			song.last = maxf(song.last, BardLook.last_after(effect))
	song.verse = DrawerEffects.added_by(ability, &"third_verse") != null
	var encore: AbilityEffect = DrawerEffects.added_by(ability, &"encore")
	if encore != null:
		song.encore_from = encore.delay - FLIGHT
	if DrawerEffects.added_by(ability, &"marching_beat") != null:
		song.haste = &"marching_beat"
	if DrawerEffects.added_by(ability, &"held_note") != null:
		song.haste_times = HELD_TIMES
	song.halo_at.resize(BardLook.MOST)
	song.halo_since.resize(BardLook.MOST)
	var life: float = song.last + FLIGHT + DrawerEffects.HALO_LIFE + 0.2
	life = maxf(life, Pulse.LIFE * song.haste_times)
	var act: ClassDrawer.Act = drawer.begin(&"song", event, life)
	drawer.keep(act, song)


## A halo on the target at each landing that reached it.
func landed(event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"song", event.source_id)
	var song: Song = drawer.shape_of(act) as Song if act != null else null
	if song == null:
		return
	for i: int in drawer.reached_count():
		if drawer.reached(i) == act.target and song.halos < BardLook.MOST:
			song.halo_at[song.halos] = drawer.reached_at(i, true)
			song.halo_since[song.halos] = act.age
			song.halos += 1
			return


## The haste and Rousing Chorus: on each ally reached, with a note over it. Each of the song's
## hastes comes with an event of its own, but their one picture is of all that its Bard holds.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"song", event.source_id)
	var song: Song = drawer.shape_of(act) as Song if act != null else null
	if song != null and event.status == AbilityEffect.Status.HASTED:
		Pulse.add(drawer, event, &"song", song.haste, _chord, song.haste_times)
	elif event.status == AbilityEffect.Status.MIGHTY:
		Pulse.add(drawer, event, &"song", &"rousing_chorus", _chord)
	if event.target_id < Expedition.FIRST_MONSTER_ID:
		note_over(event.target_id, event.tick)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var song: Song = drawer.shape_of(act) as Song
	if song == null:
		return
	if drawer.standing(act.target):
		song.aim = drawer.middle_of(act.target)
	elif song.stopped == INF:
		song.stopped = act.age
	var until: float = minf(song.last, song.stopped)
	var rng: RandomNumberGenerator = drawer.rng()
	var from: Vector2 = BardDrawer.instrument(act.from, act.facing)
	while song.launched * APART <= minf(act.age, until):
		song.launched += 1
		var mote := Vector2(act.from.x + rng.randf_range(-7.0, 7.0), act.from.y - 22.0)
		var velocity := Vector2(rng.randf_range(-12.0, 12.0), -rng.randf_range(30.0, 54.0))
		drawer.spark(mote, velocity, tone().hot if rng.randf() < 0.5 else tone().colour, 0.6, -10.0)
	if not song.verse or act.age > until:
		return
	song.shed += delta
	while song.shed >= VERSE_APART:
		song.shed -= VERSE_APART
		var way: Vector2 = (song.aim - from).normalized() * VERSE_SPEED + Vector2(0.0, -8.0)
		drawer.notes().throw(from, way, FLIGHT * 1.5, rng.randf() * 6.0, tone())


## The arcs stop leaving; those in the air and the halos play out.
func ending(act: ClassDrawer.Act) -> void:
	var song: Song = drawer.shape_of(act) as Song
	if song == null:
		return
	song.stopped = minf(song.stopped, act.age)
	var done: float = (song.launched - 1) * APART + FLIGHT
	for i: int in song.halos:
		done = maxf(done, song.halo_since[i] + DrawerEffects.HALO_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"upbeat":
		_upbeat(act)
		return
	var song: Song = drawer.shape_of(act) as Song
	if song == null:
		return
	var from: Vector2 = BardDrawer.instrument(act.from, act.facing)
	var first: int = maxi(0, floori((act.age - FLIGHT) / APART))
	for k: int in range(first, song.launched):
		var since: float = act.age - k * APART
		if since < 0.0 or since >= FLIGHT:
			continue
		var share: float = since / FLIGHT
		var at: Vector2 = from.lerp(song.aim, share)
		var encore: bool = k * APART >= song.encore_from
		var swing: float = sin(PI * share) * (-1.0 if k % 2 else 1.0)
		at.y += swing * (7.0 if encore else 3.0)
		var radius: float = roundf(lerpf(ARC_FROM, ARC_TO, share))
		var colour: Color = tone().hot if share < ARC_HOT else tone().colour
		var behind: Vector2 = at - Vector2(radius * act.facing, 0.0)
		var blink: bool = share > ARC_BLINK
		var deep: int = 1 if share < ARC_HOT else 2
		arc(behind, radius, deep, ARC_HALF, act.facing, colour, tone().hot, ARC_TALL, blink, k)
		if encore:
			arc(behind, radius - 4.0, 1, ARC_HALF, act.facing, tone().dim, tone().colour, ARC_TALL)
		if song.verse and k % 3 == 2:
			BardNotes.glyph(
				drawer, roundi(at.x - 5 * act.facing), roundi(at.y + 1), tone().hot, Color.WHITE
			)
	for i: int in song.halos:
		var beat: float = act.age - song.halo_since[i]
		halo(song.halo_at[i], beat)
		if beat < BEAT_LIFE:
			_draw_beat(song.halo_at[i], act.facing, beat / BEAT_LIFE)


## The note passing through a target at [param at], [param share] of its life: an arc opening out
## of its far side, white at its edge as it leaves, thinning.
func _draw_beat(at: Vector2, facing: float, share: float) -> void:
	var radius: float = roundf(lerpf(BEAT_FROM, BEAT_TO, DrawerMath.ease_out(share)))
	var deep: int = maxi(roundi(BEAT_DEEP * (1.0 - share)), 1)
	var edge: Color = Color.WHITE if share < 0.3 else tone().hot
	arc(at, radius, deep, 52.0, facing, tone().colour, edge, 17.0, share > 0.75)


## Seconds from the use at which arc [param k] arrives, for tests.
static func arrives(k: int) -> float:
	return k * APART + FLIGHT
