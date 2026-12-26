"""What `python tools/dev.py` is made of, a module for each job. Standard library only.

| To add a...                      | Add                                                          |
|----------------------------------|--------------------------------------------------------------|
| command                          | a function `add_to(commands)`, named in `dev.py`'s COMMANDS   |
| step of `check`                  | a function that returns its summary, a row of `steps.STEPS`  |
| rule about what a script may say | a row of `rules.RULES`, an example in `tests/test_rules.py`  |
| check on the whole tree          | a function of a `Tree`, named in `harness.CHECKS`            |
| cap on a script's size           | a row of `caps.CAPS`                                         |
| option of `sim`                  | a row of `sim.OPTIONS`, read in `godot/run_sim.gd`           |

A module calls another's functions through it (`shell.run`, never `from .shell import run`), so a
test that puts something in the place of one does it once, for every caller.
"""
