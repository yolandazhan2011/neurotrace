extends PanelBase

## The plan (design document §2.3, §2.1).
##
## Handing over is never blocked: a player may submit with nothing filled in, and
## the review records what was left out. The evidence list only ever offers facts
## the session has already discovered.

const UNSET := "— not chosen —"

var _syncing: bool = false
var _notice: Label = null
var _evidence_box: VBoxContainer = null
var _evidence_buttons: Dictionary = {}
var _intervention_buttons: Dictionary = {}


func title() -> String:
	return "Plan"


func build() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_fill(scroll)

	var column := _column(8)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	_notice = _label("")
	column.add_child(_notice)

	_add_choice(column, "Working explanation", "DiagnosisChoice", "plan_diagnosis")
	_add_choice(column, "Affected process", "MechanismChoice", "plan_mechanism")
	_add_choice(column, "One limitation", "LimitationChoice", "plan_limitation")
	_add_choice(column, "Patient-facing explanation", "ExplanationChoice", "plan_explanation")

	column.add_child(_label("Supporting evidence", true))
	column.add_child(_label("Only facts you have discovered are listed."))
	_evidence_box = _column(2)
	column.add_child(_evidence_box)
	for fact_id in session.content.get("facts", {}):
		var fact := _fact(str(fact_id))
		var button := CheckBox.new()
		button.name = "evidence_%s" % str(fact_id).replace(".", "_")
		button.text = str(fact.get("text", ""))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.set_meta("fact", str(fact_id))
		button.visible = false
		button.toggled.connect(_on_evidence_toggled.bind(str(fact_id)))
		_evidence_box.add_child(button)
		_evidence_buttons[str(fact_id)] = button

	column.add_child(_label("Actions for the team", true))
	var intervention_box := _column(2)
	column.add_child(intervention_box)
	for option in session.plan_options("plan_interventions"):
		var option_id := str(option.get("id", ""))
		var button := CheckBox.new()
		button.name = "intervention_%s" % option_id.replace(".", "_")
		button.text = str(option.get("label", ""))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.toggled.connect(_on_intervention_toggled.bind(option_id))
		intervention_box.add_child(button)
		_intervention_buttons[option_id] = button

	var submit := _button("Hand over now", _on_submit_pressed)
	submit.name = "SubmitPlan"
	column.add_child(submit)
	column.add_child(_label("Handing over with fields left empty is allowed. The review will say what was missing."))


func refresh() -> void:
	if session == null or _evidence_box == null:
		return
	_syncing = true
	for fact_id in _evidence_buttons:
		var button: CheckBox = _evidence_buttons[fact_id]
		button.visible = session.state.has_fact(fact_id)
		button.button_pressed = _is_chosen("plan_evidence", fact_id)
	for option_id in _intervention_buttons:
		var button: CheckBox = _intervention_buttons[option_id]
		button.button_pressed = _is_chosen("plan_interventions", option_id)
		button.disabled = session.state.phase == "review"
	_sync_choices("DiagnosisChoice", "plan_diagnosis")
	_sync_choices("MechanismChoice", "plan_mechanism")
	_sync_choices("LimitationChoice", "plan_limitation")
	_sync_choices("ExplanationChoice", "plan_explanation")
	_syncing = false

	var submit := find_child("SubmitPlan", true, false) as Button
	if submit != null:
		submit.disabled = session.state.phase == "review"


func _add_choice(into: VBoxContainer, heading: String, node_name: String, field: String) -> void:
	if into.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		into.add_child(gap)
	into.add_child(_label(heading, true))
	var choice := OptionButton.new()
	choice.name = node_name
	choice.set_meta("field", field)
	choice.add_item(UNSET)
	choice.set_item_metadata(0, "")
	for option in session.plan_options(field):
		choice.add_item(str(option.get("label", "")))
		choice.set_item_metadata(choice.item_count - 1, str(option.get("id", "")))
	choice.item_selected.connect(_on_choice_selected.bind(choice))
	choice.clip_text = true
	choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	into.add_child(_capped(choice))


func _on_choice_selected(index: int, choice: OptionButton) -> void:
	if _syncing:
		return
	var value := str(choice.get_item_metadata(index))
	if value == "":
		return
	var receipt := send("plan", {"field": str(choice.get_meta("field")), "value": value})
	_notice.text = "" if receipt["ok"] else str(receipt["reason"])


func _on_evidence_toggled(pressed: bool, fact_id: String) -> void:
	if _syncing:
		return
	_toggle("plan_evidence", fact_id, pressed)


func _on_intervention_toggled(pressed: bool, option_id: String) -> void:
	if _syncing:
		return
	_toggle("plan_interventions", option_id, pressed)


func _toggle(field: String, value: String, pressed: bool) -> void:
	if _is_chosen(field, value) == pressed:
		return
	var receipt := send("plan", {"field": field, "value": value})
	_notice.text = "" if receipt["ok"] else str(receipt["reason"])


func _on_submit_pressed() -> void:
	var receipt := send("submit", {})
	_notice.text = "" if receipt["ok"] else str(receipt["reason"])


func _sync_choices(node_name: String, field: String) -> void:
	var choice := find_child(node_name, true, false) as OptionButton
	if choice == null:
		return
	var chosen := str(session.state.selected.get(field, ""))
	for index in range(choice.item_count):
		if str(choice.get_item_metadata(index)) == chosen:
			choice.select(index)
			return
	choice.select(0)


func _is_chosen(field: String, value: String) -> bool:
	var chosen: Variant = session.state.selected.get(field, [])
	if chosen is Array:
		return (chosen as Array).has(value)
	return false


func _fact(fact_id: String) -> Dictionary:
	var facts: Dictionary = session.content.get("facts", {})
	var record: Variant = facts.get(fact_id, {})
	if record is Dictionary:
		return record as Dictionary
	return {}
