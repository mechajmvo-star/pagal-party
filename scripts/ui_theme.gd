class_name UITheme
extends RefCounted

static var _display_font: FontVariation
static var _body_font: FontVariation
static var _shared_theme: Theme


static func get_display_font() -> FontVariation:
	if _display_font == null:
		_display_font = FontVariation.new()
		_display_font.base_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
		_display_font.fallbacks = [
			load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"),
			load("res://assets/fonts/NotoEmoji-Regular.ttf"),
		]
	return _display_font


static func get_body_font() -> FontVariation:
	if _body_font == null:
		_body_font = FontVariation.new()
		_body_font.base_font = load("res://assets/fonts/VarelaRound-Regular.ttf")
		_body_font.fallbacks = [
			load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"),
			load("res://assets/fonts/NotoEmoji-Regular.ttf"),
		]
	return _body_font


static func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func make_panel_style(bg_color: Color, border_color: Color = Color(1, 1, 1, 0.25), radius: int = 16, border_w: int = 3, pad: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w + 2
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_button_style(bg_color: Color, border_color: Color, radius: int = 14, pad_h: int = 18, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 6
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(btn: Button, bg: Color, border: Color = Color(0.12, 0.08, 0.18), font_size: int = 20) -> void:
	var fs := maxi(font_size, 24) if is_touch() else font_size
	btn.add_theme_font_override("font", get_display_font())
	btn.add_theme_font_size_override("font_size", fs)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.85))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.95, 0.95))
	btn.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.15, 0.95))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.12), border))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.14), border, 14, 18, 12))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.35, 0.35, 0.4, 0.8), Color(0.2, 0.2, 0.25)))
	btn.focus_mode = Control.FOCUS_NONE
	if is_touch():
		btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 82.0), maxf(btn.custom_minimum_size.y, 64.0))


static func style_title_label(lbl: Label, size: int = 44, color: Color = Color(1.0, 0.88, 0.18)) -> void:
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.2, 0.98))
	lbl.add_theme_constant_override("outline_size", 8)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 5)


static func style_hud_label(lbl: Label, size: int = 20, color: Color = Color.WHITE) -> void:
	var fs := maxi(size, 24) if is_touch() else size
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", fs)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)


static func style_body_label(lbl: Label, size: int = 16, color: Color = Color(0.95, 0.96, 1.0)) -> void:
	var fs := maxi(size, 20) if is_touch() else size
	lbl.add_theme_font_override("font", get_body_font())
	lbl.add_theme_font_size_override("font_size", fs)
	lbl.add_theme_color_override("font_color", color)


static func get_theme() -> Theme:
	if _shared_theme != null:
		return _shared_theme
	var t := Theme.new()
	t.default_font = get_body_font()
	t.default_font_size = 18 if is_touch() else 16
	t.set_stylebox("panel", "PanelContainer", make_panel_style(Color(0.12, 0.10, 0.24, 0.92), Color(1.0, 0.82, 0.22), 18, 3, 16))
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.1, 0.08, 0.18, 0.9)
	pb_bg.border_color = Color(1, 1, 1, 0.3)
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(10)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.96, 0.28, 0.36)
	pb_fill.set_corner_radius_all(8)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	_shared_theme = t
	return _shared_theme
