class_name EvidenceDrawer
extends VBoxContainer

## The player's notebook, collapsed to what the MVP needs: every fact the session
## has discovered, in the order it was discovered. A contradiction is a separate
## fact and is never folded into the statement it contradicts (§5.3).

const WIDTH := 320

var session: CaseSession = null

var _entries: VBoxContainer = null


func setup(s: CaseSession) -> void:
	session = s
	if _entries == null:
		_build()
	refresh()


func _build() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	var heading := Label.new()
	heading.text = "Evidence"
	heading.add_theme_font_size_override("font_size", 17)
	add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	_entries = VBoxContainer.new()
	_entries.add_theme_constant_override("separation", 8)
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_entries)


func refresh() -> void:
	if _entries == null or session == null:
		return
	for child in _entries.get_children():
		_entries.remove_child(child)
		child.free()

	var known := _sorted_facts()
	if known.is_empty():
		var empty := Label.new()
		empty.text = "Nothing recorded yet."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_entries.add_child(empty)
		return

	for fact in known:
		var entry := Label.new()
		entry.text = "Tick %d · %s\n%s" % [int(fact["tick"]), str(fact["source"]), str(fact["text"])]
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_entries.add_child(entry)


func _sorted_facts() -> Array:
	var found: Array = []
	var facts: Dictionary = session.content.get("facts", {})
	for fact_id in session.state.facts:
		var record: Variant = facts.get(fact_id, {})
		if not record is Dictionary:
			continue
		var fact: Dictionary = record
		found.append({
			"tick": int(session.state.facts[fact_id]),
			"source": str(fact.get("source", "")),
			"text": str(fact.get("text", "")),
		})
	found.sort_custom(func(a, b):
		if int(a["tick"]) != int(b["tick"]):
			return int(a["tick"]) < int(b["tick"])
		return str(a["text"]) < str(b["text"])
	)
	return found
