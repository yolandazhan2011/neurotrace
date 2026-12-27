class_name Effects
extends RefCounted

## Applies authored effects to attempt state (design document §5.1).
##
## Effects are data. They reveal facts, set flags, schedule or cancel events,
## change urgency and record player-facing notices. Nothing here can run code
## from a case file.

static func apply_all(effects: Array, state: SessionState, notice_sink: Array) -> void:
	for raw in effects:
		if not raw is Dictionary:
			continue
		apply_one(raw, state, notice_sink)


static func apply_one(effect: Dictionary, state: SessionState, notice_sink: Array) -> void:
	if effect.has("reveal"):
		state.discover(str(effect["reveal"]), state.tick)
		return

	if effect.has("flag"):
		state.flags[str(effect["flag"])] = true
		return

	if effect.has("unflag"):
		state.flags.erase(str(effect["unflag"]))
		return

	if effect.has("unlock"):
		state.flags["unlocked:%s" % str(effect["unlock"])] = true
		return

	if effect.has("cancel"):
		state.timeline.cancel_by_key(str(effect["cancel"]))
		return

	if effect.has("status"):
		var status := str(effect["status"])
		# A takeover is the hospital assuming responsibility. No authored effect
		# takes it back, and no status effect may downgrade it (§4.3).
		if state.urgency == "takeover" and status != "takeover":
			return
		state.urgency = status
		return

	if effect.has("takeover") and bool(effect["takeover"]):
		state.urgency = "takeover"
		# Content and UI both key off the flag, so a stage that has ended stays ended.
		state.flags["takeover"] = true
		return

	if effect.has("notice"):
		notice_sink.append(str(effect["notice"]))
		return

	if effect.has("schedule"):
		_schedule(effect["schedule"], state)
		return


static func _schedule(plan: Variant, state: SessionState) -> void:
	if not plan is Dictionary:
		return
	var record: Dictionary = plan
	var inline: Variant = record.get("in", 0)
	var due_tick := state.tick + int(inline) if inline is float or inline is int else state.tick
	var effects: Variant = record.get("effects", [])
	var when: Variant = record.get("when", {})
	state.timeline.schedule(
		str(record.get("id", "")),
		due_tick,
		int(record.get("priority", Timeline.PRIORITY_FINDING)),
		effects if effects is Array else [],
		when if when is Dictionary else {},
		str(record.get("cancel_key", "")),
	)
