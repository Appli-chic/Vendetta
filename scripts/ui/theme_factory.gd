class_name ThemeFactory
extends RefCounted
## Builds a cohesive medieval dark-slate, parchment, and gold Godot Theme.

const COL_BG := Color(0.08, 0.09, 0.13, 0.94)
const COL_PANEL := Color(0.11, 0.12, 0.18, 0.95)
const COL_PANEL_LIGHT := Color(0.15, 0.17, 0.24, 0.96)
const COL_GOLD := Color(0.84, 0.69, 0.30, 1.0)
const COL_GOLD_DIM := Color(0.55, 0.45, 0.22, 0.9)
const COL_TEXT := Color(0.94, 0.92, 0.86, 1.0)
const COL_TEXT_DIM := Color(0.70, 0.68, 0.64, 1.0)


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 13

	var panel_sb := make_box(COL_PANEL, COL_GOLD_DIM, 2, 6, 8)
	t.set_stylebox("panel", "PanelContainer", panel_sb)
	t.set_stylebox("panel", "Panel", panel_sb)

	var btn_norm := make_box(Color(0.16, 0.18, 0.26, 0.95), COL_GOLD_DIM, 1, 4, 6)
	var btn_hov := make_box(Color(0.24, 0.26, 0.36, 0.98), COL_GOLD, 1, 4, 6)
	var btn_prs := make_box(Color(0.32, 0.27, 0.16, 1.0), COL_GOLD, 2, 4, 6)
	var btn_dis := make_box(Color(0.10, 0.11, 0.15, 0.7), Color(0.3, 0.3, 0.35, 0.5), 1, 4, 6)
	var btn_focus := make_focus_box(COL_GOLD, 2, 4)

	for cls in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", cls, btn_norm)
		t.set_stylebox("hover", cls, btn_hov)
		t.set_stylebox("pressed", cls, btn_prs)
		t.set_stylebox("disabled", cls, btn_dis)
		t.set_stylebox("focus", cls, btn_focus)
		t.set_color("font_color", cls, COL_TEXT)
		t.set_color("font_hover_color", cls, Color(1.0, 0.96, 0.8))
		t.set_color("font_focus_color", cls, Color(1.0, 0.96, 0.8))
		t.set_color("font_disabled_color", cls, COL_TEXT_DIM)

	t.set_stylebox("focus", "CheckButton", btn_focus)
	t.set_color("font_focus_color", "CheckButton", Color(1.0, 0.96, 0.8))
	t.set_stylebox("focus", "CheckBox", make_focus_box(Color(COL_GOLD, 0.85), 1, 4))
	t.set_color("font_focus_color", "CheckBox", Color(1.0, 0.96, 0.8))

	var tab_unsel := make_box(Color(0.10, 0.11, 0.16, 0.9), COL_GOLD_DIM, 1, 3, 6)
	var tab_sel := make_box(Color(0.20, 0.22, 0.30, 1.0), COL_GOLD, 2, 3, 6)
	var tab_focus := make_focus_box(COL_GOLD, 2, 3)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_focus", "TabContainer", tab_focus)
	t.set_stylebox("tab_focus", "TabBar", tab_focus)
	t.set_stylebox("panel", "TabContainer", panel_sb)

	var edit_sb := make_box(Color(0.06, 0.07, 0.10, 0.95), COL_GOLD_DIM, 1, 4, 6)
	t.set_stylebox("normal", "LineEdit", edit_sb)
	t.set_stylebox("focus", "LineEdit", btn_focus)
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_stylebox("focus", "TextEdit", btn_focus)
	t.set_stylebox("focus", "Tree", btn_focus)
	t.set_stylebox("panel", "ItemList", edit_sb)
	t.set_stylebox("focus", "ItemList", btn_focus)
	t.set_stylebox("selected", "ItemList", make_box(Color(0.20, 0.17, 0.10, 0.90), COL_GOLD_DIM, 1, 3, 4))
	t.set_stylebox("selected_focus", "ItemList", make_box(Color(0.26, 0.21, 0.11, 0.96), COL_GOLD, 1, 3, 4))
	t.set_color("font_color", "ItemList", COL_TEXT)

	t.set_color("font_color", "Label", COL_TEXT)
	t.set_color("font_color", "CheckBox", COL_TEXT)
	t.set_color("font_color", "RichTextLabel", COL_TEXT)

	var tip_sb := make_box(Color(0.09, 0.10, 0.15, 0.96), Color(COL_GOLD_DIM, 0.95), 1, 5, 6)
	tip_sb.content_margin_left = 10.0
	tip_sb.content_margin_right = 10.0
	tip_sb.content_margin_top = 6.0
	tip_sb.content_margin_bottom = 6.0
	tip_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	tip_sb.shadow_size = 4
	tip_sb.shadow_offset = Vector2(1.0, 2.0)
	t.set_stylebox("panel", "TooltipPanel", tip_sb)
	t.set_color("font_color", "TooltipLabel", COL_TEXT)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0.0, 0.0, 0.0, 0.75))
	t.set_constant("shadow_offset_x", "TooltipLabel", 1)
	t.set_constant("shadow_offset_y", "TooltipLabel", 1)
	t.set_font_size("font_size", "TooltipLabel", 12)
	return t


static func make_box(bg: Color, border: Color, bw: int = 1, radius: int = 4, pad: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(float(pad))
	return sb


static func make_focus_box(border: Color, bw: int = 2, radius: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_expand_margin_all(0.0)
	sb.anti_aliasing = true
	return sb
