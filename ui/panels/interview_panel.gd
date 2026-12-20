extends PanelBase

## Interview and examination (design document §2.2).
##
## A question that is not yet available is built and hidden, so nothing is freed
## while a button is emitting its own signal. A visited question stays available:
## reopening the reply is free to read and costs one tick again to ask, and the
## earlier statement is preserved with its timestamp.

var _notice: Label = null
var _ask_buttons: Dictionary = {}
var _examine_buttons: Dictionary = {}
var _transcript: VBoxContainer = null


func title() -> String:
	return "Interview"


func build() -> void:
	var column := _column(8)
	add_child(column)
	_fill(column)

	_notice = _label("")
	column.add_child(_notice)

	column.add_child(_label("Ask the patient", true))
	var ask_list := _column(4)
	column.add_child(ask_list)
	_fill_actions(ask_list, "ask", _ask_buttons)

	column.add_child(_label("Examine", true))
	var examine_list := _column(4)
	column.add_child(examine_list)
	_fill_actions(examine_list, "examine", _examine_buttons)

	column.add_child(_label("Transcript", true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	_transcript = _column(6)
	_transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_transcript)


func refresh() -> void:
	if session == null or _transcript == null:
		return
	_show_available(_ask_buttons, "ask")
	_show_available(_examine_buttons, "examine")
	_render_transcript()


func _fill_actions(into: VBoxContainer, kind: String, buttons: Dictionary) -> void:
	var actions: Dictionary = session.content.get("actions", {})
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		if str(action.get("kind", "")) != kind:
			continue
		var button := _button(str(action.get("label", "")), _on_action_pressed.bind(action_id))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.visible = false
		into.add_child(button)
		buttons[action_id] = button


func _show_available(buttons: Dictionary, kind: String) -> void:
	var available: Dictionary = {}
	for action in session.available_actions(kind):
		available[str(action.get("id", ""))] = true
	for action_id in buttons:
		var button: Button = buttons[action_id]
		button.visible = available.has(action_id)
		button.disabled = session.state.phase == "review"


func _on_action_pressed(action_id: String) -> void:
	var kind := _action_kind(action_id)
	var receipt := send(kind, {"action_id": action_id})
	if not receipt["ok"]:
		_notice.text = str(receipt["reason"])
	else:
		_notice.text = ""


func _action_kind(action_id: String) -> String:
	var actions: Dictionary = session.content.get("actions", {})
	var action: Variant = actions.get(action_id, {})
	if action is Dictionary:
		return str((action as Dictionary).get("kind", "ask"))
	return "ask"


func _render_transcript() -> void:
	for child in _transcript.get_children():
		_transcript.remove_child(child)
		child.free()

	if session.state.transcript.is_empty():
		_transcript.add_child(_label("Nothing has been asked yet."))
		return

	for entry in session.state.transcript:
		var record: Dictionary = entry
		_transcript.add_child(_label("Tick %d · %s" % [
			int(record.get("tick", 0)), str(record.get("prompt", "")),
		], true))
		for line in record.get("lines", []):
			_transcript.add_child(_label(str(line)))
