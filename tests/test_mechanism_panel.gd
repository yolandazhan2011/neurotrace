extends TestCase


func _panel(state: String) -> PanelBase:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	var panel: PanelBase = (load("res://ui/panels/mechanism_panel.gd") as GDScript).new()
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


func _choice_button(panel: PanelBase, choice_id: String) -> Button:
	for child in panel.find_children("*", "Button", true, false):
		if (child as Button).has_meta("choice") and str((child as Button).get_meta("choice")) == choice_id:
			return child as Button
	return null


func test_the_first_step_is_shown_with_its_text_alternative() -> void:
	var panel := _panel("mech-1")
	var text := _text(panel)
	h.ok(text.contains("Step 1 of 5"), "the step index is stated")
	h.ok(text.contains("Oxygen from the air crosses into the blood"), "the step has a text description")
	h.ok(text.contains("Step"), "the panel renders")
	panel.free()


func test_stepping_forward_and_back_changes_the_biological_moment() -> void:
	var panel := _panel("mech-2")
	var next := panel.find_child("NextStep", true, false) as Button
	var previous := panel.find_child("PreviousStep", true, false) as Button
	h.ok(previous.disabled, "the first step cannot go back")
	next.emit_signal("pressed")
	next.emit_signal("pressed")
	h.ok(_text(panel).contains("Step 3 of 5"), "two steps forward lands on step three")
	h.ok(_text(panel).contains("combine oxygen with glucose"), "the third step's text is shown")
	previous.emit_signal("pressed")
	h.ok(_text(panel).contains("Step 2 of 5"), "stepping back returns")
	panel.free()


func test_stepping_never_changes_the_consultation() -> void:
	var panel := _panel("mech-3")
	(panel.find_child("NextStep", true, false) as Button).emit_signal("pressed")
	h.eq(panel.session.state.tick, 0, "reading a model costs no tick")
	h.eq(panel.session.state.revision, 0, "reading a model commits nothing")
	panel.free()


func test_the_prediction_is_asked_and_stored_once() -> void:
	var panel := _panel("mech-4")
	h.ok(_text(panel).contains("What happens to a neural cell?"), "the prediction question is shown")
	var correct := _choice_button(panel, "c01.mech_less_energy")
	h.ok(correct != null, "the prediction offers its choices")
	correct.emit_signal("pressed")
	h.ok(panel.session.state.flags.has("predicted_correct"), "the correct prediction is rewarded")
	h.eq(panel.session.state.selected["prediction"], "c01.mech_less_energy", "the first answer is stored")
	h.ok(_text(panel).contains("less oxygen reaches the cell"), "the rationale is shown after answering")

	var wrong := _choice_button(panel, "c01.mech_more_energy")
	wrong.emit_signal("pressed")
	h.eq(panel.session.state.selected["prediction"], "c01.mech_less_energy", "the first answer is not overwritten")
	h.eq(panel.session.state.revision, 1, "the locked prediction commits nothing further")
	panel.free()
