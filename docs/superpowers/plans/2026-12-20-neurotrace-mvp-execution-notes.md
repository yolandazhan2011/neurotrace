# NeuroTrace MVP — execution notes

Decisions taken while executing `2026-12-20-neurotrace-mvp.md` in one session on
branch `feat/neurotrace-mvp`. The plan was written before the code; where the
plan and the spec disagreed, the spec won and the difference is recorded here.

Each entry is a ruling with its cost if wrong, so a later reader can tell a
considered deviation from a slip.

## Environment

- git 2.21 on this machine: no `git switch`, no `git init -b`, no
  `git branch --show-current`. Use `git checkout -b`, `git rev-parse
  --abbrev-ref HEAD`.
- The repository had no git identity. A repo-local `user.name`/`user.email` was
  set to the OS user so commits were possible.
- Godot 4.8.stable at `/Applications/Godot.app/Contents/MacOS/Godot`.

## Test harness

- **Tests assert through `Harness` (`ok`/`eq`), not GDScript `assert`.** A failed
  `assert` aborts the whole headless process and would hide every later test.
  *Cost if wrong:* assertion messages read differently from the plan's snippets.
- **`bash scripts/test.sh` is the suite command** — it runs `--import` before
  `--script`. `class_name` globals resolve from
  `res://.godot/global_script_class_cache.cfg`, which only a project scan writes,
  so a bare `--script` run cannot see a newly added class.
  *Cost if wrong:* one extra scan per run.
- Test files extend `tests/case.gd` (`class_name TestCase`) to receive a
  per-test `Harness`. *Cost if wrong:* one extra base file.

## Contract shapes

- **`CaseLoader.validate` takes the authored-file shape**, and `load_case`
  normalises `dialogue` to `actions` before validating. The plan had `validate`
  reading `actions` while the loader keyed on the file name `dialogue.json`.
  *Cost if wrong:* one aliasing line.
- **`outcomes` stays an ordered array and `rubric` stays `{"items": [...]}`.**
  Both carry meaning in their order, and the plan's own rubric step reads
  `case.rubric.items`. *Cost if wrong:* a lookup convenience.
- **A `selected` predicate may name a fact id or a plan option id.** The evidence
  list holds facts; the plan's validator allowed plan options only and rejected
  three authored rubric items. *Cost if wrong:* evidence selections are no longer
  type-checked.

## Behaviour

- **A takeover ends the consultation at that tick** — phase becomes Review, and
  the outcome and rubric resolve immediately, per §4.3 "Handover or mandatory
  team takeover → Review". The adverse path therefore has no submit step and its
  total is whatever the plan held when the team took over (10), not a capped 59.
  *Cost if wrong:* the missed-alert branch reports a low score rather than a
  capped high one.
- **The takeover effect also sets a `takeover` flag.** Conditions cannot read
  `urgency`, and the alert record's `when` is `not has_flag takeover`.
  *Cost if wrong:* an alert could be issued after the team has assumed care.
- **The rubric's `capped` means "a critical item was missed",** with
  `total = min(raw_total, cap)`. An untouched attempt therefore reports capped at
  10/100 rather than uncapped. The alternative — capping only when the raw total
  exceeds the cap — hides a critical miss on a low-scoring path.
  *Cost if wrong:* the review shows a safety banner on low scores too, which is
  the honest reading of §6.1.
- **`c01.rb_others` keys on the chosen intervention `c01.plan_household_check`,
  not on a flag the alert would set.** Otherwise alerting would satisfy
  "identify other potentially affected people" for free and the item would stop
  measuring a decision. *Cost if wrong:* 5 safety points hinge on one checkbox.
- **Plan list fields toggle** on each `plan` command, and the first mechanism
  prediction is locked (a second `predict` is refused).
  *Cost if wrong:* the plan panel has no way to clear a checkbox.
- **`PanelBase` carries a `restart_requested` signal** bound by the workstation
  to `restart()`, so the review screen can start a fresh attempt without reaching
  upward through the tree. *Cost if wrong:* one signal.

## Presentation

- **The static chrome lives in `workstation.tscn`; only the panels are built in
  code.** `%UniqueName` resolution needs the owner registration that a
  runtime-built node does not have. *Cost if wrong:* one hand-written scene file.
- **Unavailable controls are built and hidden, never freed and rebuilt.** Freeing
  the button that is currently emitting `pressed` is undefined behaviour.
  `PanelBase.send` re-renders after a commit, so a panel works standalone in a
  test as well as mounted.
- **`PanelBase` keeps a `_syncing` guard** around programmatic widget assignment:
  assigning `BaseButton.button_pressed` emits `toggled`, which would re-send the
  plan command the refresh is rendering. *Cost if wrong:* a refresh loop.
- **Order buttons carry `set_meta("investigation", id)` and a dot-free node
  name** — Godot strips `.` from `Node.name`, so a node-name lookup cannot
  address `c01.order_cohb`.
- **The mechanism diagram is a `Control` that draws itself from a step index**
  (`res://models/energy_supply.gd`), not authored art. No art exists in the
  repository; the step texts carry the content and the drawing has a text caption.
  *Cost if wrong:* the visual is a schematic, not an illustrated demonstration.

## Known noise

Freeing a workstation that holds the imported SVG portrait prints an
engine-level `_free_rids` / "RIDs were leaked" line at shutdown under
`--headless`, and `--quit-after` produces more of the same by skipping graceful
shutdown. Neither is a script error; both were left alone.

## Final review

One fresh-context review of the whole branch (`5deec10..4f16878`) found no
Critical, Important or Minor findings. It checked the five input classes the plan
listed (stale revision, duplicate request id, one fact via two routes,
result-versus-takeover on one tick, advance on an empty queue) against the code
as well as the tests, and confirmed each. No fix pass was needed.
