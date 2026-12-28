# 397 — The four roles, fitted

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 390, 394, 395, 396
- **Pull request:** [#400](https://github.com/zakpruitt/colony/pull/400)

## Intent

The last of the four roles' specs: with everything in, the last upgrades are priced for hour 250 again, the claims the
design makes about parties become a check that every later change has to pass, and the pages that tell how the game works
are read once from end to end and made true.

## Requirements

- **R1. No party is a trap, and every role counts, and CI says so.** By `parties` (391), as a test under
  `tools/tests/runs/`: at each of the four guardians the hardest party of one hero for each role needs at most 6 levels
  more than the easiest (in the lead's trial, R9 in, 3, 4, 3 and 3 over twelve fights a level), and against the Clay Colossus leaving any one of the four
  out costs every party at least 2. A new hero that breaks either fails the test, which names the guardian, the parties
  and their levels.
- **R2. The last upgrade is bought near hour 250.** War Banner's and Rampart's gold grows by 1.188 a rank (1.178 today),
  or by what the lane's own games say, between 1.180 and 1.195. The player of "300 hours" in `docs/balance.md` with
  `--works` buys the last of the Colony's ranks at a mean of 235 to 265 hours over seeds 1 to 3, none outside 215 to
  300. In the lead's trial, with everything of 389 to 396 in: 288, 232 and 231, a mean of 250. (With 1.178 it was 244,
  195 and 199, with 1.185 it was 263, 219 and 222.)
- **R3. The first fifteen hours stay where 395 put them,** inside every band of `tools/tests/runs/test_sim_hours.py`.
- **R4. `docs/balance.md` has one section for the four roles:** the hours of each guardian and milestone before the
  milestone's first spec and now, the levels at which the eight parties beat each guardian, what each role is worth, and
  what each hero does in a second; its "The targets" says seven heroes where it says eight, and points at that section.
- **R5. The wiki is true from end to end.** Every page is read against the game: no Ranger, no `Striker` or `Caster`, no
  taunt, no time limit, no swap of any hero for any other, no Mage as a starting hero, and the numbers of heroes,
  guardians, areas and upgrades as the data has them. The front page says in two or three sentences what the four roles
  are and why. Every picture and clip that shows something that changed is taken again (`tools/wiki_media.py`). The
  Roadmap page stays, as Zak asked for it: `dev` has it written anew, and it is held to the same words as the others.
- **R6. `docs/design/plan.md`'s "Four roles, one hero each" is what was built,** without "being built".
- **R7. Help says the rule.** Between `Party` and `Camp`, Help's "The idea" has a fourth line, as short as the others:
  `Roles  One tank, one damage, one support, one healer: swap them at the Camp.` At 960x540 Help stays whole, inside
  the room and without a scroll bar.
- **R8. What a new hero takes is told in one place,** a row of `docs/standards.md` that names each thing and where it
  goes, in the order to do it: its role, artifact and price; its four abilities and the class that draws them; its
  figure, portrait and colours; its table under `tests/support/classes/`; its place in the wiki; and last
  `python tools/dev.py parties`, which R1 holds it to; and the tests that list every class, which each want a line of
  its own. The party, the Camp and the save need nothing for it (390, R9).
- **R9. The Witch Doctor heals as well as the Cleric in the deep.** Its healing power is 8 at level 1 and grows by 2 a
  level: 8, 54 and 96 at levels 1, 24 and 45 (16, 39 and 60 today; the two are alike at level 9, before anyone has
  it). Against the Deep Maw as 395 left her the four parties with the Witch Doctor needed level 52 to 58, and those with
  the Cleric 51 to 53: her blows on the tank are heavy, and it mended too little. In the lead's trial they need 51 to 54
  with this, and at the other three guardians no party moves by more than two levels.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `tools/tests/runs/test_parties.py`: `test_397_no_party_is_a_trap`, `test_397_every_role_counts` | as said, on the game's own data |
| R2 | `tests/acceptance/test_225_the_colonys_shelf.gd` | the two rows' prices; the runs' hours are reported in the pull request |
| R3 | `tools/tests/runs/test_sim_hours.py` | unchanged bands |
| R5 | `tools/tests/test_wiki.py` | the words that must be nowhere in the wiki |
| R9 | `tests/acceptance/test_394_healers_heal_and_supports_help.gd`: `test_r1_healing_grows` | the Witch Doctor's healing at levels 1, 24 and 45 |
| R8 | read by the reviewer against what the seven classes have | nothing a class has is missing from the row |
| R7 | `tests/acceptance/test_363_help_says_what_to_do_first.gd` | the four lines, each on one line, and no scroll bar |

## Notes for the lane

- The 290-hour games take about half an hour, the three side by side: run them in the background, once, at the end.
- Its bleeding is sized by its healing power too, so the Witch Doctor deals a little more in the deep (about 7% at level
  52). The wiki tells its healing on `heroes.html` and `levels.html`.
- `parties` for all guardians takes half a minute with four processes, `--without` for one of them about twenty seconds:
  play each once for the module, and share it with the tests of 391.
- For R8, 390's reviewer added a hero of each role as data files alone: the game compiled, found, recruited, swapped and
  fought with all four. What failed was `test_131`, `test_233`, `test_306`, `test_cast_sparks` and `test_talent_pictures`
  (a class wants its own pictures), and `test_389`, `test_310` (R1) and `test_253` (R6), which list or count the classes.
- `test_225` alone pins the two prices in gold (its table's last two columns are the last rank's). `test_326` and
  `test_354` read those rows' resource prices, which stay.
- No test holds the wiki's hand-counted tables (which abilities put on each status in `combat.html`, looks, tales, camp
  talk): count them again from `data/`. A picture or a clip is not compared with the game either, only its file's name:
  388 left one of the Ranger's in until it was reviewed, so go by what each one plays (`tools/godot/wiki_scene.gd`).
- 390 changed the measuring player's `--rotate` (a hero at camp goes down once the one in its own spot is at the cap):
  `docs/balance.md` still tells the older rule where it describes the works' player.
- Take the media on a quiet machine, and look at each before committing it. The front page's picture (`main`) is of a
  plain fight: 389's has a champion arriving, a level up and five names of moves on it at once.

## Out of scope

Any other number; a new hero; how heroes at camp level (398); how fast levels come.

## Paths

- `data/upgrades/colony_banner.tres`, `data/upgrades/colony_rampart.tres`, `data/heroes/witch_doctor.tres`
- `tests/`, `tools/tests/`, `tools/wiki_media.py`, `tools/godot/wiki_scene.gd`
- `game/ui/windows/help_panel.gd`
- `docs/`
- `specs/397-the-four-roles-fitted/`

## Open questions

None.
