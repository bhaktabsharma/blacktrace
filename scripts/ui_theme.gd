extends RefCounted
## Sleek dark cyber-noir / GTA-inspired UI theme and HUD helpers.

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.11, 0.14, 0.19, 0.92)
	btn_normal.border_color = Color(0.24, 0.34, 0.45, 0.85)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(6)
	btn_normal.set_content_margin_all(8)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.16, 0.22, 0.30, 0.96)
	btn_hover.border_color = Color(0.32, 0.72, 0.90, 1.0)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.08, 0.11, 0.15, 0.98)
	btn_pressed.border_color = Color(0.22, 0.85, 0.65, 1.0)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.08, 0.09, 0.12, 0.55)
	btn_disabled.border_color = Color(0.18, 0.20, 0.25, 0.4)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_color("font_color", "Button", Color(0.90, 0.94, 0.98))
	t.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.50, 0.56))

	var input_box := StyleBoxFlat.new()
	input_box.bg_color = Color(0.06, 0.08, 0.11, 0.96)
	input_box.border_color = Color(0.20, 0.32, 0.42, 0.9)
	input_box.set_border_width_all(1)
	input_box.set_corner_radius_all(5)
	input_box.set_content_margin_all(7)
	t.set_stylebox("normal", "LineEdit", input_box)
	t.set_stylebox("normal", "TextEdit", input_box)
	t.set_stylebox("read_only", "TextEdit", input_box)

	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.08, 0.12, 0.86)
	panel.border_color = Color(0.22, 0.35, 0.48, 0.75)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(8)
	panel.set_content_margin_all(12)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "ItemList", input_box)

	return t

static func pill(bg := Color(0.05, 0.07, 0.10, 0.78), border := Color(0.22, 0.55, 0.75, 0.65)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s
