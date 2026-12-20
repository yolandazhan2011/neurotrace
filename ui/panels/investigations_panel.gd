extends PanelBase

## Investigations (design document §2.1, §5.4).
##
## Cost and turnaround are shown before the player commits, the limitation is
## shown with the card rather than after the result, and the budget is advisory:
## going over it produces a warning and never disables a control.

var _budget: Label = null
var _notice: Label = null
var _cards: VBoxContainer = null
var _pending: VBoxContainer = null
var _advance: Button = null
var _order_buttons: Dictionary = {}


func title() -> String:
	return "Investigations"


func build() -> void:
	var column := _column(8)
	add_child(column)
	_fill(column)

	_budget = _label("")
	column.add_child(_budget)

	_notice = _label("")
	column.add_child(_notice)

	_advance = _button("Advance to next result", _on_advance_pressed)
	_advance.name = "AdvanceButton"
	column.add_child(_advance)

	column.add_child(_label("Available", true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_cards = _column(10)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_cards)

	column.add_child(_label("Pending results", true))
	_pending = _column(4)
	column.add_child(_pending)

	for investigation in session.content.get("investigations", {}).values():
		_add_card(investigation as Dictionary)


func refresh() -> void:
	if session == null or _pending == null:
		return

	var budget := int(session.content["manifest"].get("budget", 0))
	var spent := session.state.units_spent
	_budget.text = "Units spent %d of %d" % [spent, budget]
	if spent > budget:
		_budget.text += "  · This is over the advisory budget. The team can still act."

	for investigation_id in _order_buttons:
		var button: Button = _order_buttons[investigation_id]
		button.disabled = session.state.started.has(investigation_id) \
			or session.state.phase == "review"

	_advance.disabled = session.state.timeline.is_empty() or session.state.phase == "review"
	_render_pending()


func _add_card(investigation: Dictionary) -> void:
	var investigation_id := str(investigation.get("id", ""))
	var card := _column(4)
	_cards.add_child(card)
	card.add_child(_label(str(investigation.get("label", "")), true))
	card.add_child(_label(str(investigation.get("prompt", ""))))
	card.add_child(_label("Cost %d units · Result in %d ticks" % [
		int(investigation.get("cost", 0)), int(investigation.get("delay", 0)),
	]))
	card.add_child(_label("Limitation: %s" % str(investigation.get("limitations", ""))))

	var order := _button("Order", _on_order_pressed.bind(investigation_id))
	order.name = investigation_id.replace(".", "_")
	order.set_meta("investigation", investigation_id)
	order.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.add_child(order)
	_order_buttons[investigation_id] = order


func _on_order_pressed(investigation_id: String) -> void:
	var receipt := send("order", {"investigation_id": investigation_id})
	_notice.text = "" if receipt["ok"] else str(receipt["reason"])


func _on_advance_pressed() -> void:
	var receipt := send("advance", {})
	_notice.text = "" if receipt["ok"] else str(receipt["reason"])


func _render_pending() -> void:
	for child in _pending.get_children():
		_pending.remove_child(child)
		child.free()

	if session.state.orders.is_empty():
		_pending.add_child(_label("Nothing is pending."))
		return

	var investigations: Dictionary = session.content.get("investigations", {})
	for investigation_id in session.state.orders:
		var order: Dictionary = session.state.orders[investigation_id]
		var record: Variant = investigations.get(investigation_id, {})
		var label: String = investigation_id
		if record is Dictionary:
			label = str((record as Dictionary).get("label", investigation_id))
		_pending.add_child(_label("%s — result due at tick %d" % [
			label, int(order.get("due_tick", 0)),
		]))
