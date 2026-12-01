class_name UiKit
extends RefCounted
## Shared colours and widget builders.

const BG := Color("#0a1811")
const FELT_DARK := Color("#0f3a29")
const FELT := Color("#17583f")
const GOLD := Color("#dcb75f")
const GOLD_DIM := Color("#8a7434")
const CREAM := Color("#f5f0e3")
const MUTED := Color("#9fb3a8")
const DANGER := Color("#d1554d")
const PANEL_BG := Color("#0c231a")
const PANEL_BORDER := Color("#1f4a37")


static func style(bg: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	return sb


static func panel_style() -> StyleBoxFlat:
	var sb := style(PANEL_BG, 14, PANEL_BORDER, 1)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func button(text: String, primary: bool = false, font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.text_direction = Control.TEXT_DIRECTION_RTL

	if primary:
		b.add_theme_color_override("font_color", Color("#16241c"))
		b.add_theme_color_override("font_hover_color", Color("#0d1610"))
		b.add_theme_color_override("font_pressed_color", Color("#0d1610"))
		b.add_theme_stylebox_override("normal", style(GOLD, 10))
		b.add_theme_stylebox_override("hover", style(GOLD.lightened(0.12), 10))
		b.add_theme_stylebox_override("pressed", style(GOLD.darkened(0.12), 10))
		b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 10))
	else:
		b.add_theme_color_override("font_color", CREAM)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", GOLD)
		b.add_theme_stylebox_override("normal", style(Color("#16402e"), 10, GOLD_DIM, 1))
		b.add_theme_stylebox_override("hover", style(Color("#1d533c"), 10, GOLD, 1))
		b.add_theme_stylebox_override("pressed", style(Color("#102e21"), 10, GOLD, 1))
		b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), 10))
	return b


static func label(text: String, font_size: int = 20, color: Color = CREAM, rtl: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if rtl:
		l.text_direction = Control.TEXT_DIRECTION_RTL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func title(text: String, font_size: int = 64) -> Label:
	var l := label(text, font_size, GOLD)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


static func overlay(_root_size: Vector2 = Vector2.ZERO) -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	return layer


static func card_panel(min_width: float = 420.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style())
	p.custom_minimum_size = Vector2(min_width, 0)
	return p
