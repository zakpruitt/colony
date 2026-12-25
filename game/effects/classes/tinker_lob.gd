class_name TinkerLob
extends TinkerLook
## Gadget Lob. Over the last [constant FLIGHT] of the wind-up a small gadget, a dark square with a
## blinking hot pixel, leaves the Tinker's hand and arcs to its target ("lob"), landing at its
## feet as the ability lands, a short dashed line running from the drone toward the target with
## it. Where it lands the burst is square ("burst", a [TinkerBurst]): a square outline opening
## across the radius the Tinker holds, hard corners last, a white square at its heart, ones and
## zeros drifting up and going out, and sparks.
##
## Cluster pops a small square on the floor round the landing at each of its three landings,
## left, right, then in the middle. Big Bang's wider radius is the radius held. Second Lob throws
## a second gadget timed to land with its landing, where it bursts the same. Live Wire stands
## short jagged sparks on the floor across its radius for as long as its patch lasts ("wire"),
## bright at each landing. Shock Coil wraps the stunned fighters in zigzag coils.
##
## The wire waits on the fight; a gadget in the air and a burst play out.


## The gadgets of one use: each its ages of setting off and of landing, the fighter it flies to
## and where it comes down there (followed while it flies), and where the hand and the drone were.
class Flights:
	extends TinkerLook.Kept
	var off := PackedFloat32Array()
	var lands := PackedFloat32Array()
	var to := PackedInt32Array()
	var spot := PackedVector2Array()
	var hand: Vector2 = Vector2.ZERO
	var drone: Vector2 = Vector2.ZERO

	## Where gadget [param i] is at the act's age [param age]: on its arc, highest mid-way.
	func place(i: int, age: float) -> Vector2:
		var share: float = clampf((age - off[i]) / maxf(lands[i] - off[i], 0.001), 0.0, 1.0)
		var lift: float = HIGH * 4.0 * share * (1.0 - share) * (1.35 if i > 0 else 1.0)
		return hand.lerp(spot[i], share) - Vector2(0.0, lift)

	## The age the gadget in the air at [param age] lands at, or -INF for none in the air.
	func in_air(age: float) -> float:
		var landing: float = -INF
		for i: int in off.size():
			if age >= off[i] and age < lands[i]:
				landing = maxf(landing, lands[i])
		return landing


## The wire's sparks: each its place across the floor, and the act's age at the last landing.
class Wire:
	extends TinkerLook.Kept
	var across := PackedFloat32Array()
	var flared: float = -INF


const ID: StringName = &"gadget_lob"
## Seconds a gadget is in the air, at most (all a shorter wind-up), and pixels its arc rises.
const FLIGHT: float = 0.25
const HIGH: float = 18.0
## Seconds an act of gadgets waits past a landing for the ability's landing to be heard, which
## ends it: a frame or two late it still finds it.
const HOLD: float = 0.15
## Pixels above its target's feet a gadget comes down.
const LOW: float = 4.0
## The dashed line from the drone: its length behind its head as a share of the way, and each
## dash's and gap's pixels.
const DASHED: float = 0.35
const DASH: float = 2.0
const GAP: float = 2.0
## Ones and zeros of a burst.
const BITS: int = 14
## Cluster: a pop's size (pixels from middle to side), and where each of the three stands, as a
## share of the radius from the landing.
const POP_HALF: float = 3.0
const POP_AT: Array[float] = [-0.6, 0.6, 0.0]
const POP_SPARKS: int = 3
## Live Wire: its sparks, how often they jag anew (times a second), their least and most height,
## and a landing's seconds bright.
const WIRE_SPARKS: int = 7
const WIRE_JAG: float = 12.0
const WIRE_TALL: Vector2i = Vector2i(2, 5)
const FLARE: float = 0.25
## Tiles: the least reach a look on the floor is drawn across.
const NEAR_TILE: float = 0.5


func started(event: SimEvent, _ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"lob", event, INF)
	var flights := Flights.new()
	flights.hand = TinkerDrawer.on_figure(act.from, TinkerDrawer.HAND, act.facing)
	flights.drone = TinkerDrawer.on_figure(act.from, TinkerDrawer.DRONE, act.facing)
	var windup: float = float(event.amount) / Simulation.TICKS_PER_SECOND
	_throw(act, flights, act.target, maxf(windup - FLIGHT, 0.0), windup)
	drawer.keep(act, flights)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var target: CharacterSprite = drawer.world().character(event.target_id)
	if target == null:
		return
	var act: ClassDrawer.Act = drawer.find_of(&"lob", event.source_id, ID)
	var flights: Flights = drawer.shape_of(act) as Flights if act != null else null
	if flights != null:
		for i: int in flights.lands.size():
			flights.lands[i] = minf(flights.lands[i], act.age)  # down as the ability lands
		act.life = act.age
	var half: float = maxf(ability.effects[0].radius, NEAR_TILE) * World.TILE
	var centre: Vector2 = drawer.middle_of(event.target_id)
	open_square(burst_at(event, centre), centre, half, BITS)
	var second: AbilityEffect = DrawerEffects.added_by(ability, &"second_lob")
	if second != null:
		if flights == null:
			act = drawer.begin(&"lob", event, 0.0)
			flights = Flights.new()
			flights.hand = TinkerDrawer.on_figure(act.from, TinkerDrawer.HAND, act.facing)
			flights.drone = TinkerDrawer.on_figure(act.from, TinkerDrawer.DRONE, act.facing)
			drawer.keep(act, flights)
		var lands: float = act.age + second.delay
		_throw(act, flights, event.target_id, lands - FLIGHT, lands)
	var wire: AbilityEffect = DrawerEffects.added_by(ability, &"live_wire")
	if wire != null:
		var floor_act: ClassDrawer.Act = drawer.begin(&"wire", event, INF)
		floor_act.at = Vector2(target.position.x, drawer.floor_row())
		floor_act.reach = maxf(wire.radius, NEAR_TILE) * World.TILE
		floor_act.end_tick = DrawerEffects.last_landing(wire, event.tick) + PAST_LAST
		var sparks := Wire.new()
		for i: int in WIRE_SPARKS:
			var share: float = (i + 0.5) / WIRE_SPARKS * 2.0 - 1.0
			sparks.across.append(roundf(share * floor_act.reach))
		drawer.keep(floor_act, sparks)


func status(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.STUNNED or not drawer.standing(event.target_id):
		return
	var act := drawer.find_of(&"burst", event.source_id, ID)
	if act != null:
		var burst := drawer.shape_of(act) as TinkerBurst
		burst.shocked.append(drawer.middle_of(event.target_id))
		burst.arcs_at = act.age


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"cluster":
			var reach: float = maxf(event.radius, NEAR_TILE) * World.TILE
			var x: float = event.x * World.TILE
			var act: ClassDrawer.Act = burst_at(event, Vector2(x, drawer.floor_row()))
			var burst: TinkerBurst = drawer.shape_of(act) as TinkerBurst
			if burst == null:
				return
			var pops: int = burst.kind.count(TinkerBurst.Kind.POP)
			var spot := Vector2(
				roundf(x + POP_AT[pops % POP_AT.size()] * reach),
				drawer.floor_row() - 1.0 - POP_HALF
			)
			burst.square(
				spot + Vector2.UP * POP_HALF,
				act.age + 0.045,
				POP_HALF * 0.5,
				TinkerBurst.Kind.HEART
			)
			burst.square(spot, act.age, POP_HALF, TinkerBurst.Kind.POP)
			drawer.shower(spot, POP_SPARKS, 0.0, tone())
			act.life = maxf(act.life, burst.ends())
		&"second_lob":
			var lob: ClassDrawer.Act = drawer.find_of(&"lob", event.source_id, ID)
			var flights: Flights = drawer.shape_of(lob) as Flights if lob != null else null
			if flights != null:
				for i: int in flights.lands.size():
					flights.lands[i] = minf(flights.lands[i], lob.age)
			var centre := Vector2(event.x * World.TILE, drawer.floor_row() - LOW * 2.0)
			if flights != null and drawer.knows(flights.to[flights.to.size() - 1]):
				centre.y = drawer.middle_of(flights.to[flights.to.size() - 1]).y
			var half: float = maxf(event.radius, NEAR_TILE) * World.TILE
			open_square(burst_at(event, centre), centre, half, BITS)
		&"live_wire":
			var act: ClassDrawer.Act = drawer.find_of(&"wire", event.source_id, ID)
			var sparks: Wire = drawer.shape_of(act) as Wire if act != null else null
			if sparks != null:
				sparks.flared = act.age
				flare_for(act, sparks, event, FLARE)
				seen_last(act, event)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look != &"lob":
		return
	var flights: Flights = drawer.shape_of(act) as Flights
	if flights == null:
		return
	for i: int in flights.to.size():
		if act.age < flights.lands[i] and drawer.standing(flights.to[i]):
			var target: CharacterSprite = drawer.world().character(flights.to[i])
			flights.spot[i] = target.position - Vector2(0.0, LOW)


## A gadget in the air plays out; one not yet thrown, and the wire, end with the fight (a wire's
## last flare apart).
func ending(act: ClassDrawer.Act) -> void:
	var flights: Flights = drawer.shape_of(act) as Flights
	if act.look != &"lob" or flights == null:
		super(act)
	else:
		var landing: float = flights.in_air(act.age)
		act.end_tick = -1
		act.life = landing if landing > act.age else act.age
	if act.look == &"lob" and act.life > act.age:
		drawer.used_by(act.source)  # a gadget in the air is no wind-up the fight's end takes


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"lob":
			_draw_lob(act)
		&"wire":
			_draw_wire(act)
		_:
			super(act)


## Gadget [param flights]' next, to fighter [param to], set off at the act's age [param off] and
## landing at [param lands]; the act lasts to its landing.
func _throw(act: ClassDrawer.Act, flights: Flights, to: int, off: float, lands: float) -> void:
	var target: CharacterSprite = drawer.world().character(to)
	flights.off.append(off)
	flights.lands.append(lands)
	flights.to.append(to)
	flights.spot.append(target.position - Vector2(0.0, LOW) if target != null else act.at)
	act.life = lands + HOLD if act.life == INF else maxf(act.life, lands + HOLD)


func _draw_lob(act: ClassDrawer.Act) -> void:
	var flights: Flights = drawer.shape_of(act) as Flights
	if flights == null:
		return
	for i: int in flights.off.size():
		if act.age < flights.off[i] and flights.off[i] - act.age < 0.35:
			var half := 2 + roundi(12.0 * (flights.off[i] - act.age))
			TinkerPaint.outline(drawer, TinkerPaint.square(flights.hand, half), tone().colour, 2)
			drawer.px(flights.hand, tone().hot)
		if act.age < flights.off[i] or act.age >= flights.lands[i]:
			continue
		var share: float = (act.age - flights.off[i]) / (flights.lands[i] - flights.off[i])
		_draw_dashes(flights.drone, flights.spot[i], share)
		var at: Vector2 = flights.place(i, act.age)
		for j: int in 3:
			var tail := flights.place(i, act.age - (j + 1) * 0.02)
			drawer.px(tail, tone().dim if j > 0 else tone().colour)
		var x: int = roundi(at.x)
		var y: int = roundi(at.y)
		drawer.px_rect(Rect2i(x - 1, y - 1, 3, 3), tone().dim)
		for side: float in [-1.0, 1.0]:
			var fin := Vector2.RIGHT.rotated(share * TAU) * side
			drawer.px(at + fin * 3, tone().hot)
			drawer.px(at + fin.orthogonal() * 2, tone().colour)
		if int(act.age * 30.0) % 2 == 0:
			drawer.px_rect(Rect2i(x, y, 1, 1), tone().hot)


## The dashed line from the drone toward [param to], its head [param share] of the way there.
func _draw_dashes(from: Vector2, to: Vector2, share: float) -> void:
	var way: float = maxf(from.distance_to(to), 1.0)
	var head: float = share * way
	var tail: float = maxf(head - DASHED * way, 0.0)
	var along: float = tail - fmod(tail, DASH + GAP)
	while along < head:
		var a: float = maxf(along, tail) / way
		var b: float = minf(along + DASH, head) / way
		TinkerPaint.part(drawer, from, to, a, b, tone().colour)
		along += DASH + GAP


## The wire's sparks standing on the floor, jagging anew [constant WIRE_JAG] times a second,
## some out at each; white, then hot and taller, at a landing.
func _draw_wire(act: ClassDrawer.Act) -> void:
	var sparks: Wire = drawer.shape_of(act) as Wire
	if sparks == null:
		return
	var flare: float = act.age - sparks.flared
	var bright: bool = flare < FLARE
	var frame: int = int(act.age * WIRE_JAG)
	var foot_y: float = act.at.y - 1.0
	if bright:
		var side := Vector2.RIGHT * act.reach
		var centre := act.at + Vector2.UP * 4.0
		TinkerPaint.arc(drawer, centre - side, centre + side, 12, frame, 6, tone().colour)
	for i: int in sparks.across.size():
		var key: int = act.salt + i * 977 + frame * 131
		if not bright and TinkerPaint.noise(key, 0) < 0.3:
			continue
		var tall: int = (
			WIRE_TALL.x + roundi(TinkerPaint.noise(key, 9) * (WIRE_TALL.y - WIRE_TALL.x))
		)
		var colour: Color = tone().colour if i % 2 == 0 else tone().dim
		if bright:
			tall += 3
			colour = Color.WHITE if flare < FLARE * 0.3 else tone().hot
		TinkerPaint.spark_up(
			drawer, Vector2(act.at.x + sparks.across[i], foot_y), tall, key, colour
		)
