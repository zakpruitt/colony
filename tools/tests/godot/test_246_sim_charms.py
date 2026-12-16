"""Acceptance test for spec 246, R7: `python tools/dev.py sim --charms` has a hero wearing no
charm wear the first one found that nobody wears, `--charms=max` has the four wear the first four
charms at their highest rank from the start, and any other value is refused. The measured tables
(each run's areas and gold against none's over ten real hours) are the pull request's and
docs/balance.md's.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from test_sim_command import ROOT, run_sim


class SimCharmsTest(unittest.TestCase):
    def test_r7_charms_option(self) -> None:
        most = run_sim("--seed=1", "--minutes=1", "--charms=max")
        charms = most["charms"]
        first_four = {"jelly_bead": 15, "bat_ear": 15, "silk_knot": 15, "goblin_coin": 15}
        self.assertEqual(
            {key: charms["finds"][key] for key in first_four}, first_four, "at rank 5"
        )
        self.assertEqual(
            charms["worn"],
            {
                "knight": "jelly_bead",
                "rogue": "bat_ear",
                "mage": "silk_knot",
                "cleric": "goblin_coin",
            },
            "worn by the four from the start",
        )
        plain = run_sim("--seed=1", "--minutes=1")
        self.assertNotIn("charms", plain, "no charms without --charms")

        with tempfile.TemporaryDirectory() as folder:
            save = Path(folder) / "save.json"
            run_sim("--seed=2", "--minutes=1", f"--write-save={save}")
            data = json.loads(save.read_text(encoding="utf-8"))
            data["charms"] = {"finds": {"ogre_knuckle": 2, "bat_ear": 1}, "worn": {}}
            save.write_text(json.dumps(data), encoding="utf-8")
            worn = run_sim(f"--save={save}", "--minutes=1", "--charms")["charms"]["worn"]
        self.assertEqual(
            worn, {"knight": "bat_ear", "rogue": "ogre_knuckle"}, "the first found, in order"
        )

        done = subprocess.run(
            [sys.executable, str(ROOT / "tools" / "dev.py"), "sim", "--minutes=1", "--charms=most"],
            cwd=ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            encoding="utf-8",
            errors="replace",
            timeout=600,
        )
        self.assertNotEqual(done.returncode, 0, "another value is refused")
        self.assertIn("--charms is 'most', not on or max", done.stdout, "by name")


if __name__ == "__main__":
    unittest.main()
