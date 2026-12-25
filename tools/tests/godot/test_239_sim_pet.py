"""Acceptance test for spec 239, R6: `python tools/dev.py sim --pet=ID` gives the colony that pet
and sends it down with the party, and refuses a pet that is not one. The measured tables (each
pet's gold against none's over ten real hours) are the pull request's and docs/balance.md's.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import subprocess
import sys
import unittest

from test_sim_command import ROOT, run_sim


class SimPetTest(unittest.TestCase):
    def test_r6_pet_option(self) -> None:
        summary = run_sim("--seed=8", "--minutes=2", "--pet=singe")
        self.assertEqual(summary["pets"]["fielded"], "singe", "the pet goes down")
        self.assertIn("singe", summary["pets"]["found"], "the colony has it")
        plain = run_sim("--seed=8", "--minutes=2")
        self.assertNotIn("pets", plain, "no pets without --pet")
        done = subprocess.run(
            [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", "--minutes=1", "--pet=nope"],
            cwd=ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            encoding="utf-8",
            errors="replace",
            timeout=600,
        )
        self.assertNotEqual(done.returncode, 0, "an unknown pet is refused")
        self.assertIn("unknown pet 'nope'", done.stdout, "by name")


if __name__ == "__main__":
    unittest.main()
