extends TestCase


func test_discover_records_first_tick_and_later_corroboration() -> void:
	var s := SessionState.new()
	h.ok(s.discover("c01.household_headache", 2), "the first discovery succeeds")
	h.ok(not s.discover("c01.household_headache", 5), "a second discovery reports it was already known")
	h.eq(s.facts["c01.household_headache"], 2, "the first discovery tick is preserved")
	h.eq(s.corroboration["c01.household_headache"], [5] as Array[int], "later corroboration is kept separately")
	h.ok(s.has_fact("c01.household_headache"), "the fact is known")


func test_snapshot_is_a_deep_copy() -> void:
	var s := SessionState.new()
	s.tick = 3
	s.facts["c01.a"] = 1
	s.timeline.schedule("e", 6, 1, [], {}, "k")
	var copy := s.snapshot()
	copy.tick = 9
	copy.facts["c01.b"] = 2
	copy.timeline.cancel_by_key("k")
	h.eq(s.tick, 3, "the original tick is untouched")
	h.ok(not s.facts.has("c01.b"), "the original facts are untouched")
	h.eq(s.timeline.next_tick(), 6, "the original timeline is untouched")


func test_round_trip_preserves_domain_fields() -> void:
	var s := SessionState.new()
	s.attempt_id = "a1"
	s.revision = 7
	s.tick = 4
	s.units_spent = 6
	s.flags["alerted"] = true
	s.did.append("c01.ask_household")
	s.selected["plan_diagnosis"] = "c01.co"
	s.timeline.schedule("e", 6, 1, [], {}, "k")
	var restored := SessionState.from_dict(s.to_dict())
	h.eq(restored.attempt_id, "a1", "attempt id")
	h.eq(restored.revision, 7, "revision")
	h.eq(restored.tick, 4, "tick")
	h.eq(restored.units_spent, 6, "units spent")
	h.ok(restored.flags.has("alerted"), "flags")
	h.eq(restored.did, ["c01.ask_household"], "completed actions")
	h.eq(restored.selected["plan_diagnosis"], "c01.co", "plan selection")
	h.eq(restored.timeline.next_tick(), 6, "pending events")


func test_view_exposes_only_domain_state() -> void:
	var s := SessionState.new()
	s.facts["c01.a"] = 1
	var view := s.view()
	h.eq(view["facts"], {"c01.a": 1}, "the view carries discovered facts")
	h.ok(not view.has("receipts"), "the view does not carry request receipts")
	h.ok(not view.has("transcript"), "the view does not carry the transcript")


func test_default_urgency_is_none_and_phase_is_briefing() -> void:
	var s := SessionState.new()
	h.eq(s.urgency, "none", "a new attempt is not urgent")
	h.eq(s.phase, "briefing", "a new attempt is still in briefing")
	h.eq(s.revision, 0, "a new attempt has revision zero")
