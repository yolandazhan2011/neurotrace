class_name RubricEvaluator
extends RefCounted

## Derives a review from the frozen attempt and the case rubric (design document
## §6.1). Stateless: the attempt must already be frozen, so nothing a player does
## afterwards can change the marks.
##
## A correct label alone cannot earn full credit, and a missed critical safety
## item caps the displayed result regardless of the raw total. Both values are
## reported so the review can show the cap and its cause.

const INDEPENDENT := "independent"
const REVISIT := "revisit"
const GUIDED := "guided"

const INDEPENDENT_FLOOR := 85
const REVISIT_FLOOR := 60


static func evaluate(state: SessionState, case_content: Dictionary) -> Dictionary:
	var rubric := _dict(case_content.get("rubric", {}))
	var cap := int(rubric.get("cap", 59))
	var view := state.view()

	var items: Array = []
	var raw_total := 0
	var critical_misses: Array[String] = []

	for raw_item in _array(rubric.get("items", [])):
		var item: Dictionary = raw_item
		var met := Condition.evaluate(_dict(item.get("when", {})), view)
		var points := int(item.get("points", 0))
		var awarded := points if met else 0
		raw_total += awarded
		if not met and bool(item.get("critical", false)):
			critical_misses.append(str(item.get("category", "Safety")))
		items.append({
			"id": str(item.get("id", "")),
			"category": str(item.get("category", "")),
			"points": points,
			"awarded": awarded,
			"met": met,
			"critical": bool(item.get("critical", false)),
			"feedback": str(item.get("when_met", "")) if met else str(item.get("when_missed", "")),
		})

	var capped := not critical_misses.is_empty()
	var total := raw_total
	var cap_reason := ""
	if capped:
		total = mini(raw_total, cap)
		cap_reason = "Safety review needed: a critical %s item was missed, so the result is capped at %d." % [
			critical_misses[0], cap,
		]

	return {
		"items": items,
		"raw_total": raw_total,
		"total": total,
		"capped": capped,
		"cap_reason": cap_reason,
		"band": _band(total),
	}


static func _band(total: int) -> String:
	if total >= INDEPENDENT_FLOOR:
		return INDEPENDENT
	if total >= REVISIT_FLOOR:
		return REVISIT
	return GUIDED


static func _array(value: Variant) -> Array:
	if value is Array:
		return value as Array
	return []


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}
