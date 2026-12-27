class_name PanelBase
extends Control

## One screen of the workstation. Panels render the session and emit intents;
## they never score, never reveal a fact the session has not discovered, and
## never hold clinical state of their own.

signal restart_requested

var session: CaseSession = null


func setup(s: CaseSession) -> void:
	session = s
	if get_child_count() == 0:
		build()
	refresh()


func build() -> void:
	pass


func refresh() -> void:
	pass


func title() -> String:
	return "Panel"


func _fill(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL


## A panel scrolls as a whole. At comfortable text sizes a fixed column no longer
## fits inside the card, and a control cut off by the window edge is worse than a
## scroll bar (design document §2.1).
func _scroll(node: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_fill(scroll)
	scroll.add_child(node)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Caps a control whose own minimum width comes from data rather than layout. An
## OptionButton is always as wide as its longest item, so one long explanation
## would widen the whole panel past the card and clip everything else.
func _capped(child: Control) -> Control:
	var host := Control.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.custom_minimum_size = Vector2(0, child.get_combined_minimum_size().y)
	host.add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return host


func _label(text: String, heading: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if heading:
		label.theme_type_variation = &"Headline"
	return label


func _column(spacing: int = 8) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", spacing)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return column


func _row(spacing: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", spacing)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _button(text: String, on_pressed: Callable) -> Button:
	var control := Button.new()
	control.text = text
	control.pressed.connect(on_pressed)
	return control


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.free()


## Sends one command with the current revision, then re-renders on success.
## A panel that is not mounted in a workstation has no other way to notice its
## own commit, so the redraw belongs here rather than in every caller.
func send(type: String, args: Dictionary) -> Dictionary:
	if session == null:
		return {"ok": false, "reason": "no session"}
	var receipt := session.execute({
		"attempt_id": session.state.attempt_id,
		"request_id": session.new_request_id(),
		"revision": session.state.revision,
		"type": type,
		"args": args,
	})
	if receipt["ok"]:
		refresh()
	return receipt
