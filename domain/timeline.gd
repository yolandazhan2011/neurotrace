class_name Timeline
extends RefCounted

## Ordered list of pending events inside one attempt (design document §4.1, §4.3).
##
## Delivery order is `(due_tick, priority, insertion sequence)`. At the same tick
## a care acknowledgement is delivered before a finding, and a finding before a
## status check, so a laboratory result that lands on the tick the team takes over
## is still visible to the player and to the review.

const PRIORITY_CARE := 0
const PRIORITY_FINDING := 1
const PRIORITY_STATUS := 2

var _events: Array[Dictionary] = []
var _sequence: int = 0


func schedule(id: String, due_tick: int, priority: int, effects: Array,
		when: Dictionary, cancel_key: String) -> void:
	_events.append({
		"id": id,
		"due_tick": due_tick,
		"priority": priority,
		"sequence": _sequence,
		"effects": effects,
		"when": when,
		"cancel_key": cancel_key,
	})
	_sequence += 1
	_events.sort_custom(_before)


func cancel_by_key(key: String) -> int:
	if key == "":
		return 0
	var removed := 0
	for index in range(_events.size() - 1, -1, -1):
		if str(_events[index]["cancel_key"]) == key:
			_events.remove_at(index)
			removed += 1
	return removed


func next_tick() -> int:
	if _events.is_empty():
		return -1
	return int(_events[0]["due_tick"])


func is_empty() -> bool:
	return _events.is_empty()


func size() -> int:
	return _events.size()


func pop_due(up_to_tick: int) -> Array[Dictionary]:
	var due: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for event in _events:
		if int(event["due_tick"]) <= up_to_tick:
			due.append(event)
		else:
			remaining.append(event)
	_events = remaining
	return due


func to_array() -> Array:
	var out: Array = []
	for event in _events:
		out.append(event.duplicate(true))
	return out


static func from_array(events: Array) -> Timeline:
	var timeline := Timeline.new()
	var sequence := 0
	for raw in events:
		if not raw is Dictionary:
			continue
		var event: Dictionary = raw
		timeline._events.append({
			"id": str(event.get("id", "")),
			"due_tick": int(event.get("due_tick", 0)),
			"priority": int(event.get("priority", PRIORITY_FINDING)),
			"sequence": int(event.get("sequence", sequence)),
			"effects": event.get("effects", []).duplicate(true) if event.get("effects") is Array else [],
			"when": event.get("when", {}).duplicate(true) if event.get("when") is Dictionary else {},
			"cancel_key": str(event.get("cancel_key", "")),
		})
		sequence += 1
	timeline._sequence = maxi(sequence, timeline._events.size())
	timeline._events.sort_custom(_before)
	return timeline


static func _before(a: Dictionary, b: Dictionary) -> bool:
	if int(a["due_tick"]) != int(b["due_tick"]):
		return int(a["due_tick"]) < int(b["due_tick"])
	if int(a["priority"]) != int(b["priority"]):
		return int(a["priority"]) < int(b["priority"])
	return int(a["sequence"]) < int(b["sequence"])
