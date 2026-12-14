# 216 — The talents as icon trees

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 211
- **Pull request:** [#217](https://github.com/zakpruitt/colony/pull/217)

## Intent

Zak, after playing the UI pass: "I'd really like the talent tree to be a bit easier to navigate,
sort of like WoW's talent trees with icons for each ability and their modifiers, but mixing it
with Diablo." Today a hero's Talents page is four icons over twenty lines of small text with a
tick box each: what is taken, what can be taken and what hangs from what must be read word by
word. After this spec each ability is a cluster as in Diablo, a large icon with its five
modifiers as smaller icons branching from it, joined by lines that light as the hero takes
them as in WoW, and a node's words are on its card under the pointer. What a hero may take,
what it costs and what it does are unchanged.

## Requirements

Measures are UI pixels; colours are `UiColours` names. `HeroWindow.WIDTH` stays 600. Every
ability in `data/abilities/` has five augments, three that need nothing ("first") and two that
each need a different first one ("second"); the layout is for that shape and R2 says what
happens with another.

- **R1. A picture for every augment.** An augment with a picture of its own id in `UiIcon`'s
  sheets shows that. Any other shows the picture of what its first added effect does, from a
  new sheet `pictures_augments` (16x16 each, Deepglow, drawn in the UI's own colours so a tint
  can wash them): `augment_strike` (damage to one), `augment_strikes` (the same, `repeats`
  above 1), `augment_burst` (damage landing `AROUND_TARGET`, `ALLIES`, `ENEMIES` or `GROUND`),
  `augment_bursts` (the same, repeating), `augment_heal`, `augment_push`, `augment_revive`,
  one for each `AbilityEffect.Status` (`augment_stunned`, `augment_taunting`, … fourteen), and
  `augment_wider` for an augment that adds no effect. Twenty-two pictures; any two are told
  apart at their own size, and the five `DAMAGE` and `HEAL` ones read as kin of each other.
  Which picture is one static function of the augment, in `game/`, so a picture of an
  augment's own drawn later needs no code.
- **R2. Four clusters.** The four abilities stand in four columns with a 1-pixel `edge`
  hairline between, as now. In each: the ability's icon large (`UiIcon`, square) centred at
  the top; its name centred under it on one line (bold, the class's colour once known, `soft`
  before); under that its three first augments in a row, each an icon in a 24x24 frame with
  cut corners, their centres 40 apart about the column's middle, in the ability's order; and
  each second augment in the same frame straight under the one it needs. No augment's name,
  tick box or `Known` / `Learn: 1 point` line is written on the page. An ability whose
  augments are not that shape (none exists) lays its first ones out the same way and each
  further rank a row lower under its need.
- **R3. Lines that light.** 1-pixel lines join the ability's icon to each first augment (down
  from the icon's middle, across, down to each) and each first augment to its second. A line
  is the class's colour where what is at both of its ends is the hero's (the ability known,
  the augment taken), and `edge` otherwise; the shared stretch from the ability is the class's
  colour as soon as the ability is known.
- **R4. A node's state is its frame,** by more than colour, as `UiIcon` shows states today:
  taken, the picture whole, the border the class's colour and a wash of it inside; can be
  taken now, the picture whole and a `gold` border that blinks; open but no point to spend,
  the picture whole and a `soft` border; closed (its ability not known or its need not taken),
  the picture dark with the padlock. The first ability is taken from the start. Nothing but
  the nodes that can be taken now is gold or moves on a resting page.
- **R5. Pointing and clicking are as now.** A node under the pointer brightens and shows the
  card it shows today (name in the class's colour, `Augment of <ability>` or the ability's
  kind, description, how it stands), now with the node's picture for an augment too; an ability's
  name under its icon shows the ability's card as the icon does. A click
  on a node that can be taken asks `Learn <name>?` in the top row with the same two answers,
  and the node asked about keeps a `gold_hot` border until answered. Any other click asks
  nothing.
- **R6. Buying is felt on the node.** A node bought flashes its frame `gold_hot` to its
  resting look over `AbilityNode.BOUGHT_SECONDS`, the lines to it turn the class's colour at
  once, and the points line rolls as now. Only a buy this page asked for flashes.
- **R7. It fits, with room.** At 1280x720 and 960x540, for every class: no node or name
  overlaps another or crosses a hairline, every ability's name is whole, 8 pixels are clear
  under the lowest node (and under the paragon medallions when shown), and the page is no
  taller than `dev`'s is for the same hero.
- **R8. A resting page draws nothing.** With the Talents page open on a hero with no point to
  spend, 60 quiet frames add no draw to the page or its nodes; with points, only the nodes
  that can be taken redraw, and only as the blink turns. No text is measured and no string
  built in a frame.

## Interfaces

```gdscript
# game/ui/windows/augment_picture.gd
class_name AugmentPicture
## The id of the picture that stands for [param augment]: its own, or its kind's.
static func of(augment: AugmentDef) -> StringName
```

`HeroAbilitiesTab`'s public names stay (`node`, `heads`, `rows`, `joins`, `columns`,
`hairlines`, `press_node`, `confirm`, `cancel`, `asking`); `joins()` also answers each line's
colour name, in whatever shape the lane gives it. `AbilityNode.State` keeps its four values.

## Acceptance

In `tests/acceptance/test_216_talents_as_icon_trees.gd`. Each test reads what the page drew
or placed (rects, the colour names handed to the painter, `UiIcon`'s state and picture), not a
value the code only stores.

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_r1_every_augment_has_a_picture` | for all 160 augments `AugmentPicture.of` names a picture `UiIcon.has_picture` finds; one of each kind named in R1 maps to its picture; an augment given a picture of its own id shows that one |
| R2 | `test_r2_four_clusters` | for every class: four heads centred in their columns, three first augments 40 apart in a row under the name in the ability's order, each second one straight under its need; no label on the page holds an augment's name |
| R3 | `test_r3_lines_light_as_nodes_are_taken` | all lines `edge` at level 1 but the first ability's stem; after taking a first augment its line and the shared stretch are the class's colour and its second's line is still `edge`; after the second, that too |
| R4 | `test_r4_a_nodes_state_is_its_frame` | the four states' border colours, lock and blink as named, read from what the node drew; with no point nothing on the page blinks |
| R5 | `test_r5_pointing_and_clicking` | the card of an augment carries its picture, name, kind line and standing; a click on a takeable node asks and its border is `gold_hot`; a click on a closed or taken one asks nothing; `Not yet` puts the border back |
| R6 | `test_r6_buying_is_felt_on_the_node` | after `confirm` the node's frame goes `gold_hot` to rest over 0.4 s and its line is the class's colour on the next frame; a node taken while the page was hidden does not flash |
| R7 | `test_r7_it_fits` | in both rooms, for every class with and without medallions: no two nodes or names overlap, none crosses a hairline, 8 clear pixels, height no more than the number measured on `dev` before the change (written in the test) |
| R8 | `test_r8_a_resting_page_draws_nothing` | draw counts over 60 frames as named |

Existing asserts that pin the old rows (`test_127` R1, R2, R5 and R7; `test_211` R5 and R6;
`talent_tree_test_base.gd`; the moves-over tests 129 and 136 to 139, `test_179`, `test_210`
and `test_hud_talents.gd` where they read a row's place, text or tick) are changed to the new
look, each only where it pins it; none is deleted and no requirement of another spec about
what can be taken, the ask or the reset is loosened. Spec 060's R5 (the tree readable without
pointing) holds from here on for the abilities' names and every node's state, not for an
augment's name, which is on its card.

## Out of scope

- What an ability or augment does, costs or needs; the paragon medallions; the top row.
- A picture of its own for each of the 160 augments (R1 leaves the door open; Zak draws or
  orders those later).
- Dragging, zooming or scrolling the tree, a search, a second page of text.
- The Stats and Skills pages, the window's header and where it opens.

## Paths

- `game/ui/windows/hero_abilities_tab.gd`, `ability_node.gd`, `augment_picture.gd` (new),
  `talent_points.gd`, `hero_window.gd` and `hero_windows.gd` (heights only)
- `game/ui/ui_icon.gd` (the sheet's name, a 24x24 frame), `game/ui/ui_tip.gd` and
  `card_tint.gd` only if the card needs it for an augment's picture
- `assets/sprites/ui/pictures_augments.px` and what is baked from it,
  `assets/style/deepglow.txt` only if the art lint asks for the sheet to be named
- `tests/acceptance/test_216_talents_as_icon_trees.gd`; the tests named under Acceptance, only
  the asserts that pin the old rows
- `game/dev/showcase_class_moments.gd`, `tools/godot/wiki_scene.gd` where they reach into a
  row; `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/heroes.html`,
  `docs/wiki/sprites/` (a copy of the new sheet if the page shows it)

## Open questions

None.
