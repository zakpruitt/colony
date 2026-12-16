"""Spec 244's measure: each row of `dev.py sim --series` counts the resources gathered so far.

R3 weighs the embers a party holds against what it has gathered by then, so a row holds
`resources_gathered`, by id: every resource the party was given since the run began, what it holds
plus what it has paid.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import ROOT, run_sim

RESOURCES = {"clay", "embers", "glowcaps", "old_bones"}
# Three real hours: the Colony's first ranks, which ask of every resource, are bought by then.
RUN = (
    "--seed=1",
    "--minutes=270",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--travel",
    "--series=30",
)


class ResourcesGatheredTest(unittest.TestCase):
    def test_r3_rows_count_the_resources_gathered(self) -> None:
        self.assertTrue((ROOT / "tools" / "godot" / "sim_series.gd").exists())
        rows = run_sim(*RUN)["series"]
        self.assertEqual(len(rows), 9)
        before = {name: 0 for name in RESOURCES}
        for i, row in enumerate(rows):
            gathered = row["resources_gathered"]
            self.assertEqual(set(gathered), RESOURCES, f"row {i}'s resources")
            for name in RESOURCES:
                self.assertGreaterEqual(gathered[name], before[name], f"{name} never falls")
                self.assertGreaterEqual(
                    gathered[name], row["resources"][name], f"row {i}: {name} held"
                )
            before = gathered
        last = rows[-1]
        self.assertGreater(sum(last["resources_gathered"].values()), 0, "something gathered")
        spent = [
            name
            for name in RESOURCES
            if last["resources_gathered"][name] > last["resources"][name]
        ]
        self.assertTrue(spent, "a rank paid in resources shows as gathered and not held")


if __name__ == "__main__":
    unittest.main()
