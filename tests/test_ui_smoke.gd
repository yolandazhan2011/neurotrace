extends TestCase


func _workstation(state: String) -> Control:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	var workstation := (load("res://ui/workstation.tscn") as PackedScene).instantiate() as Control
	workstation.set_session(session)
	return workstation


func _all_label_text(node: Node) -> String:
	var parts: PackedStringArray = []
	_collect(node, parts)
	return "\n".join(parts)


func _collect(node: Node, into: PackedStringArray) -> void:
	if node is Label:
		into.append((node as Label).text)
	for child in node.get_children():
		_collect(child, into)


func test_workstation_exposes_the_alert_control_and_the_evidence_drawer() -> void:
	var workstation := _workstation("ui-1")
	h.ok(workstation.get_node_or_null("%AlertTeam") != null, "the alert control exists at the top level")
	h.ok(workstation.get_node_or_null("%EvidenceDrawer") != null, "the evidence drawer exists")
	h.ok(workstation.get_node_or_null("%PanelHost") != null, "there is a panel host")
	h.ok(workstation.get_node_or_null("%TabStrip") != null, "there is a tab strip")
	workstation.free()


func test_chart_shows_the_patient_and_the_clock() -> void:
	var workstation := _workstation("ui-2")
	var text := _all_label_text(workstation)
	h.ok(text.contains("Emily Foster"), "the patient is named")
	h.ok(text.contains("Tick 0"), "the simulated clock starts at zero")
	h.ok(text.contains("educational simulation"), "the product says what it is")
	workstation.free()


func test_alert_button_acknowledges_and_then_disables() -> void:
	var workstation := _workstation("ui-3")
	var alert_button := workstation.get_node("%AlertTeam") as Button
	h.ok(not alert_button.disabled, "alerting is available before it has been done")
	alert_button.emit_signal("pressed")
	h.ok(workstation.session.state.flags.has("alerted"), "the acknowledgement is recorded")
	h.ok(alert_button.disabled, "the control disables itself once acknowledged")
	workstation.free()


func test_discovery_reaches_the_evidence_drawer() -> void:
	var workstation := _workstation("ui-4")
	var clue := "My husband also wakes up with a headache."
	h.ok(not _all_label_text(workstation).contains(clue), "the clue is not shown before it is discovered")
	workstation.session.execute({
		"attempt_id": "ui-4",
		"request_id": "ui-4-q1",
		"revision": workstation.session.state.revision,
		"type": "ask",
		"args": {"action_id": "c01.ask_household"},
	})
	h.ok(_all_label_text(workstation).contains(clue), "the drawer shows the discovered fact")
	workstation.free()
