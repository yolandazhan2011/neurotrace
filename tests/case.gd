class_name TestCase
extends RefCounted

## Base class for every `tests/test_*.gd`. The runner assigns a fresh `h`
## before each test method runs.

var h: Harness = Harness.new()
