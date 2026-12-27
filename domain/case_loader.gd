class_name CaseLoader
extends RefCounted

## Reads one case directory of UTF-8 JSON files and validates it before play
## (design document §5.1, §8).
##
## Validation collects **every** problem it can see and names the record and the
## field, so an author fixing a case gets one list rather than one error per run.
## Nothing here is fatal at runtime: `load_case` reports failure and the caller
## decides whether to disable that case.

const FILES := [
	"manifest", "facts", "dialogue", "investigations", "hypotheses",
	"rules", "mechanism", "outcomes", "rubric",
]

const SHARED_PATH := "res://content/shared"

const MANIFEST_FIELDS := [
	"case_id", "schema_version", "content_version", "title", "opening",
	"budget", "initial_facts",
]

const CONDITION_KEYS := [
	"all", "any", "not", "has_fact", "has_flag", "did", "started",
	"tick_at_least", "selected",
]


static func load_case(dir_path: String) -> Dictionary:
	var errors: Array[String] = []
	var raw: Dictionary = {}

	for base in FILES:
		var path := "%s/%s.json" % [dir_path, base]
		if not FileAccess.file_exists(path):
			errors.append("%s: missing required file" % path)
			continue
		var parsed: Variant = _read_json(path, errors)
		if parsed != null:
			raw[base] = parsed

	# `validate` speaks in record families; the authored file is named for the
	# screen it feeds.
	raw["actions"] = raw.get("dialogue", [])

	if not errors.is_empty():
		return {"ok": false, "case": {}, "errors": PackedStringArray(errors)}


	var problems := validate(raw)
	if not problems.is_empty():
		return {"ok": false, "case": {}, "errors": problems}

	return {
		"ok": true,
		"case": {
			"manifest": _dict(raw.get("manifest")),
			"facts": _index(raw.get("facts")),
			"actions": _index(raw.get("dialogue")),
			"investigations": _index(raw.get("investigations")),
			"hypotheses": _index(raw.get("hypotheses")),
			"rules": _index(raw.get("rules")),
			"mechanism": _dict(raw.get("mechanism")),
			"outcomes": _records(raw.get("outcomes")),
			"rubric": _dict(raw.get("rubric")),
			"glossary": _shared("glossary"),
			"references": _shared("references"),
		},
		"errors": PackedStringArray(),
	}


static func validate(case_data: Dictionary) -> PackedStringArray:
	var errors: Array[String] = []

	var manifest := _dict(case_data.get("manifest"))
	for field in MANIFEST_FIELDS:
		if not manifest.has(field):
			errors.append("manifest: missing required field '%s'" % field)

	var facts := _records(case_data.get("facts"))
	var actions := _records(case_data.get("actions"))
	var investigations := _records(case_data.get("investigations"))
	var hypotheses := _records(case_data.get("hypotheses"))
	var rules := _records(case_data.get("rules"))
	var outcomes := _records(case_data.get("outcomes"))
	var rubric := _dict(case_data.get("rubric"))
	var items := _records(rubric.get("items"))
	var mechanism := _dict(case_data.get("mechanism"))

	var fact_ids := _id_set([facts])
	var activity_ids := _id_set([actions, investigations])
	var option_ids := _id_set([_records_of_kind(actions, "plan")])

	_check_duplicates(facts, "facts", errors)
	_check_duplicates(actions, "dialogue", errors)
	_check_duplicates(investigations, "investigations", errors)
	_check_duplicates(hypotheses, "hypotheses", errors)
	_check_duplicates(rules, "rules", errors)
	_check_duplicates(outcomes, "outcomes", errors)
	_check_duplicates(items, "rubric.items", errors)

	for fact_id in manifest.get("initial_facts", []):
		if not fact_ids.has(str(fact_id)):
			errors.append("manifest.initial_facts: unknown fact %s" % str(fact_id))

	for record in actions:
		_check_action(record, "dialogue", fact_ids, activity_ids, option_ids, errors)
	for record in investigations:
		_check_action(record, "investigations", fact_ids, activity_ids, option_ids, errors)
		if int(record.get("delay", 0)) < 0:
			errors.append("%s.delay: negative delay" % _label(record, "investigations"))
	for record in rules:
		_check_action(record, "rules", fact_ids, activity_ids, option_ids, errors)
	for record in outcomes:
		_check_condition("%s.when" % _label(record, "outcomes"), record.get("when"),
				fact_ids, activity_ids, option_ids, errors)
	for item in items:
		_check_condition("%s.when" % _label(item, "rubric"), item.get("when"),
				fact_ids, activity_ids, option_ids, errors)

	if outcomes.is_empty():
		errors.append("outcomes: no outcome records; the list needs an unconditional fallback")
	elif not _dict(outcomes[outcomes.size() - 1].get("when")).is_empty():
		errors.append("outcomes: the last outcome must carry an empty 'when' as the fallback")

	var points := 0
	for item in items:
		points += int(item.get("points", 0))
	if points != 100:
		errors.append("rubric: item points sum to %d, must sum to 100" % points)

	_check_mechanism(mechanism, errors)

	return PackedStringArray(errors)


static func _check_action(record: Dictionary, section: String, fact_ids: Dictionary,
		activity_ids: Dictionary, option_ids: Dictionary, errors: Array[String]) -> void:
	var label := _label(record, section)

	for field in ["cost", "duration"]:
		if int(record.get(field, 0)) < 0:
			errors.append("%s.%s: negative value" % [label, field])

	_check_condition("%s.when" % label, record.get("when"), fact_ids, activity_ids, option_ids, errors)
	_check_effects("%s.start" % label, record.get("start"), fact_ids, activity_ids, errors, 0)
	_check_effects("%s.complete" % label, record.get("complete"), fact_ids, activity_ids, errors, 0)
	_check_effects("%s.effects" % label, record.get("effects"), fact_ids, activity_ids, errors, 0)


static func _check_condition(where: String, condition: Variant, fact_ids: Dictionary,
		activity_ids: Dictionary, option_ids: Dictionary, errors: Array[String]) -> void:
	if condition == null or not condition is Dictionary:
		return
	var cond: Dictionary = condition

	for key in cond:
		if not CONDITION_KEYS.has(key):
			errors.append("%s: unknown condition operator '%s'" % [where, str(key)])
			return

	if cond.has("all"):
		for child in _records(cond["all"]):
			_check_condition(where, child, fact_ids, activity_ids, option_ids, errors)
	elif cond.has("any"):
		for child in _records(cond["any"]):
			_check_condition(where, child, fact_ids, activity_ids, option_ids, errors)
	elif cond.has("not"):
		_check_condition(where, cond["not"], fact_ids, activity_ids, option_ids, errors)
	elif cond.has("has_fact"):
		if not fact_ids.has(str(cond["has_fact"])):
			errors.append("%s: unknown fact %s" % [where, str(cond["has_fact"])])
	elif cond.has("did") and not activity_ids.has(str(cond["did"])):
		errors.append("%s: unknown action %s" % [where, str(cond["did"])])
	elif cond.has("started") and not activity_ids.has(str(cond["started"])):
		errors.append("%s: unknown action %s" % [where, str(cond["started"])])
	elif cond.has("selected"):
		# A plan selection names either a plan option or, for the evidence list,
		# a discovered fact.
		var fields := _dict(cond["selected"])
		for field in fields:
			var value := str(fields[field])
			if not option_ids.has(value) and not fact_ids.has(value):
				errors.append("%s: unknown plan option %s" % [where, value])


static func _check_effects(where: String, effects: Variant, fact_ids: Dictionary,
		activity_ids: Dictionary, errors: Array[String], depth: int) -> void:
	if depth > 8:
		errors.append("%s: scheduled effects nest more than 8 deep" % where)
		return
	for raw in _records(effects):
		var effect: Dictionary = raw
		if effect.has("reveal") and not fact_ids.has(str(effect["reveal"])):
			errors.append("%s: unknown fact %s" % [where, str(effect["reveal"])])
		if effect.has("unlock") and not activity_ids.has(str(effect["unlock"])):
			errors.append("%s: unknown action %s" % [where, str(effect["unlock"])])
		if effect.has("schedule"):
			var plan := _dict(effect["schedule"])
			if int(plan.get("in", 0)) < 0:
				errors.append("%s: negative scheduled delay" % where)
			_check_condition("%s.schedule.when" % where, plan.get("when"),
					fact_ids, activity_ids, {}, errors)
			_check_effects("%s.schedule.effects" % where, plan.get("effects"),
					fact_ids, activity_ids, errors, depth + 1)


static func _check_mechanism(mechanism: Dictionary, errors: Array[String]) -> void:
	var prediction := _dict(mechanism.get("prediction"))
	var choices := _records(prediction.get("choices"))
	if choices.is_empty():
		errors.append("mechanism.prediction: no choices")
		return
	_check_duplicates(choices, "mechanism.prediction.choices", errors)
	var correct := 0
	for choice in choices:
		if bool(choice.get("correct", false)):
			correct += 1
	if correct == 0:
		errors.append("mechanism.prediction: no choice is marked correct")
	elif correct > 1:
		errors.append("mechanism.prediction: %d choices are marked correct, expected 1" % correct)


static func _check_duplicates(records: Array, section: String, errors: Array[String]) -> void:
	var seen: Dictionary = {}
	for record in records:
		var id := str(_dict(record).get("id", ""))
		if id == "":
			errors.append("%s: a record has no id" % section)
			continue
		if seen.has(id):
			errors.append("%s: duplicate id %s" % [section, id])
		seen[id] = true


static func _records_of_kind(records: Array, kind: String) -> Array:
	var selected: Array = []
	for record in records:
		var item: Dictionary = record
		if str(item.get("kind", "")) == kind:
			selected.append(item)
	return selected


static func _id_set(groups: Array) -> Dictionary:
	var ids: Dictionary = {}
	for source in groups:
		for record in source:
			var id := str(_dict(record).get("id", ""))
			if id != "":
				ids[id] = true
	return ids


static func _label(record: Dictionary, section: String) -> String:
	var id := str(record.get("id", ""))
	return id if id != "" else section


static func _index(value: Variant) -> Dictionary:
	var indexed: Dictionary = {}
	for record in _records(value):
		var item: Dictionary = record
		var id := str(item.get("id", ""))
		if id != "":
			indexed[id] = item
	return indexed


static func _records(value: Variant) -> Array:
	if value is Array:
		return value as Array
	return []


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}


static func _read_json(path: String, errors: Array[String]) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		errors.append("%s: file is empty or unreadable" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		errors.append("%s:%d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data


static func _shared(name: String) -> Variant:
	var path := "%s/%s.json" % [SHARED_PATH, name]
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return parser.data
