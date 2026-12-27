extends TestCase


func _panel(state: String) -> PanelBase:
	var loaded := CaseLoader.load_case("res://content/cases/c01")
	h.ok(loaded["ok"], "the case loads")
	var session := CaseSession.new(loaded["case"])
	session.start(state)
	var panel: PanelBase = (load("res://ui/panels/interview_panel.gd") as GDScript).new()
	panel.setup(session)
	return panel


func _buttons(node: Node, into: Dictionary) -> void:
	if node is Button and (node as Button).visible:
		into[(node as Button).text] = node
	for child in node.get_children():
		_buttons(child, into)



func _by_text(panel: PanelBase) -> Dictionary:
	var found: Dictionary = {}
	_buttons(panel, found)
	return found


func _all_text(node: Node) -> String:
	var parts: PackedStringArray = []
	_collect(node, parts)
	return "\n".join(parts)


func _collect(node: Node, into: PackedStringArray) -> void:
	if node is Label:
		into.append((node as Label).text)
	for child in node.get_children():
		_collect(child, into)


func test_open_questions_are_offered() -> void:
	var panel := _panel("iv-1")
	var offered := _by_text(panel)
	h.ok(offered.has("When during the day is it worst?"), "an open question is offered")
	h.ok(offered.has("Has anyone else at home felt unwell?"), "the household question is offered")
	h.ok(offered.has("Neurological examination"), "an examination is offered")
	panel.free()


func test_a_locked_question_appears_once_its_clue_is_known() -> void:
	var panel := _panel("iv-2")
	h.ok(not _by_text(panel).has("What about mornings you stay at home?"), "the follow-up is absent at tick zero")
	panel.send("ask", {"action_id": "c01.ask_away"})
	h.ok(_by_text(panel).has("What about mornings you stay at home?"), "the follow-up appears after the clue")
	panel.free()


func test_asking_writes_the_reply_into_the_transcript() -> void:
	var panel := _panel("iv-3")
	(_by_text(panel)["Has anyone else at home felt unwell?"] as Button).emit_signal("pressed")
	h.eq(panel.session.state.transcript.size(), 1, "the exchange is recorded once")
	h.ok(_all_text(panel).contains("My husband also wakes up with a headache."), "the reply is readable")
	h.ok(not _all_text(panel).contains("Tick "), "the transcript carries no tick stamp")
	panel.free()


func test_a_visited_question_can_be_reopened_for_free() -> void:
	var panel := _panel("iv-4")
	(_by_text(panel)["Have you had a fever?"] as Button).emit_signal("pressed")
	var tick_after_first := panel.session.state.tick
	var revision_after_first := panel.session.state.revision
	(_by_text(panel)["Have you had a fever?"] as Button).emit_signal("pressed")
	h.eq(panel.session.state.tick, tick_after_first + 1, "reopening a reply still costs one tick")
	h.eq(panel.session.state.revision, revision_after_first + 1, "reopening commits a new transcript entry")
	h.eq(panel.session.state.transcript.size(), 2, "the original reply is preserved and a new one appended")
	panel.free()
