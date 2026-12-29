# 423 — What the looks share

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 407, 408, 409, 410, 411, 412, 413, 415, 421
- **Pull request:** —

## Intent

The eight new heroes were drawn by eight builders side by side, and several of them wrote the same small helper, each
for its own hero: five have a canvas of their own behind the figures, word for word the same. With this spec what two or
more of them need has one home, as what the drawers of before share has (175), and the next hero's builder finds it
there. The game does not change.

## Requirements

- **R1. Nothing seen changes, and nothing costs more.** Every ability of the eight, staged bare and with all five
  augments, comes out the same in every frame before and after; the recorded drawings, figures and fights do not move; a
  frame's script time is no higher (`perf`, and one act of each of the eight timed by itself).
- **R2. One canvas behind the figures.** A drawer whose looks paint behind the figures says so, and gets it from
  `ClassDrawer`; a look paints there by overriding one hook of `AbilityLook`.
- **R3. One way to hear of the fight.** A look that wants the blows, misses or blocks of others overrides one hook of
  `AbilityLook`; its drawer names the kinds once.
- **R4. One answer to each question a look asks of the fight:** whom a landing reached and where each stood, also once
  one of them is gone; whether a fighter has a status; whom an effect would find now, the one or all; who is nearest;
  whether it is a guardian; where a fighter's feet are.
- **R5. One answer to each question a look asks of a figure:** where a spot of one of its parts is in the world as it is
  drawn now; where its eyes are; how light a body is beside a small one's.
- **R6. One home for the small sums:** the curves, a bow through the air, the steady chance for the nth of something, a
  small picture kept as runs and laid down in one stroke.
- **R7. It stays so.** The `harness` step fails a second declaration of any of these under `game/effects/classes/`, as
  it does for the drawers' helpers of today (`DRAWER_HELPERS`), and says what to call instead.
- **R8. What only looks alike stays.** Two helpers that differ in what they show (a curve that overshoots further, a
  chance that falls otherwise) are made one only where R1 holds; where it does not, each gets a name that says what it
  does.
- **R9. The Lamplighter closes a won fight as the others do.** The one thing seen that changes: the rims of light that
  Dazzle puts before the four allies fade when the fight is won, where they go in a single frame. With the canvas of R2
  the shared check of a win in the middle of a move (`HeroCardsFixture`, 408) can be called for it, and is, for all of
  its four; what bursts into sparks at once on purpose (Pass the Flame, won as its blow lands) is named there as an
  exception.

## Acceptance

R1 says how it is shown: the suite unedited but for names that moved, `tests/recorded/` untouched, and the clips held
against each other by `framemd5` (`docs/guides/looking.md`), two rounds of each ability. R2 to R6 are shown by the diff:
each name declared once. R7 by an example in `tools/tests/test_rules.py`. R9 by the shared check, called in
`tests/acceptance/test_410_the_lamplighter.gd`.

## Notes for the lane

- Counted on 2026-12-28 on the branches of five of the eight; look again once all are in. `*_behind.gd`: Clockmaker,
  Reaper, Lamplighter, Druid, Charmer. `Reached`, `those_reached` and `struck_at`: Shellback, Reaper, Charmer, and in
  part the Druid. `heard` and the loop over the looks: the same five as the canvas. `has_status`: Reaper, Charmer.
  Whom an effect would find: `would_find` (Reaper), `one_found` (Lamplighter, Druid), `all_found` (Druid),
  `would_reach` (Charmer). `nearest_to`: Clockmaker, Charmer. `lightness`: Shellback, Reaper, Druid. A spot of a part:
  `on_figure` (Reaper, Druid, Clockmaker), `LamplighterSpots`, `on_hood` (Charmer). Eyes: `ReaperEyes`,
  `CharmerFaces`, `LamplighterBody`. `chance`: Lamplighter, Druid, Charmer. `over`, `feet_of`, `back_out`: two each.
  Pictures as runs: `ReaperLook.stamp`, `DruidStamp`, and what lays a `PixelInk` in the Lamplighter's and the Charmer's.
- `ClassDrawer` is near its cap of public methods. What a look asks of the fight is better a small class of its own that
  `AbilityLook` holds (`docs/guides/caps.md`).
- Film the clips of before first, on `dev` as it is when you begin, with the staged fights the eight's own tables have.
- Older heroes' looks may use what is made here where it is a line in place of a function of their own; nothing else of
  theirs changes.

## Out of scope

Anything a player sees, but for R9. The looks' own shapes. The strikes (419), which have their base.

## Paths

- `game/effects/classes/`
- `tools/devkit/rules.py`, `tools/tests/test_rules.py`
- `tests/` where a test names a helper that moved
- `docs/standards.md`, `docs/architecture.md`, `docs/combat/README.md`, `docs/guides/world.md`, `docs/guides/caps.md`

## Open questions

None.
