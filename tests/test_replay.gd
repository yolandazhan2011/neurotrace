extends TestCase

## Authored replay paths (design document §5.4, §10.1). Each fixture is an
## ordered command sequence with the state it must reach, so a change to the
## transaction order shows up as a fixture failure rather than as a surprise in
## play.

const FIXTURES := ["c01_main", "c01_adverse", "c01_alternate"]


func test_every_fixture_reaches_its_expected_state() -> void:
	for name in FIXTURES:
		var fixture := _fixture(name)
		h.ok(not fixture.is_empty(), "%s is readable" % name)
		var loaded := CaseLoader.load_case("res://content/cases/c01")
		var session := CaseSession.new(loaded["case"])
		session.start(name)

		var step := 0
		for command in fixture["commands"]:
			step += 1
			var receipt := session.execute({
				"attempt_id": name,
				"request_id": "%s-%d" % [name, step],
				"revision": session.state.revision,
				"type": str(command["type"]),
				"args": command.get("args", {}),
			})
			var label := "%s step %d (%s)" % [name, step, str(command["type"])]
			if bool(command.get("expect_reject", false)):
				h.ok(not receipt["ok"], "%s should be refused" % label)
			else:
				h.ok(receipt["ok"], "%s should commit: %s" % [label, receipt["reason"]])

		var expected: Dictionary = fixture["expect"]
		h.eq(session.state.tick, int(expected["tick"]), "%s tick" % name)
		h.eq(session.state.units_spent, int(expected["units_spent"]), "%s units spent" % name)
		h.eq(session.state.phase, str(expected["phase"]), "%s phase" % name)
		h.eq(session.state.outcome_id, str(expected["outcome_id"]), "%s outcome" % name)
		for fact_id in expected.get("facts", []):
			h.ok(session.state.has_fact(str(fact_id)), "%s knows %s" % [name, str(fact_id)])
		for flag in expected.get("flags", []):
			h.ok(session.state.flags.has(str(flag)), "%s has flag %s" % [name, str(flag)])
		if expected.has("total"):
			h.eq(int(session.state.rubric.get("total", -1)), int(expected["total"]), "%s total" % name)
		if expected.has("band"):
			h.eq(str(session.state.rubric.get("band", "")), str(expected["band"]), "%s band" % name)


func _fixture(name: String) -> Dictionary:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % name)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}
