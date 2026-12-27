extends PanelBase

## The chart shows only facts already supplied by the team or discovered by the
## player (design document §2.1). Nothing here is inferred.

var _status: VBoxContainer = null


func title() -> String:
	return "Chart"


func build() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_fill(scroll)

	var column := _column(10)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	var header := _row(16)
	column.add_child(header)

	var patient := _patient()
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.custom_minimum_size = Vector2(132, 132)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var portrait_path := str(patient.get("portrait", ""))
	if portrait_path != "" and ResourceLoader.exists(portrait_path):
		portrait.texture = load(portrait_path) as Texture2D
	header.add_child(portrait)

	var blurb := _column(6)
	blurb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(blurb)
	blurb.add_child(_label(str(patient.get("name", "Patient")), true))
	blurb.add_child(_label("%s, %s" % [
		str(patient.get("age", "")), str(patient.get("occupation", "")),
	]))
	blurb.add_child(_label(str(_manifest().get("opening", ""))))

	column.add_child(_label("Current status", true))
	_status = _column(4)
	column.add_child(_status)

	column.add_child(_label(str(_manifest().get("review_status", ""))))
	column.add_child(_label("An educational simulation. Fictional patient. Not medical advice."))


func refresh() -> void:
	if _status == null:
		return
	_clear(_status)
	var known := _known_facts(["chart", "team"])
	if known.is_empty():
		_status.add_child(_label("Nothing has been entered yet."))
		return
	for fact in known:
		_status.add_child(_label(_line(fact)))


## The clock lives in the top bar only. A record says where it came from, not
## when it arrived.
func _line(fact: Dictionary) -> String:
	return "%s — %s" % [str(fact["source"]).capitalize(), str(fact["text"])]


func _known_facts(categories: Array) -> Array:
	var found: Array = []
	for fact_id in session.state.facts:
		var fact := _fact(str(fact_id))
		if fact.is_empty():
			continue
		if not categories.has(str(fact.get("category", ""))):
			continue
		found.append({
			"id": str(fact_id),
			"tick": int(session.state.facts[fact_id]),
			"source": str(fact.get("source", "")),
			"text": str(fact.get("text", "")),
		})
	found.sort_custom(func(a, b): return int(a["tick"]) < int(b["tick"]))
	return found


func _fact(fact_id: String) -> Dictionary:
	var facts: Dictionary = session.content.get("facts", {})
	var record: Variant = facts.get(fact_id, {})
	if record is Dictionary:
		return record as Dictionary
	return {}


func _patient() -> Dictionary:
	var patient: Variant = _manifest().get("patient", {})
	if patient is Dictionary:
		return patient as Dictionary
	return {}


func _manifest() -> Dictionary:
	var manifest: Dictionary = session.content.get("manifest", {})
	return manifest
