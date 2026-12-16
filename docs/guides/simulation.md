# The simulation and its content

Read this before changing `sim/` or `data/`, or naming anything new.

- **The guardians are walls** (spec 224): a young party loses to them, and a beaten party is wary,
  keeping from the guardian for ten game minutes or a level. A test whose subject is not a
  guardian's strength but needs one beaten (a run past the first guardian, a guardian's kill)
  calls `WeakGuardians.lower(gut)` (`tests/support/`), which sets the four weak until that test
  ends (a `before_all` that lowers calls `WeakGuardians.restore()` itself); a test that sends a
  beaten party back at a guardian gives a guardian order first.

- **Old ids are banned words.** The moves-over tests (129, 136 to 139) fail on a removed ability's id in
  `sim/`, `game/`, `tools/` or `data/`, comments included (most as a whole word, such as `bomb`; 139 when
  quoted or joined by an underscore), and 140 fails on the path system's names. Run
  `test --only=test_129`, `test_13` and `test_140` after naming new things. A plain new id can be one of
  them (the Colony's first upgrades were to be `war_banner` and `bulwark`, both in test_139's `OLD_IDS`):
  a spec greps its new ids against `OLD_IDS` in those tests before it is approved.

- **A class the expedition holds that holds it back keeps it in a `WeakRef`**, as `QuestWork` and
  `BenchWork` do: otherwise `dev.py sim` ends with "N resources still in use at exit" while the
  GUT tests stay silent.
- **A new upgrade is listed in `tools/tests/godot/test_016_sim_upgrades.py`** (`UPGRADE_IDS`),
  which only the `tools` step runs: a spec that adds one names it in its Paths. A helper in
  `tests/support/` is not named like a loop variable its callers use (`row`): shadowing is an error.
