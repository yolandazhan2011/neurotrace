extends PanelBase

## The review (design document §6.2).
##
## The patient's outcome comes first, then the decision timeline, then the marks.
## Each deduction is paired with the feedback the case authored for it, and a
## capped result shows both the capped and the raw value with the cause.
##
## The body is rebuilt on every refresh, because the same panel instance is reused
## for a replay or a new attempt and must never show the previous attempt's marks.

const BAND_WORDS := {
	"independent": "independent completion",
	"revisit": "topics to revisit",
	"guided": "guided practice",
}

var _body: VBoxContainer = null


func title() -> String:
	return "Review"


func build() -> void:
	var column := _column(6)
	add_child(column)
	_fill(column)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	_body = _column(10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)

	var start_again := _button("Start again", _on_start_again)
	start_again.name = "StartAgain"
	start_again.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(start_again)


func refresh() -> void:
	if _body == null or session == null:
		return
	for child in _body.get_children():
		_body.remove_child(child)
		child.free()

	var outcome := _outcome()
	_body.add_child(_label("Consultation finished", true))
	_body.add_child(_label(str(outcome.get("epilogue", ""))))
	_body.add_child(_label(str(outcome.get("team_response", ""))))

	_body.add_child(_label("What happened, in order", true))
	for entry in session.state.log:
		var record: Dictionary = entry
		_body.add_child(_label("Tick %d · %s · %s" % [
			int(record.get("tick", 0)), str(record.get("kind", "")), str(record.get("id", "")),
		]))

	_body.add_child(_label("Marks", true))
	_add_marks(_body)
	_body.add_child(_label("An educational simulation. Fictional patient. Not medical advice."))

	var start_again := find_child("StartAgain", true, false) as Button
	if start_again != null:
		start_again.visible = session.state.phase == "review"


func _on_start_again() -> void:
	restart_requested.emit()


func _add_marks(into: VBoxContainer) -> void:
	var rubric: Dictionary = session.state.rubric
	var items: Array = []
	var candidate: Variant = rubric.get("items", [])
	if candidate is Array:
		items = candidate as Array

	var current_category := ""
	for entry in items:
		var item: Dictionary = entry
		var category := str(item.get("category", ""))
		if category != current_category:
			current_category = category
			into.add_child(_label(category, true))
		into.add_child(_label("%d/%d — %s" % [
			int(item.get("awarded", 0)), int(item.get("points", 0)), str(item.get("feedback", "")),
		]))

	if rubric.is_empty():
		into.add_child(_label("No marks were recorded for this attempt."))
		return

	into.add_child(_label("Total %d of 100" % int(rubric.get("total", 0))))
	if bool(rubric.get("capped", false)):
		into.add_child(_label("Safety review needed"))
		into.add_child(_label("The raw total was %d of 100. %s" % [
			int(rubric.get("raw_total", 0)), str(rubric.get("cap_reason", "")),
		]))
	var band := str(rubric.get("band", ""))
	into.add_child(_label("Band: %s" % str(BAND_WORDS.get(band, band))))


func _outcome() -> Dictionary:
	for entry in session.content.get("outcomes", []):
		var record: Dictionary = entry
		if str(record.get("id", "")) == session.state.outcome_id:
			return record
	return {}
