extends TestCase


func test_earliest_tick_wins() -> void:
	var t := Timeline.new()
	t.schedule("b", 6, Timeline.PRIORITY_FINDING, [], {}, "k1")
	t.schedule("a", 4, Timeline.PRIORITY_FINDING, [], {}, "k2")
	h.eq(t.next_tick(), 4, "the earliest due tick is next")


func test_same_tick_orders_by_priority_then_sequence() -> void:
	var t := Timeline.new()
	t.schedule("status", 6, Timeline.PRIORITY_STATUS, [], {}, "")
	t.schedule("finding", 6, Timeline.PRIORITY_FINDING, [], {}, "")
	t.schedule("care", 6, Timeline.PRIORITY_CARE, [], {}, "")
	var ids: Array = []
	for event in t.pop_due(6):
		ids.append(event["id"])
	h.eq(ids, ["care", "finding", "status"], "care is delivered before findings before status")


func test_same_tick_and_priority_keeps_insertion_order() -> void:
	var t := Timeline.new()
	t.schedule("first", 5, Timeline.PRIORITY_FINDING, [], {}, "")
	t.schedule("second", 5, Timeline.PRIORITY_FINDING, [], {}, "")
	h.eq(t.pop_due(5)[0]["id"], "first", "ties keep insertion order")


func test_pop_due_respects_boundary() -> void:
	var t := Timeline.new()
	t.schedule("a", 4, 1, [], {}, "")
	t.schedule("b", 6, 1, [], {}, "")
	h.eq(t.pop_due(4).size(), 1, "only events at or before the boundary are delivered")
	h.eq(t.next_tick(), 6, "the later event stays pending")
	h.eq(t.pop_due(6)[0]["id"], "b", "the later event is delivered at its tick")
	h.ok(t.is_empty(), "the timeline is empty afterwards")


func test_cancel_by_key_removes_all_matching() -> void:
	var t := Timeline.new()
	t.schedule("w", 4, 2, [], {}, "deadline")
	t.schedule("t", 6, 2, [], {}, "deadline")
	t.schedule("x", 5, 2, [], {}, "other")
	h.eq(t.cancel_by_key("deadline"), 2, "both deadline events are cancelled")
	h.eq(t.next_tick(), 5, "the unrelated event survives")


func test_empty_timeline_reports_no_next_tick() -> void:
	var t := Timeline.new()
	h.ok(t.is_empty(), "a new timeline is empty")
	h.eq(t.next_tick(), -1, "an empty timeline has no next tick")


func test_round_trip_through_array() -> void:
	var t := Timeline.new()
	t.schedule("a", 4, 1, [{"flag": "f"}], {"has_flag": "alerted"}, "k")
	var copy := Timeline.from_array(t.to_array())
	h.eq(copy.next_tick(), 4, "the due tick survives the round trip")
	var event: Dictionary = copy.pop_due(4)[0]
	h.eq(event["effects"], [{"flag": "f"}], "the effects survive the round trip")
	h.eq(event["when"], {"has_flag": "alerted"}, "the delivery condition survives the round trip")
