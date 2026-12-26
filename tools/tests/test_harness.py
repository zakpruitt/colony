"""devkit/harness.py: the step reads the whole tree and fails on what any of its checks finds."""

from __future__ import annotations

import contextlib
import io
import unittest

from devkit import caps, harness, rules, shell
from devkit.tree import Tree
from tests.support import A_TEST, BASE, TempRepo


class Uids(unittest.TestCase):
    def test_a_script_tracked_without_its_uid_is_named(self) -> None:
        tree = Tree({"game/a.gd": "", "game/a.gd.uid": "", "game/b.gd": ""})
        problems = harness.uid_problems(tree)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/b.gd", problems[0])
        self.assertIn("b.gd.uid", problems[0])

        # The uid is there, and not in git: this is what CI would say of it.
        texts = {"game/b.gd": "", "game/b.gd.uid": ""}
        self.assertEqual(len(harness.uid_problems(Tree(texts, tracked={"game/b.gd"}))), 1)
        self.assertEqual(harness.uid_problems(Tree(texts, tracked=set())), [], "nor is the script")


class Monsters(unittest.TestCase):
    def monster(self, monster_id: str) -> str:
        return f'[resource]\nid = &"{monster_id}"\ndisplay_name = "A Monster"\n'

    def test_one_with_no_script_is_named(self) -> None:
        tree = {
            "data/monsters/slime.tres": self.monster("slime"),
            "game/entities/monsters/slime_moves.gd": "extends MonsterMoves\n",
            "data/monsters/mire_toad.tres": self.monster("mire_toad"),
        }
        problems = harness.monster_problems(Tree(tree))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("mire_toad", problems[0])
        self.assertIn("game/entities/monsters/mire_toad_moves.gd", problems[0])

    def test_its_id_is_read_from_the_resource(self) -> None:
        tree = {
            "data/monsters/file_name.tres": self.monster("its_id"),
            "game/entities/monsters/file_name_moves.gd": "extends MonsterMoves\n",
        }
        problems = harness.monster_problems(Tree(tree))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("its_id_moves.gd", problems[0])


class Homes(unittest.TestCase):
    def test_a_home_that_is_gone_is_named(self) -> None:
        homes = sorted({home for rule in rules.RULES.values() for home in rule.homes})
        self.assertEqual(harness.home_problems(Tree(dict.fromkeys(homes, ""))), [])
        problems = harness.home_problems(Tree(dict.fromkeys(homes[1:], "")))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(homes[0], problems[0])

    def test_a_helper_that_left_its_home_is_named(self) -> None:
        homes = {home: "" for rule in rules.RULES.values() for home in rule.homes}
        home, names = "drawer_math.gd", rules.DRAWER_HELPERS["drawer_math.gd"]
        declared = [f"static func {name}(u: float) -> float:\n\treturn u\n" for name in names]
        homes[rules.DRAWERS + home] = "\n".join(declared)
        self.assertEqual(harness.home_problems(Tree(homes)), [])
        homes[rules.DRAWERS + home] = "\n".join(declared[1:])
        problems = harness.home_problems(Tree(homes))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(f"{home}: declares no {names[0]},", problems[0])


class Docs(unittest.TestCase):
    def test_a_constant_that_cannot_be_looked_up_is_named(self) -> None:
        tree = {
            "sim/a.gd": "class_name Walk\nconst PACE: float = 1.0\nconst _STEP: int = 2\n",
            "game/b.gd": "class_name Shown\n",
            harness.ARCHITECTURE: (
                "`Walk.PACE` tiles, as `Walk.State` and `SimEvent.Kind.HIT` say.\n"
                "`Walk._STEP` at a time, `Walk.GONE` at the end; `Shown.WIDE` is the view's.\n"
            ),
        }
        problems = harness.doc_problems(Tree(tree))
        self.assertEqual(len(problems), 2, problems)
        for problem, named in zip(problems, ("Walk._STEP", "Walk.GONE")):
            self.assertIn(f"{harness.ARCHITECTURE}:2: names {named},", problem)
        del tree[harness.ARCHITECTURE]
        self.assertEqual(harness.doc_problems(Tree(tree)), [], "no document, nothing named")


class TheStep(TempRepo):
    def step(self) -> tuple[str, str]:
        """What the step prints on this repository, and its summary."""
        printed = io.StringIO()
        with contextlib.redirect_stdout(printed):
            summary = harness.step(self.root)
        return printed.getvalue(), summary

    def setUp(self) -> None:
        super().setUp()
        # The scripts the tables name are there, and empty.
        named = [name for name in caps.CAPS if "*" not in name]
        named += [home for rule in rules.RULES.values() for home in rule.homes]
        for path in {*named, "tests/colony_test.gd"}:
            self.write(path, "")
            self.write(f"{path}.uid", "")
        self.write("tests/colony_test.gd", BASE)
        self.write("tests/unit/test_a.gd", A_TEST)
        self.write("tests/unit/test_a.gd.uid", "")
        self.git("add", ".")
        self.commit("feat: a clean tree")

    def test_a_clean_tree_passes_and_says_what_is_near_a_cap(self) -> None:
        self.track("game/big.gd", "extends Node\n" + "var a: int = 1\n" * 989)
        printed, summary = self.step()
        self.assertIn("near a cap: game/big.gd: 990 lines", printed)
        self.assertIn("1 near a lint cap", summary)
        self.assertIn("HEAD alone", printed, "with no origin/dev, the range read is named")
        self.git("update-ref", "refs/remotes/origin/dev", "HEAD")
        self.assertIn("origin/dev..HEAD", self.step()[0])

    def test_it_says_everything_that_is_wrong_at_once(self) -> None:
        wrong = {
            "tests/unit/test_a.gd": "extends GutTest\n# user://\n",
            "game/ui/a.gd": "extends Node\n\n\nfunc a() -> void:\n\tif key.echo:\n\t\tpass\n",
            "game/hud/hud.gd": "func a() -> void:\n" * 16,
            "sim/a.gd": "extends RefCounted\n# As spec 12 says.\n",
        }
        for path, text in wrong.items():
            self.track(path, text)
        self.track("game/no_uid.gd", "extends Node\n", uid=False)
        self.commit("feat: a change\n\nCo-Authored-By: Someone <someone@example.com>")
        with self.assertRaises(shell.StepFailed) as failed:
            self.step()
        problems = str(failed.exception)
        for word in (*wrong, "game/no_uid.gd", "after_all", "does not extend", "Co-Authored-By"):
            self.assertIn(word, problems)
