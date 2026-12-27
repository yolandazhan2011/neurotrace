class_name AppTheme
extends RefCounted

## The workstation's look, built in code so the palette is one readable table
## rather than a binary theme resource. Colours are "night shift": a calm slate
## background, raised cards, one teal accent for the action that matters, amber
## and red reserved for urgency (design document §2.1).

const CANVAS := Color("#121a1f")
const SURFACE := Color("#1b242b")
const RAISED := Color("#243039")
const BORDER := Color("#2e3d47")
const TEXT := Color("#e7eef2")
const TEXT_MUTED := Color("#95a8b3")
const ACCENT := Color("#48d6c0")
const ACCENT_INK := Color("#06231f")
const WARNING := Color("#f0ab3d")
const DANGER := Color("#e8766c")

const RADIUS := 10
const PADDING := 14


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 16
	_button(theme)
	_card(theme)
	_label(theme)
	_scrollbars(theme)
	theme.set_constant("separation", "HBoxContainer", 12)
	theme.set_constant("separation", "VBoxContainer", 8)
	return theme


static func _button(theme: Theme) -> void:
	theme.set_stylebox("normal", "Button", _box(SURFACE, BORDER, 8, 6))
	theme.set_stylebox("hover", "Button", _box(RAISED, ACCENT.darkened(0.45), 8, 6))
	theme.set_stylebox("pressed", "Button", _box(RAISED, ACCENT, 8, 6))
	theme.set_stylebox("disabled", "Button", _box(SURFACE, BORDER.darkened(0.35), 8, 6))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), ACCENT, 8, 6))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", ACCENT)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED.darkened(0.35))
	theme.set_stylebox("panel", "Button", StyleBoxEmpty.new())

	# Primary: the one control that is always available, always visible.
	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_stylebox("normal", "PrimaryButton", _box(ACCENT, ACCENT, 8, 6))
	theme.set_stylebox("hover", "PrimaryButton", _box(ACCENT.lightened(0.12), ACCENT.lightened(0.25), 8, 6))
	theme.set_stylebox("pressed", "PrimaryButton", _box(ACCENT.darkened(0.15), ACCENT, 8, 6))
	theme.set_stylebox("disabled", "PrimaryButton", _box(SURFACE, BORDER, 8, 6))
	theme.set_color("font_color", "PrimaryButton", ACCENT_INK)
	theme.set_color("font_hover_color", "PrimaryButton", ACCENT_INK)
	theme.set_color("font_pressed_color", "PrimaryButton", ACCENT_INK)
	theme.set_color("font_disabled_color", "PrimaryButton", TEXT_MUTED.darkened(0.35))

	# Tabs: a flat rail that fills only when it is the open screen.
	theme.set_type_variation("TabButton", "Button")
	theme.set_stylebox("normal", "TabButton", _tab_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	theme.set_stylebox("hover", "TabButton", _tab_box(RAISED, ACCENT.darkened(0.3)))
	theme.set_stylebox("pressed", "TabButton", _tab_box(RAISED, ACCENT))
	theme.set_stylebox("disabled", "TabButton", _tab_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	theme.set_stylebox("focus", "TabButton", _tab_box(Color(0, 0, 0, 0), ACCENT))
	theme.set_color("font_color", "TabButton", TEXT_MUTED)
	theme.set_color("font_hover_color", "TabButton", TEXT)
	theme.set_color("font_pressed_color", "TabButton", ACCENT)
	theme.set_color("font_disabled_color", "TabButton", TEXT_MUTED.darkened(0.5))


static func _card(theme: Theme) -> void:
	theme.set_stylebox("panel", "PanelContainer", _box(SURFACE, BORDER, RADIUS, PADDING))
	theme.set_type_variation("Bar", "PanelContainer")
	var bar := _box(SURFACE, BORDER, RADIUS, 10)
	bar.border_width_bottom = 2
	bar.border_color = ACCENT.darkened(0.25)
	theme.set_stylebox("panel", "Bar", bar)


static func _label(theme: Theme) -> void:
	theme.set_color("font_color", "Label", TEXT)
	theme.set_type_variation("Headline", "Label")
	theme.set_font_size("font_size", "Headline", 19)
	theme.set_color("font_color", "Headline", ACCENT)
	theme.set_type_variation("Muted", "Label")
	theme.set_color("font_color", "Muted", TEXT_MUTED)


static func _box(fill: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(1)
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


static func _tab_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := _box(fill, Color(0, 0, 0, 0), 8, 8)
	box.set_border_width_all(0)
	box.border_width_left = 3
	box.border_color = edge
	box.content_margin_right = 14
	return box


## Scroll bars are part of the furniture: a quiet track and a grabber that only
## picks up the accent under the pointer.
static func _scrollbars(theme: Theme) -> void:
	# A scroll bar's thickness is the track's content margin, so the track is
	# empty but wide; the grabber then fills it.
	for type in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", type, _slim(Color(0, 0, 0, 0), 4))
		theme.set_stylebox("grabber", type, _slim(TEXT_MUTED.darkened(0.55), 0))
		theme.set_stylebox("grabber_highlight", type, _slim(TEXT_MUTED, 0))
		theme.set_stylebox("grabber_pressed", type, _slim(ACCENT, 0))


static func _slim(fill: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(4)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = margin
	box.content_margin_bottom = margin
	return box
