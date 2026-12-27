class_name Condition
extends RefCounted

## Evaluates one authored condition against a read-only state view.
##
## Condition content is data, never an executable expression (design document
## §5.1). An operator we do not know is treated as "does not match" and leaves a
## diagnostic in `last_error`, so a typo in a case file hides a clue instead of
## running arbitrary code.

const OPERATORS := [
	"all", "any", "not", "has_fact", "has_flag", "did", "started",
	"tick_at_least", "selected", "all_of", "none_of",
]

static var last_error: String = ""


static func evaluate(cond: Variant, view: Dictionary) -> bool:
	if cond == null:
		return true
	if not cond is Dictionary:
		last_error = "condition is not an object"
		return false

	var condition: Dictionary = cond
	if condition.is_empty():
		return true

	for operator in condition:
		if not OPERATORS.has(operator):
			last_error = "unknown condition operator: %s" % str(operator)
			return false

	if condition.has("all"):
		for child in condition["all"]:
			if not evaluate(child, view):
				return false
		return true

	if condition.has("any"):
		for child in condition["any"]:
			if evaluate(child, view):
				return true
		return false

	if condition.has("not"):
		return not evaluate(condition["not"], view)

	if condition.has("has_fact"):
		var facts: Dictionary = view.get("facts", {})
		return facts.has(str(condition["has_fact"]))

	if condition.has("has_flag"):
		var flags: Dictionary = view.get("flags", {})
		return flags.has(str(condition["has_flag"]))

	if condition.has("did"):
		return _contains(view.get("did", []), str(condition["did"]))

	if condition.has("started"):
		return _contains(view.get("started", []), str(condition["started"]))

	if condition.has("tick_at_least"):
		var tick: int = int(view.get("tick", 0))
		return tick >= int(condition["tick_at_least"])

	if condition.has("selected"):
		return _selected_matches(condition["selected"], view.get("selected", {}))

	# An operator we recognise but have not handled yet matches, so that a
	# partially authored record does not silently hide content.
	return true


static func _contains(values: Variant, wanted: String) -> bool:
	if values is Array:
		return (values as Array).has(wanted)
	return false


static func _selected_matches(wanted: Variant, chosen: Variant) -> bool:
	if not wanted is Dictionary:
		last_error = "selected requires an object of field: value"
		return false
	var fields: Dictionary = wanted
	if not chosen is Dictionary:
		return false
	var selection: Dictionary = chosen

	for field in fields:
		if not selection.has(field):
			return false
		var current: Variant = selection[field]
		var expected: Variant = fields[field]
		if current is Array:
			if not (current as Array).has(expected):
				return false
		elif current != expected:
			return false
	return true
