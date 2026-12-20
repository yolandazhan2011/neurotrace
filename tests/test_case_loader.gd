extends TestCase

## The loader takes the raw file shape (arrays of records, as authored) and
## validates it before indexing. `_minimal()` is a self-consistent single-record
## case; every test below breaks exactly one thing.


func _minimal() -> Dictionary:
	return {
		"manifest": {
			"case_id": "c99",
			"budget": 8,
			"initial_facts": ["c99.f"],
			"schema_version": 1,
			"content_version": "1.0.0",
			"title": "t",
			"opening": "o",
		},
		"facts": [
			{"id": "c99.f", "category": "chart", "source": "team", "text": "x"},
			{"id": "c99.r", "category": "result", "source": "instrument", "text": "y"},
		],
		"actions": [
			{"id": "c99.a", "kind": "ask", "label": "l", "when": {}, "duration": 1,
				"cost": 0, "repeat": "transcript_only", "start": [],
				"complete": [{"reveal": "c99.f"}]},
		],
		"investigations": [
			{"id": "c99.t", "kind": "order", "label": "l", "when": {}, "duration": 0,
				"cost": 6, "delay": 4, "repeat": "never", "start": [],
				"complete": [{"reveal": "c99.r"}], "limitations": "lim"},
		],
		"hypotheses": [{"id": "c99.h", "label": "h"}],
		"rules": [],
		"mechanism": {
			"id": "c99.m",
			"steps": [],
			"prediction": {
				"prompt": "p",
				"choices": [
					{"id": "c99.mc", "label": "l", "correct": true, "why": "w"},
					{"id": "c99.md", "label": "m", "correct": false, "why": "v"},
				],
			},
		},
		"outcomes": [
			{"id": "c99.o", "when": {}, "epilogue": "e", "team_response": "t",
				"carry_forward": {}},
		],
		"rubric": {
			"items": [
				{"id": "c99.r1", "category": "Safety", "points": 60,
					"when": {"has_flag": "alerted"}, "critical": true,
					"when_met": "m", "when_missed": "x"},
				{"id": "c99.r2", "category": "Reasoning", "points": 40, "when": {},
					"critical": false, "when_met": "m", "when_missed": "x"},
			],
		},
	}


func _errors(case_data: Dictionary) -> String:
	return " | ".join(CaseLoader.validate(case_data))


func test_minimal_case_validates() -> void:
	h.eq(_errors(_minimal()), "", "a self-consistent case has no errors")


func test_duplicate_ids_rejected() -> void:
	var data := _minimal()
	(data["facts"] as Array).append({"id": "c99.f", "category": "chart", "source": "t", "text": "y"})
	h.ok(_errors(data).contains("duplicate"), "a duplicate fact id is reported")


func test_unknown_fact_reference_rejected() -> void:
	var data := _minimal()
	(data["actions"] as Array)[0]["complete"] = [{"reveal": "c99.missing"}]
	h.ok(_errors(data).contains("c99.missing"), "an unknown reveal target is named")
	h.ok(_errors(data).contains("c99.a"), "the offending record is named")


func test_negative_cost_rejected() -> void:
	var data := _minimal()
	(data["investigations"] as Array)[0]["cost"] = -1
	h.ok(_errors(data).contains("negative"), "a negative cost is reported")


func test_missing_fallback_outcome_rejected() -> void:
	var data := _minimal()
	(data["outcomes"] as Array)[0]["when"] = {"has_flag": "x"}
	h.ok(_errors(data).contains("fallback"), "the missing fallback is reported")


func test_rubric_total_must_be_100() -> void:
	var data := _minimal()
	(data["rubric"]["items"] as Array)[0]["points"] = 59
	h.ok(_errors(data).contains("100"), "a rubric total other than 100 is reported")


func test_mechanism_needs_one_correct_choice() -> void:
	var data := _minimal()
	for choice in data["mechanism"]["prediction"]["choices"]:
		choice["correct"] = false
	h.ok(_errors(data).contains("correct"), "a prediction with no correct answer is reported")


func test_unknown_started_action_rejected() -> void:
	var data := _minimal()
	(data["rules"] as Array).append({"id": "c99.rule", "once": true,
			"when": {"started": "c99.nope"}, "effects": []})
	h.ok(_errors(data).contains("c99.nope"), "an unknown started target is named")


func test_missing_file_reports_path() -> void:
	var result := CaseLoader.load_case("res://content/cases/does_not_exist")
	h.ok(not result["ok"], "a missing case directory fails to load")
	h.ok(str(result["errors"][0]).contains("does_not_exist"), "the error names the path")

func test_load_case_reads_a_real_directory() -> void:
	var result := CaseLoader.load_case("res://content/cases/c01")
	h.ok(result["ok"], str(result["errors"]))
	h.eq(result["case"]["manifest"]["budget"], 8, "the budget comes from the manifest")
	h.eq((result["case"]["investigations"] as Dictionary).size(), 5, "five investigations are authored")
	h.eq((result["case"]["rubric"]["items"] as Array).size(), 15, "fifteen rubric items are authored")
	h.eq((result["case"]["outcomes"] as Array).size(), 4, "four outcomes are authored")
