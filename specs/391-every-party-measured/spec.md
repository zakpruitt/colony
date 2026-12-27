# 391 — Every party, measured

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 387
- **Pull request:** [#390](https://github.com/zakpruitt/colony/pull/390)

## Intent

A party is one hero of each role (`docs/design/plan.md`, "Four roles, one hero each"), and which hero fills a role should
be mostly taste. That is a claim about numbers, and nothing in the repository measures it: the lead did, with scripts
that are not in it. This spec makes the measuring a command, so the specs that balance the roles, and every hero added
after them, are fitted to the same numbers.

## Requirements

- **R1. `python tools/dev.py parties` measures every party** of one hero for each role that the classes in
  `data/heroes/` can make, against the guardian of every area at the stage it first stands at. For each party and
  guardian it prints the lowest level at which the party wins at least two of three fights, how long the winning fight
  took, the share of its health the party had left and who had fallen; and for each guardian the easiest party, the
  hardest and the levels between them. A new class file is measured without a change to the tool.
- **R2. It measures what a role is worth.** With `--without`, each party fights again with one of its four left out, once
  for each role, and the table says how many more levels the other three need, or that no level up to the cap is enough.
- **R3. It measures what a hero does.** `python tools/dev.py parties --heroes --level=N` puts each class at that level
  into the party of the first hero of each other role, against one guardian and against three ordinary monsters that do
  not fall, for 60 seconds of play, and prints a second of it: the damage the hero deals, the health it gives back, the
  damage its shields took, the damage it takes, and what the other three deal beyond what they deal without it. That
  last number is what a buff is worth.
- **R4. A party stands as it would in the game at that point:** all four at one level, their talents taken in the order
  the tool's own player takes them, the paragon points of that level in Power, and the Camp's ranks the measured player
  holds when it first beats that guardian. Those ranks are a table in the script; `--camp=0` leaves them out.
- **R5. It is quick and it repeats.** The same command prints the same numbers on every machine and with any `--jobs`.
  With today's classes the parties take under 90 seconds on a machine of eight cores, and `--heroes` under 30.
- **R6. `--json` prints one object** that holds all of it, for a test or a script to read; a run that fails says why and
  ends with an exit code other than 0.

## Interfaces

```
python tools/dev.py parties [--guardian=<area id>] [--without] [--heroes --level=N] [--camp=0] [--seeds=3] [--jobs=N] [--json]
```

A fight is a `Battle` played to its end or to the time limit the game gives it (`Expedition`), in the guardian's own room
with whatever else the game puts there. The parties are worked out from `HeroClassDef.role` in one function, which later
specs' tests call too:

```gdscript
# sim/party/party.gd
## Every party of one hero for each role that [param classes] can make: class ids in the roles' order, front first.
static func of_each_role(classes: Array[StringName]) -> Array[Array]
```

## Acceptance

`tools/tests/runs/test_parties.py` starts Godot; the rest is `tests/acceptance/test_391_every_party_measured.gd` and
`tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_party_of_one_of_each` | `of_each_role` over the game's classes and over a made-up list with three of one role and one of another: each party once, one of each role, in the roles' order; in the runs test, the JSON holds every one of them for a guardian, and a party that wins at its level loses two of three a level lower |
| R2 | runs test | with `--without`, four rows a party, and leaving out the damage hero costs levels |
| R3 | runs test | a hero's row adds up: what the party deals with it is what it deals itself, plus what the others deal without it, plus what it adds to them |
| R4 | `test_r4_a_party_stands_as_the_game_has_it` | a hero's health, damage and talents in the tool are those of a `Hero` of that level with those ranks |
| R5 | runs test | the same JSON with one process and with three |
| R6 | runs test | the JSON parses; an unknown guardian ends with a message and a code other than 0 |

## Notes for the lane

- The lead's scripts are in the main checkout, under `C:/Users/pruit/Desktop/dev/colony/.shots/party_lab/`
  (`parties.gd`, `guards.gd`, `kit.gd`, `many.py`): read them for the method. They are rough; do not copy their
  shape. `tools/devkit/shares.py` already splits work over processes.
- A level is found by halving. A win at a level does not promise one at the next, so the lowest found is checked with
  the level under it, as R1's test asks.
- The roles are renamed by spec 389, which runs beside this one: name no role in the tool but through the enum's keys.
- `docs/guides/simulation.md` gets a short section: when to run it, and what its columns mean. `CLAUDE.md`'s table of
  commands gets a row; that file is held to 16 KB.

## Out of scope

Changing any number the game plays by; a check in CI that holds the parties to a spread (the spec that fits the numbers
adds it).

## Paths

- `tools/dev.py`, `tools/devkit/`, `tools/godot/`, `tools/tests/`
- `sim/party/party.gd` (the one function)
- `tests/acceptance/test_391_every_party_measured.gd`
- `docs/guides/simulation.md`, `docs/architecture.md`, `CLAUDE.md` (the row)
- `specs/391-every-party-measured/`

## Open questions

None.
