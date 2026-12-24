# 306 — An ability you can watch

- **Status:** landed, provisional
- **Milestone:** UI
- **Depends on:** 216, 291, 299
- **Pull request:** [#308](https://github.com/zakpruitt/colony/pull/308)

## Intent

The hero window lists a hero's four abilities in words, beside a picture of the hero standing still.
What an ability looks like is only seen in a fight, where four heroes act at once. After this,
pointing at an ability makes the hero in the picture do it: the window shows what the words say.
View only; nothing about a fight changes.

## Requirements

- **R1. The figure moves.** The hero in the hero window's picture is a living figure: it stands as a
  hero at rest in the world does (the same idle), wearing what the hero wears. Opened and left alone
  the window looks as today within that idle's sway: same place, same size, same picture behind.
  One exception: where the picture is too short for a class's highest move at today's size (the
  960x540 room), the figure is the largest whole scale at which every one of its four moves stays
  inside the picture, hat and all; it still stands on the picture's ground, centred as today.
- **R2. Pointing at an ability plays it.** While the mouse is over one of the four abilities on the
  Hero tab for 0.15 s or more, the figure plays that ability's move (the `move` of its `AbilityDef`,
  through `CharacterSprite.play_move`, with the ability's own wind-up as its lead), then rests 0.6 s
  and plays it again, for as long as the mouse stays. Moving to another ability starts that one at
  once; leaving puts the figure back at rest within 0.2 s, never frozen mid-move.
- **R3. On the Talents tab too.** Pointing at an ability's node in its tree (the ability itself, not
  its augments) plays it on that tab's picture the same way, where that tab shows the hero.
  If it shows no figure today, this requirement adds none: say so in the pull request.
- **R4. An ability not yet learned plays the same**, so a player sees what a point would buy; its row
  looks as today.
- **R5. It costs nothing closed, and little open.** A closed hero window advances no figure. An open
  one advances one figure and its own code makes nothing per frame (what `CharacterMoves` builds while
  a move plays is as in the world); with three hero windows open, three.
  The sway does not move a label or a bar by a pixel (`test_197`'s rooms hold unedited).
- **R6. The wiki says so**, where it tells the hero window.

## Interfaces

None that another spec depends on.

## Acceptance

`tests/acceptance/test_306_an_ability_you_can_watch.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_figure_moves` | the figure's pose changes over a second with no mouse; its place, size and dress against the still picture of today |
| R2 | `test_r2_pointing_at_an_ability_plays_it` | each class's four abilities: the move playing is the ability's own; nothing before 0.15 s; again after the rest; another ability at once; at rest within 0.2 s of leaving |
| R3 | `test_r3_on_the_talents_tab_too` | the same from an ability's node, or the tab having no figure |
| R4 | `test_r4_not_yet_learned_plays_the_same` | a level 1 hero's fourth ability |
| R5 | `test_r5_it_costs_nothing_closed` | no advance while closed; one figure a window; nothing allocated a frame |
| R6 | reviewer | the page reads true |

For Zak's playtest: whether the move alone reads without the ability's light (see Out of scope).

## Out of scope

- The ability's effects (the class drawers' light, sparks and trails): they are drawn in the world's
  layer from a fight's events. If the move alone reads thin, a later spec brings them in.
- Monsters to hit, damage numbers, sound.
- The Looks tab, the roster, the Camp's figures and the hero frames along the bottom.

## Paths

- `game/ui/windows/hero_page.gd`, `hero_window.gd`, `hero_windows.gd`, `hero_landscape.gd`,
  `hero_actions.gd`, `hero_abilities_tab.gd`, `ability_node.gd`, `game/ui/hero_portrait.gd` only if the
  figure replaces its use there, a new small class under `game/ui/windows/` for the figure
- `game/entities/character_sprite.gd` only for something a figure outside the world cannot do today
  (say what in the pull request); not its poses
- `tests/acceptance/test_306_an_ability_you_can_watch.gd` (new); `tests/support/`;
  `test_026_hero_sheet.gd`, `test_197_room_in_the_two_fullest_windows.gd` and `test_216*` only where one
  names the still picture's node
- `docs/wiki/heroes.html` and its media, `docs/architecture.md`, `docs/guides/ui.md`

Not `game/effects/` (spec 304 is in it) and not `sim/`.

## Open questions

None.
