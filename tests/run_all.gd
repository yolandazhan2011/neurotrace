extends SceneTree

## Headless test runner.
##
##     godot --headless --path . --script res://tests/run_all.gd
##
## Runs every `res://tests/test_*.gd`, every method whose name begins with
## `test_`, one fresh instance per method. Exits 0 when all pass, 1 otherwise.


func _initialize() -> void:
	var total := 0
	var failing := 0

	for path in _test_files():
		var script := load(path) as GDScript
		if script == null:
			print("FAIL %s: could not load script" % path)
			failing += 1
			continue

		for method_name in _test_methods(script):
			total += 1
			var instance := script.new() as TestCase
			if instance == null:
				print("FAIL %s::%s: does not extend TestCase" % [path.get_file(), method_name])
				failing += 1
				continue
			instance.h = Harness.new()
			var outcome := _invoke(instance, method_name)
			var label := "%s::%s" % [path.get_file(), method_name]
			if outcome != "":
				failing += 1
				print("FAIL %s: %s" % [label, outcome])
			else:
				print("PASS %s" % label)

	print("")
	print("%d tests, %d failing" % [total, failing])
	quit(0 if failing == 0 else 1)


func _invoke(instance: TestCase, method_name: String) -> String:
	instance.call(method_name)
	return " | ".join(instance.h.failures())


func _test_methods(script: GDScript) -> Array[String]:
	var names: Array[String] = []
	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	names.sort()
	return names


func _test_files() -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open("res://tests")
	if dir == null:
		return found
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.begins_with("test_") and entry.ends_with(".gd"):
			found.append("res://tests/%s" % entry)
		entry = dir.get_next()
	dir.list_dir_end()
	found.sort()
	return found
