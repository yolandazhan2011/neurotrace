extends TestCase


func _panel(state: String, run: Callable) -> PanelBase:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	run.call(session)
	var panel: PanelBase = (load("res://ui/panels/review_panel.gd") as GDScript).new()
	panel.setup(session)
	return panel


func _text(node: Node) -> String:
	var parts: PackedStringArray = []
	_collect(node, parts)
	return "\n".join(parts)


func _collect(node: Node, into: PackedStringArray) -> void:
	if node is Label:
		into.append((node as Label).text)
	for child in node.get_children():
		_collect(child, into)


func _alerted_handover(session: CaseSession) -> void:
	var revision := session.state.revision
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-1",
		"revision": revision, "type": "alert", "args": {"action_id": "c01.alert_team"}})
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-2",
		"revision": session.state.revision, "type": "plan",
		"args": {"field": "plan_diagnosis", "value": "c01.co"}})
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-3",
		"revision": session.state.revision, "type": "plan",
		"args": {"field": "plan_interventions", "value": "c01.plan_oxygen"}})
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-4",
		"revision": session.state.revision, "type": "submit", "args": {}})


func _missed_deadline(session: CaseSession) -> void:
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-a",
		"revision": session.state.revision, "type": "ask",
		"args": {"action_id": "c01.ask_household"}})
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-b",
		"revision": session.state.revision, "type": "advance", "args": {}})
	session.execute({"attempt_id": session.state.attempt_id, "request_id": "rv-c",
		"revision": session.state.revision, "type": "advance", "args": {}})


func test_the_patient_outcome_comes_first() -> void:
	var panel := _panel("review-1", _alerted_handover)
	var text := _text(panel)
	h.ok(text.contains("Emily was treated with oxygen and recovered"), "the epilogue is shown")
	h.ok(text.contains("Consultation finished"), "the phase is stated")
	var epilogue_position := text.find("Emily was treated with oxygen")
	var score_position := text.find("Total")
	h.ok(epilogue_position < score_position, "the outcome precedes the score")
	panel.free()


func test_every_rubric_category_is_listed_with_its_points_and_feedback() -> void:
	var panel := _panel("review-2", _alerted_handover)
	var text := _text(panel)
	for category in ["Safety", "Reasoning", "Mechanism", "Resources", "Communication", "Prevention"]:
		h.ok(text.contains(category), "%s is reported" % category)
	h.ok(text.contains("20/20"), "a met safety item shows its award")
	h.ok(text.contains("You alerted the team"), "a met item explains what was done well")
	h.ok(text.contains("The household was never discussed"), "a missed item explains what was missed")
	panel.free()


func test_the_total_and_the_band_are_reported() -> void:
	var panel := _panel("review-3", _alerted_handover)
	var text := _text(panel)
	h.ok(text.contains("Total 35 of 100"), "the score is stated")
	h.ok(text.contains("guided practice"), "the band is stated in plain words")
	panel.free()


func test_a_critical_miss_shows_the_safety_review_and_both_values() -> void:
	var panel := _panel("review-4", _missed_deadline)
	var text := _text(panel)
	h.ok(text.contains("Safety review needed"), "the critical miss is named")
	h.ok(text.contains("10 of 100"), "the capped result is shown")
	h.ok(text.contains("raw"), "the uncapped value is shown alongside the cap")
	h.ok(text.contains("The team took responsibility"), "the takeover is explained in the epilogue")
	panel.free()


func test_the_decision_timeline_is_reconstructed() -> void:
	var panel := _panel("review-5", _missed_deadline)
	var text := _text(panel)
	h.ok(text.contains("What happened, in order"), "the timeline has a heading")
	h.ok(text.contains("c01.ask_household"), "the ordered actions are listed")
	panel.free()
