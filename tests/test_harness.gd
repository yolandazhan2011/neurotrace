extends TestCase


func test_harness_records_a_failure() -> void:
	var rec := Harness.new()
	rec.eq(1, 2, "one is not two")
	rec.ok(true, "this passes")
	h.eq(rec.failures().size(), 1, "one failure recorded")
	h.ok(rec.failures()[0].contains("one is not two"), "failure names the assertion")


func test_harness_passes_a_correct_assertion() -> void:
	h.eq(2, 2, "two is two")
	h.ok(true, "true is true")
	h.eq(h.failures(), [] as Array[String], "no failures recorded")
