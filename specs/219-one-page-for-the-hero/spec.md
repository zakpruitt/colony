# 219 — One page for the hero

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 218
- **Pull request:** [#220](https://github.com/zakpruitt/colony/pull/220)

## Intent

Zak, on the larger hero window of spec 218: "With this addition, we can probably combine the
stats and skills into one panel with a new UI design." The Stats page is six short rows and
the Skills page one to three cards; each leaves a wide window almost empty, and the player
changes tab to read two small things about one hero. After this spec a hero's window has two
pages, **Hero** and **Talents**: Hero shows what the hero can do and the small skills it has
side by side, and nothing about a hero is more than one tab away.

## Requirements

Measures are UI pixels; colours are `UiColours` names. The window's width is spec 218's.

- **R1. Two tabs.** `HeroWindow.Page` is `{ HERO, TALENTS }` and the tabs read `Hero` and
  `Talents`, Hero first. The keys that change tab go between the two. Whatever opened the
  Stats or the Skills page (a goal clicked, a skill just learned, a hero's frame) opens Hero.
  The Hero tab's tooltip says what the page holds in one sentence, then the keys.
- **R2. Two columns on one page.** Hero is two columns with a 1-pixel `edge` hairline between,
  the left two fifths of the width, the right three fifths, each under a heading in `soft`
  (`Stats`, `Skills`) at the font's one size, plain, with 6 pixels under it. Left: the six
  stat rows as the Stats page has them (label `soft`, value plain `bone`, what raises it after
  it), `UiText.LINE_HEIGHT` + 4 apart. Right: the skill cards as the Skills page has them (a
  learned one's picture in its 28x28 box, name bold, what it does, what it answers; one to
  come `faint` with its level), a hairline between two. Nothing is cut or wrapped over its
  neighbour in either room for any class; a reason too long for the left column wraps under
  its own row's value, never into the right column.
- **R3. The badge moves.** The gold `UiBadge` that counted skills learned since the Skills
  page was last open stands on the Hero tab and counts the same; it clears when Hero is open,
  as it did for Skills. The same count on the hero's frame follows the same rule.
- **R4. The page says what just changed.** A skill learned while Hero is open flashes its
  card's name `gold_hot` to `bone` over 0.4 seconds; a stat's value that changes while the
  page is open (an upgrade bought, a level) does the same. Nothing flashes for what changed
  while the page was hidden or in a catch-up.
- **R5. Height.** The window is as tall on Hero as on Talents, as the pages share a height
  today; Hero's two columns start at the top of the page.
- **R6. A resting page draws nothing** over 60 quiet frames, and nothing on it is measured or
  worded in a frame in which nothing it shows changed.

## Interfaces

```gdscript
# HeroWindow
enum Page { HERO, TALENTS }

# game/ui/windows/hero_page.gd
class_name HeroPage
extends Control
## The Hero page of hero [param hero_id]: stats left, skills right.
func _init(simulation: Simulation, hero_id: int, width: float) -> void
func refresh(delta: float) -> void
var stats: HeroStatsTab
var skills: HeroSkillsTab
```

`HeroStatsTab` and `HeroSkillsTab` keep their names and what tests read from them (`line`,
`cards`, `lines`, `rules`, `painted`); they are the page's two columns. `HeroWindow.stats` and
`HeroWindow.skills` still answer them. The caps of `HeroWindow` hold. `hero_window.gd` stands one
line under its 650: move a part out of it first, as its own commit. The Stats and Skills
columns take their widths from the page (`HeroWindow.READ_WIDTH` goes).

## Acceptance

In `tests/acceptance/test_219_one_page_for_the_hero.gd`, reading what was placed and drawn.

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_r1_two_tabs` | two tab buttons, `Hero` then `Talents`; the tab key goes from one to the other and back; a clicked skill goal and a skill learned open Hero; the tooltip names the keys `KeyBook` gives |
| R2 | `test_r2_two_columns` | in both rooms for every class: the hairline at two fifths, the headings' colour and place, six stat rows left of it and every card right of it, none overlapping or crossing it; a long reason wraps in its own column |
| R3 | `test_r3_the_badge_moves` | a skill learned with Talents open puts 1 on the Hero tab and on the frame; opening Hero clears both |
| R4 | `test_r4_what_just_changed` | the card's name and a changed stat's value are painted `gold_hot` then rest over 0.4 s; neither flashes after a change made while hidden |
| R5 | `test_r5_one_height` | the window's height is the same on both pages |
| R6 | `test_r6_a_resting_page_draws_nothing` | no draw over 60 quiet frames |

Tests that name `Page.STATS`, `Page.SKILLS`, the third tab, its badge or the old tab names
(`test_028`, `034`, `037`, `042`, `055`, `060`, `063`, `064`, `075`, `103`, `113`, `129`, `136`
to `138`, `179`, `197`, `211`, `212`, `216`, `218` and their bases) are changed to the two
pages, each only where it names them; none is deleted. What specs 034 and 060 require of the
Stats and Skills tabs holds for the two columns of Hero.

## Out of scope

- New stats, new skills, the hero's figure drawn large, gear or anything a hero does not have.
- The Talents page, the header, the window's size and place.

## Paths

- `game/ui/windows/hero_window.gd`, `hero_windows.gd`, `hero_readout.gd`, `hero_page.gd`
  (new), `hero_stats_tab.gd`, `hero_skills_tab.gd`
- `game/hud/goals.gd`, `game/ui/frame/hero_frame_view.gd` and `hero_frame_shown.gd` (the page
  they name), `game/ui/key_book.gd` only if a row's words name three tabs
- `tests/acceptance/test_219_one_page_for_the_hero.gd`; the tests named under Acceptance, only
  where they name the old pages
- `game/dev/showcase*.gd`, `tools/godot/wiki_scene.gd` where they open a page;
  `docs/style-bible.md`, `docs/wiki/heroes.html`, `docs/wiki/index.html`

## Open questions

None.
