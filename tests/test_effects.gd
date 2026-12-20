extends TestCase


func test_reveal_is_idempotent_and_logs_corroboration() -> void:
	var s := SessionState.new()
	s.tick = 2
	var notices: Array = []
	Effects.apply_all([{"reveal": "c01.f"}], s, notices)
	s.tick = 5
	Effects.apply_all([{"reveal": "c01.f"}], s, notices)
	h.eq(s.facts, {"c01.f": 2}, "the fact keeps its first discovery tick")
	h.eq(s.corroboration["c01.f"], [5], "the later reveal is recorded as corroboration")


func test_schedule_is_relative_to_current_tick() -> void:
	var s := SessionState.new()
	s.tick = 2
	Effects.apply_all([{"schedule": {"id": "w", "in": 2, "priority": 2,
			"cancel_key": "deadline", "effects": []}}], s, [])
	h.eq(s.timeline.next_tick(), 4, "the event is due two ticks from now")


func test_cancel_takeover_and_notice() -> void:
	var s := SessionState.new()
	s.timeline.schedule("w", 4, 2, [], {}, "deadline")
	var notices: Array = []
	Effects.apply_all([{"cancel": "deadline"}, {"takeover": true},
			{"notice": "The team has taken over."}], s, notices)
	h.ok(s.timeline.is_empty(), "the deadline is cancelled")
	h.eq(s.urgency, "takeover", "the team has taken responsibility")
	h.eq(notices, ["The team has taken over."], "the notice reaches the player")


func test_unlock_sets_a_flag() -> void:
	var s := SessionState.new()
	Effects.apply_all([{"unlock": "c01.ask_weekend"}], s, [])
	h.ok(s.flags.has("unlocked:c01.ask_weekend"), "the unlocked activity is flagged")


func test_status_none_clears_a_warning_but_not_a_takeover() -> void:
	var s := SessionState.new()
	s.urgency = "warning"
	Effects.apply_all([{"status": "none"}], s, [])
	h.eq(s.urgency, "none", "a warning can be cleared")
	s.urgency = "takeover"
	Effects.apply_all([{"status": "none"}], s, [])
	h.eq(s.urgency, "takeover", "a takeover is never cleared by a status effect")


func test_flag_and_unflag() -> void:
	var s := SessionState.new()
	Effects.apply_all([{"flag": "alerted"}], s, [])
	h.ok(s.flags.has("alerted"), "the flag is set")
	Effects.apply_all([{"unflag": "alerted"}], s, [])
	h.ok(not s.flags.has("alerted"), "the flag is cleared")
