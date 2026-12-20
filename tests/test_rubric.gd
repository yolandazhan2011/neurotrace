extends TestCase


func _content() -> Dictionary:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads: %s" % str(loaded["errors"]))
	return loaded["case"]


func _state(facts: Array, flags: Array, selected: Dictionary) -> SessionState:
	var state := SessionState.new()
	state.phase = "review"
	for fact_id in facts:
		state.discover(str(fact_id), 0)
	for flag in flags:
		state.flags[str(flag)] = true
	state.selected = selected.duplicate(true)
	return state


func _strong_state() -> SessionState:
	return _state(
		["c01.household_headache"],
		["alerted", "predicted_correct"],
		{
			"plan_diagnosis": "c01.co",
			"plan_mechanism": "c01.mech_transport",
			"plan_explanation": "c01.exp_plain",
			"plan_limitation": "c01.lim_oximeter",
			"plan_evidence": ["c01.timing_away", "c01.household_headache", "c01.result_panel"],
			"plan_interventions": [
				"c01.plan_oxygen", "c01.plan_source_inspection",
				"c01.plan_household_check", "c01.plan_cohb",
			],
		},
	)


func test_points_sum_to_100() -> void:
	var rubric := RubricEvaluator.evaluate(SessionState.new(), _content())
	var total := 0
	for item in rubric["items"]:
		total += int(item["points"])
	h.eq(total, 100, "the authored items sum to 100")
	h.eq((rubric["items"] as Array).size(), 15, "fifteen items are evaluated")


func test_strong_state_scores_full_marks() -> void:
	var rubric := RubricEvaluator.evaluate(_strong_state(), _content())
	h.eq(rubric["raw_total"], 100, "every authored item is earned: %s" % _missed(rubric))
	h.eq(rubric["total"], 100, "nothing is capped")
	h.ok(not rubric["capped"], "no critical item was missed")
	h.eq(rubric["band"], "independent", "the band is independent completion")


func test_missing_alert_is_capped_and_flagged() -> void:
	var state := _strong_state()
	state.flags.erase("alerted")
	var rubric := RubricEvaluator.evaluate(state, _content())
	h.ok(int(rubric["raw_total"]) > 59, "the raw total is above the cap")
	h.eq(rubric["total"], 59, "the result is capped at 59")
	h.ok(rubric["capped"], "the cap is reported")
	h.ok(str(rubric["cap_reason"]).contains("Safety"), "the cause is a safety miss")
	h.eq(rubric["band"], "guided", "a capped result is guided practice")


func test_empty_state_scores_only_the_items_that_need_nothing() -> void:
	var rubric := RubricEvaluator.evaluate(SessionState.new(), _content())
	h.eq(rubric["raw_total"], 5, "only 'avoid an unrelated order' is earned by doing nothing")
	h.ok(rubric["capped"], "a missed critical item is still reported")
	h.eq(rubric["band"], "guided", "doing nothing is guided practice")


func test_middle_band_is_revisit() -> void:
	var state := _state(
		["c01.household_headache"],
		["alerted"],
		{
			"plan_limitation": "c01.lim_oximeter",
			"plan_evidence": ["c01.timing_away", "c01.household_headache"],
			"plan_interventions": ["c01.plan_oxygen"],
		},
	)
	var rubric := RubricEvaluator.evaluate(state, _content())
	h.eq(rubric["total"], rubric["raw_total"], "no cap applies when no critical item is missed")
	h.eq(rubric["band"], "revisit", "a middling score is topics to revisit")


func test_every_item_carries_outcome_specific_feedback() -> void:
	var met := RubricEvaluator.evaluate(_strong_state(), _content())
	var missed := RubricEvaluator.evaluate(SessionState.new(), _content())
	for item in met["items"]:
		h.ok(str(item["feedback"]) != "", "a met item explains what was done well: %s" % str(item["id"]))
		h.ok(bool(item["met"]), "the strong state meets every item: %s" % str(item["id"]))
		h.eq(item["awarded"], item["points"], "a met item is awarded its points")
	var missed_count := 0
	for item in missed["items"]:
		h.ok(str(item["feedback"]) != "", "a missed item explains what was missed: %s" % str(item["id"]))
		if not bool(item["met"]):
			missed_count += 1
			h.eq(item["awarded"], 0, "a missed item is awarded nothing: %s" % str(item["id"]))
	h.eq(missed_count, 14, "an untouched attempt misses fourteen of the fifteen items")


func _missed(rubric: Dictionary) -> String:
	var names: Array = []
	for item in rubric["items"]:
		if int(item["awarded"]) == 0:
			names.append(str(item["id"]))
	return ", ".join(names)
