"""devkit/suite.py: what the GUT test scripts are held to."""

from __future__ import annotations

import json
import unittest

from devkit import suite
from devkit.tree import Tree
from tests.support import A_TEST, BASE

WRITES = "extends ColonyTest\n## Writes a file under user://.\n\nvar _path: String = save_path()\n"
CLEANS = "\n\nfunc after_all() -> void:\n\tpass\n"
SCRIPT = "tests/unit/test_a.gd"
COPIES = ("tests/unit/test_one.gd", "tests/unit/test_two.gd", "tests/acceptance/test_three.gd")
HELPER = A_TEST + "\n\nstatic func _helper() -> void:\n\tpass\n"


class CleaningUp(unittest.TestCase):
    def test_a_script_that_writes_files_needs_an_after_all(self) -> None:
        problems = suite.clean_up_problems(Tree({SCRIPT: WRITES}))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(SCRIPT, problems[0])
        self.assertIn("after_all", problems[0])
        self.assertEqual(suite.clean_up_problems(Tree({SCRIPT: WRITES + CLEANS})), [])

    def test_or_a_base_that_has_one(self) -> None:
        by_name = WRITES.replace("ColonyTest", "MadeUpBase")
        by_path = WRITES.replace("ColonyTest", '"res://tests/unit/a_test_base.gd"')
        base = "class_name MadeUpBase\nextends ColonyTest\n"
        for text in (by_name, by_path):
            tree = {SCRIPT: text, "tests/unit/a_test_base.gd": base + CLEANS}
            self.assertEqual(suite.clean_up_problems(Tree(tree)), [])
            tree["tests/unit/a_test_base.gd"] = base
            self.assertEqual(len(suite.clean_up_problems(Tree(tree))), 1, "a base without one")

    def test_the_base_hands_out_the_paths(self) -> None:
        own = 'var _own: String = "user://made_up_%d.save" % OS.get_process_id()\n'
        problems = suite.own_path_problems(Tree({SCRIPT: WRITES + own, suite.BASE: BASE + own}))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(f"{SCRIPT}:5:", problems[0])
        self.assertIn("save_path", problems[0])

        asserts = 'func test_b() -> void:\n\tassert_eq({0}, "user://c.save")\n'
        default = Tree({SCRIPT: WRITES + asserts.format("SaveStore.DEFAULT_PATH")})
        self.assertEqual(suite.own_path_problems(default), [], "a game class's own default")
        path = Tree({SCRIPT: WRITES + asserts.format("_path")})
        self.assertEqual(len(suite.own_path_problems(path)), 1, "not any assertion")


class OneBase(unittest.TestCase):
    TREE = {
        suite.BASE: BASE,
        "tests/support/a_fixture.gd": "extends ColonyTest\n",
        "tests/unit/test_direct.gd": A_TEST,
        "tests/acceptance/test_on_a_fixture.gd": 'extends "res://tests/support/a_fixture.gd"\n',
        "tests/acceptance/a_test_base.gd": '## A base.\nextends "res://tests/support/a_fixture.gd"\n',
        "tests/acceptance/test_on_a_base.gd": 'extends "res://tests/acceptance/a_test_base.gd"\n',
    }

    def test_every_script_reaches_it(self) -> None:
        self.assertEqual(suite.base_problems(Tree(self.TREE)), [], "by name, a fixture, a base")
        off = {
            "tests/unit/test_off.gd": "extends GutTest\n",
            "tests/acceptance/off_test_base.gd": "## A base.\nextends GutTest\n",
            "tests/acceptance/test_far_off.gd": 'extends "res://tests/acceptance/off_test_base.gd"\n',
        }
        problems = suite.base_problems(Tree({**self.TREE, **off}))
        where = [problem.split(": ")[0] for problem in problems]
        self.assertEqual(
            where,
            [
                "tests/acceptance/off_test_base.gd:2",
                "tests/acceptance/test_far_off.gd:1",
                "tests/unit/test_off.gd:1",
            ],
        )
        for problem in problems:
            self.assertIn("ColonyTest", problem, "it says what to do instead")


class Helpers(unittest.TestCase):
    def tree(self, *scripts: str, allowed: list[str] | None = None, reason: str = "differ") -> Tree:
        texts = {script: HELPER for script in scripts}
        if allowed is not None:
            entry = {"_helper": {"reason": reason, "scripts": allowed}}
            texts[suite.LOCAL_HELPERS] = json.dumps(entry)
        return Tree(texts)

    def test_a_third_copy_is_named(self) -> None:
        self.assertEqual(suite.helper_problems(self.tree(*COPIES[:2])), [], "two are allowed")
        problems = suite.helper_problems(self.tree(*COPIES))
        self.assertEqual(len(problems), 1, problems)
        for word in ("_helper", *COPIES):
            self.assertIn(word, problems[0])

    def test_gut_s_hooks_and_the_tests_are_every_script_s_own(self) -> None:
        hooks = "".join(f"\n\nfunc {hook}() -> void:\n\tpass\n" for hook in suite.HOOKS)
        self.assertEqual(suite.helper_problems(Tree({each: A_TEST + hooks for each in COPIES})), [])

    def test_an_override_of_a_base_s_helper_is_not_a_copy(self) -> None:
        base = "tests/support/a_fixture.gd"
        by_path = HELPER.replace("extends ColonyTest", f'extends "res://{base}"')
        by_name = HELPER.replace("extends ColonyTest", "extends AFixture")
        texts = {base: "class_name AFixture\n" + HELPER, COPIES[0]: by_path, COPIES[1]: by_name}
        self.assertEqual(suite.helper_problems(Tree({**texts, COPIES[2]: by_name})), [])
        problems = suite.helper_problems(Tree({**texts, COPIES[2]: HELPER, "tests/unit/b.gd": HELPER}))
        self.assertEqual(len(problems), 1, "the base's and two of their own")
        self.assertNotIn(COPIES[0], problems[0])

    def test_a_name_may_be_allowed_in_the_scripts_it_lists(self) -> None:
        listed = list(COPIES)
        self.assertEqual(suite.helper_problems(self.tree(*COPIES, allowed=listed)), [])
        fourth = "tests/unit/test_four.gd"
        problems = suite.helper_problems(self.tree(*COPIES, fourth, allowed=listed))
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(fourth, problems[0], "a fourth is a copy like any other")
        self.assertNotIn(COPIES[0], problems[0])

    def test_an_allowance_no_longer_needed_is_named(self) -> None:
        listed = list(COPIES)
        self.assertEqual(suite.allowed_helper_problems(self.tree(*COPIES, allowed=listed)), [])
        for tree, why in (
            (self.tree(*COPIES[:2], allowed=listed), "is not defined in tests/acceptance/test_three"),
            (self.tree(*COPIES[:2], allowed=listed[:2]), "more than 2 scripts"),
            (self.tree(*COPIES, allowed=listed, reason=" "), "needs a reason"),
        ):
            problems = suite.allowed_helper_problems(tree)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn(why, problems[0])
