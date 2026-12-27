# 393 — The tally credits a buff to whoever gave it

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 387
- **Pull request:** [#392](https://github.com/zakpruitt/colony/pull/392)

## Intent

Every party has a support now, and a support's work is what the others deal because of it. The party tally counts a blow
for whoever struck it, so the Bard stands at the bottom of it however good its songs are. This spec counts the part of a
blow that a buff added for the hero who gave the buff.

## Requirements

- **R1. The part of a hero's blow that another hero's buff added is damage dealt by the hero who gave the buff,** and not
  by the one who struck. Three statuses add to a blow: `MIGHTY` on the striker, `MARKED` on the monster, and `HASTED` on
  the striker for an ordinary strike. Each blow is still counted once: the party's total is what it is today, to the
  point.
- **R2. What a buff added.** Mighty at 1.2 adds the blow less a 1.2th of it, and marked the same. Haste adds the part of
  the striker's swing (its class's wind-up and wait) that it saves: at 0.8 a swing of 0.2 s and 0.5 s takes 0.6 s in
  place of 0.7 s, so a seventh of the strike is the giver's. With several on one blow, the striker keeps the blow
  divided by all of the factors together, and the givers share the rest in proportion to what each factor is above 1.
  Damage that burning, bleeding and chilled do is raised by marked only, as in the fight. Whole points, none lost.
- **R3. A buff a hero gave itself stays with its own damage,** under whatever dealt the blow.
- **R4. The giver's line, opened, has one line named `Buffs`** with all of it, among the others by size. The striker's
  lines hold what is left of each blow.
- **R5. Both spans count this way**, the last fight and the session, and so do the hours played while the game was
  asleep. Healing and damage taken are as today.
- **R6. The Damage tab's tip says so:** `Damage each hero dealt to monsters, overkill on a killing blow included. What a
  buff added counts for the hero who gave it.`
- **R7. The event that begins a status says how strong it is.** A view reads it there and works nothing out: the
  status book's two callables and what fills them go. Every number drawn from a status's strength on screen today (a
  shield's size, what is left of it) stays the same.
- **R8. The simulation plays as before:** every recorded game is the same.

## Interfaces

```gdscript
# sim/sim_event.gd
## STATUS_BEGAN: how strong the status is as the battle measures it (points, a multiplier or a chance).
var strength: float
```

`StatusBook.power` and `StatusBook.held` go. `Tally.value`, `share` and `by_ability` keep their signatures.

## Acceptance

In `tests/acceptance/test_393_the_tally_credits_a_buff.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1, R2 | `test_r1_the_giver_is_credited` | a table of blows with each status alone and together, on a strike, an action and a bleed: what the striker and each giver get, in points, and that they add up to the blow |
| R1 | `test_r1_a_real_fight` | a party with the Bard at a level with every talent, played against a guardian: the party's total is the sum of its HITs, and the Bard has more than its own blows |
| R3 | `test_r3_its_own_buff` | the Bard's own strikes under its own song are its own |
| R4 | `test_r4_a_line_named_buffs` | the open line of the giver and of the striker, on the window |
| R5 | `test_r5_both_spans_and_asleep` | the last fight and the session, and a game that slept |
| R6 | `test_r6_the_tip` | the words |
| R7 | `test_r7_the_event_says_how_strong` | every status an ability of the game's can put on, base and augment, with the battle's own amount; two of one kind from one ability |
| R8 | the recorded games | unedited |

## Notes for the lane

- One ability can put on a status twice at two strengths (its own effect and an augment's). Each has its own event; the
  book already lets the stronger take over (`ShownStatus.put_on`).
- The tally hears events only, and its battle may be over by the time it reads them. A hero's class is the party's to
  say.
- Tests that sum blows by striker (`test_045` and whatever else does) keep their meaning: where a buff of another hero
  is in play they count it as R1 says.
- Two lanes run beside this one. 392 takes the taunt out of `AbilityEffect.Status` and its marks; 388 takes the Ranger
  out. Neither touches the tally. Rebase when they land.

## Out of scope

Credit for damage a debuff kept off the party (weakened, slowed, stunned); any change to a buff; a new tab.

## Paths

- `sim/sim_event.gd`, `sim/combat/battle_statuses.gd`
- `game/hud/tally.gd`, `game/effects/`, `game/ui/windows/tally_window.gd`, `tally_text.gd`, `tally_parts.gd`
- `tools/godot/guardian_book.gd`
- `tests/`
- `docs/architecture.md`, `docs/wiki/`
- `specs/393-the-tally-credits-a-buff/`

## Open questions

None.
