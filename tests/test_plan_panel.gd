extends TestCase


func _panel(state: String) -> PanelBase:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	var panel: PanelBase = (load("res://ui/panels/plan_panel.gd") as GDScript).new()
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


func _checkboxes(panel: PanelBase, prefix: String) -> Array:
	var found: Array = []
	for child in panel.find_children("*", "BaseButton", true, false):
		var button := child as BaseButton
		if str(button.name).begins_with(prefix) and button.visible:
			found.append(button)
	return found


func test_only_known_facts_can_be_cited_as_evidence() -> void:
	var panel := _panel("plan-1")
	var evidence := _checkboxes(panel, "evidence_")
	h.eq(evidence.size(), 4, "the four facts known at tick zero are offered")
	panel.send("ask", {"action_id": "c01.ask_household"})
	h.eq(_checkboxes(panel, "evidence_").size(), 5, "a newly discovered fact joins the list")
	panel.free()


func test_selecting_a_diagnosis_records_it() -> void:
	var panel := _panel("plan-2")
	var choice := panel.find_child("DiagnosisChoice", true, false) as OptionButton
	h.ok(choice != null, "the diagnosis list exists")
	var index := _index_of(choice, "Carbon monoxide exposure")
	h.ok(index >= 0, "the diagnosis is offered")
	choice.select(index)
	choice.emit_signal("item_selected", index)
	h.eq(panel.session.state.selected["plan_diagnosis"], "c01.co", "the choice is recorded")
	panel.free()


func test_submitting_with_only_a_diagnosis_still_reaches_the_review() -> void:
	var panel := _panel("plan-3")
	var submit := panel.find_child("SubmitPlan", true, false) as Button
	h.ok(not submit.disabled, "handing over is never blocked by incomplete fields")
	var choice := panel.find_child("DiagnosisChoice", true, false) as OptionButton
	choice.select(_index_of(choice, "Carbon monoxide exposure"))
	choice.emit_signal("item_selected", _index_of(choice, "Carbon monoxide exposure"))
	submit.emit_signal("pressed")
	h.eq(panel.session.state.phase, "review", "the attempt is frozen and reviewed")
	panel.free()


func test_an_intervention_toggles_on_and_off() -> void:
	var panel := _panel("plan-4")
	var oxygen := panel.find_child("intervention_c01_plan_oxygen", true, false) as BaseButton
	h.ok(oxygen != null, "the intervention is offered")
	oxygen.emit_signal("toggled", true)
	h.eq(panel.session.state.selected["plan_interventions"], ["c01.plan_oxygen"], "the intervention is recorded")
	oxygen.emit_signal("toggled", false)
	h.eq(panel.session.state.selected["plan_interventions"], [], "selecting it again removes it")
	panel.free()


func _index_of(choice: OptionButton, label: String) -> int:
	for i in range(choice.item_count):
		if choice.get_item_text(i) == label:
			return i
	return -1
