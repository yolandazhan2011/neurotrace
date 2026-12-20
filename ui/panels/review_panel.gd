extends PanelBase

## The review (design document §6.2).
##
## The patient's outcome comes first, then the decision timeline, then the marks.
## Each deduction is paired with the feedback the case authored for it, and a
## capped result shows both the capped and the raw value with the cause.

const BAND_WORDS := {
	"independent": "independent completion",
	"revisit": "topics to revisit",
	"guided": "guided practice",
}


func title() -> String:
	return "Review"


func build() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_fill(scroll)

	var column := _column(10)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	var outcome := _outcome()
	column.add_child(_label("Consultation finished", true))
	column.add_child(_label(str(outcome.get("epilogue", ""))))
	column.add_child(_label(str(outcome.get("team_response", ""))))

	column.add_child(_label("What happened, in order", true))
	for entry in session.state.log:
		var record: Dictionary = entry
		column.add_child(_label("Tick %d · %s · %s" % [
			int(record.get("tick", 0)), str(record.get("kind", "")), str(record.get("id", "")),
		]))

	column.add_child(_label("Marks", true))
	_add_marks(column)
	column.add_child(_label("An educational simulation. Fictional patient. Not medical advice."))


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
