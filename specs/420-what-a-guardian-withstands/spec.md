# 420 — What a guardian withstands

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 398, 403
- **Pull request:** [#407](https://github.com/zakpruitt/colony/pull/407)

## Intent

A stun holds a guardian as long as it holds a slime. From the Claypits on, today's parties keep a guardian stunned for
30 to 50 % of the fight, with some 24 stuns in 70 seconds (measured on `dev` at fd549584 with
`.shots/stun_lab/stuns.gd`). Four of the eight new heroes stun more than anyone does today: a party of them could hold a
guardian for all of its fight, and every party without them would be a poor choice beside it. One rule ends that.

And a guardian met again deeper down outgrows what a party can heal: the Deep Maw on stage 20 never falls in 300 hours.
Its damage grows more slowly from here on, its health as before.

Both come before the heroes are fitted (406 to 413), because the guardians are what they are measured against.

## Requirements

- **R1. A guardian shakes off stuns.** While a guardian is stunned, and for 5 seconds after that stun has ended, no
  other stun takes hold of it: nothing begins, the one that is on lasts no longer, no event is told, nobody is credited,
  and nothing on screen says it was stunned. The next one after that holds it as ever, for its full time. A stopped
  clock (STOPPED, 403) is no stun: it always takes hold, and a stun may begin beneath it. Everything else (slowed,
  weakened, blinded, marked, pushed) stays as it is, and so do stuns on ordinary monsters, champions and heroes. Stuns
  that land on it on the same tick are one, and the longest of them holds: an ability's own, and the longer one that an
  augment of it adds (`Second Verse`, 407; `Pinned`, 409).
- **R2. A later guardian hits less hard than it did.** A guardian's damage grows by less for each level above the one it
  first stands at than the 12 % it did: by the number the long game of R5 asks for (4 % turned out too little, see
  there). Its health grows by 12 % as before, and ordinary monsters are untouched.
- **R3. As hard as today where it first stands.** Each guardian's `damage` in the data is fitted, and nothing else of
  it: the lowest level the eight parties of today win at (`python tools/dev.py parties --seeds=12`) is on the mean
  within 1 level of what `docs/balance.md` has ("After spec 397"), and from the easiest party to the hardest no more
  than 5 levels at any guardian. The Deep Maw's levels are taken at 48 seeds, as twelve are too few to tell there: the
  starting four win 8 of 12 at level 50 and 6 of 12 at 52, and on 48 seeds their level is 53.
- **R4. Every role still counts:** `parties --without` holds as the checks have it (at least 2 levels at the Clay
  Colossus for each).
- **R5. The game keeps its pace.** On seeds 1 to 3 played for 300 hours with the options `docs/balance.md` names under
  "After spec 397" (but `--rotate`, which 398 took out), the four guardians first fall within a tenth of 0.36, 2.03,
  5.23 and 15.09 hours, where they fall since 398, and the Deep Maw on stage 20 falls before hour 300. How fast levels,
  talents and gold come is not to change by this: the growth of R2 is the one with which the four are at level 100
  within a tenth of hour 120, as is meant (4 % brings it at 107, 12 % at 132), and a party that never leaves Mossy
  Hollow holds every talent when `tools/tests/runs/test_sim_home.py` says it does, unedited. Between two that do, the
  one with which a skin and an effect cost nearest to 5 and 10 hours of the gold at hour 100. If the Colony's last rank
  moves by more than a tenth, say so: its price is 417's.
- **R6. It is told.** The tip of a guardian's bar says R1 in a line, the wiki's page on combat in a sentence, its page
  on monsters has the new numbers, and `docs/balance.md` gets a section with the tables of before and after.

## Interfaces

```gdscript
# sim/combat/battle_statuses.gd
## How long after a stun has ended a guardian shakes off the next ones.
const SHAKES_OFF_SECONDS: float = 5.0

# sim/combat/combatant.gd
## What a guardian's damage grows by for each level above the one it first stands at.
const GUARDIAN_DAMAGE_GROWTH: float = 1.08
```

What a fighter has to remember for it is where 403 keeps what a fighter remembers of a fight.

## Acceptance

In `tests/acceptance/test_420_what_a_guardian_withstands.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_guardian_shakes_off_stuns` | one during a stun, one 4.9 s after it, one 5.0 s after it; a short and a long one on one tick, in either order; one stun over a guardian and those beside it; the events; who is credited; a stopped clock at any time and a stun beneath it; an ordinary monster stunned over and over |
| R1 | `test_r1_no_look_shows_a_stun_that_did_not_take` | each augment of today that stuns, on a guardian that shakes it off |
| R2 | `test_r2_a_later_guardian_hits_less_hard` | damage and health of each guardian 0, 5 and 15 levels on; an ordinary monster's |
| R3, R4 | `tools/tests/runs/test_parties.py` | its limits hold; set the spread it allows to 5 |

R5 is shown by the runs, told in the pull request and in `docs/balance.md`. The recorded games move: `record`, and say
which and why.

## Notes for the lane

- A guardian is a fighter whose `fury` is above 0; a method that says so reads better than the number.
- Less stun is more blows, so the four numbers go down. Fit them one guardian at a time (`--guardian=<area id>`), at
  12 seeds; the first and the last matter most.
- R2 was tried on 2026-12-27: with 4 % stage 20 fell on all three seeds in 300 hours, with 8 % on none. The runs are in
  `.shots/later_guardians/` of the main checkout.
- `data/areas/*.tres` hold the level a party is about when it first wins (`guardian_level`): move one if R3 moves it.
- The eight new heroes stand in the data, unfinished: `parties` leaves them out.

## Out of scope

A guardian's health, its abilities and fury, what a stun does to anyone else, any hero's numbers, prices (417).

## Paths

- `sim/combat/`, `data/monsters/` (the four guardians' `damage`), `data/areas/` (`guardian_level`)
- `game/effects/` (only a look that shows a stun nobody has, or whose ending waits for a stun that didn't take hold:
  `Earworm` with `Dizzy`)
- `tests/`, `tools/tests/runs/test_parties.py`
- `game/ui/frame/boss_bar_view.gd` (its tip)
- `sim/defs/monster_def.gd`, `sim/expedition/kill_reward.gd` (what their comments say of the growth)
- `docs/balance.md`, `docs/architecture.md`, `docs/standards.md`, `docs/guides/simulation.md`, `docs/guides/world.md` (a
  look's ending never waits for a status to take hold), `docs/wiki/`

## Open questions

None.
