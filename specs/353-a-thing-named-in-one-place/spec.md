# 353 — A thing named in one place

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 325, 341, 347
- **Pull request:** [#351](https://github.com/zakpruitt/colony/pull/351)

## Intent

The Camp's window names a material after a count ("1 tonic", "18 tonics") in six places, each with its
own copy of "the name for one, the plural for any other": `TradeWords.named`, which already does it
for gold, resources and materials alike, and five that write it out again. "Which workshop makes
this material" is looped over the content in three places on the game's side beside the
simulation's own `Works.maker_of`. The coin's size is the literal `Vector2(11, 11)` in two files.
Each copy is a place for the Camp's words to drift apart, as its prices did before spec 326. This
spec leaves one of each. A player sees no difference.

## Requirements

- **R1. One function names a thing after a count.** `TradeWords.named` (and `TradeWords.amount` for
  the count with it) is the one place. `RequestWords.material_part`, the material find in
  `TripTale`, `DraughtWords.amount_of`, `DraughtWords.needs`, `GreatWorkPanel.stage_price` and the
  stage price in `CampGoal`'s goal ask it and lose their own copies. A function left only forwarding goes and its callers ask `TradeWords`
  (`DraughtWords.price` and `DraughtWords.amount_of` among them, however many call them). Three
  wordings no content reaches today follow `TradeWords` from now on: a great work's stage priced at
  1 reads `1 tonic` (it read `1 tonics`: `stage_price` always wrote the plural); a request's count
  of 1,000 or more is grouped (`1,200 tonics`); an unknown material reads as its count and its id.
  A request or a find with no material at all still reads as nothing.
- **R2. One lookup finds a material's maker.** `CampGoal._maker` goes and asks
  `GreatWorkPanel.maker`. `GreatWorkPanel.seen` asks `Works.maker_of` ("a built workshop makes it")
  instead of looping over the workshops itself. `DraughtWords.offered` keeps its own loop: it runs
  on every step of the simulation, it asks from the workshops' side (is any built one's output a
  draught's price), and asking `Works.maker_of` once a draught measured ten times its cost with
  nothing built (1.7 to 17 microseconds).
- **R3. The coin's size is said once.** `HeroLooksMarks` holds it beside `COIN_INSET`;
  `board_note.gd` and `price_button.gd` read it.
- **R4. Nothing on screen changes.** The tests of 270, 277, 281, 285, 326, 338, 340, 341 and 347
  pass unchanged, or changed only where they call a function this spec removes; the pull request
  lists each.

## Interfaces

No public function is added. Those removed are named in the pull request.

## Acceptance

`tests/acceptance/test_353_a_thing_named_in_one_place.gd` pins today's words before the code moves
and is seen to pass on the unchanged code: for every material and every resource, a count of 1 and
of 18 as each place writes it (a request's line, a trip's find, a draught's price and its `Needs`
line, a trade), and a great work's stage price at 18 and at each of its real prices; the Camp's goal
for a great work names the workshop it names today; the draughts are offered and a great work is
seen exactly when they are today. One more assertion, seen to fail first: a great work's stage
priced at 1 reads `1 tonic`. R3 is read by the reviewer. But for that one wording this spec changes
nothing the game does.

## Out of scope

Where `TradeWords` lives or what it is called. `Works.maker_of` itself, and anything in `sim/`.
`PricePart` asking `TradeWords.icon`.

## Paths

`game/ui/windows/trader/trade_words.gd`, `game/ui/windows/board/request_words.gd`,
`game/ui/windows/board/board_note.gd`, `game/ui/windows/camp/trip_tale.gd`,
`game/ui/windows/works/draught_words.gd`, `game/ui/windows/works/great_work_panel.gd`,
`game/ui/windows/price_button.gd`, `game/ui/windows/hero_looks_marks.gd`, `game/hud/camp_goal.gd`,
the callers of a function R1 removes (each named in the pull request), `tests/`, `docs/`,
`specs/353-a-thing-named-in-one-place/`

## Open questions

None.
