extends RefCounted
## Shared visual tokens and reusable controls. No external assets.

const BACKGROUND := Color("10151a")
const SURFACE := Color("192128")
const BORDER := Color("35434b")
const INK := Color("e0e8e9")
const MUTED := Color("a4b3b9")
const ACCENT := Color("9ed0c5")
const WARNING := Color("e3bc82")
const PAD := 12
const GAP := 12
const TOUCH_HEIGHT := 52

static func panel_style(fill: Color, edge: Color, padding: int = PAD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.anti_aliasing = false
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


static func make_theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 16
	result.set_color("font_color", "Label", INK)
	result.set_stylebox("panel", "PanelContainer", panel_style(SURFACE, BORDER))
	result.set_stylebox("normal", "Button", panel_style(Color("202b32"), BORDER, 8))
	result.set_stylebox("hover", "Button", panel_style(Color("293941"), ACCENT, 8))
	result.set_stylebox("pressed", "Button", panel_style(Color("304842"), ACCENT, 8))
	result.set_stylebox("disabled", "Button", panel_style(Color("171e23"), BORDER, 8))
	var focus := panel_style(Color.TRANSPARENT, WARNING, 8)
	focus.draw_center = false
	focus.set_border_width_all(2)
	result.set_stylebox("focus", "Button", focus)
	result.set_color("font_color", "Button", INK)
	result.set_color("font_hover_color", "Button", INK)
	result.set_color("font_pressed_color", "Button", ACCENT)
	result.set_color("font_focus_color", "Button", INK)
	result.set_color("font_disabled_color", "Button", MUTED)
	result.set_constant("separation", "VBoxContainer", GAP)
	result.set_constant("separation", "HBoxContainer", GAP)
	result.set_constant("h_separation", "GridContainer", 8)
	result.set_constant("v_separation", "GridContainer", 8)
	return result


static func label(copy: String, font_size: int = 16, tint: Color = INK) -> Label:
	var result := Label.new()
	result.text = copy
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", tint)
	return result


static func stack() -> VBoxContainer:
	var result := VBoxContainer.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


static func card(parent: Container) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var content := stack()
	panel.add_child(content)
	return content


static func action(copy: String, callback: Callable, available: bool = true) -> Button:
	var result := Button.new()
	result.text = copy
	result.custom_minimum_size.y = TOUCH_HEIGHT
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_ARROW
	result.disabled = not available
	if available:
		result.pressed.connect(callback)
	return result
