extends Control

## A schematic of oxygen delivery to a neural cell, drawn from authored steps so
## a case can change the labels without changing this file. It shows a
## dependency, not a rate: the number of occupied oxygen-carrying sites is a
## drawing device, and no colour alone conveys meaning — every step also has a
## numbered text description in the panel beside it.

var step_index: int = 0

const NORMAL_STEP := 3


func set_step(index: int) -> void:
	step_index = index
	queue_redraw()


func _draw() -> void:
	var area := size
	if area.x <= 0.0 or area.y <= 0.0:
		return

	var impaired := step_index >= NORMAL_STEP
	var background := Color(0.94, 0.95, 0.97)
	var border := Color(0.55, 0.60, 0.68)
	var oxygen := Color(0.20, 0.45, 0.75)
	var carbon := Color(0.75, 0.30, 0.20)
	var cell := Color(0.80, 0.85, 0.80)

	# The schematic is a printed figure dropped into a dark card, so it carries
	# its own paper: rounded, bordered, and deliberately lighter than the surface.
	var paper := StyleBoxFlat.new()
	paper.bg_color = background
	paper.border_color = border
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(10)
	draw_style_box(paper, Rect2(Vector2.ZERO, area))

	var vessel_centre := Vector2(area.x * 0.25, area.y * 0.5)
	var cell_centre := Vector2(area.x * 0.78, area.y * 0.5)
	var radius := minf(area.y * 0.28, area.x * 0.18)

	draw_circle(vessel_centre, radius, Color(0.86, 0.90, 0.94))
	draw_arc(vessel_centre, radius, 0.0, TAU, 48, border, 1.5, true)
	draw_circle(cell_centre, radius, cell)

	# Eight oxygen-carrying sites; the impaired steps fill half of them with
	# carbon monoxide, which is what a reader is meant to compare.
	var sites := 8
	var occupied := 4 if impaired else 0
	for i in range(sites):
		var angle := TAU * float(i) / float(sites)
		var at := vessel_centre + Vector2(cos(angle), sin(angle)) * radius * 0.55
		draw_circle(at, radius * 0.14, carbon if i < occupied else oxygen)

	var arrow_from := vessel_centre + Vector2(radius + 6.0, 0.0)
	var arrow_to := cell_centre - Vector2(radius + 6.0, 0.0)
	if arrow_to.x > arrow_from.x:
		draw_line(arrow_from, arrow_to, border, 2.0)
		draw_line(arrow_to, arrow_to - Vector2(8.0, 5.0), border, 2.0)
		draw_line(arrow_to, arrow_to - Vector2(8.0, -5.0), border, 2.0)

	var font := get_theme_default_font()
	var font_size := 12
	var caption := "Impaired oxygen delivery" if impaired else "Normal oxygen delivery"
	draw_string(font, Vector2(8.0, area.y - 8.0), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border)
