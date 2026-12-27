extends TestCase

var _seq: int = 0


func _session() -> CaseSession:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads: %s" % str(loaded["errors"]))
	var session := CaseSession.new(loaded["case"])
	session.start("attempt-1")
	return session


func _cmd(session: CaseSession, type: String, args: Dictionary, revision: int = -1) -> Dictionary:
	_seq += 1
	return {
		"attempt_id": "attempt-1",
		"request_id": "r%d" % _seq,
		"revision": session.state.revision if revision < 0 else revision,
		"type": type,
		"args": args,
	}


func _do(session: CaseSession, type: String, args: Dictionary) -> Dictionary:
	return session.execute(_cmd(session, type, args))


func test_start_discovers_initial_facts_and_activates() -> void:
	var session := _session()
	h.eq(session.state.phase, "active", "the attempt is active once started")
	h.ok(session.state.has_fact("c01.referral"), "the referral is known at tick zero")
	h.ok(session.state.has_fact("c01.oximeter"), "the existing monitor reading is known at tick zero")
	h.ok(not session.state.has_fact("c01.household_headache"), "nothing has been asked yet")


func test_ask_costs_one_tick_and_records_transcript() -> void:
	var session := _session()
	var receipt := _do(session, "ask", {"action_id": "c01.ask_timing"})
	h.ok(receipt["ok"], receipt["reason"])
	h.eq(session.state.tick, 1, "one question costs one tick")
	h.eq(session.state.units_spent, 0, "a question costs no units")
	h.ok(session.state.has_fact("c01.timing_morning"), "the answer is discovered")
	h.eq(session.state.transcript.size(), 1, "the reply is written to the transcript")
	h.eq(receipt["revision"], 1, "one committed action advances the revision once")


func test_stale_revision_is_rejected_without_mutation() -> void:
	var session := _session()
	var first := _cmd(session, "ask", {"action_id": "c01.ask_timing"}, 0)
	h.ok(session.execute(first)["ok"], "the first command commits")
	var stale := _cmd(session, "ask", {"action_id": "c01.ask_away"}, 0)
	var receipt := session.execute(stale)
	h.ok(not receipt["ok"], "a command built against revision 0 is refused")
	h.ok(str(receipt["reason"]).contains("revision"), "the reason names the stale revision")
	h.eq(session.state.tick, 1, "the tick is unchanged")
	h.eq(session.state.revision, 1, "the revision is unchanged")


func test_duplicate_request_id_returns_the_prior_receipt() -> void:
	var session := _session()
	var command := _cmd(session, "ask", {"action_id": "c01.ask_timing"}, 0)
	command["request_id"] = "same-1"
	var first := session.execute(command)
	var again := session.execute(command)
	h.eq(again["revision"], first["revision"], "the retry reports the original revision")
	h.eq(session.state.tick, 1, "the action is not performed twice")
	h.eq(session.state.transcript.size(), 1, "the transcript holds one reply")


func test_unknown_action_id_is_rejected() -> void:
	var session := _session()
	var receipt := _do(session, "ask", {"action_id": "c01.nope"})
	h.ok(not receipt["ok"], "an unknown action is refused")
	h.ok(str(receipt["reason"]).contains("unknown"), "the reason says unknown")
	h.eq(session.state.tick, 0, "nothing happened")


func test_locked_question_is_unavailable_until_its_clue() -> void:
	var session := _session()
	var locked := _do(session, "ask", {"action_id": "c01.ask_weekend"})
	h.ok(not locked["ok"], "a topic with an unmet prerequisite is refused")
	_do(session, "ask", {"action_id": "c01.ask_away"})
	var unlocked := _do(session, "ask", {"action_id": "c01.ask_weekend"})
	h.ok(unlocked["ok"], unlocked["reason"])


func test_order_charges_once_and_schedules_its_result() -> void:
	var session := _session()
	var receipt := _do(session, "order", {"investigation_id": "c01.order_cohb"})
	h.ok(receipt["ok"], receipt["reason"])
	h.eq(session.state.units_spent, 6, "the targeted test costs six units")
	h.eq(session.state.tick, 0, "ordering costs no tick")
	h.eq(session.state.timeline.next_tick(), 4, "the result is due four ticks later")
	var again := _do(session, "order", {"investigation_id": "c01.order_cohb"})
	h.ok(not again["ok"], "the same investigation cannot be ordered twice")
	h.eq(session.state.units_spent, 6, "the charge is not repeated")


func test_advance_with_an_empty_queue_is_rejected() -> void:
	var session := _session()
	var receipt := _do(session, "advance", {})
	h.ok(not receipt["ok"], "there is nothing to advance to")
	h.ok(str(receipt["reason"]).contains("nothing"), "the reason says nothing is pending")
	h.eq(session.state.tick, 0, "the tick does not move")


func test_advance_stops_at_the_earliest_due_tick() -> void:
	var session := _session()
	_do(session, "order", {"investigation_id": "c01.order_cohb"})
	_do(session, "order", {"investigation_id": "c01.order_ecg"})
	_do(session, "advance", {})
	h.eq(session.state.tick, 1, "the first advance stops at the ECG")
	_do(session, "advance", {})
	h.eq(session.state.tick, 4, "the second advance stops at the carboxyhaemoglobin result")
	h.ok(session.state.has_fact("c01.result_cohb"), "the result is now known")


func test_household_clue_schedules_one_warning_and_one_takeover() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	h.eq(session.state.timeline.size(), 2, "the clue schedules exactly two events")
	h.eq(session.state.timeline.next_tick(), 3, "the warning is due two ticks after the clue")


func test_second_route_to_the_same_fact_does_not_double_schedule() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	_do(session, "ask", {"action_id": "c01.call_husband"})
	h.eq(session.state.timeline.size(), 2, "the deadline is still scheduled once")
	h.eq(session.state.facts["c01.household_headache"], 1, "the fact keeps its first discovery tick")


func test_alert_cancels_the_deadline_and_happens_once() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	var receipt := _do(session, "alert", {"action_id": "c01.alert_team"})
	h.ok(receipt["ok"], receipt["reason"])
	h.ok(session.state.timeline.is_empty(), "the warning and the takeover are cancelled")
	h.ok(session.state.flags.has("alerted"), "the acknowledgement is recorded")
	h.ok(session.state.has_fact("c01.team_ack"), "the team's reply is in the chart")
	var again := _do(session, "alert", {"action_id": "c01.alert_team"})
	h.ok(not again["ok"], "a second alert is refused")


func test_alert_after_takeover_is_rejected() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	_do(session, "advance", {})
	h.eq(session.state.urgency, "warning", "the warning is visible")
	_do(session, "advance", {})
	h.eq(session.state.urgency, "takeover", "the team has taken over")
	var receipt := _do(session, "alert", {"action_id": "c01.alert_team"})
	h.ok(not receipt["ok"], "an alert after the takeover is refused")


func test_result_is_logged_before_the_takeover_on_the_same_tick() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	_do(session, "order", {"investigation_id": "c01.order_cohb"})
	_do(session, "advance", {})
	_do(session, "advance", {})
	h.eq(session.state.tick, 5, "the result and the takeover share a tick")
	var kinds: Array = []
	for entry in session.state.log:
		kinds.append(entry["kind"])
	h.ok(kinds.has("result"), "the result is in the log")
	h.ok(kinds.find("result") < kinds.find("takeover"), "the result is logged before the takeover")
	h.eq(session.state.phase, "review", "the takeover ends the consultation")


func test_takeover_resolves_an_outcome_without_a_submit() -> void:
	var session := _session()
	_do(session, "ask", {"action_id": "c01.ask_household"})
	_do(session, "advance", {})
	_do(session, "advance", {})
	h.eq(session.state.outcome_id, "c01.out_takeover", "the missed escalation is recorded")
	h.ok(not session.state.rubric.is_empty(), "the review has a score")


func test_predict_stores_the_first_answer_only() -> void:
	var session := _session()
	var first := _do(session, "predict", {"choice_id": "c01.mech_less_energy"})
	h.ok(first["ok"], first["reason"])
	h.ok(session.state.flags.has("predicted_correct"), "the correct prediction is flagged")
	var second := _do(session, "predict", {"choice_id": "c01.mech_more_energy"})
	h.ok(not second["ok"], "the first prediction is locked")
	h.eq(session.state.selected["prediction"], "c01.mech_less_energy", "the first answer stands")


func test_plan_records_and_toggles() -> void:
	var session := _session()
	_do(session, "plan", {"field": "plan_diagnosis", "value": "c01.co"})
	h.eq(session.state.selected["plan_diagnosis"], "c01.co", "a single-valued field is set")
	_do(session, "plan", {"field": "plan_interventions", "value": "c01.plan_oxygen"})
	h.eq(session.state.selected["plan_interventions"], ["c01.plan_oxygen"], "a list field gains one entry")
	_do(session, "plan", {"field": "plan_interventions", "value": "c01.plan_oxygen"})
	h.eq(session.state.selected["plan_interventions"], [], "selecting it again removes it")


func test_plan_rejects_an_unknown_option() -> void:
	var session := _session()
	var receipt := _do(session, "plan", {"field": "plan_diagnosis", "value": "c01.measles"})
	h.ok(not receipt["ok"], "an unknown diagnosis is refused")


func test_plan_rejects_evidence_that_is_not_known() -> void:
	var session := _session()
	var receipt := _do(session, "plan", {"field": "plan_evidence", "value": "c01.result_cohb"})
	h.ok(not receipt["ok"], "a result the player has never seen cannot be cited")


func test_submit_freezes_the_attempt_and_scores_it() -> void:
	var session := _session()
	_do(session, "alert", {"action_id": "c01.alert_team"})
	_do(session, "plan", {"field": "plan_diagnosis", "value": "c01.co"})
	_do(session, "plan", {"field": "plan_interventions", "value": "c01.plan_oxygen"})
	var receipt := _do(session, "submit", {})
	h.ok(receipt["ok"], receipt["reason"])
	h.eq(session.state.phase, "review", "the attempt is frozen")
	h.eq(session.state.outcome_id, "c01.out_alerted_co", "the alerted carbon monoxide outcome is chosen")
	h.ok(not session.state.rubric.is_empty(), "a rubric result is stored")
	var after := _do(session, "ask", {"action_id": "c01.ask_pets"})
	h.ok(not after["ok"], "nothing can be done after the review")
