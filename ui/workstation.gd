extends Control

## The shared workstation (design document §2.1, §4.1). It renders the session's
## public view, emits intents and never scores or reveals anything itself.
##
## The static chrome lives in `workstation.tscn`; the panels are built in code and
## swapped through one `PanelHost`, so adding a patient needs no new scene.

const CASE_PATH := "res://content/cases/c01"

var session: CaseSession = null
var case_data: Dictionary = {}

var _panels: Dictionary = {}
var _tab_buttons: Dictionary = {}
var _current_tab: String = ""
var _current_panel: PanelBase = null
var _built: bool = false
var _banner: Label = null


func _ready() -> void:
	theme = AppTheme.build()
	RenderingServer.set_default_clear_color(AppTheme.CANVAS)
	var loaded := CaseLoader.load_case(CASE_PATH)
	if not loaded["ok"]:
		_show_author_error(loaded["errors"])
		return
	case_data = loaded["case"]
	var first := CaseSession.new(case_data)
	first.start("attempt-%d" % Time.get_ticks_msec())
	set_session(first)


## Attaches one attempt to the workstation, building the chrome once.
func set_session(new_session: CaseSession) -> void:
	if session != null and session.committed.is_connected(_on_committed):
		session.committed.disconnect(_on_committed)
	session = new_session
	if case_data.is_empty():
		case_data = session.content
	if not _built:
		_build()
	session.committed.connect(_on_committed)
	var drawer := get_node("%EvidenceDrawer") as EvidenceDrawer
	drawer.setup(session)
	for tab in _panels:
		var panel: PanelBase = _panels[tab]
		panel.setup(session)
	_current_tab = ""
	select_tab("Chart")
	refresh_all()


func restart() -> void:
	if case_data.is_empty():
		return
	var fresh := CaseSession.new(case_data)
	fresh.start("attempt-%d" % Time.get_ticks_msec())
	set_session(fresh)


func select_tab(tab: String) -> void:
	if not _panels.has(tab):
		return
	if _current_tab == tab and _current_panel != null:
		_current_panel.refresh()
		return
	var host := get_node("%PanelHost") as PanelContainer
	if _current_panel != null and _current_panel.get_parent() == host:
		host.remove_child(_current_panel)
	_current_tab = tab
	_current_panel = _panels[tab]
	host.add_child(_current_panel)
	for key in _tab_buttons:
		var button: Button = _tab_buttons[key]
		button.button_pressed = (key == tab)
	_current_panel.refresh()


func refresh_all() -> void:
	if session == null or not _built:
		return

	var patient := _patient()
	(get_node("%PatientLabel") as Label).text = str(patient.get("name", "Patient"))
	var status := get_node("%StatusLabel") as Label
	status.text = _status_text()
	status.add_theme_color_override("font_color", _status_color())
	(get_node("%TickLabel") as Label).text = "Tick %d" % session.state.tick
	(get_node("%UnitsLabel") as Label).text = "Units %d of %d" % [
		session.state.units_spent, int(session.content["manifest"].get("budget", 0)),
	]

	var alert_button := get_node("%AlertTeam") as Button
	alert_button.disabled = session.state.flags.has("alerted") or session.state.phase == "review"

	for tab in _panels:
		var panel: PanelBase = _panels[tab]
		if _current_panel == panel:
			panel.refresh()
	(get_node("%EvidenceDrawer") as EvidenceDrawer).refresh()
	if _banner != null:
		_banner.text = _banner_text()
		_banner.add_theme_color_override("font_color", _status_color())
		_banner.visible = _banner.text != ""
	var notice := get_node("%NoticeLabel") as Label
	notice.visible = notice.text != ""

	var review := _panels.has("Review") and session.state.phase == "review"
	for tab in _tab_buttons:
		var button: Button = _tab_buttons[tab]
		button.disabled = false
		if review:
			button.disabled = (tab != "Review")
		else:
			button.disabled = (tab == "Review")


# --- construction ----------------------------------------------------------

func _build() -> void:
	_built = true
	var strip := get_node("%TabStrip") as VBoxContainer
	var scripts := _panel_scripts()

	for tab in scripts:
		var panel: PanelBase = scripts[tab].new()
		panel.name = "%sPanel" % tab
		_panels[tab] = panel

		var tab_button := Button.new()
		tab_button.text = tab
		tab_button.toggle_mode = true
		tab_button.theme_type_variation = &"TabButton"
		tab_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab_button.custom_minimum_size = Vector2(150, 0)
		tab_button.pressed.connect(_on_tab_pressed.bind(tab))
		strip.add_child(tab_button)
		_tab_buttons[tab] = tab_button
		panel.restart_requested.connect(restart)

	(get_node("%AlertTeam") as Button).pressed.connect(_on_alert_pressed)
	_build_banner()


## The deadline banner sits directly under the top bar and above the panels, so
## it can never cover the alert control (design document §2.1).
func _build_banner() -> void:
	var root := get_node("%Root") as VBoxContainer
	_banner = Label.new()
	_banner.name = "UrgencyBanner"
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.visible = false
	root.add_child(_banner)
	root.move_child(_banner, 1)


func _panel_scripts() -> Dictionary:
	return {
		"Chart": preload("res://ui/panels/chart_panel.gd"),
		"Interview": preload("res://ui/panels/interview_panel.gd"),
		"Investigations": preload("res://ui/panels/investigations_panel.gd"),
		"Mechanisms": preload("res://ui/panels/mechanism_panel.gd"),
		"Plan": preload("res://ui/panels/plan_panel.gd"),
		"Review": preload("res://ui/panels/review_panel.gd"),
	}


# --- intents ---------------------------------------------------------------

func _on_tab_pressed(tab: String) -> void:
	select_tab(tab)


func _on_alert_pressed() -> void:
	var action_id := _alert_action_id()
	if action_id == "":
		_notice("There is nobody to alert in this case.")
		return
	var receipt := session.execute({
		"attempt_id": session.state.attempt_id,
		"request_id": session.new_request_id(),
		"revision": session.state.revision,
		"type": "alert",
		"args": {"action_id": action_id},
	})
	if not receipt["ok"]:
		_notice(str(receipt["reason"]))


func _on_committed(_view: Dictionary) -> void:
	refresh_all()


# --- helpers ---------------------------------------------------------------

func _notice(text: String) -> void:
	var label := get_node("%NoticeLabel") as Label
	label.text = text
	label.visible = text != ""


func _show_author_error(errors: PackedStringArray) -> void:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = "This case cannot be opened:\n%s" % "\n".join(errors)
	add_child(label)


func _status_text() -> String:
	if session == null:
		return ""
	match session.state.urgency:
		"takeover":
			return "The team has taken responsibility for the assessment."
		"warning":
			return "The team expects to hear from you about the household."
	if session.state.phase == "review":
		return "Consultation finished."
	return "Under your consultation."

## Urgency is the one thing the top bar should shout about; everything else is
## stated in the ordinary text colour (design document §2.1).
func _status_color() -> Color:
	if session == null:
		return AppTheme.TEXT
	match session.state.urgency:
		"takeover":
			return AppTheme.DANGER
		"warning":
			return AppTheme.WARNING
	return AppTheme.TEXT_MUTED

func _banner_text() -> String:
	if session == null:
		return ""
	match session.state.urgency:
		"warning":
			return "The team expects to hear from you about Emily's household."
		"takeover":
			return "The team has taken responsibility for the assessment."
	return ""


func _alert_action_id() -> String:
	var actions: Dictionary = session.content.get("actions", {})
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		if str(action.get("kind", "")) == "alert":
			return str(action_id)
	return ""


func _patient() -> Dictionary:
	var patient: Variant = session.content["manifest"].get("patient", {})
	if patient is Dictionary:
		return patient as Dictionary
	return {}
