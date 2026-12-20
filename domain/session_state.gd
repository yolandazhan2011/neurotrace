class_name SessionState
extends RefCounted

## Mutable state of one attempt (design document §5.3).
##
## `snapshot()` is the rollback copy the transaction in `CaseSession.execute`
## works on: it round-trips through `to_dict`/`from_dict`, so a state that cannot
## be copied is a state that cannot be committed.

var attempt_id: String = ""
var case_id: String = ""
var content_version: String = ""
var revision: int = 0
var phase: String = "briefing"
var tick: int = 0
var urgency: String = "none"
var units_spent: int = 0

## fact_id -> tick the fact was first discovered.
var facts: Dictionary = {}
## fact_id -> Array[tick] of later confirmations. Contrary or repeated evidence
## is never merged into `facts`; the chart must never discard it (§5.3).
var corroboration: Dictionary = {}

var flags: Dictionary = {}
var did: Array = []
var started: Array = []
var transcript: Array = []
## investigation_id -> {"cost": int, "due_tick": int}
var orders: Dictionary = {}
var fired_rules: Array = []
var selected: Dictionary = {}
var timeline: Timeline = Timeline.new()
var log: Array = []
## request_id -> receipt Dictionary
var receipts: Dictionary = {}
var outcome_id: String = ""
var rubric: Dictionary = {}


func has_fact(id: String) -> bool:
	return facts.has(id)


func discover(id: String, at_tick: int) -> bool:
	if facts.has(id):
		if not corroboration.has(id):
			corroboration[id] = []
		var seen: Array = corroboration[id]
		seen.append(at_tick)
		return false
	facts[id] = at_tick
	return true


func view() -> Dictionary:
	return {
		"facts": facts,
		"flags": flags,
		"did": did,
		"started": started,
		"tick": tick,
		"selected": selected,
	}


func to_dict() -> Dictionary:
	return {
		"attempt_id": attempt_id,
		"case_id": case_id,
		"content_version": content_version,
		"revision": revision,
		"phase": phase,
		"tick": tick,
		"urgency": urgency,
		"units_spent": units_spent,
		"facts": facts.duplicate(true),
		"corroboration": corroboration.duplicate(true),
		"flags": flags.duplicate(true),
		"did": did.duplicate(true),
		"started": started.duplicate(true),
		"transcript": transcript.duplicate(true),
		"orders": orders.duplicate(true),
		"fired_rules": fired_rules.duplicate(true),
		"selected": selected.duplicate(true),
		"timeline": timeline.to_array(),
		"log": log.duplicate(true),
		"receipts": receipts.duplicate(true),
		"outcome_id": outcome_id,
		"rubric": rubric.duplicate(true),
	}


static func from_dict(data: Dictionary) -> SessionState:
	var state := SessionState.new()
	state.attempt_id = str(data.get("attempt_id", ""))
	state.case_id = str(data.get("case_id", ""))
	state.content_version = str(data.get("content_version", ""))
	state.revision = int(data.get("revision", 0))
	state.phase = str(data.get("phase", "briefing"))
	state.tick = int(data.get("tick", 0))
	state.urgency = str(data.get("urgency", "none"))
	state.units_spent = int(data.get("units_spent", 0))
	state.facts = _as_dict(data.get("facts"))
	state.corroboration = _as_dict(data.get("corroboration"))
	state.flags = _as_dict(data.get("flags"))
	state.did = _as_array(data.get("did"))
	state.started = _as_array(data.get("started"))
	state.transcript = _as_array(data.get("transcript"))
	state.orders = _as_dict(data.get("orders"))
	state.fired_rules = _as_array(data.get("fired_rules"))
	state.selected = _as_dict(data.get("selected"))
	state.timeline = Timeline.from_array(_as_array(data.get("timeline")))
	state.log = _as_array(data.get("log"))
	state.receipts = _as_dict(data.get("receipts"))
	state.outcome_id = str(data.get("outcome_id", ""))
	state.rubric = _as_dict(data.get("rubric"))
	return state


func snapshot() -> SessionState:
	return SessionState.from_dict(to_dict())


static func _as_dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


static func _as_array(value: Variant) -> Array:
	if value is Array:
		return (value as Array).duplicate(true)
	return []
