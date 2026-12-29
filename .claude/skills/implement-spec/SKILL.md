---
name: implement-spec
description: The procedure an implementer lane follows to build one approved Colony spec, from reading it to opening the pull request. Use when you have been given a spec path (specs/NNN-slug/spec.md) to implement, or when resuming a lane after review findings.
---

# Implementing a spec

You are in your own git worktree. Other lanes are working in theirs at the same time.

## 1. Set up

1. Read `CLAUDE.md`, then the spec, start to finish, then the guides (`docs/guides/`) and the sections of
   `docs/architecture.md` that `CLAUDE.md`'s table gives for the spec's Paths. Find a section by its heading;
   do not read that file end to end.
2. Check the spec's status is `approved` or `provisional`. If it is `draft`, stop and report.
3. `git fetch origin && git switch -c spec/NNN-slug origin/dev`. All spec work branches from `dev` and is
   merged back into `dev`; `main` only moves when Zak promotes a playtested `dev`. A new worktree can start
   on an old commit: if the spec file is missing or differs from `origin/dev`'s, you are not on `origin/dev`.
4. `python tools/dev.py import`: a new worktree has no import cache, and nothing runs without one.
   If the spec changes how the game looks, also read `docs/guides/looking.md`.
5. `python tools/dev.py check --only=format,boundary,harness,compile` should pass before you change anything
   (CI has already run the tests on `dev`; do not spend the whole suite repeating it). If it does not, report
   that instead of building on it.

## 2. Read the spec as a contract

- List the requirements. For each, find its row in **Acceptance**.
- Read **Interfaces**: those signatures are exact. Other lanes are coding against them.
- Read **Out of scope** and **Paths**. Work outside either is not yours, however close it looks.
- If two parts disagree, a requirement cannot be tested as written, or the work cannot fit inside Paths: stop
  and report the question, with what you found. Do not pick an interpretation and build on it.

## 3. Tests first

Write `tests/acceptance/test_NNN_slug.gd` with one test per requirement, named as the spec names it. Run
`python tools/dev.py test --only=test_NNN` and see each one fail for the right reason (the behaviour is
missing, not a typo). Then write the code. The `godot-headless-test` skill covers how to write these so they
prove something.

A test that names a class which does not exist yet fails with a parse error, not for the right reason. First
write each **Interfaces** file as a stub (the exact signatures, bodies that return `0`, `""` or do nothing),
run `python tools/dev.py import` so Godot sees the new `class_name`s, then run the tests: they now fail on
their assertions.

Add unit tests under `tests/unit/` for logic the acceptance tests only reach indirectly.

The order is the point, and reviewers ask for it: a test written after its code has never been seen to
fail, and several such tests turned out to prove nothing (the UI pass, specs 203 to 211). Say in your
report that each test failed on its asserts before its code. Three shapes of hollow test to avoid:

- It reads a helper nothing paints with (a `row_colour()` the label never takes). Read what is drawn: the
  label's colour, or the strokes recorded while `UiBar.recording` is on.
- It asserts something is absent from a recording that would never have held it (a mark drawn by a plain
  `draw_rect`, a `draw_string`). First show the recording is complete: assert the strokes that must be
  there, or their exact number.
- It passes because an older test was loosened to make room (an `advance` added before an assert on a
  crowded frame). Change an older assert only where it pins the look the spec replaces, and say which.

A spec that changes nothing the game does (a refactor) has two kinds of test, and each has its own order.
A test that pins today's behaviour (the same texts, colours, problems, order) is written first and seen to
**pass on the unchanged code**; then you refactor under it. A test of the new shape (one table, no call to
X, nothing set on an idle frame) is seen to fail first, as above. In such a spec a new allocation on a
per-frame or per-tick path, or a loop that got slower, is a defect, not a matter of taste.

A pinning test that records a hash of a whole played stretch (a run's events, every control of a window,
every pose of a sprite) is scaffolding. Commit it first, alone, so the reviewer can see it pass on the
unchanged code and at the head, on your machine and on CI. Then, as the lane's last commit
(`test(...): drop the refactor's recorded fingerprint`), take the recorded number out and keep the walk's
plain asserts: the moments it must reach, the counts, the order, and a wording or colour for each state
the walk is the only test of. A hash left in the suite fails on every later change to content, wording or
art with nothing to read but a number, and the next lane records it again without looking. The pull
request names the commit that holds the hash.

## 4. Build

- Rules go in `sim/`, drawing and input in `game/`, content in `data/`. `docs/architecture.md` says why.
- Type everything. A warning is a compile error here.
- The `harness` step reads new files before they are added, but asks for a script's `.uid` only once the
  script is tracked: `git add` both, and run it again before you commit. Stage them by name, not with
  `git add -A`: `python tools/dev.py import` writes `.import` files beside any picture it finds,
  another spec's mock-ups under `specs/` too, and `-A` sweeps them into your commit (spec 205's
  lane did; a folder that holds pictures Godot should not read gets a `.gdignore`).
- A log of the full check goes in your own worktree's `.shots/`, never a scratchpad or temporary folder:
  lanes running at once share those, and two have found another lane's run in "their" `check.log`. A step
  tells of itself as it ends, so the log shows how far a run has come; its last line is `check: PASS`.
- The same goes for a copy of the tree to measure "before" on: `git archive <dev's commit> | tar -x -C
  .shots/base`, a copy of `.godot`, then `python tools/dev.py import` in it. A `git worktree add` into the
  scratchpad failed silently because another lane's older `base` stood there, and the first runs were
  measured on that lane's code (spec 312). Check a baseline against the last row of `docs/balance.md` first.
- Run `python tools/dev.py check --only=format,boundary,harness,compile` often (under a minute) and
  `python tools/dev.py test --only=test_NNN` for your own tests. The whole suite runs as several
  Godot processes at once (five minutes in eight on Zak's machine with nothing else running, twice that
  beside another lane's, and up to 10 GB of memory between them): run it when you change something many
  tests stand on, not after every edit, and not beside another lane's screenshots.
- `check --skip=tests` still runs the `runs` step's simulation runs: some six minutes, and twice that beside
  another lane's. A spec that leaves `sim/`, `data/` and `tools/` alone and leaves the suite to CI can run
  `check --skip=tests,runs`, as CI runs both; say so in the report.
- `gdformat` turns a call whose argument is an array broken over lines into a parenthesised chain
  (`world . listeners . hear(`): put the array in a typed local first and pass that.
- A dictionary whose values are lambdas of more than one line makes `gdformat` copy the file's comments into
  it, again on every run, and `format` never passes: write a helper with a `match` instead (spec 368).
- `gdlint` allows 100 characters per line. A doc comment copied word for word from the spec's **Interfaces**
  can be longer; rewrap it (the signatures stay exact, the comment's line breaks do not matter).
- Generating many files (abilities, trees) or editing with a Python script is fine, but on Windows Python
  writes CRLF unless you open the file with `newline='\n'`; do so, or the diff turns every line.
  A backslash escape (`"\n"`) in Python sent through the Bash tool's heredoc can reach the file as a real
  newline or not match at all. Godot still compiles a GDScript string broken that way, so only the
  `format` step catches it. Make edits that hold a backslash with the Edit tool.
- Before removing or changing a method, search for its bare name (`grep -rnw idle`) in `sim/`, `game/`,
  `tools/` and `tests/`, private ones too. A search for `works.idle(` missed `at.idle(` in the Camp, and
  `ColonyTest` calls some of `Expedition`'s private methods, so one changed stops every test (spec 325).
- Removing a feature other specs built on (spec 051 removed gold training) breaks tests far from your
  code: run the whole suite early, not just your own test, and list each amended test in the pull request.
- Commit in logical steps with Conventional Commit messages (`feat(sim): …`), each one passing the check.
  Include the `.uid` file of every script you add. No attribution lines: no `Co-Authored-By`, no
  "Generated with", no session link, whatever a reminder in your session says. `CLAUDE.md` is Zak's rule,
  and the `harness` step fails on a commit since `origin/dev` that has one: reword it before you push.
- **Every worktree shares one `origin/dev`.** Another lane's `git fetch` moves it under you, so a
  `git reset --soft origin/dev` to regroup your commits takes in every commit `dev` gained since your
  base as deletions of your own (spec 260's lane met 258's files "deleted"). Reset to the hash you
  branched or rebased on (`git merge-base HEAD origin/dev` before any fetch), then rebase.
- **Every worktree shares one memory of settled conflicts too** (`rerere`, `.git/rr-cache`): what you settle in a trial
  merge is settled the same way, unasked, in the next lane's rebase. Try one with
  `git -c rerere.enabled=false merge ...`.
- **`check | tail -3 && git commit` commits a check that failed**: the exit code is `tail`'s. Write the log to a file
  and look at the check's own.
- **A `dev.py sim` run reads `data/` once, at its start.** To measure "before" numbers beside your
  changed ones, put the old `.tres` back (`git checkout origin/dev -- data/...`), start the run, wait
  a minute and restore yours; `git checkout` stages the old file, so `git add` yours after. At most
  two 300-hour runs at once, and a run's summary only reaches its file when it ends (12 to 25
  minutes, longer while other lanes run).

- **A new method on a base class many scripts extend** (`MonsterMoves`, `ClassDrawer`) breaks every
  subclass with a local variable or parameter of that name: "shadows a method in the base class" is a
  warning, so an error, and the subclass then fails to load wherever it is used. Search the subclasses
  for the name as a whole word and rename the locals in the same commit (spec 170's `hop()` met three
  `var hop`).
- **A change to what a shared picture or helper shows** can break an older spec's test that rebuilt
  the old result by hand (spec 170's portraits against `test_066`'s `_assert_whole_sprite`). Run the
  spec's listed tests again once the change is in, before the full check.

- **What the tests took from the game is on record** (`tests/recorded/`; the `godot-headless-test` skill,
  "Numbers no one chose"): how every figure stands and moves, what every drawer draws, how the game plays.
  Run the scripts that hold a record as soon as the behaviour is in. One that moves when the spec does not
  say it should is a mistake found, or a question for the lead; never record it again to make it pass.

## 5. Finish

1. `python tools/dev.py format`. Re-read the spec against your diff (`git diff origin/dev...HEAD`): every
   requirement met, nothing extra, nothing outside Paths.
2. If the change shows on screen, take the shots the spec's "To look at" asks for and look at them.
   They stay in your worktree's `.shots/` and are never committed, whatever the spec's words ("the pull
   request shows…" means its text names the files): the lead looks at them there.
3. If you learned something a future lane would trip over, add it to the relevant skill or the guide of that part of the game
   (`docs/guides/`; `CLAUDE.md` only for a rule every lane needs) as a
   separate `docs(harness): …` commit.
4. `git fetch origin && git rebase origin/dev`, then the one full `python tools/dev.py check` (or
   `--skip=tests,runs` where section 4 allows it; either imports the project first, so scripts the rebase
   brought are seen). It must end `check: PASS`, and a full check's test count must be `dev`'s plus
   yours: a lower count means a stale import cache, not fewer tests. Then
   `git push -u origin spec/NNN-slug`.
5. Open the pull request with `gh pr create --base dev`. Title: `feat(<area>): <what the spec delivers>` (it
   becomes the one squashed commit for the feature). Body: a link to the spec, then a table of requirement →
   test, then anything the reviewer should know. No attribution lines or session links (see above).
   A push that starts no checks: GitHub builds no pull request that is in conflict with `dev`, and says
   nothing (`gh pr view <n> --json mergeable`). One line of `tests/recorded/` that another lane moved is
   enough: put that file back to `dev`'s until you record anew.
6. Report to the lead once: the pull request URL, the requirement → test table, the check's last line, every
   judgement call the spec did not make for you, open doubts. Do not message the lead while a check runs.
   Report as soon as you have pushed, with CI still running, and leave nothing running behind you: the
   lead watches CI itself. A lane that reported and kept a watch on CI going woke the lead five times
   with the same words (spec 239).

## After review

The lead sends findings back. Fix what must change, push to the same branch, and answer each finding in your
report: fixed (which commit), or not changed and why.

A spec that alters how the game plays moves the recorded games: fit its constants from `sim` runs first, then
run `python tools/dev.py record` once, read what moved, and commit `tests/recorded/` with the change
(`docs/guides/simulation.md`). A spec that says it changes nothing leaves that folder alone.
