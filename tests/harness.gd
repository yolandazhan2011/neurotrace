class_name Harness
extends RefCounted

## Collects assertion failures for one test.
##
## Tests assert through this object rather than GDScript's `assert`, because a
## failed `assert` aborts the whole headless run and would hide every test after
## it.

var _failures: Array[String] = []


func ok(condition: bool, msg: String) -> void:
	if not condition:
		_failures.append(msg)


func eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [msg, str(expected), str(actual)])


func ne(actual: Variant, unexpected: Variant, msg: String) -> void:
	if actual == unexpected:
		_failures.append("%s: did not expect %s" % [msg, str(unexpected)])


func failures() -> Array[String]:
	return _failures
