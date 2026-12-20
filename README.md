# NeuroTrace

An interactive neurotoxicology simulation, built as an educational exercise.

You are the consulting physician. A patient tells you a story, you decide what to
investigate, the hospital team acts on your recommendations, and at the end you
must explain how a change in the nervous system accounts for what you observed.

**This is an educational simulation.** The patient is fictional. The medical
content has not been reviewed by a clinician. It must not be used to store real
patient information and it does not offer medical advice.

## Running it

Godot 4.8 with GDScript. No network, no database, no external services.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

The window opens on the chart of case c01, "The morning headache".

## Running the tests

```bash
bash scripts/test.sh
```

This runs a headless GDScript suite over `res://tests/test_*.gd` and exits
non-zero on any failure. It performs a project scan first, because a newly added
`class_name` is only visible to a `--script` run after the class cache is rebuilt.

The suite covers the domain layer (conditions, timeline, state, effects,
transaction order, rubric), the authored replay fixtures for the design
document's main and adverse branches, and the workstation and its panels.

## What is in here

| Directory | Contents |
|---|---|
| `domain/` | Session, commands, conditions, effects, event queue, rubric, loader. No scene, no rendering, no input. |
| `content/cases/c01/` | The case: manifest, facts, dialogue, investigations, hypotheses, rules, mechanism, outcomes, rubric, portrait. |
| `content/shared/` | Glossary and references shared by cases. |
| `ui/` | Workstation scene and its panels. |
| `models/` | The mechanism schematic drawn from authored steps. |
| `tests/` | Headless suite and replay fixtures. |
| `docs/` | The design record and the implementation plan. |
| `Doc/` | The original design document and the MVP scope. |

## How the simulation works

Every mutating request is a command carrying an attempt id, a unique request id,
the revision the panel was drawn from, a type and typed arguments. `CaseSession`
validates it, works on a copy, applies start effects, delivers scheduled events
through the target tick in order, applies completion effects, settles one-shot
rules, and only then commits and increments the revision once. A failure discards
the copy, so a rejected command leaves the state exactly as it was.

Time advances by committed actions. Reading, scrolling and stepping through the
mechanism diagram are free. Simulated ticks carry no clinical duration; they are
a way of modelling the cost of doing one thing instead of another.

The budget is advisory. Going over it shows a warning and never disables a
control, and the **Alert team** button is on every screen at all times.

## Adding a case

A case is a directory of nine UTF-8 JSON files, read by `CaseLoader`:

`manifest.json`, `facts.json`, `dialogue.json`, `investigations.json`,
`hypotheses.json`, `rules.json`, `mechanism.json`, `outcomes.json`,
`rubric.json`.

`CaseLoader.load_case(dir)` validates before play and reports every problem it
can see, naming the record and the field. It rejects duplicate ids, unknown
references, negative costs or delays, a missing fallback outcome, a rubric whose
items do not sum to 100, and a mechanism prediction without exactly one correct
choice. Adding a patient should need new content and new fixtures, not new code.

Then point `CASE_PATH` in `ui/workstation.gd` at the new directory.

## Provenance

`Doc/NeuroTrace-Software-Design.md` is the software design. `Doc/mvp.md` limits
this build to one complete consultation. What was kept, cut and decided is
recorded in `docs/superpowers/specs/2026-12-20-neurotrace-mvp-design.md`, and the
task-by-task record is `docs/superpowers/plans/2026-12-20-neurotrace-mvp.md`.
