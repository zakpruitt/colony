# The world on screen

Read this before changing `game/world/`, `game/effects/`, a listener or a class's drawer.

- **`World.effects_layer` holds only passing effects.** Specs 010 and 024 check it has no children after a
  few quiet seconds, so a node that stays (marks, overlays) goes beside it in the `World`, at
  `World.EFFECTS_Z` with `z_as_relative = false`, not inside it.
  The one exception is a found quest (`FxQuest`, the pool's `quest_reveal` budget): its light, its mark and its
  dressing stay on the layer for as long as the quest waits or is worked. A test that wants the layer empty
  counts them out, or has no found quest on its stage.

- **A done quest's record may be gone before its `QUEST_DONE` is heard.** A scan due in the same `sync` runs
  before the events are told: `QuestProps` keeps the prop (`_dropped`), but `QuestReveal` has let go of its light
  and dressing. Work from the prop, as `QuestReveal.paid` does, and test with a scan forced each frame
  (`test_316`'s R3).

- **Something to come later in a moment can be a node of the pool** that shows nothing and counts down
  (`QuestPayout.Wave`): it needs no per-frame call of its own, and a catch-up drops it by its budget.

- **Something that keeps a node of the pool asks `is_instance_valid` before `World.fx.has`** (a guardian's
  look: `GuardianLook._holds`). The pool frees what has finished, and Godot refuses a freed object for a
  typed parameter before the function's body runs: a script error, and the caller stops there. It shows
  only when the next moment of the kind skips what would have set the node again, as a stall does.

- **A sprite drawn twice its size on the effects layer glows to a white slab.** Take it off the glow once it is
  added (`visibility_layer &= ~WorldGlow.LAYER`, as `ResourceEffects._haul` does).

- **A room on screen is not its rectangle** (spec 100). On a winding stage each room is drawn cut to a
  `RoomShape`: only the lowest 4 rows of `LabyrinthChamber.rect` are sure to be open, and tiles above the
  rectangle may be. Whatever hangs from a ceiling or stands against a wall above those rows asks
  `LabyrinthView.shapes(depth).shape_of(room).ceiling_row(column)` or `LabyrinthView.is_open(tile)`;
  `open_rects_near` answers a room with a rectangle that holds earth. A test that wants a room's open
  tiles takes them from the shape too (`test_090`'s `_open_tiles`).
- **A view that reacts to events starts nothing for a stale one.** Ask `World.may_animate(event)` (and
  nothing else) before starting a move, an effect, a sound or a flash, and clear what is running when
  `World.catching_up()`; otherwise a stall or a fast-forward leaves things playing for events long past
  (specs 057, 076). A passing effect goes in `World.fx`, the one `FxPool`, under its budget. A
  listener connects its own `_on_sim_event` in its own setup to `World.listeners`, naming the kinds
  it hears (`world.listeners.hear(_on_sim_event, [SimEvent.Kind.HIT, ...])`; none, every kind), and
  is called for those and no other, in the order it connected (spec 198). One that keeps something
  from every event (the event before, a tick's credit, a book's landings) hears every kind. The
  `harness` step fails a `sim_event.connect` under `game/` outside `world.gd`; tests and tools may
  still connect to `World.sim_event` and emit it, and its first listener tells `World.listeners`. A new
  listener there is seen by two tests outside most specs' paths: `test_198`'s R2 pins every
  listener's name in order (`ORDER`) and `test_076`'s R4 wants each named `_on_sim_event` (or
  `hear`, the looks'): a spec that adds one names both in its paths.

- **An event says what dealt a blow; ask it, and work nothing out from the events before it.** `HIT`,
  `HEALED` and `MISSED` name the ability (`ability_id`), the status that worked (`status`) and whether a later
  landing dealt it (`later`); an ordinary strike or heal names none (`SimEvent.is_ordinary`). The first
  landing of an effect with no delay (Crossed Fangs' first cut) is `later` too, though it falls in the tick
  of the use: whether the use itself dealt a blow, `ClassDrawers.dealt_at_once` says. A blow a test makes by
  hand names its ability, or the tally files it under `Strikes` and no drawer hears of it. How strong a
  status is its event says as well (`strength`): left out, the shield holds nothing and the buff adds nothing.

- **A class's abilities are drawn by a look each, added to its drawer** (`game/effects/classes/`,
  spec 188). Write a look per ability extending `AbilityLook` (through the class's base, such as
  `MageLook`, where it has one) and add each in the drawer's `_init` (`add_look(id, look)`).
  `ClassDrawer` keeps the looks, the `LandingBook` and the handing of every event, act and landing
  to its look; a class's drawer holds only what that class draws, the values its book and measures
  are made with, and an override (calling `super`) where it differs. No drawer keeps landings,
  reach or shots due itself: the `harness` step fails a `_settle`, `_reach`, `_find_shots` or
  `_drop_landings` anywhere under that folder, a look's private helper too (name such a helper for
  what it measures). Shared helpers live once: `DrawerEffects` (`last_landing`, `added_by`,
  `own_later`, `floor_wave`, `halo`), `DrawerMath` (`ease_out`, `play_out`, `blinked`), `DrawerCanvas`
  (`world`, `rng`, `floor_row`, `line`, `ring`, `dashes`), `DrawerFighters` (`height_of`, `middle_of`,
  `head_of`, `standing`), `ClassDrawer` (`find`, `keep`, `shape_of`, `reached`, `reached_at`, `_augment_of`,
  `_shapes`, `_let_go`), `TickMarks` (who was marked this tick); `harness` fails a copy, a look's or a drawer's function of the same name
  too (the Cleric's wider search is `find_on`), and holds `ClassDrawer` to 17 public methods and a
  class's drawer to 12. A look's local named for a hook (`status`, `struck`) shadows it, which is
  an error: name it otherwise. A drawer a test puts in late (`ClassDrawers.put`) hears each event
  after `ClassDrawers` has handed it on, so its book opens no landing: the test makes
  `ClassDrawers` listen again, last (`test_188`'s R3).

- **A look's ending never waits for a status to take hold.** A guardian shakes off most stuns, and a landing that
  reached nobody is never handed to a look (`LandingBook`): one whose ability ends with a stun starts its ending from
  its `tick`, on the tick the landing was due, as `BardEarworm` does. `test_420` fails on a look that goes in one frame.

- **What a look draws up to a blow stays until the blow's landing takes it over.** A blow is told in the frame after its
  time is up, so a cut that comes down only while the act is younger than that is gone for the one frame before it hits.
  Go on drawing it until the landing has an act of its own (`drawer.find(&"fall", act.source)`, `ReaperLastStraw`).

- **Look at a move over five enemies shoulder to shoulder, on a guardian, at a ledge and in a party that walks left**,
  not only over three in a row. In a crowd whatever stands between them is lost behind them, a guardian that leans as
  far as a goblin lies down, and only the lowest 4 rows over the floor are sure to be open: what comes up over a fight
  stays under 64 pixels.

- **A look paints in its own `tone()`, never its drawer's.** `drawer.tone()` is the class's: the two are
  the same until an ability skin is worn, so nothing shows the slip. A table of colours made from a
  tone is `AbilityLook.spark_colours()`, dropped with the tone in `dress`; one a look fills once
  and keeps stays in the colourway of the first blow. `test_349`'s R2 plays every finished class's looks in a tone
  nobody has and fails on any other colour. One a look mixes from the tone (a line between its dim and its colour) is
  mixed again in `dress`, and stands in the class's table under `tests/support/classes/`, in `mixed_colours`.

- **A look borrows its hero's pose, companion or whole figure in every frame that needs it, and gives none back**
  (`SpriteLoans`): from its `tick`, of the sprite `World.character` has then (it may be null, or another one than in
  the last frame), `hold_pose(…)`, `companion.take()`, `loans.hide_figure()`, `loans.squeeze(…)` and
  `loans.move_figure(…)`; a monster's figure as well. A stunned monster plays no move (`play_move` does nothing), so
  one that topples, slips or is lifted is moved so. Most ways a move ends never reach a look, so whatever it had to
  undo would stay done. Hide a figure in no other way: with `visible` or `modulate` its marks go too, and the world
  writes both each frame. A test without a `World` asks before each `advance` of the sprite, as the world has it.
  When a move needs only some of a companion (the snake's head, but not its tail), let the companion lend that part
  the same way: a method that calls `loans.ask_companion()` and sets a flag, which its `give_back` clears
  (`CharmerCompanion.take_head`, `ReaperCompanion.come_apart`).
- **Which act has the hero's figure is `ClassDrawer.figures`'**, and no other borrows it. An act that wants it takes it
  as it begins, in the wind-up as at the use (`figures.take(act)`), and asks for it in every frame (`figures.of(act)`):
  the sprite, or null once a stun, a fall, another ability, another act of its own or the fight's end has taken it. What
  else the act shows goes on without it. A drawer with an `_started` of its own calls `super` for it.
- **A move that swings again later says in every frame until then that it has the figure**, though it changes nothing of
  it (`loans.squeeze(Vector2.ONE)`, `ReaperLook._keep`). Its hero's next strike winds up 14 ticks after the use, 7 with
  the strongest haste, takes the figure off with it and gives way only to a look that has something of it (`is_lent`).

- **A class's own strike** (`<class id>_strike.gd`, a `HeroStrike`; `docs/standards.md`), and any look that throws
  something its hero has about it:
  - Borrow in `_borrow` only. `_place` runs after the sprites have moved: what is asked for there shows a frame late,
    and in the next frame reads as a drawer that has the hero (`is_lent`), so that the strike gives way to itself.
  - Set back in `_began` whatever one strike leaves behind, but for what is still out: only when `late` is finite. A
    strike may go from its way home straight into the next wind-up, with no frame of `REST` or call of `_lost` between:
    what it holds is then as the last frame had it, not quite home. And its wind-up may never have been heard of.
  - One in four of a new game's strikes loses its target on the way out, and as many have their hero walk on, or the
    fight end, just as they have landed. So the way home from anywhere (`turned`, `there`), after a hero that walks, and
    into the next wind-up (`late`) is seen as often as the whole strike. Look at each of them.
  - Work out both ends of its way anew in each frame, from `on_figure`, `from` and `mark`: its hero steps, its target is
    knocked back or flies.
  - A figure is drawn a row up (`World.FEET_LIFT`). The floor's top row is `from.y`, a figure's last row `from.y - 1`:
    ice lies on the first, a puck on the second.
  - A companion's place is a point for some (the lamb's nose, `_companion_at`) and a pixel's corner for others (the
    puck, `_companion_pixel`): in the mirror the corner is on the pixel's other side, and what is thrown starts a pixel
    off. So look at it from both sides.
  - Something wide and pale (ice) is a white slab in the glow: give it a canvas off `WorldGlow.LAYER`.
  - What turns up again on its hero (a shell back on its arm) is lit as that is, or it is seen to blink as it is swapped.

- **A look's `tick` finds the fighters where the last frame drew them, its `draw` where this one does**: `World.sync`
  moves the drawers on first. Place in `draw` what sits on a fighter that walks or is thrown. In a test nothing is
  placed there until something is drawn (`DrawnAbilitiesFixture._snap`). And an act is as old as a whole frame in the
  one that begins it: a tick old, where a test plays a tick in one frame (`_tick_frames`).
- **What draws on a fighter asks in its `draw` whether that one stands** (`drawer.standing(id)`), though its `tick`
  has let go of the fallen: a figure can be taken out of the world between the two, as the showcase does.
- **A use the game skipped (a hitch, a window come back to) leaves its later landings without an act**: `find` gives
  `landed` none. Begin there what the use would have, as old as it would be by then (`ShellbackSlick._lay_out`), or
  show the blow alone; never an empty shape, whose zeros are places too (a wave ran from the enemies back through the
  party to the map's edge). `HeroCardsFixture` plays it, with the fight going either way
  (`_check_what_lands_unannounced`).
- **A wind-up often comes to nothing, and what it shows is then gone in one frame.** One Dazzle in seven of the
  Lamplighter's loses its target in the wind-up, and two in three of those begin again on that very tick. `ClassDrawer`
  ends what was begun and tells the look first (`AbilityLook.dropped`): what had left the hero by then goes out where it
  is, flies home (true keeps the act for that), or goes over to the next. The figure has been given back by then: a look
  that holds it in the wind-up takes it again there (`ReaperOutOfTheMist.dropped`), or its hero is whole for the few
  frames between the two. A won fight cuts what is in the air in the same way (`ending`). Look at both, a frame at a
  time.
- **What is only away for a while is not lent.** A hero strikes with the plain swing for as long as anything of it is
  lent, so what flies elsewhere for seconds, and is no part of the strike, is let out some other way
  (`LamplighterCompanion.let_moths_out`).
- **The events of the tick a fight is won in are told when there is no fight any more.** `started` and `used` may find
  `expedition.battle` null, and `chamber()` is null in a tunnel. Ask `simulation.party` for the heroes and
  `drawer.standing` for who is there, and draw nothing at a place that nobody was found at. `HeroCardsFixture` tells a
  wind-up and a use that way (`_check_it_lets_go`).
- **What is up as a fight is won neither goes in one frame nor stands there.** The landings yet to come are dropped, and
  `ending` is called on each act: let a cut close from where it is, and give whatever waits for a landing (a line drawn
  a moment ahead of its cut, a bird between two pecks) an end of its own, as its landing never comes. An act cut to its
  last tenth is as sudden as one that is gone. `HeroCardsFixture._check_a_win_in_its_middle` wins the fight on each
  landing and in the tick before it and looks at every act by itself: call it for a new hero's four.
- **Nobody is left to ask about in the frame a fight is won, and the hero stands up, turns round and walks off in it.**
  So what closes in the air keeps the place and the way it had (`ReaperLook.draw_smear`), and what goes over the heads
  of the enemies the height they last had: `box_of_enemies` is empty by then, and a line drawn over that shot up to the
  top of the world.
- **Keep what is so apart from what is drawn of it.** The mist's edge comes after the row of enemies, a few pixels a
  frame, so that it does not jump as the last one falls; whatever goes by where they stand (the place a cut is made
  from) reads the row, never the edge.
- **An act faces where it goes, and one that goes nowhere as its hero does** (`ClassDrawer.begin`): one aimed at its own
  hero, or begun for a landing within a few pixels of it, as the landing's place and the figure's are seldom the same.
- **What a look lays on a hero's figure has to be nearly white to keep its colour.** The figure's shader paints the
  class's moving material over every lit pixel whose darkest channel is under 0.86 of its brightest (`NEAR_WHITE`,
  `flash.gdshader`), so a light in the class's `hot` comes out as the horn or the ice under it: mix the `hot` six
  tenths of the way to white, as the light in the Shellback's spiral is.
- **Light that is cast ends at the room's walls.** A chamber may be only 12 tiles wide, and a ray, a pool or a lit
  floor laid at its own length runs on into the rock: `ClericDrawer.room_of(stage)` and `ray_end(where, from, way)` say
  where the room as drawn ends.
- **What is black on a monster needs a lit edge.** The figures are black themselves: a hole in one, or its shadow
  behind it, is not seen without a rim in the tone's `dim`.
- **Places on a figure are read from its sheet, once, and are there for any look.** `LamplighterWeapons.of(sheet)`: the
  lit pixels of what a hero holds, where a flame sits on it, its hand. `LamplighterBody.of(sheet)`: a monster's eyes,
  its edge to either side, places off the eyes to sit on or to wear something. `LamplighterSpots.to_world` brings them
  to the figure as it stands, in any pose, turned, squeezed or thrown back.

- **Read a sheet before the fight, not in it.** The first `SpriteBounds.opaque` of a region looks at each of its pixels
  (0.6 ms in the frame of a blow), and so does the first `body_rect` of a sheet; every `opaque` makes a key too. Ask for
  each fighter's `SpriteBounds.box_of` at `ENCOUNTER_STARTED` (`ReaperDrawer._look_them_over`), which reads all its
  parts at once, and keep a box a look goes by every frame in the act's shape. A hero's poses are sheets of their own
  (`HeroPoses.of`), its weapon in another place on each: read what it holds in all of them (`_learn_weapon` there).
- **An effect that shows what an ability does asks `ClassDrawers.held_by`, never `Content.ability`**: the
  bare ability lacks everything its augments add, so what only an augment brings (every push in the
  game) silently never shows, and a test that uses a stand-in with the effect built in passes. A push
  sends no event either: read whom it threw as `AbilityEffects._dust_thrown` does. No look's `landed` is
  called for one, so a look that shows a later push asks for its tick (`DrawerEffects.own_later`,
  `last_landing`). `held_by` reads the hero's talents: a throwaway scene that puts an augment only on the
  `Combatant` plays the fight with it and the look without, so give it to the `Hero` too (`set_talents`,
  `AbilityTree.node_of`).

- **An effect put on an ability in `data/` can change what a look that never names it draws.** A look may take
  each of its ability's own effects for one of its shapes (Crescendo drew a wave of sound for each, so a buff
  with the last wave came out as a fourth), and `DrawerEffects.added_by` tells an augment by the first
  effect it adds, so two augments of one ability must not add the same one. Before you write the data, read
  what the look does with `.effects`, and count only the kind it draws (`Does.DAMAGE`). `test_349` and
  `test_162` catch the slip.

- **A monster's move with a look of its own is a file in `game/effects/monsters/`** and a row of
  `GuardianLooks.SCRIPTS`: extend `GuardianLook`, say what lands (`_land`), what it does to each hero
  struck (`_strike`) and what it leaves (`_leave`, `_hang`); the wind-up comes with it. Work out how far
  a landing runs from the blows as they are told, not from the battle: by then the dead are out of it,
  and who is in reach is `BattleAbilities.lands_on`'s to say, never a copy in the view. Its pieces
  extend `FxMove` and lie under the figures (`lie_low`), so numbers and names stay over them. A bright
  piece as wide as a hero turns to a white slab once the glow is on it, and two heroes stand 10
  pixels apart: draw its edges and core, not its body, and cut a crack in black.
- **`dev.py perf` runs at the clock's pace** and a save begins at its stage's door: a guardian's fight
  comes three or four minutes in, so ask for `--seconds=260` in the background and check that a part
  of yours (`draw:fx_…`) is in the list, or the numbers are of a walk. To stand in the fight from the first
  frame, run a scratch script under `.shots/` that `extends "res://tools/godot/perf.gd"`: `_start` calls
  `super`, then puts the party before the guardian as `ColonyTest.before_guardian` does, and `_process`
  gives every fighter its health back, so 45 seconds are all of it (`-s res://.shots/<name>.gd`).

- **A test that reads what a fighter's mark drew sees it hidden in a room still black.**
  `WorldCast.hide_unseen` hides a monster's sprite (and every child, a `ChampionMark` too) while
  the dark covers it, and `World.sync` does it again every frame: a test sets the sprite
  `visible` after its last `sync` and before awaiting the draw (`test_249` R1), or the draw
  records nothing.

- **A new big word over the world is added to `BigWords`** (`CombatEffects.numbers.big_words`), or
  numbers and names land on it. One fixed to the screen has a place in the world only until the
  camera moves, and events are told before the frame's effects put it right: call
  `BigWords.settle()` before asking where one is. One that `CombatEffects._keep_text` keeps in the
  band is drawn off its anchor near the screen's edges, so say so as it is added (`banded`), and test
  a word's place high on the screen and at zoom 2, not only in the middle.

- **Ask what a text lies over before the pool moves on, and only of what has been drawn.** A text's own
  `follow` is called half-way through `FxPool.advance`: what was added before it stands in this frame, what
  was added after it still in the last, so a name asked there went for numbers that no frame showed under it
  (spec 400). `AbilityEffects.advance` runs before the pool's, so in `_tend_names` every text is as the last
  frame drew it, but for a number made since (its `age` is 0) or grown by a blow since (its `grown_at` is its
  `age`): each moves on before it is seen so, and the next frame can ask of it.
- **Of two names that meet the upper one is lifted, whichever is older** (`AbilityEffects._part_names`), so they
  part by at most a name's height and one that is pushed from below pushes on what is over it. When the younger was
  lifted, it went up through the older one, and in a pile of three both rose together (0.42 seconds over one
  another). Only a big word close over the upper one turns it round: that one is held, and so is each that lies
  under a held one, so the whole pile goes down. With only the first held, the second was told to drop and to rise
  at once and stood still. `test_400` counts the crossings of `class_parties()`; a new hero's moves put new piles
  together, so play that script.
- **Whether a fight can be read is counted over many fights, and more than once.** `test_400` counts six fights of
  each party. How the numbers happen to drift moves that share by 4 points either way, and that of 13 fights by 3.
  To compare two rules, play 13 fights of every party the hero may stand in, four times each with another seed for
  the view's own chance (`_fx._rng.seed`, once the world is up), and take the mean. And tally what crosses what
  before changing anything: half of it was names on their way out, not the large numbers that looked to blame.
- **A text that goes before its time has its `life` cut, never its `age` moved on.** `FxText` works out where it
  is drawn from its age, so a name whose age is moved to its last blinks hops 3 pixels up as it goes, and
  whoever asked where it will be (`rects_ahead`) was told wrong. What starts a text again gives it its whole life
  back as well as its age (`AbilityEffects._announce`).

- **A move says a small word with one call**, `SmallWord.say(world, "TICK", at, hero_id)`, from a look's hook or
  from whatever draws a class's strike; `at` is the middle of the word's foot in the world's pixels, so a word over
  a head goes 10 pixels above it (`head_of`). The colour, the room beside a number, the stall and the end are the
  word's own. A hero has one at a time: the next takes the last one's place, so say one word for what happens in
  one moment, and leave 0.2 seconds between two that are to be read. It is held among the names of abilities (the
  budget `ability_name`), where a number looks for room beside it: a test that counts the names showing skips what
  `is SmallWord`.

- **Which way another fighter looks, and its colour, the world sets anew in every frame**, after the drawers' `tick`.
  A look that has an enemy look away or go pale does it from the `advance` of a node in the pool, which comes after
  both (`ClockmakerTouch`). Give it the side to look to, never a turn: two turns in one frame are none. Its place and
  its size it moves in `tick`, by `SpriteLoans`.
- **What is drawn about an enemy ends as that one falls**, in the look's `tick`: the party walks on at once, and nobody
  is left where it stood.
- **`middle_of` and `head_of` are where a fighter stands, not where its body is.** It lunges, swoops and is thrown
  back by its sprite's `seat.rig_shift()`, and a monster by its `monster.body.shift` besides. What is worn (a key,
  rings, cracks) goes along by both (`ClockmakerLook.own_shift_of`), or it hangs in the air behind.
- **Whoever keeps a part of a sprite keeps the sprite's instance id with it.** One freed and made again in a fight has
  the fighter's id as before, and to read a part of the first is a script error (`ClockmakerPoses`).

- **On a journey the heroes' sprites are not on the stage** (`World.journey`, `JourneyView`). While
  `is_shown()` they walk a strip over the labyrinth, at rows below 0, and the ambience is hidden.
  Whatever asks the stage about a hero's sprite's place (a tile open, a room, a tread) gets no
  answer there: ask `World.journey.is_shown()` first. `LabyrinthView.is_open` is false over row 0 at
  no cost; under the last stage built it would make a whole new stage to answer, so a scene of
  your own goes above the labyrinth, never below.
- **A monster's sprite may be tiles off its place as a fight begins.** The simulation puts the monsters in
  their line on that tick, up to eight tiles from where they waited, and the sprites run there over the
  next half dozen ticks. A test that holds a sprite to its place starts a game second into the fight; that
  it is bound to the simulation's own `Combatant` (`World.cast.monsters`) holds on every frame.
- **A frame held by a hit-stop still places every sprite.** `World.sync` runs `_follow` in it and skips the
  animation, `FallenParty.animate` too, which puts a fallen hero back on its spot. So whatever moves a goal
  in `_follow` leaves alone a hero who lies or gets up (`is_lying`, `is_standing`), or it jumps for as long as
  the freeze lasts, and a test sees that only in a held frame: `World.freeze(CombatEffects.CRIT_FREEZE)`
  every third one (`test_395`'s R10).
- **Letting the fallen go does not end a wipe's story.** `FallenParty.let_go` stands up one hero; the story
  ends when the last one rises by itself, and until then `aims_camera` holds the camera at the revival. What
  cuts a rise short for the whole party also calls `revived(FallenParty.STAND_SECONDS)`, or the camera never
  comes back. An order to travel given during a wipe is the way to see it.

- **A monster's look is drawn in two materials, not one.** The figure's parts draw in
  `SpriteLook.figure` (on the rig), but the bits a monster's script draws (a Deep Horror's eye, a
  Spider's dots, what it sheds) draw on its `MonsterLife`'s own canvas, which has no material and
  takes the area's light from `MonsterBody.light`. A change of colour handed only to the figure
  leaves those bits as they were: give `CharacterSprite.monster` a material too, as
  `ChampionMark.life_look` does, and look at a scripted monster (a Deep Horror, not an Ogre).
- **Do not tell a node by its name.** Godot renames the second of two siblings added under one name, so a
  scan that asks `figure.name == quest` finds the second Locked Chest of a stage changed at every scan and
  makes it again four times a second, which stops whatever was playing on it. Compare the record's own
  field (`QuestProp.looks.quest`).
