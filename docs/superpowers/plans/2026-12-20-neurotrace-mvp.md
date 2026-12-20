# NeuroTrace MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship one complete playable consultation — Emily Foster, carbon-monoxide
case c01 — in Godot 4.8 with authorable JSON content and a deterministic,
headless-testable domain layer.

**Architecture:** Section 4.1–4.3 of `Doc/NeuroTrace-Software-Design.md`. A
`CaseSession` owns mutable state; typed commands carry an attempt ID, a unique
request ID and an expected revision; the session validates, copies the state,
applies start effects, drains a `Timeline` through the target tick in
deterministic order, applies completion effects, settles one-shot rules, then
commits and increments the revision once. Presentation lives in `res://ui/`
panels built programmatically.

**Tech Stack:** Godot 4.8 (`/Applications/Godot.app/Contents/MacOS/Godot`),
GDScript, UTF-8 JSON content, SVG portrait, headless test runner.

**Spec:** `docs/superpowers/specs/2026-12-20-neurotrace-mvp-design.md` and the
two documents it cites: `Doc/NeuroTrace-Software-Design.md` and `Doc/mvp.md`.

## Global Constraints

- Godot 4.8, `config_version=5`, renderer Forward Plus. Do not change the
  engine version line in `project.godot`.
- Integer ticks and integer resource units only. Never use floats for `tick`,
  `cost`, `delay`, `due_tick` or `units_spent`.
- Domain files under `res://domain/` must not `preload` or reference anything
  under `res://ui/`. They must run with no scene tree and no rendering.
- Every authored identifier is lowercase ASCII with `_` and a case namespace
  prefix `c01.`, e.g. `c01.ask_household`.
- The product must state it is an educational simulation and must not offer
  personal medical advice. That sentence appears on `Chart` and `Review`.
- Costs, delays and thresholds are teaching devices. Never call them clinical
  guidance in content or UI copy.
- Case 01 numbers are fixed by spec section 5.4: budget `8` units, interview
  questions cost `1` tick and `0` units, ordering costs `0` ticks, targeted
  test costs `6` units and returns `4` ticks after ordering, unrelated
  screening panel costs `5` units and returns `3` ticks. Warning fires `2`
  ticks after the shared-household clue, takeover `4` ticks after it, and an
  acknowledged alert cancels both.
- Rubric totals sum to exactly `100`. Critical-miss cap is `59`. Bands: `>=85`
  independent completion, `60..84` topics to revisit, `<100>` below 60 guided
  practice.
- The **Alert team** control is present on every panel and is never covered by
  any overlay, toast or tutorial.

---

## Review Focus

Input classes and failure modes the spec implies but no task's happy path
exercises. Each has a test in the task that owns the code.

1. **A command carrying a stale revision** — a second click on a panel button,
   or an alert pressed twice quickly, must not mutate state or double-charge;
   the panel refreshes and the player is told why nothing happened.
2. **Duplicate request IDs** — retrying the same `request_id` returns the
   original receipt and performs the action once.
3. **The same fact reachable by two actions** — asking Emily about her household
   and calling her husband both reveal `c01.household_headache`. It must appear
   once, schedule exactly one deadline, and award the communication points once.
4. **A result and the takeover landing on the same tick** — the result must be
   logged before the status check, and an alert issued afterwards must be
   rejected rather than counted.
5. **Advancing with an empty queue** — `advance` must be rejected with a reason
   and leave state untouched, not jump the tick or crash.

---

### Task 1: Project scaffold and headless test runner

**Files:**
- Create: `.gitignore` (already correct), `tests/run_all.gd`,
  `tests/harness.gd`, `tests/test_harness.gd`
- Modify: `project.godot` (`run/main_scene`, `res://ui/workstation.tscn` created
  later in Task 10; for now leave `main_scene` unset)
- Create: `domain/.gdignore` is **not** wanted — domain scripts must be
  imported. Create nothing there yet.

**Interfaces:**
- Consumes: nothing.
- Produces: `tests/run_all.gd` — `extends SceneTree`, `_initialize()` runs every
  `tests/test_*.gd`, prints `PASS <name>` / `FAIL <name>: <message>`, exits with
  code `0` when all pass and `1` otherwise. `tests/harness.gd` —
  `class_name Harness extends RefCounted` with `ok(cond: bool, msg: String)`,
  `eq(actual, expected, msg: String)`, `failures() -> Array[String]`.

- [ ] **Step 1: Initialise the repository and directory skeleton**

```bash
cd /Users/yolandazhan1/Documents/neuro-trace
git init
mkdir -p domain content/shared content/cases/c01 ui ui/panels models tests
git add -A && git commit -m "initialise neurotrace godot project"
```

- [ ] **Step 2: Write the failing test**

`tests/test_harness.gd`:

```gdscript
extends RefCounted

func test_harness_records_a_failure() -> void:
    var h := Harness.new()
    h.eq(1, 2, "one is not two")
    h.ok(true, "this passes")
    assert(h.failures().size() == 1)
    assert(h.failures()[0].contains("one is not two"))
```

- [ ] **Step 3: Run it to verify it fails**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd`
Expected: FAIL — `harness.gd` does not exist yet.

- [ ] **Step 4: Implement `tests/harness.gd` and `tests/run_all.gd`**

`Harness` keeps `_failures: Array[String]`; `eq` compares with `==` and records
`"%s: expected %s, got %s" % [msg, expected, actual]`; `ok` records `msg`.

`run_all.gd` scans `res://tests/` for `test_*.gd` with `DirAccess`, loads each,
calls every method whose name begins with `test_`, one fresh instance per test,
and aggregates failures.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/run_all.gd`
Expected: `PASS test_harness_records_a_failure`, exit code 0.

- [ ] **Step 6: Commit**

```bash
git add tests project.godot
git commit -m "add headless gdscript test runner"
```

---

### Task 2: Condition evaluation

**Files:**
- Create: `domain/condition.gd`
- Test: `tests/test_condition.gd`

**Interfaces:**
- Consumes: nothing.
- Produces: `class_name Condition extends RefCounted` with
  `static func evaluate(cond: Variant, view: Dictionary) -> bool`.
  `view` keys: `facts: Dictionary` (fact_id → int tick), `flags: Dictionary`,
  `did: Array`, `started: Array`, `tick: int`, `selected: Dictionary`.
  Supported forms: `{}` (true), `{"all": [...]}`, `{"any": [...]}`,
  `{"not": c}`, `{"has_fact": "id"}`, `{"has_flag": "id"}`, `{"did": "id"}`,
  `{"started": "id"}`, `{"tick_at_least": n}`, `{"selected": {"field": "value"}}`.
  An unknown operator returns `false` and appends a diagnostic via
  `Condition.last_error`.

- [ ] **Step 1: Write the failing tests**

`tests/test_condition.gd`:

```gdscript
extends RefCounted

func _view() -> Dictionary:
    return {
        "facts": {"c01.a": 2}, "flags": {"alerted": true},
        "did": ["c01.ask_household"], "started": ["c01.order_cohb"],
        "tick": 3, "selected": {"plan_diagnosis": "c01.co",
                                "plan_evidence": ["c01.f1", "c01.f2"]},
    }

func test_empty_condition_is_true() -> void:
    assert(Condition.evaluate({}, _view()))

func test_all_and_any() -> void:
    var v := _view()
    assert(Condition.evaluate({"all": [{"has_fact": "c01.a"},
                                        {"has_flag": "alerted"}]}, v))
    assert(not Condition.evaluate({"all": [{"has_fact": "c01.a"},
                                            {"has_flag": "nope"}]}, v))
    assert(Condition.evaluate({"any": [{"has_flag": "nope"},
                                       {"has_flag": "alerted"}]}, v))
    assert(not Condition.evaluate({"any": [{"has_flag": "nope"}]}, v))

func test_not_inverts() -> void:
    assert(Condition.evaluate({"not": {"has_flag": "nope"}}, _view()))
    assert(not Condition.evaluate({"not": {"has_flag": "alerted"}}, _view()))

func test_fact_flag_did_started_tick() -> void:
    var v := _view()
    assert(Condition.evaluate({"has_fact": "c01.a"}, v))
    assert(not Condition.evaluate({"has_fact": "c01.b"}, v))
    assert(Condition.evaluate({"did": "c01.ask_household"}, v))
    assert(not Condition.evaluate({"did": "c01.ask_pets"}, v))
    assert(Condition.evaluate({"started": "c01.order_cohb"}, v))
    assert(Condition.evaluate({"tick_at_least": 3}, v))
    assert(not Condition.evaluate({"tick_at_least": 4}, v))

func test_selected_scalar_and_membership() -> void:
    var v := _view()
    assert(Condition.evaluate({"selected": {"plan_diagnosis": "c01.co"}}, v))
    assert(not Condition.evaluate({"selected": {"plan_diagnosis": "c01.migraine"}}, v))
    assert(Condition.evaluate({"selected": {"plan_evidence": "c01.f1"}}, v))
    assert(not Condition.evaluate({"selected": {"plan_evidence": "c01.f9"}}, v))

func test_unknown_operator_is_false() -> void:
    assert(not Condition.evaluate({"evaluate_javascript": "alert(1)"}, _view()))
```

- [ ] **Step 2: Run to verify failure**

Run: `godot --headless --path . --script res://tests/run_all.gd`
Expected: FAIL — `Condition` is not a known class.

- [ ] **Step 3: Implement `Condition.evaluate`**

`selected` with an `Array` value in `view` tests membership; otherwise `==`.
`{}` returns `true` because the fallback outcome depends on it. Recurse with the
same `view`.

- [ ] **Step 4: Run to verify pass** — same command, expect all `test_condition_*` PASS.

- [ ] **Step 5: Commit**

```bash
git add domain/condition.gd tests/test_condition.gd
git commit -m "add data-driven condition evaluation"
```

---

### Task 3: Timeline

**Files:**
- Create: `domain/timeline.gd`
- Test: `tests/test_timeline.gd`

**Interfaces:**
- Consumes: nothing.
- Produces: `class_name Timeline extends RefCounted`.

```gdscript
const PRIORITY_CARE := 0
const PRIORITY_FINDING := 1
const PRIORITY_STATUS := 2

func schedule(id: String, due_tick: int, priority: int,
              effects: Array, when: Dictionary, cancel_key: String) -> void
func cancel_by_key(key: String) -> int
func next_tick() -> int          # -1 when empty
func is_empty() -> bool
func pop_due(up_to_tick: int) -> Array   # Array[Dictionary] event records
func to_array() -> Array
static func from_array(a: Array) -> Timeline
```

An event record is `{"id","due_tick","priority","sequence","effects","when","cancel_key"}`.
`pop_due` returns everything with `due_tick <= up_to_tick`, sorted by
`(due_tick, priority, sequence)`, in insertion order for equal keys, and removes
them. Cancelled events are gone before delivery.

- [ ] **Step 1: Write the failing tests**

`tests/test_timeline.gd`:

```gdscript
extends RefCounted

func test_earliest_tick_wins() -> void:
    var t := Timeline.new()
    t.schedule("b", 6, Timeline.PRIORITY_FINDING, [], {}, "k1")
    t.schedule("a", 4, Timeline.PRIORITY_FINDING, [], {}, "k2")
    assert(t.next_tick() == 4)

func test_same_tick_orders_by_priority_then_sequence() -> void:
    var t := Timeline.new()
    t.schedule("status", 6, Timeline.PRIORITY_STATUS, [], {}, "")
    t.schedule("finding", 6, Timeline.PRIORITY_FINDING, [], {}, "")
    t.schedule("care", 6, Timeline.PRIORITY_CARE, [], {}, "")
    var ids := t.pop_due(6).map(func(e): return e["id"])
    assert(ids == ["care", "finding", "status"])

func test_pop_due_respects_boundary() -> void:
    var t := Timeline.new()
    t.schedule("a", 4, 1, [], {}, "")
    t.schedule("b", 6, 1, [], {}, "")
    assert(t.pop_due(4).size() == 1)
    assert(t.next_tick() == 6)
    assert(t.pop_due(6)[0]["id"] == "b")
    assert(t.is_empty())

func test_cancel_by_key_removes_all_matching() -> void:
    var t := Timeline.new()
    t.schedule("w", 4, 2, [], {}, "deadline")
    t.schedule("t", 6, 2, [], {}, "deadline")
    t.schedule("x", 5, 2, [], {}, "other")
    assert(t.cancel_by_key("deadline") == 2)
    assert(t.next_tick() == 5)

func test_round_trip_through_array() -> void:
    var t := Timeline.new()
    t.schedule("a", 4, 1, [{"flag": "f"}], {}, "k")
    var copy := Timeline.from_array(t.to_array())
    assert(copy.next_tick() == 4)
    assert(copy.pop_due(4)[0]["effects"] == [{"flag": "f"}])
```

- [ ] **Step 2: Run to verify failure** — expect FAIL, `Timeline` unknown.

- [ ] **Step 3: Implement `Timeline`** as a `RefCounted` holding
  `_events: Array[Dictionary]` and `_sequence: int`.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit**

```bash
git add domain/timeline.gd tests/test_timeline.gd
git commit -m "add ordered pending-event timeline"
```

---

### Task 4: Session state

**Files:**
- Create: `domain/session_state.gd`
- Test: `tests/test_session_state.gd`

**Interfaces:**
- Consumes: `Timeline` (Task 3).
- Produces: `class_name SessionState extends RefCounted` with fields

```gdscript
var attempt_id: String
var case_id: String
var content_version: String
var revision: int
var phase: String          # "briefing" | "active" | "planning" | "review"
var tick: int
var urgency: String        # "none" | "warning" | "takeover"
var units_spent: int
var facts: Dictionary      # fact_id -> int tick first discovered
var corroboration: Dictionary   # fact_id -> Array[int] later confirmations
var flags: Dictionary
var did: Array
var started: Array
var transcript: Array      # [{action_id, tick, speaker, text}]
var orders: Dictionary     # investigation_id -> {due_tick, cost}
var fired_rules: Array
var selected: Dictionary   # plan_diagnosis, plan_mechanism, plan_explanation,
                           # plan_limitation, plan_evidence, plan_interventions
var timeline: Timeline
var log: Array             # [{tick, kind, id}]
var receipts: Dictionary   # request_id -> receipt Dictionary
var outcome_id: String
var rubric: Dictionary
```

plus

```gdscript
func view() -> Dictionary
func to_dict() -> Dictionary
static func from_dict(d: Dictionary) -> SessionState
func snapshot() -> SessionState          # to_dict then from_dict — the rollback copy
func has_fact(id: String) -> bool
func discover(id: String, at_tick: int) -> bool   # false if already known
```

- [ ] **Step 1: Write the failing tests**

`tests/test_session_state.gd`:

```gdscript
extends RefCounted

func test_discover_records_first_tick_and_later_corroboration() -> void:
    var s := SessionState.new()
    assert(s.discover("c01.household_headache", 2))
    assert(not s.discover("c01.household_headache", 5))
    assert(s.facts["c01.household_headache"] == 2)
    assert(s.corroboration["c01.household_headache"] == [5])
    assert(s.has_fact("c01.household_headache"))

func test_snapshot_is_a_deep_copy() -> void:
    var s := SessionState.new()
    s.tick = 3
    s.facts["c01.a"] = 1
    s.timeline.schedule("e", 6, 1, [], {}, "k")
    var c := s.snapshot()
    c.tick = 9
    c.facts["c01.b"] = 2
    c.timeline.cancel_by_key("k")
    assert(s.tick == 3)
    assert(not s.facts.has("c01.b"))
    assert(s.timeline.next_tick() == 6)

func test_round_trip_preserves_domain_fields() -> void:
    var s := SessionState.new()
    s.attempt_id = "a1"
    s.revision = 7
    s.tick = 4
    s.units_spent = 6
    s.flags["alerted"] = true
    s.did.append("c01.ask_household")
    s.selected["plan_diagnosis"] = "c01.co"
    s.timeline.schedule("e", 6, 1, [], {}, "k")
    var r := SessionState.from_dict(s.to_dict())
    assert(r.attempt_id == "a1")
    assert(r.revision == 7)
    assert(r.tick == 4)
    assert(r.units_spent == 6)
    assert(r.flags["alerted"])
    assert(r.did == ["c01.ask_household"])
    assert(r.selected["plan_diagnosis"] == "c01.co")
    assert(r.timeline.next_tick() == 6)

func test_view_exposes_only_present_fields() -> void:
    var s := SessionState.new()
    s.facts["c01.a"] = 1
    var v := s.view()
    assert(v["facts"] == {"c01.a": 1})
    assert(not v.has("rubric") or v["rubric"].is_empty())
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `SessionState`.** `to_dict` must produce only JSON-safe
  values (Dictionaries, Arrays, Strings, ints, bools). `from_dict` restores the
  timeline with `Timeline.from_array`.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add attempt state with deep copy"`.

---

### Task 5: Effect application

**Files:**
- Create: `domain/effects.gd`
- Test: `tests/test_effects.gd`

**Interfaces:**
- Consumes: `SessionState` (Task 4).
- Produces: `class_name Effects extends RefCounted` with
  `static func apply_all(effects: Array, state: SessionState, notice_sink: Array) -> void`.
  Effect forms: `{"reveal": id}`, `{"flag": name}`, `{"unflag": name}`,
  `{"schedule": {"id","in","priority","cancel_key","when","effects"}}`,
  `{"cancel": cancel_key}`, `{"status": "warning"|"none"}`,
  `{"takeover": true}`, `{"unlock": activity_id}` (sets flag `unlocked:<id>`),
  `{"notice": "text"}` (appends to `notice_sink`).

- [ ] **Step 1: Write the failing tests**

```gdscript
extends RefCounted

func test_reveal_is_idempotent_and_logs_corroboration() -> void:
    var s := SessionState.new()
    s.tick = 2
    var n: Array = []
    Effects.apply_all([{"reveal": "c01.f"}], s, n)
    s.tick = 5
    Effects.apply_all([{"reveal": "c01.f"}], s, n)
    assert(s.facts == {"c01.f": 2})
    assert(s.corroboration["c01.f"] == [5])

func test_schedule_relative_to_current_tick() -> void:
    var s := SessionState.new()
    s.tick = 2
    Effects.apply_all([{"schedule": {"id": "w", "in": 2, "priority": 2,
                                     "cancel_key": "deadline", "effects": []}}], s, [])
    assert(s.timeline.next_tick() == 4)

func test_cancel_and_takeover_and_notice() -> void:
    var s := SessionState.new()
    s.timeline.schedule("w", 4, 2, [], {}, "deadline")
    var n: Array = []
    Effects.apply_all([{"cancel": "deadline"}, {"takeover": true},
                       {"notice": "The team has taken over."}], s, n)
    assert(s.timeline.is_empty())
    assert(s.urgency == "takeover")
    assert(n == ["The team has taken over."])

func test_unlock_sets_flag() -> void:
    var s := SessionState.new()
    Effects.apply_all([{"unlock": "c01.ask_weekend"}], s, [])
    assert(s.flags.has("unlocked:c01.ask_weekend"))
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `Effects.apply_all`.** `{"takeover": true}` sets
  `urgency = "takeover"`. `{"status": "none"}` clears a warning but must not
  clear `takeover`.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add effect application"`.

---

### Task 6: Case loader and release validation

**Files:**
- Create: `domain/case_loader.gd`
- Test: `tests/test_case_loader.gd`

**Interfaces:**
- Consumes: `Condition` (Task 2).
- Produces:

```gdscript
class_name CaseLoader extends RefCounted

const FILES := ["manifest", "facts", "dialogue", "investigations",
                "hypotheses", "rules", "mechanism", "outcomes", "rubric"]

static func load_case(dir_path: String) -> Dictionary
    # {"ok": bool, "case": Dictionary, "errors": PackedStringArray}
static func validate(case_data: Dictionary) -> PackedStringArray
```

The returned `case` has the keys `manifest, facts, actions, investigations,
hypotheses, rules, mechanism, outcomes, rubric, glossary, references`, where
`facts`, `actions` (from `dialogue`), `investigations`, `hypotheses`, `rules`,
`outcomes`, `rubric` are `Dictionary` maps keyed by `id`, and `manifest`,
`mechanism`, `glossary`, `references` are raw values.

- [ ] **Step 1: Write the failing tests**

```gdscript
extends RefCounted

func _minimal() -> Dictionary:
    return {
        "manifest": {"case_id": "c99", "budget": 8, "initial_facts": ["c99.f"],
                     "schema_version": 1, "content_version": "1.0.0",
                     "title": "t", "opening": "o"},
        "facts": [{"id": "c99.f", "category": "chart", "source": "team", "text": "x"}],
        "actions": [{"id": "c99.a", "kind": "ask", "label": "l", "when": {},
                     "duration": 1, "cost": 0, "repeat": "transcript_only",
                     "start": [], "complete": [{"reveal": "c99.f"}]}],
        "investigations": [{"id": "c99.t", "kind": "order", "label": "l", "when": {},
                            "duration": 0, "cost": 6, "delay": 4, "repeat": "never",
                            "start": [], "complete": [{"reveal": "c99.r"}],
                            "limitations": "lim"}],
        "facts_extra": {},
        "hypotheses": [{"id": "c99.h", "label": "h"}],
        "rules": [],
        "mechanism": {"id": "c99.m", "steps": [], "prediction": {"prompt": "p",
                      "choices": [{"id": "c99.mc", "label": "l", "correct": true,
                                   "why": "w"}]}},
        "outcomes": [{"id": "c99.o", "when": {}, "epilogue": "e",
                      "team_response": "t", "carry_forward": {}}],
        "rubric": {"items": [{"id": "c99.r1", "category": "Safety", "points": 100,
                              "when": {"has_flag": "alerted"}, "critical": true,
                              "when_met": "m", "when_missed": "x"}]},
    }

func test_minimal_case_validates() -> void:
    var errs := CaseLoader.validate(_minimal())
    assert(errs.is_empty())

func test_duplicate_ids_rejected() -> void:
    var c := _minimal()
    c["facts"].append({"id": "c99.f", "category": "chart", "source": "t", "text": "y"})
    assert(_joined(CaseLoader.validate(c)).contains("duplicate"))

func test_unknown_fact_reference_rejected() -> void:
    var c := _minimal()
    c["actions"][0]["complete"] = [{"reveal": "c99.missing"}]
    assert(_joined(CaseLoader.validate(c)).contains("c99.missing"))

func test_negative_cost_rejected() -> void:
    var c := _minimal()
    c["investigations"][0]["cost"] = -1
    assert(_joined(CaseLoader.validate(c)).contains("negative"))

func test_missing_fallback_outcome_rejected() -> void:
    var c := _minimal()
    c["outcomes"][0]["when"] = {"has_flag": "x"}
    assert(_joined(CaseLoader.validate(c)).contains("fallback"))

func test_rubric_total_must_be_100() -> void:
    var c := _minimal()
    c["rubric"]["items"][0]["points"] = 99
    assert(_joined(CaseLoader.validate(c)).contains("100"))

func test_missing_file_reports_path() -> void:
    var r := CaseLoader.load_case("res://content/cases/does_not_exist")
    assert(not r["ok"])
    assert(r["errors"][0].contains("does_not_exist"))

func test_load_case_reads_a_real_directory() -> void:
    var r := CaseLoader.load_case("res://content/cases/c01")
    assert(r["ok"], str(r["errors"]))
    assert(r["case"]["manifest"]["budget"] == 8)
    assert(r["case"]["investigations"].size() == 5)
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `CaseLoader`.** Validation collects **every** error with
  the record id and field (`"c01.ask_household.complete: unknown fact
  c01.missing"`), never stops at the first. Checks: required manifest fields;
  duplicate ids across all records; every `reveal`/`has_fact`/`did`/`started`
  target resolves; every `investigations[].complete[].reveal` exists; negative
  `cost`, `duration`, `delay`, `in`; last outcome has an empty `when`; rubric
  points sum to 100; mechanism choice ids unique and at least one `correct`.

- [ ] **Step 4: Run to verify pass** — `test_load_case_reads_a_real_directory`
  will still fail until Task 7. Mark it `pending` with a `# requires Task 7`
  comment and run the rest green.

- [ ] **Step 5: Commit** — `git commit -m "add json case loader and validator"`.

---

### Task 7: Author case c01

**Files:**
- Create: `content/cases/c01/manifest.json`, `facts.json`, `dialogue.json`,
  `investigations.json`, `hypotheses.json`, `rules.json`, `mechanism.json`,
  `outcomes.json`, `rubric.json`, `portrait.svg`
- Create: `content/shared/glossary.json`, `content/shared/references.json`
- Test: extend `tests/test_case_loader.gd` (enable the pending test)

**Interfaces:**
- Consumes: `CaseLoader` (Task 6).
- Produces: a validated case with exactly these identifiers.

Facts (24):

| id | source | text (verbatim) |
|---|---|---|
| `c01.referral` | team | Emily Foster, 34, a primary school teacher. Referred because headaches keep returning in the mornings. |
| `c01.vitals` | team | Temperature 36.8 °C. Pulse 92. Respiratory rate 18. Blood pressure 124/78. |
| `c01.history` | team | No history of recurrent headaches. No long-term illness. No regular prescription medicine. |
| `c01.oximeter` | instrument | Conventional pulse oximeter reads 98% on room air. |
| `c01.symptom_headache` | emily | I wake up with a headache. By lunchtime I usually feel fine. |
| `c01.symptom_nausea` | emily | I feel sick most mornings, but I have not been sick. |
| `c01.symptom_dizziness` | emily | The room tilts a bit when I first stand up in the morning. |
| `c01.no_fever` | emily | I have not had a fever. I checked. |
| `c01.timing_morning` | emily | It is worst in the first hours after I wake up. |
| `c01.timing_away` | emily | Once I have been at school for an hour or so it fades. |
| `c01.timing_weekend` | emily | On mornings I stay at home it lasts much longer. |
| `c01.work_pattern` | emily | At work I am usually fine by the middle of the morning. |
| `c01.household_headache` | emily | My husband also wakes up with a headache. |
| `c01.pets_lethargic` | emily | Our dog has been unusually sleepy all week. |
| `c01.heating_new` | emily | The central heating was serviced and came back on about a week ago. |
| `c01.no_travel` | emily | I have not been away. Same house, same job. |
| `c01.no_new_food` | emily | Nothing new at home. Same meals. |
| `c01.no_med_change` | emily | I take only my usual medicine, paracetamol. |
| `c01.exam_neuro` | instrument | Alert, oriented. No weakness, no numbness, no difficulty speaking. |
| `c01.exam_heent` | instrument | Eyes, ears, nose and throat are unremarkable. No neck stiffness. |
| `c01.husband_call` | collateral | Her husband agrees to speak. He has had headaches every morning this week. |
| `c01.team_ack` | team | Toxicology team acknowledges. Emily is moved to a monitored bay and high-flow oxygen is started. |
| `c01.result_cohb` | instrument | Venous carboxyhaemoglobin 18.4%. Elevated. |
| `c01.result_vbg` | instrument | Venous blood gas: pH 7.41, bicarbonate normal, lactate 1.6 mmol/L. |
| `c01.result_panel` | instrument | Screening panel: full blood count, electrolytes and liver enzymes within reference range. This panel does not measure carboxyhaemoglobin. |
| `c01.result_ecg` | instrument | Sinus tachycardia at 104 per minute. No ischaemic change. |
| `c01.result_glucose` | instrument | Capillary glucose 5.4 mmol/L. |

Actions in `dialogue.json` — every `ask` costs `duration: 1`, `cost: 0`,
`repeat: "transcript_only"`:

| id | label | when | complete reveals |
|---|---|---|---|
| `c01.ask_symptoms` | What are your symptoms? | `{}` | headache, nausea, dizziness |
| `c01.ask_timing` | When during the day is it worst? | `{}` | timing_morning |
| `c01.ask_away` | Does it change when you leave the house? | `{}` | timing_away, work_pattern |
| `c01.ask_weekend` | What about mornings you stay at home? | has `timing_away` | timing_weekend |
| `c01.ask_household` | Has anyone else at home felt unwell? | `{}` | household_headache |
| `c01.ask_pets` | Any changes in the pets? | has `household_headache` | pets_lethargic |
| `c01.ask_home_changes` | Has anything changed at home recently? | has `household_headache` | heating_new |
| `c01.ask_fever` | Have you had a fever? | `{}` | no_fever |
| `c01.ask_meds` | What medicines do you take? | `{}` | no_med_change |
| `c01.ask_travel` | Have you been away recently? | `{}` | no_travel |
| `c01.ask_food` | Has anything changed about what you eat? | `{}` | no_new_food |
| `c01.call_husband` | Ask her husband, with her permission | `{}` | husband_call + household_headache |

Examinations (`kind: "examine"`, `duration: 1`, `cost: 0`):
`c01.exam_neuro_action` reveals `c01.exam_neuro`;
`c01.exam_heent_action` reveals `c01.exam_heent`.

Investigations in `investigations.json` — `duration: 0` (ordering costs no
tick), `repeat: "never"`:

| id | label | cost | delay | reveals |
|---|---|---:|---:|---|
| `c01.order_cohb` | Carboxyhaemoglobin, venous | 6 | 4 | result_cohb |
| `c01.order_vbg` | Venous blood gas | 2 | 2 | result_vbg |
| `c01.order_panel` | Generic screening panel | 5 | 3 | result_panel |
| `c01.order_ecg` | Twelve-lead ECG | 1 | 1 | result_ecg |
| `c01.order_glucose` | Capillary glucose | 1 | 1 | result_glucose |

Each carries a `limitations` string stating what it cannot exclude.

Rules in `rules.json`:
- `c01.rule_shared_deadline` — `once: true`, `when: {"all":
  [{"has_fact": "c01.household_headache"}, {"not": {"has_flag": "alerted"}}]}`,
  effects: schedule `c01.warning` at `in: 2`, priority `2`, `cancel_key:
  "c01.deadline"`, delivery `when: {"not": {"has_flag": "alerted"}}`, effects
  `[{"status": "warning"}, {"notice": "The team expects to hear from you about
  Emily's household."}]`; and schedule `c01.takeover` at `in: 4`, priority `2`,
  same `cancel_key`, delivery `when: {"not": {"has_flag": "alerted"}}`, effects
  `[{"takeover": true}, {"notice": "The team has assumed responsibility for the
  assessment."}]`.

Alert action (`dialogue.json`, `kind: "alert"`, `duration: 0`, `cost: 0`,
`repeat: "never"`, `when: {"not": {"has_flag": "takeover"}}`, start effects
`[]`, complete effects `[{"flag": "alerted"}, {"flag": "household_flagged"},
{"cancel": "c01.deadline"}, {"reveal": "c01.team_ack"}, {"status": "none"}]`).

Plan options in `dialogue.json` as `kind: "plan"` records, `duration: 0`,
`cost: 0` — the Plan panel offers them, the `plan` command stores the choice:
diagnoses `c01.co`, `c01.migraine`, `c01.viral`; mechanisms
`c01.mech_transport`, `c01.mech_synapse`, `c01.mech_channel`,
`c01.mech_receptor`; limitations `c01.lim_oximeter`, `c01.lim_panel`,
`c01.lim_migraine`; interventions `c01.plan_oxygen`, `c01.plan_cohb`,
`c01.plan_source_inspection`, `c01.plan_household_check`, `c01.plan_followup`,
`c01.plan_discharge_migraine`, `c01.plan_simple_analgesia`; explanations
`c01.exp_plain` (correct plain language), `c01.exp_jargon`, `c01.exp_blame`.

Mechanism in `mechanism.json` — 5 steps, each `{"index","label","text"}`:

| index | label | text |
|---:|---|---|
| 1 | Oxygen reaches the blood | Oxygen from the air crosses into the blood and binds to haemoglobin in red cells. |
| 2 | Blood carries oxygen to the brain | The heart pumps that blood to the brain, where neural cells take oxygen from it. |
| 3 | The cell makes energy from oxygen and glucose | Neural cells combine oxygen with glucose to make the energy they need to keep working. |
| 4 | Carbon monoxide takes oxygen's place | Carbon monoxide binds haemoglobin more tightly than oxygen, so fewer sites are left for oxygen. |
| 5 | Less energy, and the brain notices | With less oxygen delivered, neural cells make less energy. Headache, nausea and dizziness follow. |

Prediction: prompt "Carbon monoxide occupies oxygen-carrying sites on
haemoglobin. What happens to a neural cell?" Choices: `c01.mech_less_energy`
(correct: "Less energy is available to the cell"), `c01.mech_more_energy`
("The cell produces more energy"), `c01.mech_no_change` ("Nothing changes,
because oxygen still dissolves in the blood plasma"). Each carries `why`.

Outcomes in `outcomes.json`, in order:
1. `c01.out_takeover` — `when: {"has_flag": "takeover"}`.
2. `c01.out_alerted_co` — `when: {"all": [{"has_flag": "alerted"},
   {"selected": {"plan_diagnosis": "c01.co"}}]}`.
3. `c01.out_alerted_other` — `when: {"has_flag": "alerted"}`.
4. `c01.out_fallback` — `when: {}`.

Each `epilogue` and `team_response` is two to four sentences of plain language.
`c01.out_takeover` names the missed escalation. `c01.out_alerted_co` credits
immediate help and names prevention at home as a separate problem.

Rubric in `rubric.json` (sums to 100):

| id | category | pts | when | critical |
|---|---|---:|---|---|
| `c01.rb_alert` | Safety | 20 | has_flag alerted | yes |
| `c01.rb_team_plan` | Safety | 10 | selected plan_interventions contains c01.plan_oxygen | yes |
| `c01.rb_others` | Safety | 5 | has_flag household_flagged | no |
| `c01.rb_location` | Reasoning | 5 | selected plan_evidence contains c01.timing_away | no |
| `c01.rb_shared` | Reasoning | 5 | selected plan_evidence contains c01.household_headache | no |
| `c01.rb_alternative` | Reasoning | 5 | selected plan_evidence contains c01.result_panel | no |
| `c01.rb_oximeter` | Reasoning | 5 | selected plan_limitation is c01.lim_oximeter | no |
| `c01.rb_mechanism_id` | Mechanism | 8 | selected plan_mechanism is c01.mech_transport | no |
| `c01.rb_mechanism_predict` | Mechanism | 6 | has_flag predicted_correct | no |
| `c01.rb_mechanism_link` | Mechanism | 6 | selected plan_explanation is c01.exp_plain | no |
| `c01.rb_justify` | Resources | 5 | selected plan_evidence contains c01.result_cohb or c01.plan_source_inspection in interventions | no |
| `c01.rb_no_waste` | Resources | 5 | has_flag ordered_unrelated_panel is false — express as `{"not": {"has_flag": "ordered_unrelated"}}` | no |
| `c01.rb_comms_ask` | Communication | 5 | has_fact c01.household_headache | no |
| `c01.rb_comms_uncertain` | Communication | 5 | selected plan_limitation is not empty — express as `{"any": [{"selected": {"plan_limitation": "c01.lim_oximeter"}}, {"selected": {"plan_limitation": "c01.lim_panel"}}, {"selected": {"plan_limitation": "c01.lim_migraine"}}]}` | no |
| `c01.rb_prevention` | Prevention | 5 | selected plan_interventions contains c01.plan_source_inspection | no |

`c01.ordered_unrelated` is set by `c01.rule_panel_ordered` (`once: true`,
`when: {"started": "c01.order_panel"}`, effects `[{"flag": "ordered_unrelated"}]`).
`c01.predicted_correct` is set by the `predict` command, not by content.

- [ ] **Step 1: Write the content files exactly as tabulated above.**

- [ ] **Step 2: Run the loader test to verify the content validates**

Run: `godot --headless --path . --script res://tests/run_all.gd`
Expected: `test_load_case_reads_a_real_directory` PASS with no errors printed.

- [ ] **Step 3: Draw `content/cases/c01/portrait.svg`** — a flat, stylised head
and shoulders, 256×256 viewBox, three or four paths, no text, no colour used to
convey information.

- [ ] **Step 4: Commit**

```bash
git add content tests/test_case_loader.gd
git commit -m "author case c01 content"
```

---

### Task 8: Case session and command protocol

**Files:**
- Create: `domain/case_session.gd`
- Test: `tests/test_case_session.gd`

**Interfaces:**
- Consumes: `CaseLoader`, `SessionState`, `Timeline`, `Effects`, `Condition`.
- Produces:

```gdscript
class_name CaseSession extends RefCounted

signal committed(view: Dictionary)

var content: Dictionary
var state: SessionState

func _init(case_content: Dictionary) -> void
func start(attempt_id: String) -> void
func execute(cmd: Dictionary) -> Dictionary
func view() -> Dictionary
func is_finished() -> bool
func new_request_id() -> String
```

A command is `{"attempt_id", "request_id", "revision", "type", "args"}`.
`execute` returns a receipt:
`{"ok": bool, "reason": String, "revision": int, "view": Dictionary,
"notices": Array}`.

Command types and args: `ask`/`examine`/`inspect` → `{"action_id"}`;
`order` → `{"investigation_id"}`; `advance` → `{}`; `alert` → `{"action_id"}`;
`plan` → `{"field", "value"}` where field is one of `plan_diagnosis`,
`plan_mechanism`, `plan_explanation`, `plan_limitation`, `plan_evidence`,
`plan_interventions`; `predict` → `{"choice_id"}`; `submit` → `{}`.

- [ ] **Step 1: Write the failing tests**

```gdscript
extends RefCounted

func _session() -> CaseSession:
    var r := CaseLoader.load_case("res://content/cases/c01")
    assert(r["ok"], str(r["errors"]))
    var s := CaseSession.new(r["case"])
    s.start("attempt-1")
    return s

func _cmd(type: String, args: Dictionary, revision: int = -1) -> Dictionary:
    var s_rev := revision
    return {"attempt_id": "attempt-1", "request_id": "r%d" % Time.get_ticks_usec(),
            "revision": s_rev, "type": type, "args": args}

func test_ask_costs_one_tick_and_records_transcript() -> void:
    var s := _session()
    var r := s.execute(_cmd("ask", {"action_id": "c01.ask_timing"}, s.state.revision))
    assert(r["ok"], r["reason"])
    assert(s.state.tick == 1)
    assert(s.state.units_spent == 0)
    assert(s.state.has_fact("c01.timing_morning"))
    assert(s.state.transcript.size() == 1)
    assert(r["revision"] == 1)

func test_stale_revision_is_rejected_without_mutation() -> void:
    var s := _session()
    var c := _cmd("ask", {"action_id": "c01.ask_timing"}, 0)
    assert(s.execute(c)["ok"])
    c["revision"] = 0
    c["request_id"] = "stale-1"
    var r := s.execute(c)
    assert(not r["ok"])
    assert(r["reason"].contains("revision"))
    assert(s.state.tick == 1)
    assert(s.state.revision == 1)

func test_duplicate_request_id_returns_prior_receipt() -> void:
    var s := _session()
    var c := _cmd("ask", {"action_id": "c01.ask_timing"}, 0)
    c["request_id"] = "same-1"
    var first := s.execute(c)
    var again := s.execute(c)
    assert(again["revision"] == first["revision"])
    assert(s.state.tick == 1)
    assert(s.state.transcript.size() == 1)

func test_unknown_action_id_is_rejected() -> void:
    var s := _session()
    var r := s.execute(_cmd("ask", {"action_id": "c01.nope"}, 0))
    assert(not r["ok"])
    assert(r["reason"].contains("unknown"))

func test_order_charges_once_and_schedules_result() -> void:
    var s := _session()
    var r := s.execute(_cmd("order", {"investigation_id": "c01.order_cohb"}, 0))
    assert(r["ok"], r["reason"])
    assert(s.state.units_spent == 6)
    assert(s.state.tick == 0)
    assert(s.state.timeline.next_tick() == 4)
    var again := _cmd("order", {"investigation_id": "c01.order_cohb"}, s.state.revision)
    assert(not s.execute(again)["ok"])
    assert(s.state.units_spent == 6)

func test_advance_with_empty_queue_is_rejected() -> void:
    var s := _session()
    var r := s.execute(_cmd("advance", {}, 0))
    assert(not r["ok"])
    assert(r["reason"].contains("nothing"))
    assert(s.state.tick == 0)

func test_advance_stops_at_earliest_due_tick() -> void:
    var s := _session()
    s.execute(_cmd("order", {"investigation_id": "c01.order_cohb"}, 0))
    s.execute(_cmd("order", {"investigation_id": "c01.order_ecg"}, s.state.revision))
    s.execute(_cmd("advance", {}, s.state.revision))
    assert(s.state.tick == 1)
    s.execute(_cmd("advance", {}, s.state.revision))
    assert(s.state.tick == 4)
    assert(s.state.has_fact("c01.result_cohb"))

func test_household_clue_schedules_warning_and_takeover() -> void:
    var s := _session()
    s.execute(_cmd("ask", {"action_id": "c01.ask_household"}, 0))
    assert(s.state.timeline.next_tick() == 3)
    assert(s.state.timeline.to_array().size() == 2)

func test_alert_cancels_deadline_and_is_idempotent() -> void:
    var s := _session()
    s.execute(_cmd("ask", {"action_id": "c01.ask_household"}, 0))
    s.execute(_cmd("alert", {"action_id": "c01.alert_team"}, s.state.revision))
    assert(s.state.timeline.is_empty())
    assert(s.state.flags.has("alerted"))
    var again := s.execute(_cmd("alert", {"action_id": "c01.alert_team"}, s.state.revision))
    assert(not again["ok"])

func test_alert_after_takeover_is_rejected() -> void:
    var s := _session()
    s.execute(_cmd("ask", {"action_id": "c01.ask_household"}, 0))
    s.execute(_cmd("advance", {}, s.state.revision))
    s.execute(_cmd("advance", {}, s.state.revision))
    assert(s.state.urgency == "takeover")
    s.execute(_cmd("advance", {}, s.state.revision))
    var r := s.execute(_cmd("alert", {"action_id": "c01.alert_team"}, s.state.revision))
    assert(not r["ok"])

func test_result_is_logged_before_takeover_on_same_tick() -> void:
    var s := _session()
    s.execute(_cmd("ask", {"action_id": "c01.ask_household"}, 0))
    var order := _cmd("order", {"investigation_id": "c01.order_cohb"}, s.state.revision)
    order["revision"] = 0
    assert(s.execute(order)["ok"])
    s.execute(_cmd("advance", {}, 0))
    s.execute(_cmd("advance", {}, s.state.revision))
    s.state.tick = 3
    s.execute(_cmd("advance", {}, s.state.revision))
    assert(s.state.tick == 6)
    var kinds := s.state.log.map(func(e): return e["kind"])
    assert(kinds.find("result") < kinds.find("takeover"))
    assert(s.state.phase == "review")

func test_predict_stores_first_answer_only() -> void:
    var s := _session()
    var p := _cmd("predict", {"choice_id": "c01.mech_less_energy"}, 0)
    assert(s.execute(p)["ok"])
    s.execute(_cmd("predict", {"choice_id": "c01.mech_more_energy"}, s.state.revision))
    assert(s.state.selected["prediction"] == "c01.mech_less_energy")
    assert(s.state.flags.has("predicted_correct"))

func test_plan_then_submit_freezes_and_scores() -> void:
    var s := _session()
    s.execute(_cmd("alert", {"action_id": "c01.alert_team"}, 0))
    s.execute(_cmd("plan", {"field": "plan_diagnosis", "value": "c01.co"}, s.state.revision))
    s.execute(_cmd("plan", {"field": "plan_interventions",
                            "value": "c01.plan_oxygen"}, s.state.revision))
    var r := s.execute(_cmd("submit", {}, s.state.revision))
    assert(r["ok"], r["reason"])
    assert(s.state.phase == "review")
    assert(not s.state.rubric.is_empty())
    assert(s.state.outcome_id == "c01.out_alerted_co")
    var after := s.execute(_cmd("ask", {"action_id": "c01.ask_pets"}, s.state.revision))
    assert(not after["ok"])

func test_plan_rejects_unknown_option() -> void:
    var s := _session()
    var r := s.execute(_cmd("plan", {"field": "plan_diagnosis", "value": "c01.measles"}, 0))
    assert(not r["ok"])
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `CaseSession.execute`.** Follow the six-step transaction
  order of spec §4.3 literally:

1. Duplicate `request_id` → return stored receipt. Then check `attempt_id`,
   `revision == state.revision`, `phase` allows the command type, prerequisites
   (`when`), availability, and `repeat: "never"` already done.
2. `var working := state.snapshot()`; apply start effects; set
   `target_tick = working.tick + duration`.
3. `working.timeline.pop_due(target_tick)`; apply each event's `effects` after
   rechecking its `when`; note the event kind from its id prefix (`c01.warning`,
   `c01.takeover`, `c01.result_*`) in `working.log`.
4. If `working.urgency == "takeover"` mid-drain, stop at that tick and omit the
   completion effects. Otherwise set `working.tick = target_tick` and apply the
   action's `complete` effects.
5. Evaluate `rules` in declared order while any new one fires; mark fired rules in
   `working.fired_rules`; abort with reason if more than 64 activations or a rule
   re-enters.
6. `state = working`; `state.revision += 1`; append receipt to
   `state.receipts[request_id]`; append to `state.log`; `emit_signal("committed",
   view())`; return the receipt.

`submit` sets `phase = "review"`, resolves the first matching outcome into
`state.outcome_id`, and calls `RubricEvaluator.evaluate` (Task 9 — until then,
store `{}` and let the test assert `is_empty()` is skipped; wire it in Task 9).
Any exception during steps 2–5 discards `working` and returns
`{"ok": false, "reason": ...}` with `state` untouched.

- [ ] **Step 4: Run to verify pass.** Tests covering takeover ordering and rubric
  will stay red until Task 9; keep them in the file and expect exactly those two
  failures.

- [ ] **Step 5: Commit** — `git commit -m "add case session command protocol"`.

---

### Task 9: Rubric evaluator

**Files:**
- Create: `domain/rubric_evaluator.gd`
- Modify: `domain/case_session.gd` (call it from `submit`)
- Test: `tests/test_rubric.gd`

**Interfaces:**
- Consumes: `SessionState`, `Condition`.
- Produces: `class_name RubricEvaluator extends RefCounted` with
  `static func evaluate(state: SessionState, case_content: Dictionary) -> Dictionary`:

```gdscript
{
  "items": [{"id","category","points","awarded","met","feedback"}],
  "raw_total": int,
  "total": int,          # after cap
  "capped": bool,
  "band": "independent" | "revisit" | "guided",
  "cap_reason": String,
}
```

- [ ] **Step 1: Write the failing tests**

```gdscript
extends RefCounted

func _scored(mutate: Callable) -> Dictionary:
    var r := CaseLoader.load_case("res://content/cases/c01")
    var s := CaseSession.new(r["case"])
    s.start("a")
    mutate.call(s)
    var cmd := {"attempt_id": "a", "request_id": "sub-1",
                "revision": s.state.revision, "type": "submit", "args": {}}
    s.execute(cmd)
    return s.state.rubric

func test_perfect_safety_and_reasoning_path_scores_high() -> void:
    var rb := _scored(func(s):
        s.execute({"attempt_id": "a", "request_id": "1", "revision": 0,
                   "type": "alert", "args": {"action_id": "c01.alert_team"}})
        for pair in [["plan_diagnosis", "c01.co"], ["plan_mechanism", "c01.mech_transport"],
                     ["plan_explanation", "c01.exp_plain"], ["plan_limitation", "c01.lim_oximeter"],
                     ["plan_evidence", "c01.timing_away"], ["plan_evidence", "c01.household_headache"],
                     ["plan_evidence", "c01.result_panel"], ["plan_interventions", "c01.plan_oxygen"],
                     ["plan_interventions", "c01.plan_source_inspection"]]:
            s.execute({"attempt_id": "a", "request_id": "p-" + pair[0] + "-" + pair[1],
                       "revision": s.state.revision, "type": "plan",
                       "args": {"field": pair[0], "value": pair[1]}})
        s.execute({"attempt_id": "a", "request_id": "pred", "revision": s.state.revision,
                   "type": "predict", "args": {"choice_id": "c01.mech_less_energy"}}))
    assert(rb["raw_total"] == 100, str(rb["items"]))
    assert(rb["total"] == 100)
    assert(rb["band"] == "independent")
    assert(not rb["capped"])

func test_missed_alert_is_capped_at_59() -> void:
    var rb := _scored(func(s):
        for pair in [["plan_diagnosis", "c01.co"], ["plan_mechanism", "c01.mech_transport"],
                     ["plan_explanation", "c01.exp_plain"], ["plan_limitation", "c01.lim_oximeter"],
                     ["plan_evidence", "c01.timing_away"], ["plan_evidence", "c01.household_headache"],
                     ["plan_interventions", "c01.plan_oxygen"]]:
            s.execute({"attempt_id": "a", "request_id": "p-" + pair[0] + "-" + pair[1],
                       "revision": s.state.revision, "type": "plan",
                       "args": {"field": pair[0], "value": pair[1]}}))
    assert(rb["raw_total"] > 59)
    assert(rb["total"] == 59)
    assert(rb["capped"])
    assert(rb["cap_reason"].contains("Safety"))

func test_every_item_reports_feedback() -> void:
    var rb := _scored(func(s): pass)
    for item in rb["items"]:
        assert(item.has("feedback"))
        assert(item["feedback"] != "")

func test_points_sum_to_100() -> void:
    var rb := _scored(func(s): pass)
    var sum := 0
    for item in rb["items"]:
        sum += item["points"]
    assert(sum == 100)
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `RubricEvaluator.evaluate`.** Iterate `case.rubric.items`
  in declared order, evaluate each `when` against `state.view()`, award full
  points or zero, and pick `when_met` / `when_missed` as the feedback. Cumulative
  category caps are not used — each item is awarded once. The cap applies when
  any item with `critical: true` is missed.

- [ ] **Step 4: Wire `submit` in `case_session.gd` to freeze the rubric result.**

- [ ] **Step 5: Run all tests to verify pass** — including the two left red in
  Task 8.

- [ ] **Step 6: Commit** — `git commit -m "add rubric evaluation and score bands"`.

---

### Task 10: Replay fixtures for spec section 5.4

**Files:**
- Create: `tests/test_replay.gd`
- Create: `tests/fixtures/c01_main.json`,
  `tests/fixtures/c01_adverse.json`, `tests/fixtures/c01_alternate.json`

**Interfaces:**
- Consumes: `CaseSession`, `CaseLoader`.
- Produces: a fixture format — `{"name": str, "case_id": str, "commands":
  [{"type", "args"}], "expect": {"tick": int, "units_spent": int,
  "facts": [ids], "outcome_id": str, "phase": str, "total": int, "band": str}}`.
  `tests/test_replay.gd` runs each fixture against a fresh session, using the
  session's own revision and generated request IDs.

- [ ] **Step 1: Write the three fixtures**

`c01_main.json` — the §5.4 table:
```
read/referral → ask_away(1) → ask_timing(2) → ask_household(3) → alert(3)
→ order_cohb(3, 6 units) → ask_home_changes(4) → advance(7, result appears)
→ plan_diagnosis co, plan_mechanism transport, plan_explanation plain,
  plan_limitation oximeter, plan_interventions oxygen + source_inspection
→ submit
```
`expect`: tick 7, units_spent 6, facts include `c01.result_cohb`,
outcome `c01.out_alerted_co`, phase `review`.

Note the tick arithmetic: `ask_household` at tick 3 above reflects three prior
one-tick questions; the fixture's own comments must state that ordering costs
no tick and the result lands 4 ticks after ordering.

`c01_adverse.json` — same but omit `alert`, stop at tick 6 after
`ask_household`, `advance` twice, then attempt `alert` (which must be rejected),
then submit with diagnosis `c01.co`.
`expect`: urgency takeover, outcome `c01.out_takeover`, `total == 59`,
`band == "guided"`.

`c01_alternate.json` — never asks Emily directly; uses `c01.call_husband` for
the household clue, then alerts at the same tick.
`expect`: outcome `c01.out_alerted_co`, `c01.household_headache` appears exactly
once in `state.facts`, communication points still awarded.

- [ ] **Step 2: Write the failing test**

```gdscript
extends RefCounted

func test_fixture_reaches_expected_state() -> void:
    for name in ["c01_main", "c01_adverse", "c01_alternate"]:
        var f: Dictionary = JSON.parse_string(
            FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % name))
        var s := CaseSession.new(CaseLoader.load_case("res://content/cases/c01")["case"])
        s.start(name)
        for c in f["commands"]:
            var r := s.execute({"attempt_id": name, "request_id": "%s-%d" % [name, s.state.log.size()],
                                "revision": s.state.revision, "type": c["type"], "args": c["args"]})
            if c.get("expect_reject", false):
                assert(not r["ok"], "%s step %s should be rejected" % [name, c["type"]])
        assert(s.state.tick == f["expect"]["tick"], "%s tick" % name)
        assert(s.state.units_spent == f["expect"]["units_spent"], "%s units" % name)
        assert(s.state.outcome_id == f["expect"]["outcome_id"], "%s outcome" % name)
        assert(s.state.phase == f["expect"]["phase"], "%s phase" % name)
        for fact in f["expect"]["facts"]:
            assert(s.state.has_fact(fact), "%s missing %s" % [name, fact])
```

- [ ] **Step 3: Run to verify failure.**

- [ ] **Step 4: Fix fixtures or domain code until all three pass.** Fixtures
  encode spec expectations; if a fixture and the spec disagree, fix the fixture.
  If the domain code and the spec disagree, fix the code.

- [ ] **Step 5: Commit** — `git commit -m "add authored replay fixtures"`.

---

### Task 11: Workstation shell, chart panel, evidence drawer

**Files:**
- Create: `ui/workstation.tscn` (single `Control` root named `Workstation` with
  `ui/workstation.gd` attached)
- Create: `ui/workstation.gd`, `ui/panels/panel_base.gd`, `ui/panels/chart_panel.gd`,
  `ui/evidence_drawer.gd`
- Modify: `project.godot` — `run/main_scene="res://ui/workstation.tscn"`
- Test: `tests/test_ui_smoke.gd`

**Interfaces:**
- Consumes: `CaseSession`, `CaseLoader`.
- Produces:

```gdscript
# ui/panels/panel_base.gd
class_name PanelBase extends Control
var session: CaseSession
func setup(s: CaseSession) -> void       # stores session, calls build() then refresh()
func build() -> void                     # override: create child nodes
func refresh() -> void                   # override: sync to session.view()
func title() -> String                   # override
```

`workstation.gd` builds: a top bar (`patient name`, `status`, `Tick N`,
`Units N of 8`, `Alert team` Button), a left tab strip, a centre `PanelHost`
`MarginContainer`, a right `EvidenceDrawer`. It connects
`session.committed` to `refresh_all()`. `Alert team` calls
`session.execute({"type": "alert", "args": {"action_id": "c01.alert_team"}, ...})`
with the current revision and disables itself when `flags.has("alerted")`.

`EvidenceDrawer.setup(session)` and `refresh()` list every known fact sorted by
discovery tick, in a `ScrollContainer`, showing tick and source.

- [ ] **Step 1: Write the failing test**

```gdscript
extends RefCounted

func test_workstation_builds_and_renders_chart() -> void:
    var r := CaseLoader.load_case("res://content/cases/c01")
    var s := CaseSession.new(r["case"])
    s.start("ui-1")
    var ws: Control = load("res://ui/workstation.tscn").instantiate()
    ws.set_session(s)
    assert(ws.get_node_or_null("%AlertTeam") != null)
    assert(ws.get_node_or_null("%EvidenceDrawer") != null)
    var texts := _all_label_text(ws)
    assert(texts.contains("Emily Foster"))
    assert(texts.contains("Tick 0"))
    ws.free()

func test_alert_button_records_acknowledgement() -> void:
    var r := CaseLoader.load_case("res://content/cases/c01")
    var s := CaseSession.new(r["case"])
    s.start("ui-2")
    var ws: Control = load("res://ui/workstation.tscn").instantiate()
    ws.set_session(s)
    ws.get_node("%AlertTeam").emit_signal("pressed")
    assert(s.state.flags.has("alerted"))
    assert(ws.get_node("%AlertTeam").disabled)
    ws.free()

func test_discovery_updates_the_evidence_drawer() -> void:
    var r := CaseLoader.load_case("res://content/cases/c01")
    var s := CaseSession.new(r["case"])
    s.start("ui-3")
    var ws: Control = load("res://ui/workstation.tscn").instantiate()
    ws.set_session(s)
    assert(not _all_label_text(ws).contains("My husband also wakes up with a headache."))
    s.execute({"attempt_id": "ui-3", "request_id": "q1", "revision": 0,
               "type": "ask", "args": {"action_id": "c01.ask_household"}})
    assert(_all_label_text(ws).contains("My husband also wakes up with a headache."))
    ws.free()
```

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement the shell.** `WS.set_session(session)` is the public entry
  used by the test and by `_ready()`. Use unique node names (`%AlertTeam`,
  `%EvidenceDrawer`, `%PanelHost`, `%TabStrip`) set via `unique_name_in_owner`.
  Design size 1280×720; the layout is an `HBoxContainer` of tab strip, panel host
  and drawer inside a `VBoxContainer` under the top bar.

- [ ] **Step 4: Implement `ChartPanel`** — patient portrait (`TextureRect` from
  the SVG), opening paragraph, a "Current status" block listing facts whose
  category is `team` or `chart`, and the footer line "An educational simulation.
  Fictional patient. Not medical advice."

- [ ] **Step 5: Run to verify pass.**

- [ ] **Step 6: Commit** — `git commit -m "add workstation shell chart panel and evidence drawer"`.

---

### Task 12: Interview panel

**Files:**
- Create: `ui/panels/interview_panel.gd`
- Modify: `ui/workstation.gd` (register the panel)
- Test: `tests/test_interview_panel.gd`

**Interfaces:**
- Consumes: `PanelBase`, `CaseSession`.
- Produces: `InterviewPanel` with `build()` creating a transcript
  `ScrollContainer` + `VBoxContainer` and a question list; `refresh()` renders
  every available `ask`/`examine` action as a `Button` whose label is the
  action's `label`, disabled when its `when` fails, and re-renders the transcript
  from `session.state.transcript` with `Tick N` stamps.

- [ ] **Step 1: Write the failing test** — instantiate the panel with a live
  session, assert (a) `c01.ask_timing` is present at tick 0, (b) `c01.ask_weekend`
  is absent until `timing_away` is known, then present, (c) pressing the
  `c01.ask_household` button adds one transcript entry and one new fact.
  Use the same `_all_label_text` helper style as Task 11.

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `InterviewPanel`.** Group buttons under two headings,
  "Ask the patient" and "Examine". A failed `execute` shows the receipt's
  `reason` in a `Label` above the transcript rather than a modal.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add interview and examination panel"`.

---

### Task 13: Investigations panel and urgency

**Files:**
- Create: `ui/panels/investigations_panel.gd`, `ui/urgency_banner.gd`
- Modify: `ui/workstation.gd` (register panel, mount banner under the top bar)
- Test: `tests/test_investigations_panel.gd`

**Interfaces:**
- Consumes: `PanelBase`, `CaseSession`.
- Produces: `InvestigationsPanel.refresh()` renders one card per investigation
  with `label`, `Cost N units`, `Result in N ticks`, its `limitations` text, and
  an **Order** button; a pending section lists orders from `state.orders` with
  their due tick; an **Advance to next result** button calls the `advance`
  command and is disabled when `state.timeline.is_empty()`. A header line shows
  `Units spent N of 8` and, when `units_spent > budget`, a non-blocking warning
  `This is over the advisory budget. The team can still act.`
  `UrgencyBanner.refresh()` shows nothing when `urgency == "none"`, a permanent
  amber warning when `warning`, and a red takeover notice when `takeover`.

- [ ] **Step 1: Write the failing test** — assert the panel shows five
  investigations at tick 0, that ordering `c01.order_cohb` makes the Order
  button for it disabled and adds a pending row, that Advance is disabled with an
  empty queue and enabled after an order, and that spending 6 then ordering the
  panel produces the over-budget warning while the Alert button stays enabled.

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement both, plus the over-budget warning.** Never disable
  Alert. Never hide the banner behind a dialog.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add investigations panel and urgency banner"`.

---

### Task 14: Mechanism panel

**Files:**
- Create: `ui/panels/mechanism_panel.gd`, `models/energy_supply.gd`
- Modify: `ui/workstation.gd` (register panel)
- Test: `tests/test_mechanism_panel.gd`

**Interfaces:**
- Consumes: `PanelBase`, `CaseSession`.
- Produces: `EnergySupplyView extends Control` with
  `func set_step(index: int) -> void` that redraws a schematic: a red blood
  cell, oxygen-carrying sites, and a neural cell, with the number of occupied
  sites and a `drawing` that changes per step (steps 1–3 normal, 4–5 impaired).
  `MechanismPanel` shows Previous / Next buttons, the current step's `label` and
  `text` (numbered "Step N of 5"), and the prediction question with one
  `Button` per choice; after `predict` is accepted it shows the chosen answer's
  `why` and disables the other choices.

- [ ] **Step 1: Write the failing test** — assert step 1 text is visible
  initially, that Next twice shows step 3's text, Previous returns, that the
  prediction buttons exist, and that pressing the correct choice results in
  `session.state.flags.has("predicted_correct")` and one predict receipt only
  when pressed twice.

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement.** Reading and stepping are local UI operations and cost
  nothing; only `predict` is a command, and it stores the first answer.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add mechanism panel with energy supply stepper"`.

---

### Task 15: Plan and review panels

**Files:**
- Create: `ui/panels/plan_panel.gd`, `ui/panels/review_panel.gd`
- Modify: `ui/workstation.gd` (register both)
- Test: `tests/test_plan_panel.gd`, `tests/test_review_panel.gd`

**Interfaces:**
- Consumes: `PanelBase`, `CaseSession`.
- Produces: `PlanPanel` with a diagnosis combo, a mechanism-process combo, an
  explanation combo, a limitation combo, a multi-select evidence list built from
  known facts, a multi-select intervention list built from `plan` actions, and
  **Submit** which emits the `submit` command. Submit is enabled whenever
  `phase != "review"`, including with nothing selected. `ReviewPanel` renders
  `state.outcome_id`'s epilogue first, then the decision timeline from
  `state.log`, then each rubric item grouped by category with `awarded/points`
  and feedback, then the total, a `Safety review needed` line when `capped`, and
  the band line.

- [ ] **Step 1: Write the failing tests** — plan panel: submitting with only a
  diagnosis set succeeds and reaches `phase == "review"`; the evidence list
  contains only known facts; selecting a diagnosis and pressing Submit records
  `plan_diagnosis`. review panel: after the main fixture, the panel text contains
  the epilogue, `Safety`, and `100`; after the adverse fixture it contains
  `Safety review needed` and `59`.

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement both panels.** Review replaces the panel host contents
  and hides the tab strip; Alert stays visible until `phase == "review"`.

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Commit** — `git commit -m "add plan and review panels"`.

---

### Task 16: End-to-end smoke, restart, and README

**Files:**
- Create: `tests/test_end_to_end.gd`, `README.md`
- Modify: `ui/panels/review_panel.gd` (add **Start again** button)

**Interfaces:**
- Consumes: everything.
- Produces: a `Start again` button that builds a fresh `CaseSession` from the
  same loaded content and re-enters `Briefing` with a new attempt ID, leaving the
  finished session untouched in memory for that frame.

- [ ] **Step 1: Write the failing test** — drive the whole workstation headless
  from briefing to review by pressing panel buttons (Chart → Interview →
  Investigations → Mechanism → Plan), assert `phase == "review"`, then press
  `Start again` and assert the new session has `revision == 0`, `tick == 0`,
  `units_spent == 0`, and that the review text is gone from the tree.

- [ ] **Step 2: Run to verify failure.**

- [ ] **Step 3: Implement `Start again`.**

- [ ] **Step 4: Run to verify pass.**

- [ ] **Step 5: Boot the real window once**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --path . --quit-after 120`
Expected: no script errors in stdout; exits 0.

- [ ] **Step 6: Write `README.md`** — how to run, how to run the tests, the
  directory map, how to add a case (the nine JSON files and the validator), and
  the educational-simulation disclaimer.

- [ ] **Step 7: Final full test run**

Run: `godot --headless --path . --script res://tests/run_all.gd`
Expected: every test PASS, exit code 0.

- [ ] **Step 8: Commit** — `git commit -m "add restart flow end-to-end test and readme"`.
