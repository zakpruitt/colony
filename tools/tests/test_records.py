"""devkit/records.py: the numbers taken from the game, asked for, taken again and told apart."""

from __future__ import annotations

import os
import unittest
from pathlib import Path
from unittest import mock

from devkit import gut, records, shell
from devkit.tree import Tree
from tests.support import TempFolder, command

ASKS = "extends ColonyTest\n\n\nfunc test_a() -> void:\n\tassert_as_recorded(&\"slime\", 3)\n"
WALK = "tests/unit/test_walk.gd"
KEPT = "tests/recorded/test_walk.json"


class WhoAsks(unittest.TestCase):
    def test_a_script_and_its_record_go_together(self) -> None:
        texts = {
            WALK: ASKS,
            KEPT: "{}\n",
            "tests/unit/test_other.gd": "# assert_as_recorded(\nextends ColonyTest\n",
            "tests/colony_test.gd": "func assert_as_recorded(what: String) -> void:\n\tpass\n",
        }
        self.assertEqual(records.scripts_of(Tree(texts)), [WALK], "in code, and in a test")
        self.assertEqual(records.problems(Tree(texts)), [])

        texts["tests/recorded/test_gone.json"] = texts.pop(KEPT)
        first, second = records.problems(Tree(texts))
        self.assertIn(f"{WALK}: nothing is on record", first)
        self.assertIn("record --only=test_walk", first)
        self.assertIn("tests/recorded/test_gone.json: no test asks", second)

    def test_a_decimal_is_printed_alike_on_every_machine(self) -> None:
        texts = {WALK: ASKS + '\tprint("%.2f" % 0.125)\n', KEPT: "{}\n"}
        (problem,) = records.problems(Tree(texts))
        self.assertIn(f"{WALK}:6: a decimal goes on record through Recorded.decimal", problem)
        texts[WALK] = ASKS + '\t# Not "%.2f".\n\tprint("%d %s" % [3, Recorded.decimal(0.125, 2)])\n'
        self.assertEqual(records.problems(Tree(texts)), [])

    def test_the_game_and_the_command_mean_the_same_place(self) -> None:
        recorded = (shell.ROOT / "tests/support/recorded.gd").read_text(encoding="utf-8")
        self.assertIn(f'FOLDER: String = "res://{records.FOLDER}"', recorded)
        self.assertIn(f'WRITING: String = "{records.WRITING}"', recorded)


class TakingThem(TempFolder):
    """The command with a stand-in for the run, which writes what the scripts would."""

    def take(self, wrote: dict[str, str], failure: str = "") -> list[str]:
        def run(scripts: list[str]) -> None:
            self.assertEqual(scripts, [WALK])
            self.assertEqual(os.environ.get(records.WRITING), "1", "the scripts are to write")
            self.assertFalse((self.root / KEPT).exists(), "on a clean page")
            for path, text in wrote.items():
                self.write(path, text)
            if failure:
                raise shell.StepFailed(failure)

        with mock.patch.object(gut, "run", run):
            try:
                return records.take([WALK], self.root)
            finally:
                self.assertNotIn(records.WRITING, os.environ, "and no run after it is")

    def test_it_says_what_moved(self) -> None:
        self.write(KEPT, '{"slime": 3, "imp": [1, 2], "bat": 5}')
        said = self.take({KEPT: '{"slime": 4, "imp": [1, 2], "wisp": 9}'})
        self.assertEqual(said, ["test_walk: moved: slime; new: wisp; gone: bat (3 on record)"])
        said = self.take({KEPT: '{"slime": 4, "imp": [1, 2], "wisp": 9}'})
        self.assertEqual(said, ["test_walk: as recorded (3 on record)"])

    def test_the_first_time_all_of_it_is_new(self) -> None:
        self.assertEqual(self.take({KEPT: '{"imp": 1}'}), ["test_walk: new: imp (1 on record)"])

    def test_a_run_that_fails_before_it_writes_loses_nothing(self) -> None:
        self.write(KEPT, '{"slime": 3}')
        with self.assertRaises(shell.StepFailed):
            self.take({}, "it does not compile")
        self.assertEqual((self.root / KEPT).read_text(encoding="utf-8"), '{"slime": 3}')

    def test_the_command_takes_those_that_are_named(self) -> None:
        asked = [Path(script).stem for script in records.scripts_of(Tree.at(shell.ROOT))]
        self.assertGreater(len(asked), 1)
        taken: list[str] = []
        with mock.patch.object(records, "take", lambda scripts: taken.extend(scripts) or ["said"]):
            code, text = command("record", f"--only={asked[0]}")
            self.assertEqual((code, text, len(taken)), (0, "said\n", 1))
            taken.clear()
            self.assertEqual(command("record")[0], 0)
            self.assertEqual([Path(script).stem for script in taken], asked)
            code, text = command("record", "--only=tset_walk")
        self.assertEqual(code, 1)
        self.assertIn("matches no script that holds a record", text)
