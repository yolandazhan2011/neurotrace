extends TestCase

## Drives the whole workstation the way a player would, from briefing to review,
## then starts a fresh attempt from the review screen (design document §4.3,
## §6.2). Nothing here reaches into the domain except to read the state.


func _text(node: Node) -> String:
	var parts: PackedStringArray = []
	_collect(node, parts)
	return "\n".join(parts)


func _collect(node: Node, into: PackedStringArray) -> void:
	if node is Label:
		into.append((node as Label).text)
	for child in node.get_children():
		_collect(child, into)


func _button_text(workstation: Control, text: String) -> Button:
	for child in workstation.find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child as Button
	return null


func _button_name(workstation: Control, name: String) -> Button:
	return workstation.find_child(name, true, false) as Button


func _press(workstation: Control, text: String) -> void:
	var button := _button_text(workstation, text)
	h.ok(button != null, "the button '%s' exists" % text)
	if button != null:
		button.emit_signal("pressed")


func _workstation() -> Control:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start("e2e-1")
	var workstation := (load("res://ui/workstation.tscn") as PackedScene).instantiate() as Control
	workstation.set_session(session)
	return workstation


func test_a_full_consultation_reaches_the_review_and_starts_again() -> void:
	var workstation := _workstation()

	workstation.select_tab("Interview")
	_press(workstation, "Has anyone else at home felt unwell?")
	_press(workstation, "Alert team")

	workstation.select_tab("Investigations")
	var order := workstation.find_child("c01_order_cohb", true, false) as Button
	h.ok(order != null, "the targeted test can be ordered")
	order.emit_signal("pressed")
	_press(workstation, "Advance to next result")
	h.ok(workstation.session.state.has_fact("c01.result_cohb"), "the result arrives")

	workstation.select_tab("Mechanisms")
	var correct := workstation.find_child("c01_mech_less_energy", true, false)
	for child in workstation.find_children("*", "Button", true, false):
		if str((child as Button).get_meta("choice", "")) == "c01.mech_less_energy":
			correct = child
			break
	h.ok(correct != null, "the mechanism prediction is offered")
	(correct as Button).emit_signal("pressed")

	workstation.select_tab("Plan")
	var diagnosis := workstation.find_child("DiagnosisChoice", true, false) as OptionButton
	for index in range(diagnosis.item_count):
		if diagnosis.get_item_text(index) == "Carbon monoxide exposure":
			diagnosis.select(index)
			diagnosis.emit_signal("item_selected", index)
	for option in ["c01_plan_oxygen", "c01_plan_source_inspection", "c01_plan_household_check"]:
		var toggle := workstation.find_child("intervention_%s" % option, true, false) as BaseButton
		h.ok(toggle != null, "%s is offered" % option)
		toggle.emit_signal("toggled", true)
	_press(workstation, "Hand over now")

	h.eq(workstation.session.state.phase, "review", "the consultation is finished")
	workstation.select_tab("Review")
	var review_text := _text(workstation)
	h.ok(review_text.contains("Emily was treated with oxygen"), "the outcome is shown")
	h.ok(review_text.contains("Total"), "the score is shown")

	_press(workstation, "Start again")
	h.eq(workstation.session.state.phase, "active", "a fresh attempt is underway")
	h.eq(workstation.session.state.tick, 0, "the clock is back to zero")
	h.eq(workstation.session.state.units_spent, 0, "nothing has been spent")
	h.eq(workstation.session.state.revision, 0, "no command has been committed")
	h.ok(not _text(workstation).contains("Emily was treated with oxygen"), "the review is gone")
	h.ok(_text(workstation).contains("Tick 0"), "the workstation is back at the briefing")
	workstation.free()
