# NeuroTrace MVP — design decisions

**Date:** 2026-12-20 · **Status:** approved · **Approved by:** project owner, in session

## Intent

Build the first playable consultation described in section 1 of
`Doc/NeuroTrace-Software-Design.md`, cut down to the features listed in
`Doc/mvp.md`. A student plays a consulting physician, interviews Emily Foster,
decides what to investigate, can alert the hospital team at any moment, and must
then explain how a change in the nervous system accounts for what they observed.

`Doc/mvp.md` is the ceiling on features. `Doc/NeuroTrace-Software-Design.md` is
the shape of whatever fits inside that ceiling — where the two disagree on scope,
the MVP wins; where the MVP is silent, the design document decides.

## Goals

- One complete case (c01, carbon monoxide) from presentation to review.
- Content lives in external JSON; adding a second patient needs no code change.
- Deterministic outcomes. Re-running the same commands yields the same state.
- The domain layer runs headless, with no scene, no rendering and no input.

## Non-goals

Cases 02–06, campaign progression, save/load and recovery, hypothesis ranking
and evidence linking, guided/independent modes and hints, replay, the receptor
and nerve model scenes, video and audio examination, notebook export, any
network service, any AI-generated dialogue.

## Anti-goals

A game where spending less money scores better than keeping the patient safe; a
quiz that blocks the alert control; a patient who lies on a dice roll; medical
advice offered to a real person.

## Constraints

- Godot 4.8, GDScript, 2D, mouse-driven, offline, exported desktop build.
- Integer ticks and integer resource units. A tick has no clinical duration.
- All costs, delays and thresholds are teaching devices, not clinical guidance.
- The product identifies itself as an educational simulation.

## Decisions

### Architecture kept, scope narrowed

The domain layer follows sections 4.1–4.3 of the design document: `CaseSession`
owns mutable state, `Command` carries a revision guard and a request ID,
`Timeline` holds pending events, `RuleEvaluator`/`condition.gd` are stateless,
`RubricEvaluator` derives the review from a frozen attempt. The transaction order
of section 4.3 is implemented as written, including the mid-action takeover stop
and the rollback-on-failure rule.

Dropped from the design document for this build: `SaveStore` (MVP defers
save/load), `Campaign`, `CasePresenter` as a separate object (the panels read the
session's public view directly), deep `ContentCatalog` validation beyond the
release checks in section 8 that apply to one case.

### Screens

`Chart`, `Interview`, `Investigations`, `Mechanism`, `Plan`, `Review`, plus a
persistent right-hand evidence drawer. The design document's `Evidence` tab is
collapsed into the drawer plus the selection lists on `Plan`: the MVP asks the
player to select supporting evidence, not to rank hypotheses.

### UI construction

The workstation root is a minimal `.tscn`. Every panel is built programmatically
in `_ready()` from a script rather than authored as a scene tree. This keeps one
file per panel, removes hand-written `.tscn` node paths as a failure source, and
lets the panels be constructed in a headless smoke test. The design document's
"shared workstation scene with interchangeable panels" holds — the panels are
added and removed from a single `PanelHost` rather than loaded as scenes.

### Assets

No art exists in the repository. The portrait is a hand-written SVG. There is no
video: the MVP defers video and audio examination, so every finding is text.

### Rubric

Section 6.1 of the design document is used as authored — six categories, 100
points, 59-point cap on a critical safety miss. It covers the MVP's four
categories and adds communication and prevention.

### Urgency

The section 5.4 deadline is implemented: discovering the shared-household clue
schedules a visible warning two ticks later and a team takeover four ticks
later, cancelled by an acknowledged alert. The alert control is present on every
panel and is never covered.

## Open to the builder

Exact panel styling, spacing and colour. Wording of non-authored UI chrome.
Whether the evidence drawer is always visible or a drawer at narrow widths.
