class_name CaseSession
extends RefCounted

## One authoritative consultation (design document §4.1–§4.3).
##
## Every mutating request is a command carrying an attempt id, a unique request
## id, the revision the panel was rendered from, a type and typed arguments. The
## transaction order is the one in §4.3:
##
##  1. resolve duplicates, then validate revision, phase, prerequisites.
##  2. copy the state; apply start effects; set the target tick.
##  3. deliver scheduled events through the target tick in order.
##  4. stop at a takeover; otherwise apply completion effects at the target tick.
##  5. settle one-shot rules until stable.
##  6. commit, increment the revision once, publish, return a receipt.
##
## A failure anywhere in 2–5 discards the copy, so a rejected command leaves the
## committed state exactly as it was.

signal committed(view: Dictionary)

const PLAN_FIELDS := [
	"plan_diagnosis", "plan_mechanism", "plan_explanation", "plan_limitation",
	"plan_evidence", "plan_interventions",
]
const LIST_FIELDS := ["plan_evidence", "plan_interventions"]
const MAX_RULE_ACTIVATIONS := 64

var content: Dictionary = {}
var state: SessionState = SessionState.new()

var _request_counter: int = 0


func _init(case_content: Dictionary) -> void:
	content = case_content


func start(attempt_id: String) -> void:
	state = SessionState.new()
	state.attempt_id = attempt_id
	state.case_id = str(_manifest().get("case_id", ""))
	state.content_version = str(_manifest().get("content_version", ""))
	state.phase = "active"
	for fact_id in _array(_manifest().get("initial_facts", [])):
		state.discover(str(fact_id), 0)
	emit_signal("committed", view())


func new_request_id() -> String:
	_request_counter += 1
	return "%s-%d" % [state.attempt_id, _request_counter]


func is_finished() -> bool:
	return state.phase == "review"


func view() -> Dictionary:
	var public := state.view()
	public["phase"] = state.phase
	public["revision"] = state.revision
	public["urgency"] = state.urgency
	public["units_spent"] = state.units_spent
	public["budget"] = int(_manifest().get("budget", 0))
	public["orders"] = state.orders
	public["outcome_id"] = state.outcome_id
	public["rubric"] = state.rubric
	return public


## The activities the player may pick right now, in authored order.
func available_actions(kind: String) -> Array:
	var available: Array = []
	for action_id in content.get("actions", {}):
		var action: Dictionary = content["actions"][action_id]
		if str(action.get("kind", "")) != kind:
			continue
		if not Condition.evaluate(action.get("when", {}), state.view()):
			continue
		if str(action.get("repeat", "")) == "never" and state.did.has(action_id):
			continue
		available.append(action)
	return available


func available_investigations() -> Array:
	var available: Array = []
	for investigation_id in content.get("investigations", {}):
		var investigation: Dictionary = content["investigations"][investigation_id]
		if state.started.has(investigation_id):
			continue
		if not Condition.evaluate(investigation.get("when", {}), state.view()):
			continue
		available.append(investigation)
	return available


func plan_options(field: String) -> Array:
	var options: Array = []
	for action_id in content.get("actions", {}):
		var action: Dictionary = content["actions"][action_id]
		if str(action.get("kind", "")) != "plan":
			continue
		if str(action.get("field", "")) != field:
			continue
		options.append(action)
	return options


func execute(cmd: Dictionary) -> Dictionary:
	var request_id := str(cmd.get("request_id", ""))
	if request_id != "" and state.receipts.has(request_id):
		return state.receipts[request_id]

	var refusal := _precheck(cmd)
	if refusal != "":
		return _refuse(refusal)

	var working := state.snapshot()
	var notices: Array = []
	var type := str(cmd.get("type", ""))
	var args := _dict(cmd.get("args", {}))

	match type:
		"ask", "examine", "inspect", "alert":
			_run_action(working, args, notices)
		"order":
			_run_order(working, args, notices)
		"advance":
			_run_advance(working, notices)
		"plan":
			_run_plan(working, args)
		"predict":
			_run_predict(working, args)
		"submit":
			_finish(working)

	if not _settle_rules(working, notices):
		return _refuse("the case rules did not settle; check the content for a cycle")

	state = working
	state.revision += 1

	var receipt := {
		"ok": true,
		"reason": "",
		"revision": state.revision,
		"view": view(),
		"notices": notices,
	}
	if request_id != "":
		state.receipts[request_id] = receipt
	emit_signal("committed", receipt["view"])
	return receipt


# --- step 1: validation ----------------------------------------------------

func _precheck(cmd: Dictionary) -> String:
	if str(cmd.get("attempt_id", "")) != state.attempt_id:
		return "this command belongs to a different attempt"
	if int(cmd.get("revision", -1)) != state.revision:
		return "the revision is stale; the panel has been refreshed"
	if state.phase == "review":
		return "the consultation is finished"

	var type := str(cmd.get("type", ""))
	var args := _dict(cmd.get("args", {}))

	match type:
		"ask", "examine", "inspect", "alert":
			var action_id := str(args.get("action_id", ""))
			var action := _record("actions", action_id)
			if action.is_empty() or str(action.get("kind", "")) != type:
				return "unknown action %s" % action_id
			if not _matches(action):
				return "that is not available yet"
			if str(action.get("repeat", "")) == "never" and state.did.has(action_id):
				return "that has already been done"
			return ""
		"order":
			var investigation_id := str(args.get("investigation_id", ""))
			var investigation := _record("investigations", investigation_id)
			if investigation.is_empty():
				return "unknown investigation %s" % investigation_id
			if state.started.has(investigation_id):
				return "that investigation has already been ordered"
			if not _matches(investigation):
				return "that is not available yet"
			return ""
		"advance":
			if state.timeline.is_empty():
				return "nothing is pending to advance to"
			return ""
		"plan":
			return _precheck_plan(args)
		"predict":
			if state.selected.has("prediction"):
				return "the prediction is already recorded"
			if not _choice_ids().has(str(args.get("choice_id", ""))):
				return "unknown prediction choice"
			return ""
		"submit":
			return ""
		_:
			return "unknown command type %s" % type


func _precheck_plan(args: Dictionary) -> String:
	var field := str(args.get("field", ""))
	var value := str(args.get("value", ""))
	if not PLAN_FIELDS.has(field):
		return "unknown plan field %s" % field
	if value == "":
		return "no value was supplied"
	if field == "plan_evidence":
		if not state.has_fact(value):
			return "you cannot cite evidence you have not discovered"
		return ""
	for option in plan_options(field):
		if str(option.get("id", "")) == value:
			return ""
	return "unknown plan option %s" % value


# --- steps 2-4: the action -------------------------------------------------

func _run_action(working: SessionState, args: Dictionary, notices: Array) -> void:
	var action_id := str(args.get("action_id", ""))
	var action := _record("actions", action_id)
	working.started.append(action_id)
	Effects.apply_all(_array(action.get("start", [])), working, notices)

	var target_tick := working.tick + int(action.get("duration", 0))
	var took_over := _deliver_through(working, target_tick, notices)
	if took_over:
		_finish(working)
		return

	working.tick = target_tick
	for effect in _array(action.get("complete", [])):
		Effects.apply_one(effect, working, notices)
	working.did.append(action_id)
	working.log.append({"tick": working.tick, "kind": str(action.get("kind", "action")), "id": action_id})
	working.transcript.append(_transcript_entry(action, action_id, working.tick))


func _run_order(working: SessionState, args: Dictionary, notices: Array) -> void:
	var investigation_id := str(args.get("investigation_id", ""))
	var investigation := _record("investigations", investigation_id)
	var cost := int(investigation.get("cost", 0))
	var delay := int(investigation.get("delay", 0))
	var target_tick := working.tick + int(investigation.get("duration", 0))

	Effects.apply_all(_array(investigation.get("start", [])), working, notices)
	working.started.append(investigation_id)
	working.units_spent += cost
	working.orders[investigation_id] = {"cost": cost, "due_tick": target_tick + delay}
	working.timeline.schedule(
		"%s.result" % investigation_id,
		target_tick + delay,
		Timeline.PRIORITY_FINDING,
		_array(investigation.get("complete", [])),
		{},
		"",
	)
	working.tick = target_tick
	working.log.append({"tick": working.tick, "kind": "order", "id": investigation_id})


func _run_advance(working: SessionState, notices: Array) -> void:
	var target_tick := working.timeline.next_tick()
	if target_tick < 0:
		return
	var took_over := _deliver_through(working, target_tick, notices)
	if took_over:
		_finish(working)
		return
	working.tick = target_tick


func _run_plan(working: SessionState, args: Dictionary) -> void:
	var field := str(args.get("field", ""))
	var value := str(args.get("value", ""))
	if LIST_FIELDS.has(field):
		var current: Array = []
		if working.selected.has(field):
			current = _array(working.selected[field]).duplicate()
		if current.has(value):
			current.erase(value)
		else:
			current.append(value)
		working.selected[field] = current
	else:
		working.selected[field] = value
	working.log.append({"tick": working.tick, "kind": "plan", "id": field})


func _run_predict(working: SessionState, args: Dictionary) -> void:
	var choice_id := str(args.get("choice_id", ""))
	working.selected["prediction"] = choice_id
	if _is_correct_choice(choice_id):
		working.flags["predicted_correct"] = true
	working.log.append({"tick": working.tick, "kind": "predict", "id": choice_id})


## Delivers every event due at or before `target_tick`. Returns true when a
## takeover landed, in which case the caller omits its completion effects (§4.3).
func _deliver_through(working: SessionState, target_tick: int, notices: Array) -> bool:
	for event in working.timeline.pop_due(target_tick):
		if not Condition.evaluate(_dict(event.get("when", {})), working.view()):
			continue
		working.tick = int(event.get("due_tick", working.tick))
		Effects.apply_all(_array(event.get("effects", [])), working, notices)
		working.log.append({
			"tick": working.tick,
			"kind": _event_kind(str(event.get("id", ""))),
			"id": str(event.get("id", "")),
		})
		if working.urgency == "takeover":
			return true
	return false


# --- step 5: rules ---------------------------------------------------------

func _settle_rules(working: SessionState, notices: Array) -> bool:
	var activations := 0
	var changed := true
	while changed:
		changed = false
		for rule_id in content.get("rules", {}):
			var rule: Dictionary = content["rules"][rule_id]
			if bool(rule.get("once", false)) and working.fired_rules.has(rule_id):
				continue
			if not Condition.evaluate(_dict(rule.get("when", {})), working.view()):
				continue
			activations += 1
			if activations > MAX_RULE_ACTIVATIONS:
				return false
			Effects.apply_all(_array(rule.get("effects", [])), working, notices)
			if not working.fired_rules.has(rule_id):
				working.fired_rules.append(rule_id)
			working.log.append({"tick": working.tick, "kind": "rule", "id": rule_id})
			changed = true
	return true


# --- completion ------------------------------------------------------------

func _finish(working: SessionState) -> void:
	working.phase = "review"
	working.outcome_id = _resolve_outcome(working)
	# The frozen rubric arrives with RubricEvaluator in the next task; freezing
	# the attempt and picking the outcome is what this step owns.
	working.rubric = {}
	working.log.append({"tick": working.tick, "kind": "review", "id": working.outcome_id})


func _resolve_outcome(working: SessionState) -> String:
	for outcome in _array(content.get("outcomes", [])):
		var record: Dictionary = outcome
		if Condition.evaluate(_dict(record.get("when", {})), working.view()):
			return str(record.get("id", ""))
	return ""


# --- helpers ---------------------------------------------------------------

func _refuse(reason: String) -> Dictionary:
	return {
		"ok": false,
		"reason": reason,
		"revision": state.revision,
		"view": view(),
		"notices": [],
	}


func _manifest() -> Dictionary:
	return _dict(content.get("manifest", {}))


func _record(family: String, id: String) -> Dictionary:
	if id == "":
		return {}
	return _dict(_dict(content.get(family, {})).get(id, {}))


func _matches(record: Dictionary) -> bool:
	return Condition.evaluate(_dict(record.get("when", {})), state.view())


func _choice_ids() -> Array:
	var ids: Array = []
	var prediction := _dict(_dict(content.get("mechanism", {})).get("prediction", {}))
	for choice in _array(prediction.get("choices", [])):
		ids.append(str(_dict(choice).get("id", "")))
	return ids


func _is_correct_choice(choice_id: String) -> bool:
	var prediction := _dict(_dict(content.get("mechanism", {})).get("prediction", {}))
	for choice in _array(prediction.get("choices", [])):
		var record: Dictionary = choice
		if str(record.get("id", "")) == choice_id:
			return bool(record.get("correct", false))
	return false


func _transcript_entry(action: Dictionary, action_id: String, at_tick: int) -> Dictionary:
	var lines: Array = []
	for effect in _array(action.get("complete", [])):
		var record: Dictionary = effect
		if not record.has("reveal"):
			continue
		var fact := _record("facts", str(record["reveal"]))
		if not fact.is_empty():
			lines.append(str(fact.get("text", "")))
	return {
		"action_id": action_id,
		"tick": at_tick,
		"kind": str(action.get("kind", "")),
		"prompt": str(action.get("label", "")),
		"lines": lines,
	}


static func _event_kind(id: String) -> String:
	if id.contains("takeover"):
		return "takeover"
	if id.contains("warning"):
		return "warning"
	if id.contains("result"):
		return "result"
	return "event"


static func _array(value: Variant) -> Array:
	if value is Array:
		return value as Array
	return []


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}
