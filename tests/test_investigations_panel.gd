extends TestCase


func _panel(state: String) -> PanelBase:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	var panel: PanelBase = (load("res://ui/panels/investigations_panel.gd") as GDScript).new()
	panel.setup(session)
	return panel


func _buttons(node: Node, into: Array) -> void:
	if node is Button and (node as Button).visible:
		into.append(node)
	for child in node.get_children():
		_buttons(child, into)


func _visible_buttons(panel: PanelBase) -> Array:
	var found: Array = []
	_buttons(panel, found)
	return found


func _order_buttons(panel: PanelBase) -> Array:
	var found: Array = []
	for button in _visible_buttons(panel):
		if (button as Button).has_meta("investigation"):
			found.append(button)
	return found


func _order_button(panel: PanelBase, investigation_id: String) -> Button:
	for button in _order_buttons(panel):
		if str((button as Button).get_meta("investigation")) == investigation_id:
			return button as Button
	return null

func _text(node: Node) -> String:
	var parts: PackedStringArray = []
	_collect(node, parts)
	return "\n".join(parts)


func _collect(node: Node, into: PackedStringArray) -> void:
	if node is Label:
		into.append((node as Label).text)
	for child in node.get_children():
		_collect(child, into)


func test_every_investigation_is_offered_with_its_cost_and_limits() -> void:
	var panel := _panel("inv-1")
	h.eq(_order_buttons(panel).size(), 5, "five investigations are offered")
	var text := _text(panel)
	h.ok(text.contains("Carboxyhaemoglobin, venous"), "the targeted test is named")
	h.ok(text.contains("Cost 6 units · Result in 4 ticks"), "cost and turnaround are shown before ordering")
	h.ok(text.contains("does not measure carbon monoxide"), "the limitation is shown before ordering")
	panel.free()


func test_ordering_disables_the_card_and_lists_the_result_as_pending() -> void:
	var panel := _panel("inv-2")
	var order := _order_button(panel, "c01.order_cohb")
	h.ok(order != null, "the targeted test has an order control")
	h.ok(not order.disabled, "ordering is available first")
	order.emit_signal("pressed")
	h.ok(order.disabled, "an ordered investigation cannot be ordered again")
	h.ok(_text(panel).contains("result in 4 ticks"), "the pending row says what is left to wait")
	h.ok(_text(panel).contains("Units spent 6 of 8"), "the spend is reported")
	panel.free()


func test_advance_is_disabled_until_something_is_pending() -> void:
	var panel := _panel("inv-3")
	var advance := panel.find_child("AdvanceButton", true, false) as Button
	h.ok(advance.disabled, "there is nothing to advance to")
	panel.send("order", {"investigation_id": "c01.order_ecg"})
	h.ok(not advance.disabled, "an ordered result makes advancing possible")
	advance.emit_signal("pressed")
	h.eq(panel.session.state.tick, 1, "advancing delivers the result")
	h.ok(advance.disabled, "the queue is empty again")
	panel.free()


func test_going_over_budget_warns_without_blocking_anything() -> void:
	var panel := _panel("inv-4")
	panel.send("order", {"investigation_id": "c01.order_cohb"})
	panel.send("order", {"investigation_id": "c01.order_panel"})
	h.eq(panel.session.state.units_spent, 11, "eleven units are spent against a budget of eight")
	h.ok(_text(panel).contains("over the advisory budget"), "the over-budget warning is shown")
	var open := 0
	for button in _order_buttons(panel):
		if not (button as Button).disabled:
			open += 1
	h.ok(open > 0, "ordering is not disabled by the budget")


func test_the_workstation_warns_before_the_takeover_and_keeps_the_alert_available() -> void:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	var session := CaseSession.new(loaded["case"])
	session.start("inv-5")
	var workstation := (load("res://ui/workstation.tscn") as PackedScene).instantiate() as Control
	workstation.set_session(session)
	workstation.select_tab("Investigations")

	workstation.session.execute({
		"attempt_id": "inv-5", "request_id": "inv-5-a", "revision": 0,
		"type": "ask", "args": {"action_id": "c01.ask_household"},
	})
	workstation.session.execute({
		"attempt_id": "inv-5", "request_id": "inv-5-b", "revision": 1,
		"type": "advance", "args": {},
	})
	h.ok(_text(workstation).contains("expects to hear from you"), "the deadline is visible as a warning")
	h.ok(not (workstation.get_node("%AlertTeam") as Button).disabled, "the alert stays available during the warning")

	workstation.session.execute({
		"attempt_id": "inv-5", "request_id": "inv-5-c", "revision": 2,
		"type": "advance", "args": {},
	})
	h.ok(_text(workstation).contains("has taken responsibility"), "the takeover is stated plainly")
	h.ok((workstation.get_node("%AlertTeam") as Button).disabled, "an alert after takeover is no longer offered")
	workstation.free()
