extends TestCase


func _view() -> Dictionary:
	return {
		"facts": {"c01.a": 2},
		"flags": {"alerted": true},
		"did": ["c01.ask_household"],
		"started": ["c01.order_cohb"],
		"tick": 3,
		"selected": {
			"plan_diagnosis": "c01.co",
			"plan_evidence": ["c01.f1", "c01.f2"],
		},
	}


func test_empty_condition_is_true() -> void:
	h.ok(Condition.evaluate({}, _view()), "an empty condition matches")


func test_all_and_any() -> void:
	var view := _view()
	h.ok(Condition.evaluate({"all": [{"has_fact": "c01.a"}, {"has_flag": "alerted"}]}, view), "all matches when every child matches")
	h.ok(not Condition.evaluate({"all": [{"has_fact": "c01.a"}, {"has_flag": "nope"}]}, view), "all fails when one child fails")
	h.ok(Condition.evaluate({"any": [{"has_flag": "nope"}, {"has_flag": "alerted"}]}, view), "any matches when one child matches")
	h.ok(not Condition.evaluate({"any": [{"has_flag": "nope"}]}, view), "any fails when no child matches")


func test_not_inverts() -> void:
	h.ok(Condition.evaluate({"not": {"has_flag": "nope"}}, _view()), "not of a false flag is true")
	h.ok(not Condition.evaluate({"not": {"has_flag": "alerted"}}, _view()), "not of a true flag is false")


func test_fact_flag_did_started_tick() -> void:
	var view := _view()
	h.ok(Condition.evaluate({"has_fact": "c01.a"}, view), "known fact matches")
	h.ok(not Condition.evaluate({"has_fact": "c01.b"}, view), "unknown fact does not match")
	h.ok(Condition.evaluate({"did": "c01.ask_household"}, view), "completed action matches")
	h.ok(not Condition.evaluate({"did": "c01.ask_pets"}, view), "uncompleted action does not match")
	h.ok(Condition.evaluate({"started": "c01.order_cohb"}, view), "started action matches")
	h.ok(Condition.evaluate({"tick_at_least": 3}, view), "tick at the boundary matches")
	h.ok(not Condition.evaluate({"tick_at_least": 4}, view), "tick below the boundary does not match")


func test_selected_scalar_and_membership() -> void:
	var view := _view()
	h.ok(Condition.evaluate({"selected": {"plan_diagnosis": "c01.co"}}, view), "selected scalar matches")
	h.ok(not Condition.evaluate({"selected": {"plan_diagnosis": "c01.migraine"}}, view), "selected scalar mismatch fails")
	h.ok(Condition.evaluate({"selected": {"plan_evidence": "c01.f1"}}, view), "selected array membership matches")
	h.ok(not Condition.evaluate({"selected": {"plan_evidence": "c01.f9"}}, view), "selected array non-member fails")


func test_unknown_operator_is_false() -> void:
	h.ok(not Condition.evaluate({"evaluate_javascript": "alert(1)"}, _view()), "an unknown operator never matches")
