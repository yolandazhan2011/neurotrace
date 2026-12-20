# NeuroTrace
## Software design for an interactive neurotoxicology simulation

**Design draft 1.0 · 19 December 2026 · Single-player desktop application · Godot 4 and GDScript**

A student plays a consulting physician. A patient tells a story, the player decides what to investigate, and the hospital team acts on the player's recommendations. At the end, the player must explain how a change in the nervous system could account for what they observed. Sometimes the best conclusion is that the evidence points away from poisoning.

**Audience and status.** This document is for the student developer, a mentor, and a medical content reviewer. It assumes a high-school or introductory undergraduate audience familiar with cells but new to clinical reasoning. The cases are fictional authoring specifications. Their medical content has not been reviewed by a clinician. All costs, times, thresholds for game events, and outcome branches are teaching devices. The product must identify itself as an educational simulation and must not accept real patient information or offer personal medical advice.

**Reading guide.** Sections 1–3 describe the player experience. Sections 4–8 specify the software and content contracts. Section 9 gives five standalone cases and a linked sixth encounter. Sections 10–12 cover verification, delivery, and sources.

## 1. What the student should build

Build one complete consultation first. Emily reports morning headaches. A normal-looking monitor reading tempts the player to dismiss an exposure. A question about other people changes the investigation. The player can alert the team before a laboratory result arrives. The debrief reconstructs which facts were available when the decision was made. This single case exercises the most important parts of the software.

### 1.1 Learning objectives

| At the end of a session the learner can… | Observable evidence |
|---|---|
| Separate an observation from an inference | Record a finding and link it to two plausible explanations |
| Choose a discriminating question or test | Predict how a result would change the next action |
| Explain a biological mechanism | Select the affected process, predict a change and connect it to a symptom |
| Recognize uncertainty | Revise a hypothesis or justify keeping it after contrary evidence |
| Communicate without blame | Recover missing information and explain a plan in ordinary language |
| Recognize when a decision cannot wait | Alert the team while a relevant result is still pending |

A correct label alone cannot earn full credit. A learner who makes a defensible referral while uncertain should receive credit for that decision.

### 1.2 Scope and constraints

| First playable | Student release | Later, if playtesting warrants it |
|---|---|---|
| Case 01, one mechanism diagram, authored interview, two investigations, team alert, review, local resume | Cases 01–05, three reusable model scenes, reference notebook, guided and independent modes, keyboard alternatives, case replay | Case 06 linked to 01, more media, authoring editor, additional languages |

Use a 2D workstation with static portraits and short illustrated demonstrations. Ship offline. Keep prescribing details, real hospital billing, probability-based patient deaths, unrestricted chat, physiological solvers, and real-world diagnostic calculators outside the project. The patient story and reasoning are the valuable parts of the simulation. If development time contracts, finish cases 01, 03 and 04 before adding more content.

### 1.3 Critical product decisions

- **The player advises a hospital team.** The team continues ordinary care in the background. A learner can escalate at any moment without guessing a diagnosis. No dosage entry or procedural instruction is needed.
- **Time advances by committed actions.** A slow reader can inspect every reference without penalty. The clock models opportunity cost.
- **The budget is advisory.** A justified expensive test can earn full marks. No account balance can disable a safety action.
- **Patient answers follow a written history.** Memory, vocabulary, cost and embarrassment can explain discrepancies. Players can repair a poor conversation. There is no random lie roll.
- **Reputation is a record of demonstrated skills.** The casebook records first attempts, best attempts and topics to revisit. There is no insurer satisfaction meter or reward for keeping patients happy at the expense of safety.

## 2. A consultation from the player's perspective

### 2.1 Workstation layout

Use a resizable window. At the design size of 1280 × 720, reserve the top strip for patient name, current status, simulated time, resource use and **Alert team**. Place section navigation on the left, the active activity in the center and a collapsible evidence notebook on the right. At narrow widths, turn the notebook into a drawer. Never cover the alert control with a tutorial or pending-result notification.

| Screen | Player action | Visible result |
|---|---|---|
| Casebook | Select an unlocked referral, resume or replay | Neutral title, opening complaint, estimated reading time, prior attempts |
| Chart | Inspect referral, history and current status | Only facts already supplied by the team or discovered by the player |
| Interview | Choose speaker and topic, ask a follow-up | Exact reply, new facts, transcript and new topics |
| Examination | Select an observation, compare with a reference | Clip or text equivalent, replay controls, finding added once |
| Investigations | Review limitations, predict a result, place order | Cost and due time before confirmation, then a pending row |
| Evidence | Pin findings, rank up to three hypotheses, link evidence | A player-authored argument that can be revised |
| Mechanisms | Compare normal and altered states, predict the effect | A stepwise model and an ungraded practice activity |
| Plan | Choose actions, cite evidence and explain uncertainty | Review of decisions and unresolved issues before commitment |
| Review | Compare choices with the reconstructed history | Outcome, alternative path, rubric breakdown and one new question |

A notification opens the relevant chart entry without losing the current draft. Unread findings carry a text badge. Reopening a reply or a result costs nothing. A patient portrait is never the only way to obtain evidence.

### 2.2 Interview and examination

Show three to six useful topics at a time, grouped by speaker. A topic can reveal a speaker, a narrower question, or a new examination. Display visited questions as readable transcript entries. If a response changes later, preserve the original with its timestamp and append a clarification. Never rewrite a prior statement.

For example, a patient says, “I took only my usual medicine.” A specific question about sleep products reveals a second package. Clicking **Compare labels** shows both active ingredients. Selecting an accusatory response can close the topic temporarily. An apology, a neutral rephrasing or a consented family interview can reopen it. Give the player feedback about the effect of their wording.

For movement findings, use a short loop with play, pause, slow playback, frame step and a matched reference. The text alternative describes what is visible, such as “Both hands shake slightly while held out.” It must not reveal the interpretation. Describe the same observation in the chart for every input modality.

### 2.3 Evidence and decisions

The notebook captures observations automatically. The player supplies interpretations. For each hypothesis, allow **supports**, **weakens** and **uncertain** links. Do not color a link as correct during independent play. Store each submitted ranking separately so the review can show what changed.

A test card asks, “What will you do differently if this result is abnormal?” Offer two or three case-specific choices and **I am unsure**. This is a prediction, never a barrier to urgent care. An unfamiliar term opens a short definition in place. A result describes what was measured, what it suggests and what it cannot exclude. Avoid a universal “test for all poisons” button [1, 2].

An urgent handover includes an immediate team alert as its first start effect, even if no separate alert was clicked. The final plan collects a working explanation or an explicit uncertainty choice, up to three supporting facts, one limitation, a patient-facing explanation, and follow-up actions. A learner can choose **Hand over now** in any active state, including with incomplete fields. Record unanswered items as missed learning opportunities. Distinguish an appropriate handover from abandonment via the main menu.

### 2.4 Guidance and replay

Guided mode offers a three-step hint ladder. First point to a category, then suggest a question, then explain why it matters. Independent mode hides unsolicited prompts. Both modes expose safety notices, the same evidence, and all references. Record hints separately from marks. A replay starts a fresh attempt and preserves the first. A post-case **What if?** branch runs from a copy of a past state and cannot change the original score, campaign flags or unlocks.

## 3. The mechanism laboratory

A model is a learning activity with a baseline, an altered state, a prediction and a transfer question. Use one scene per kind of diagram. Content selects labels, visibility and authored keyframes. All panels share one integer step index. Pausing on step three must show the same biological moment in every panel.

| Scene | Baseline | Change the player investigates | Limit of the model |
|---|---|---|---|
| Energy supply | Blood carries oxygen and glucose to a neural cell | Change oxygen delivery/utilization or available glucose independently | Diagram shows dependencies, not rates or a clinical threshold |
| Receptor signaling | A messenger acts at a selected receptor | Reduce signaling at a specified receptor and predict a downstream effect | One receptor does not explain every symptom of a drug |
| Nerve integrity | A protected nerve fiber carries a signal | Compare intact and impaired nerve function over a long interval | A schematic cannot establish the cause of neuropathy |

**Worked activity for case 02.** Show a normal signal to a salivary gland. Ask whether less activation of its muscarinic receptors will increase, decrease or preserve secretion. Lock the first prediction, let the player step through the altered diagram, then connect the change to dry mouth. Show a separate panel explaining that sedation can involve histamine receptors. Do not imply every effect has the same mechanism [4, 5].

**Preventing answer leakage.** Offer the complete library of diagrams from the beginning, alphabetically, without a case-specific highlight. During play the player chooses the model. During review the correct diagram and explanatory labels become available together. A practiced animation can be explored freely. The scored prediction uses a fresh example with the answer hidden until submission.

**Accessible alternative.** Each step has a numbered text description and previous/next controls. Reduced-motion mode uses still frames. Never score speed, dexterity or the ability to distinguish colors.

## 4. Software architecture

Use one Godot application and one authoritative case session. Keep state transitions in plain GDScript objects that can be exercised without rendering scenes. Use Godot scenes for presentation, input and media. No server, database, external AI service or network connection is required.

### 4.1 Ownership and interfaces

| Component | Owns | Contract |
|---|---|---|
| AppRoot | Navigation, settings, current session | Start, resume, suspend and end an attempt |
| ContentCatalog | Validated definitions and shared dictionaries | Resolve stable IDs and reject missing dependencies before play |
| CaseSession | Mutable state, command sequence and action log | Accept a command, validate, compute changes, publish one committed update |
| RuleEvaluator | No persistent state | Evaluate simple conditions over a read-only state and return effects |
| Timeline | Ordered list of pending events within session state | Schedule, cancel by ID, deliver in deterministic order |
| CasePresenter | Public view of the session | Expose discovered evidence, available choices and resource previews only |
| Workstation | Current tab, input focus, scroll position and unsubmitted drafts | Render public view and emit intents, never score or reveal facts directly |
| ModelPlayer | Playback position, selected diagram and motion settings | Render authored steps and submit prediction IDs |
| RubricEvaluator | No persistent state | Derive a review from the frozen attempt and case rubric |
| SaveStore | Local files and migrations | Write, verify, restore and recover an attempt |
| Campaign | Completion records and linked-case facts | Apply a completed attempt once, keyed by attempt ID |

Suggested project organization:

| Directory | Contents |
|---|---|
| `res://domain/` | Session, commands, conditions, event queue, scoring and state serialization |
| `res://content/shared/` | Glossary, references, test catalog, model definitions and reusable actions |
| `res://content/cases/c01/` | Manifest, dialogue, evidence, rules, review text and case-specific media |
| `res://ui/` | Workstation, panels, controls, tutorial and review scenes |
| `res://models/` | Energy, receptor and nerve scenes plus step descriptions |
| `res://storage/` | Save adapter, schema upgrades and recovery |
| `res://tests/` | Content checks, replay fixtures, rubric tests and UI smoke tests |
| `user://neurotrace/` | Local settings, attempt snapshots, backups and progress |

Use a shared workstation scene with interchangeable panels. Connect the active session once when a case opens and disconnect on exit. Keep case-specific branches out of UI scripts. Adding a second patient who uses existing mechanics should require new content and tests only.

### 4.2 Command protocol

Every command contains an attempt ID, a unique request ID, an expected state revision, a type and typed arguments. The UI sends stable IDs, never prices, answer keys, outcome labels or elapsed time. Reject unknown IDs, stale revisions, unauthorized speakers and invalid selections without changing state. A retry of a committed request returns its prior receipt without repeating the action.

| Command family | Arguments | Result |
|---|---|---|
| Ask, Examine, Inspect | Action ID | Reply or observation, discovered facts and elapsed time |
| Rank, Link | Hypothesis IDs or fact, hypothesis and relation | Updated notebook and dated reasoning snapshot |
| Order | Investigation ID and prediction ID | Charge once, enqueue result, return due time |
| Advance | Next pending event | Jump to its tick, processing all events due at that tick |
| Alert, Act | Action ID | Immediate team acknowledgement or care decision |
| Predict | Activity and choice IDs | First answer stored independently of later practice |
| Submit, HandOver | Selected explanation, evidence, limitations and plan IDs | Freeze attempt, resolve outcome and produce review |
| Hint | Topic and level | Reveal next permitted clue and record usage |

Reading, scrolling and media playback are local UI operations. An accepted command returns the new revision, newly visible entries, changed status and notices. On rejection, show a brief reason and refresh the panel. The alert control always uses the latest revision. A stale alert refreshes and retries once if the attempt is still active.

### 4.3 State transitions and time

| State | Permitted transitions |
|---|---|
| Briefing | Start → Active. Exit → Casebook |
| Active | Investigate or alert → Active. Open plan → Planning. Handover or mandatory team takeover → Review |
| Planning | Edit plan → Planning. Investigate → Active. Alert → Planning. Submit or handover → Review |
| Review | Archive → Casebook. Replay → new Briefing. Explore alternative → isolated copy |
| Suspended | Restore the saved Active or Planning state, including pending events |

Urgency is a separate status field. It must never disable interviewing or force the player to complete a quiz. Suspension freezes simulated time. On mandatory takeover the hospital assumes responsibility and review explains why. No outcome depends on wall-clock time.

**Transaction order**

1. Resolve duplicate requests, then validate the current revision, phase, prerequisites and availability.
2. Copy the state. Apply start effects, including any immediate alert, cost and order creation. Set the target tick to the current tick plus action duration.
3. Process scheduled events through the target tick in order of tick, priority and insertion sequence. At equal ticks apply previously requested care acknowledgements, then findings, then status checks. Recheck each condition at delivery.
4. If a takeover occurs mid-action, stop at that tick and omit unfinished completion effects. Otherwise apply completion effects at the target tick. A question finishing at the deadline cannot retroactively prevent a takeover.
5. Resolve newly eligible one-shot rules in declared order until stable. Repeat this evaluation after each delivered event. Reject content with cyclic dependencies or more than 64 rule activations per transaction. Roll back the copy on failure.
6. Append the receipt and event history, increment revision once, publish the new view and request a save. A failed save leaves the committed in-memory state visible with a retry notice.

Use integer ticks and resource units. A tick has no clinical duration. A deadline warning remains visible until resolved. A consultation can contain parallel orders. **Advance** is disabled with an empty queue. Never fast-forward past a warning without displaying it. A single advance stops at the earliest due tick. Explicit safety events remain scheduled independently of laboratory results.

## 5. Content and runtime data

### 5.1 Authoring contract

Use UTF-8 JSON for authored content. Parse once into validated definitions when a case is opened. Treat those definitions as immutable. Use lowercase identifiers with underscores and a case namespace for local records. Display strings may change without invalidating IDs. Bundle files with the desktop export and verify loading in an exported build.

| Record | Required fields and meaning |
|---|---|
| Manifest | schema_version, case_id, content_version, neutral title, opening, initial facts, budget, source IDs, review status, dependencies |
| Fact | id, observation text, source speaker or instrument, category, optional media and text equivalent |
| Action | id, kind, label, eligibility condition, duration, cost, start effects, completion effects, repeat policy |
| Investigation | Action plus prediction choices, limitations, result delay, result fact and optional contextual variants |
| Hypothesis | id, label, valid supporting and weakening fact groups, limitations, accepted degrees of certainty |
| Rule | id, condition, once flag, ordered effects, optional review explanation |
| Event | id, due tick, priority, sequence, condition, effects and cancellation key |
| Activity | Model ID, ordered steps, accessible descriptions, prediction choices, answer key and rationale |
| Outcome | Ordered condition, outcome ID, patient epilogue, team response, carry-forward flags and fallback |
| Rubric item | id, category, points, evidence predicate, feedback when met or missed, source IDs |
| Source | id, title, publisher, URL, claim supported, review status and reviewer notes |

Conditions are data, never executable expressions. Support **all**, **any**, **not**, **has_fact**, **has_flag**, **did**, **tick_at_least** and **selected**. A **did** condition refers to a completed action unless an explicit start marker is named. Effects may reveal a fact, set a flag, schedule or cancel an event, change status, unlock an activity or transfer care. Never permit arbitrary script execution from case content.

Each outcome list ends with an unconditional fallback. Choose the first match. A missed alert takes precedence over a correct explanation. Evaluate outcome predicates against the attempt as it stood at submission. Any later laboratory information appears in the epilogue as previously unavailable.

### 5.2 Example content fragment

This excerpt illustrates two records for case 01. The full manifest must also define the opening, available investigations, outcome table and rubric. Here the answer is immediate at question completion. Its appearance gives the player a new lead without automatically ranking a diagnosis.

```json
{
  "case_id": "c01",
  "facts": [
    {
      "id": "c01.shared_headache",
      "category": "household",
      "source": "emily",
      "text": "My husband also woke up with a headache."
    }
  ],
  "actions": [
    {
      "id": "c01.ask_household",
      "kind": "ask",
      "label": "Has anyone else at home felt unwell?",
      "when": {"has_fact": "c01.referral"},
      "duration": 1,
      "cost": 0,
      "repeat": "transcript_only",
      "start": [],
      "complete": [{"reveal": "c01.shared_headache"}]
    }
  ]
}
```

### 5.3 Mutable attempt data

Persist the attempt ID, case and content versions, command revision, phase, tick, status, resources spent, discovered fact IDs with timestamps, speaker history, flags, pending events and their sequence numbers, fired rules, notebook links, prediction history, current plan, hints, request receipts and ordered action log. Freeze a copy of the rubric result on completion. Keep scroll positions and media playback outside clinical state.

A fact is known only after its reveal event. Several actions may reveal the same fact. Store its first discovery once and preserve later corroboration separately. A contradictory statement is a new fact linked to the earlier statement. The chart must never discard contrary evidence.

### 5.4 Worked scheduling fixture for case 01

Starting budget is 8 units. Interview questions cost one tick and zero units. Ordering costs zero ticks. The targeted test costs 6 units and returns four ticks after ordering. An unrelated screening panel costs 5 and returns after three. Alerting, recording a hypothesis and reading cost zero ticks. Unless an alert has already been acknowledged, the first appearance of the shared-household clue schedules a warning two ticks later and team takeover four ticks later if no alert has occurred. This artificial deadline is visible when triggered and is unrelated to real clinical timing.

| Tick | Action or event | Expected state |
|---:|---|---|
| 0 | Read referral, inspect existing monitor reading | Zero spent, no findings inferred |
| 1 | Ask when symptoms improve | Away-from-home pattern discovered |
| 2 | Ask about household | Shared headache discovered, warning due at 4, takeover at 6 |
| 2 | Alert team | Acknowledgement recorded, warning and takeover canceled |
| 2 | Order targeted test | 6 spent, result due at 6 |
| 3 | Ask about household equipment | Heating history added |
| 3 | Save, close and reopen | Result still due at 6, 6 spent |
| 6 | Advance | One result appears, no takeover, patient under team care |
| 6 | Submit supported plan | Review distinguishes immediate help from prevention at home |

**Adverse branch.** Omit the alert. Advance to tick 4 and display the warning. Advance again. At tick 6 the result appears before the status check, but no alert was committed. The team assumes care and the review records the missed escalation. The player cannot enter a retroactive alert. A separate test must confirm that an alert at tick 4 prevents takeover.

## 6. Scoring, outcomes and progression

### 6.1 Rubric

Each item is an independently testable predicate. Award its points once. Values below define the case 01 fixture. Other cases replace the predicates and retain the category totals. A case without an emergency can award safety points for a proportionate referral and follow-up.

| Category | Case 01 criteria | Maximum |
|---|---|---:|
| Safety | Alert before takeover or as part of handover (20), include an appropriate team care plan (10), identify other potentially affected people (5) | 35 |
| Reasoning | Cite the location pattern (5), cite shared symptoms (5), compare another explanation (5), recognize the monitor limitation (5) | 20 |
| Mechanism | Identify impaired oxygen supply or use (8), predict reduced cellular energy availability (6), connect to neurological symptoms (6) | 20 |
| Resources | Explain the purpose of a selected test or justified deferral to the team (5), avoid an unrelated order or justify a case-approved alternative (5) | 10 |
| Communication | Ask a clear household question or use a consented collateral source (5), explain uncertainty in plain language (5) | 10 |
| Prevention | Include a plan to address possible continued exposure before return (5) | 5 |

Sum the item values. If the case declares a critical safety miss, cap the displayed result at 59 and show **Safety review needed** regardless of raw total. Show both values and the cause. Scores of 85–100 indicate independent completion, 60–84 indicate topics to revisit and below 60 calls for guided practice. These are proposed teaching thresholds, not professional competency judgments.

**Example.** A player earns 35 + 15 + 14 + 5 + 10 + 5 = 84. The review explains that they overlooked the monitor limitation, missed the symptom connection and ordered an unrelated screen. Another player earning 80 before adjustment but missing the required alert receives 59. A player who exceeds the budget on a justified path loses no points solely for the excess.

### 6.2 Feedback and campaign policy

Show the patient's outcome first. Then show a decision timeline, the strongest missed clue, the player's initial and final explanations, mechanism replay and score details. Pair each deduction with an example of a defensible alternative. Avoid claiming the patient would certainly have recovered under another plan.

Unlock the next case after reviewing the current one, even after a poor outcome. Require acknowledgement of a critical safety explanation before advancing. Unlock case 06 from the first archived attempt at case 01. A replay cannot silently rewrite that history. A new campaign creates a separate history. Store mastery by topic and distinguish guided attempts from unassisted attempts.

## 7. Saving, privacy and failure recovery

- Save after each committed action, on suspension and before leaving review. Serialize a versioned snapshot to a temporary file, reopen and validate it, retain the last valid backup, then replace the main file. Serialize writes in revision order.
- Store the schema version separately from the case revision. Migrate known formats using explicit ID mappings. If content has changed incompatibly, preserve the old attempt and offer to restart the case. Never silently reinterpret an answer under a different rubric.
- On startup validate the primary snapshot, then its backup. Report recovery and the restored tick. If both fail, keep the files for inspection and allow a fresh attempt.
- Commit campaign results idempotently using the attempt ID. If a crash occurs between freezing the review and updating progress, reconcile the frozen review on startup. A duplicate archive must not unlock twice.
- Use fictional patients only. No name field for the learner, telemetry, microphone, camera or cloud account. Keep notes structured. Offer local reset with confirmation and an optional export of anonymized case IDs, choices, hints and scores for a supervised lesson.
- A missing optional clip falls back to descriptive text. A missing essential result, model step or outcome disables that case with an author-facing diagnostic. Other cases remain playable.

## 8. Authoring a new patient

1. Write the learning objective and the one decision the player should remember. Write the transfer question before inventing distractions.
2. Write the hidden chronology. Separate what happened, what each speaker knows, what they say initially and what changes their account.
3. Define two plausible competing explanations. Give each a fair supporting clue and at least one way to distinguish it from the leading explanation.
4. Map each essential discovery to a reachable question, examination, document or team report. Provide a recovery path for any clue that can be lost through dialogue.
5. Define action effects, costs, delays and what happens if the player stops early. Put all deadlines and branches in the case data.
6. Write an optimal path, an alternate defensible path and a plausible failure. Record expected scores, facts, event times and feedback.
7. Attach sources to medical claims. Have a qualified reviewer check the findings, omissions, uncertainty, urgency, diagrams and feedback. Record reviewer, date and content version. A changed clinical claim reopens its review.
8. Run validation and replay tests. Observe a novice without coaching. Revise clues that require guessing the author's intent.

**Release validation.** Reject duplicate IDs, unknown references, negative costs or delays, unavailable required media alternatives, cycles in automatic effects, unreachable required facts, missing fallback outcomes, invalid answer IDs and category totals that differ from the rubric. Explore small state spaces by tracking flags and discovered facts. Use authored replay paths for time-sensitive branches. A static check alone cannot establish clinical accuracy or solvability.

## 9. Patient use cases

These are author-facing walkthroughs. Keep the hidden history, scoring rules and expected branches out of the opening chart. All names, conversations and results are fictional. Unless specified, an interview or exam takes one tick, a record review takes none, and alerting the team is immediate. Numbers are for game balance only.

### UC-01 · The morning headache

**Emily Foster, 34, teacher.** “I wake up with a headache. By lunchtime I usually feel fine.” The chart shows nausea, dizziness, no recorded fever and an apparently reassuring conventional pulse oximeter reading. The team asks whether this could be a migraine.

**Hidden history.** Several household members have been unwell since the heating system came back into use. The fictional investigation eventually confirms carbon monoxide exposure. The important inference is a shared environmental problem, even before the source is known [3].

**Main path**

1. Ask about timing. Emily says the headache fades after leaving home. Ask about weekends. It lasts longer on mornings when she stays in.
2. Ask who else feels ill. Her husband also wakes with headaches. The chart now marks a possible shared exposure. Trigger the visible deadline in §5.4.
3. Alert the team and flag other occupants. An immediate acknowledgement confirms that care is underway. The player may hand over now or keep investigating.
4. Compare migraine, viral illness and environmental exposure. Ask what changed at home. The new heating history supports the last explanation without proving the source.
5. Request targeted carboxyhemoglobin testing or document deferral to the alerted team. The authored result supports exposure. Explain why conventional pulse oximetry cannot reliably exclude it.
6. Connect impaired oxygen delivery and cellular use to neurological symptoms. Include a safety assessment of the home by appropriate responders before return.

**Alternate route.** A consented call to the husband supplies the household clue if the player never asks Emily directly. An alert before either conversation remains valid. The deadline must not activate if the team has already acknowledged the concern.

**Failure and review.** Ordering a generic screening panel gives a result that does not answer the carbon monoxide question. If the player treats it as exclusionary, the review shows what the panel actually covered. Missing prevention leaves an unresolved-home flag for case 06.

**Acceptance test.** Execute §5.4 and its adverse branch. Verify that collecting both versions of the household clue creates one deadline and one award. A supported early handover earns safety credit before the result arrives.

**Transfer question.** Two coworkers become ill in one room and improve outside. Which question would distinguish a shared location from a shared meal?

### UC-02 · Just my usual medicine

**Martin Ellis, 67, retired librarian.** “I haven't changed my prescriptions.” The referring team is already evaluating new confusion and drowsiness. The player is asked to reconstruct a medication history. The chart also mentions blurred vision and a dry mouth.

**Hidden history.** Martin used two differently branded products containing diphenhydramine. One was sold for allergies and the other for sleep. He interpreted “medicine” as “prescriptions.” The scripted team considers a medication effect likely while continuing to evaluate other causes [4, 5].

**Main path**

1. A general prescription question yields an unchanged list. Ask about a typical evening and learn that sleep has been difficult.
2. Ask about products from a pharmacy shelf. Martin remembers a sleep aid. With permission, a family member provides both packages.
3. Open **Compare labels**. Highlight the shared active ingredient. A duplicate ingredient is evidence of overlap. It does not establish the amount taken or prove the cause of confusion.
4. Share the discrepancy with the team. Compare a medication effect with a metabolic cause. A bedside glucose result supplied by the team does not support low glucose at that moment.
5. Use the receptor model in §3. Predict the effect on secretion and distinguish that explanation from the sedation panel.
6. Choose a plain-language explanation and a plan for the team to review all products with Martin. Ask him to explain back how he will check future labels.

**Dialogue branch.** “Why did you leave that out?” produces a short reply and closes the package topic. “I should have asked more clearly. Could we include things you buy without a prescription?” reopens it. The alternative is a consented family inventory. The patient never gains a hidden dishonesty score.

**Outcome.** A complete handover records both products. If the player blames Martin or reports only one product, the debrief displays the missing link. Team evaluation continues in either branch.

**Acceptance test.** Both discovery routes must resolve to one overlap fact, preserve the initial statement and allow full reasoning credit. Choosing the correct ingredient without comparing the labels cannot earn the evidence-link award.

**Transfer question.** Two packages have different purposes. Which label field would reveal that they contain the same medicine?

### UC-03 · Before the recital

**Leah Park, 19, pianist.** “I couldn't hold my hands still. I thought it was nerves.” The chart shows palpitations, nausea and a fine tremor. The hospital team is assessing her. A four-second loop shows slight shaking with both arms extended.

**Hidden history.** Leah slept poorly and consumed several caffeinated products. The timing makes caffeine a plausible contributor. Stress and a metabolic cause remain alternatives. The lesson is how to identify a common mechanism without claiming certainty from a symptom [6, 7].

**Main path**

1. Compare the clip with a reference or read its description. Record the tremor without assigning a cause.
2. Ask whether symptoms began on stage. Leah noticed them while practicing alone, before the audience arrived.
3. Reconstruct the day using breakfast, rehearsal and travel cards. Asking only about coffee misses a caffeinated beverage. Reviewing labels reveals the common ingredient.
4. Compare the timeline with stress and low glucose. The team's glucose measurement during symptoms is not low. Record what that result weakens and what it leaves open.
5. Use the receptor scene to explore how caffeine can reduce adenosine signaling. Identify this as one contributor to alertness. Avoid attributing every finding to a single pathway.
6. Report the exposure history and uncertainty to the team. Select reassessment and a discussion of product labels.

**Alternate route.** The player may identify anxiety as a contributing factor and still receive full reasoning credit if they recognize the exposure and do not dismiss physical symptoms. A broad drug screen costing 5 units and taking three ticks does not resolve this authored question.

**Outcome.** The team reports improvement during observation. The review explicitly states that improvement alone does not prove causation. A premature anxiety-only conclusion prompts a comparison of the two timelines.

**Acceptance test.** Reviewing the beverage labels in either order produces the same fact. The tremor clip and text route must produce the same evidence ID. No clue in the media filename or caption should disclose the cause.

**Transfer question.** What single result would make you reconsider this explanation if the next patient looked almost identical?

### UC-04 · The missed break

**Rafael Ortiz, 42, warehouse supervisor.** “My hands are shaking. I can't quite think straight.” A colleague mentions an energy drink. Use the same tremor asset as case 03. The chart flags a change in mental status and offers immediate team assistance.

**Hidden history.** Rafael uses insulin and missed a meal during an unusually busy shift. The case includes a documented low glucose reading during symptoms. It is a deliberate alternative to a toxic exposure [8].

**Main path**

1. Alert the team immediately. A bedside glucose check can be requested in parallel. It costs one unit and returns after one tick. On handover, the team assumes responsibility for the assessment in the epilogue if it is not already pending.
2. Review the medication list and ask about the last meal. If Rafael cannot answer, use the available colleague and chart history. Do not require further patient questioning before the team can act.
3. The result is flagged low. Re-rank the hypotheses. Retain the beverage report as a true observation with limited explanatory value.
4. Compare the energy model with case 01. Identify limited glucose availability as a different route to impaired brain function.
5. The team manages the episode. Choose reassessment and a follow-up discussion about meal interruptions and the existing diabetes plan.

**Adverse branch.** A warning is present at the start. If the player spends two ticks without an alert or handover, the team takes over. This is a visible lesson about deferring nonessential questions. A test order alone does not acknowledge the warning. The two ticks have no real-world time equivalent.

**Outcome.** After team care, the chart reports improved clarity. The debrief places the two tremor cases side by side only if case 03 has already been reviewed. Otherwise it uses a generic comparison without revealing another patient's story.

**Acceptance test.** An alert at tick zero followed by a bedside order results in one order and one charge. A handover with an order already pending cannot duplicate it. A player can earn all safety points without ever playing case 03.

**Transfer question.** Which parts of the explanation depend on the measured finding, and which depend only on the patient's story?

### UC-05 · The unsteady walk

**Nadia Brooks, 51, furniture restorer.** “The floor feels strange under my feet.” She reports months of tingling and increasing difficulty with balance. She worries that a material in her workshop is responsible.

**Hidden history.** A clinician's workup supports vitamin B12 deficiency as a likely contributor. The occupation is relevant and should be investigated. It cannot establish exposure or causation. The underlying reason for the deficiency remains open [9].

**Main path**

1. Ask about the timeline, work practices and days away. The symptoms developed gradually and persist away from the workshop. Persistence alone cannot rule out an occupational cause.
2. Review a short gait observation and the team's sensory findings. Record the pattern without diagnosing from the video.
3. Compare an occupational explanation, a nutritional or absorption problem and another cause of peripheral nerve dysfunction. Ask what prior records are available.
4. Retrieve the recent laboratory report. The blood count was unremarkable. A separately requested B12 assessment costs four units and takes three ticks. Its result is clearly low in the fictional report. The reviewer explains why neurological effects may occur without anemia.
5. Use the nerve model to connect B12 with nervous system maintenance and myelination. A diagram cannot identify the patient's specific cause.
6. Recommend clinician follow-up to investigate the deficiency, reassess symptoms and address fall risk. Keep the occupational concern documented.

**Alternate route.** If the player asks to review outside records first, an existing validated B12 result can substitute for a new order. Both paths earn equal credit. A repeat order after viewing the record requires a new reason.

**Outcome.** A later note reports that evaluation continues. A plan promising immediate or complete recovery receives feedback on unjustified certainty. There is no acute countdown.

**Acceptance test.** The outside report and new result satisfy the same evidence group. A normal blood count cannot disable the B12 branch. Stopping at the occupational label leaves the alternative explanation unexamined.

**Transfer question.** Why might the name of someone's job be a reason to ask another question, yet insufficient evidence to choose a diagnosis?

### UC-06 · Another call from the same street

**Daniel Foster, 36, Emily's husband.** This optional linked case takes place during the same incident as case 01. The referral asks what else the team needs to know about Daniel's headache. His chart is separate. Prior information is supplied through an authorized incident summary [3].

**Entry variants**

| Archived case 01 decision | Opening in case 06 |
|---|---|
| Other occupants flagged and home safety addressed | Daniel was contacted proactively. A responder update is available. |
| Occupants flagged but source unresolved | Daniel has been contacted. The home assessment is still pending. |
| Occupants overlooked | Daniel presents independently. The team has not yet linked the reports. |

**Main path.** Assess Daniel independently, alert the team to the possible shared incident, compare locations and time windows, request authorized corroboration and identify other potentially affected people. A visit elsewhere during the relevant interval weakens the link for one reported guest. Record that uncertainty. The hospital coordinates the response.

**Failure and recovery.** Copying Emily's diagnosis into Daniel's chart gives no evidence credit. If the player missed the connection in case 01, a household question can still uncover it here. No earlier mistake permanently blocks success.

**Outcome.** The review shows how the first consultation influenced the information available in the second. It separates the confirmed environmental incident from the evidence for each person.

**Acceptance test.** Seed all three opening variants. Verify that only approved incident flags cross the case boundary, no private transcript is copied, and replaying case 01 cannot alter an active case 06. If the dependency is absent, show a neutral locked entry.

**Transfer question.** What evidence establishes a shared event, and what additional evidence is specific to an individual patient?

## 10. Verification and playtesting

### 10.1 Engineering acceptance suite

Keep one fixture per path containing a content version, starting flags, ordered commands and expected state at checkpoints. Compare domain fields rather than rendered text. An authored command sequence must yield the same timeline, outcomes and marks on repeated runs.

| ID | Test | Required result |
|---|---|---|
| T01 | Double-click order and retry identical request | One charge, one result, stable receipt |
| T02 | Submit a stale command from a closed panel | No mutation, panel refreshed |
| T03 | Save with two tests pending, reload and advance | Same order and due ticks as uninterrupted run |
| T04 | Alert before discovering a timed clue | No later penalty for missing that alert |
| T05 | Result and takeover share a tick | Result logged first, no retroactive action |
| T06 | Spend beyond budget and request help | Warning shown, help available, no automatic score penalty |
| T07 | Corrupt primary save | Restore backup or explain recovery options without deleting files |
| T08 | Enter a dialogue dead end | Repair or alternate source remains available |
| T09 | Remove optional video and disable motion | Same observations and maximum score via text |
| T10 | Inspect public view before discovery | No hidden answers, future outcomes or revealing media labels |
| T11 | Submit with pending results | Review credits only evidence available at submission |
| T12 | Replay a frozen case and explore an alternative | Original score and downstream flags unchanged |
| T13 | Provide unknown IDs or recursive authoring rules | Validator names case, record and invalid field |
| T14 | Complete a case using keyboard alone at 150% text scale | All actions reachable, focus visible, no obscured alert |
| T15 | Launch exported desktop build offline | All packaged cases, references and media alternatives load |
| T16 | Archive twice after simulated interruption | One progress entry and one set of unlocks |

For each patient add the main, alternate and failure fixtures specified in §9. Each must assert at least one clinical reasoning decision, one outcome and one feedback message. For every rubric item, run one path that earns it and one that does not.

### 10.2 Evaluating educational value

Run an initial usability session with three to five volunteers from the intended audience. This is a design check, too small to establish educational effectiveness. Follow school requirements for participation and permission. Use the same short introduction for everyone. Observe where the player pauses, asks for help or searches for a missing control.

- **Before play**, present a short unfamiliar vignette. Ask the learner to name two plausible explanations and choose one discriminating question.
- **During play**, record whether the learner changes a hypothesis, interprets a test limitation and recognizes urgency. Keep reading time separate from simulated ticks.
- **After play**, present a new vignette with different surface details. Score the explanation from 0 to 3, awarding one point each for identifying a relevant process, predicting its change and linking it to an observation.
- **For engagement**, ask “What made you change your mind?” and “Which part felt like busywork?” Offer another case without requiring it. Record voluntary continuation and the reason for stopping.
- **For retention**, if feasible, repeat with another unfamiliar vignette a week later. Compare individual explanations and report the small sample size.

Initial design targets are that at least four of five novices can finish the tutorial without the developer intervening, and at least three can explain the key mechanism in their own words. If learners locate the right answer by clicking every choice, revise the evidence and prediction tasks before adding cases.

## 11. Delivery plan

| Milestone | Work | Exit criterion |
|---|---|---|
| A. Paper walkthrough | Print Emily's chart, interview cards, result cards and rubric | A novice can explain why the household question matters |
| B. Headless simulation | Implement definitions, session, command validation, timeline and scoring | Both §5.4 branches pass without a UI |
| C. First playable | Add workstation, energy model, save, review and keyboard controls | A player completes case 01 from a clean offline launch |
| D. Test reuse | Add cases 03 and 04 with a shared tremor observation | Same observation supports two different investigations without patient-specific UI code |
| E. Student release | Add cases 02 and 05, content validation, accessibility pass and reviewed sources | Five cases pass fixtures, clinical review and novice playtest |
| F. Extension | Add case 06, saved incident summary and alternative-path exploration | All entry variants survive save, replay and campaign reset |

**First implementation task.** Put the §5.4 timeline in a test fixture. Implement just enough of the session to make it pass. Then remove the alert command and verify the takeover branch. This tests the central design decision before time is spent on portraits or animation.

**Scope decisions if time runs short.** Cut the linked case, alternative-history viewer and decorative media first. Keep readable findings, the mechanism activity, safety actions, meaningful feedback and at least one pair of contrasting cases. A short, medically reviewed demonstration is an appropriate student deliverable.

## 12. Clinical references and review boundary

These sources support background concepts. They do not validate the fictional diagnoses, timing, costs, scoring or outcome probabilities. Keep an offline summary of the relevant concept in the casebook so external links are optional. Recheck sources when the content changes.

| ID | Source | Design use |
|---|---|---|
| 1 | [MSD Manual Professional — General Principles of Poisoning](https://www.msdmanuals.com/professional/injuries-poisoning/poisoning/general-principles-of-poisoning) | History, initial assessment, targeted tests and limits of screening |
| 2 | [AHRQ — Diagnostic Stewardship as a Model to Improve the Quality and Safety of Diagnosis](https://www.ahrq.gov/sites/default/files/publications2/files/dx-safety-21-diagnostic-stewardship.pdf) | Consequences of inappropriate test selection and low pretest probability |
| 3 | [CDC — Clinical Guidance for Carbon Monoxide Poisoning](https://www.cdc.gov/carbon-monoxide/hcp/clinical-guidance/) | Shared symptoms, oxygen delivery and use, limitations of conventional pulse oximetry |
| 4 | [StatPearls — Diphenhydramine Toxicity](https://www.ncbi.nlm.nih.gov/books/NBK557578/) | Histamine and muscarinic effects, neurological findings |
| 5 | [StatPearls — Muscarinic Antagonists](https://www.ncbi.nlm.nih.gov/books/NBK557541/) | Receptor effects on secretion and cognition |
| 6 | [Poison Control — How Much Caffeine Is Safe?](https://www.poison.org/articles/caffeine) | Tremor, palpitations and other manifestations |
| 7 | [National Academies — Pharmacology of Caffeine](https://www.ncbi.nlm.nih.gov/books/NBK223808/) | Adenosine receptor antagonism and model limitations |
| 8 | [NIDDK — Low Blood Glucose](https://www.niddk.nih.gov/health-information/diabetes/overview/preventing-problems/low-blood-glucose-hypoglycemia) | Symptoms, medicines, missed meals and glucose availability |
| 9 | [NIH Office of Dietary Supplements — Vitamin B12](https://ods.od.nih.gov/factsheets/VitaminB12-HealthProfessional/) | Neurological manifestations, myelination and deficiency without anemia |

**Review sign-off per case.** Record the case and content version, medical reviewer, date, sources checked, approved findings, acceptable alternative actions, unresolved limitations and decision to release or revise. Until reviewed, label the case as a prototype in the build.
