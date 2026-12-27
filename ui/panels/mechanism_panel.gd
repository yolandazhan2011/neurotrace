extends PanelBase

## The mechanism laboratory (design document §3).
##
## One authored diagram, one shared integer step index, a numbered text
## description beside every step so the diagram is never the only source, and one
## scored prediction whose answer is hidden until it is locked. Stepping and
## reading are local UI operations: they cost no tick and commit nothing.

var _step: int = 0
var _caption: Label = null
var _detail: Label = null
var _previous: Button = null
var _next: Button = null
var _prediction: VBoxContainer = null
var _choice_buttons: Dictionary = {}
var _viewer: Control = null


func title() -> String:
	return "Mechanisms"


func build() -> void:
	var column := _column(8)
	add_child(column)
	_fill(column)

	column.add_child(_label(str(_mechanism().get("title", "Model")), true))

	_viewer = (load("res://models/energy_supply.gd") as GDScript).new() as Control
	_viewer.custom_minimum_size = Vector2(0, 180)
	_viewer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_viewer)

	var controls := _row(8)
	column.add_child(controls)
	_previous = _button("Previous", _on_previous)
	_previous.name = "PreviousStep"
	controls.add_child(_previous)
	_next = _button("Next", _on_next)
	_next.name = "NextStep"
	controls.add_child(_next)

	_caption = _label("", true)
	column.add_child(_caption)
	_detail = _label("")
	column.add_child(_detail)
	column.add_child(_label(str(_mechanism().get("limit", ""))))

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_prediction = _column(6)
	_prediction.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_prediction)

	var prediction_data := _prediction_data()
	_prediction.add_child(_label(str(prediction_data.get("prompt", "")), true))
	for choice in prediction_data.get("choices", []):
		var record: Dictionary = choice
		var button := _button(str(record.get("label", "")), _on_choice_pressed.bind(str(record.get("id", ""))))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.set_meta("choice", str(record.get("id", "")))
		_prediction.add_child(button)
		_choice_buttons[str(record.get("id", ""))] = button


func refresh() -> void:
	if session == null or _caption == null:
		return
	var steps := _steps()
	if steps.is_empty():
		_caption.text = "This model has no steps."
		return

	_step = clampi(_step, 0, steps.size() - 1)
	var current: Dictionary = steps[_step]
	_caption.text = "Step %d of %d · %s" % [_step + 1, steps.size(), str(current.get("label", ""))]
	_detail.text = str(current.get("text", ""))
	_viewer.set_step(_step)
	_previous.disabled = _step == 0
	_next.disabled = _step >= steps.size() - 1
	_refresh_prediction()


func _refresh_prediction() -> void:
	var locked := session.state.selected.has("prediction")
	var chosen := str(session.state.selected.get("prediction", ""))
	for choice in _prediction_data().get("choices", []):
		var record: Dictionary = choice
		var choice_id := str(record.get("id", ""))
		var button: Button = _choice_buttons[choice_id]
		button.disabled = locked
		if locked:
			button.button_pressed = (choice_id == chosen)

	if not locked:
		return
	for choice in _prediction_data().get("choices", []):
		var record: Dictionary = choice
		if str(record.get("id", "")) != chosen:
			continue
		var why := Label.new()
		why.name = "Rationale"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.text = str(record.get("why", ""))
		_prediction.add_child(why)


func _on_previous() -> void:
	_step -= 1
	refresh()


func _on_next() -> void:
	_step += 1
	refresh()


func _on_choice_pressed(choice_id: String) -> void:
	var receipt := send("predict", {"choice_id": choice_id})
	if not receipt["ok"]:
		return
	refresh()


func _mechanism() -> Dictionary:
	var mechanism: Variant = session.content.get("mechanism", {})
	if mechanism is Dictionary:
		return mechanism as Dictionary
	return {}


func _prediction_data() -> Dictionary:
	var prediction: Variant = _mechanism().get("prediction", {})
	if prediction is Dictionary:
		return prediction as Dictionary
	return {}


func _steps() -> Array:
	var steps: Variant = _mechanism().get("steps", [])
	if steps is Array:
		return steps as Array
	return []
