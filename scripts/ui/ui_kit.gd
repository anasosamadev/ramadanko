class_name UIKit
extends RefCounted
## Shared UI factory helpers for Ramadanko. Keeps every screen visually consistent.

const ART := "res://assets/art/"
const FONT_DISPLAY := "res://assets/fonts/Lalezar-Regular.ttf"
const FONT_BODY := "res://assets/fonts/Cairo.ttf"

const GOLD := Color(0.98, 0.83, 0.47)
const GOLD_DEEP := Color(0.83, 0.62, 0.24)
const CREAM := Color(0.97, 0.93, 0.84)
const NAVY := Color(0.07, 0.05, 0.14)
const INK := Color(0.13, 0.09, 0.06)

static var _fonts := {}
static var _tex := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(ART + name)
	return _tex[name]


static func font_display() -> Font:
	if not _fonts.has("display"):
		_fonts["display"] = load(FONT_DISPLAY)
	return _fonts["display"]


static func font_body() -> Font:
	if not _fonts.has("body"):
		_fonts["body"] = load(FONT_BODY)
	return _fonts["body"]


static func label(text: String, size: int = 36, color: Color = CREAM, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_display() if bold else font_body())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size: int = 120) -> Label:
	var l := label(text, size, GOLD, true)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03))
	l.add_theme_constant_override("outline_size", int(size * 0.16))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", int(size * 0.05))
	l.add_theme_constant_override("shadow_outline_size", int(size * 0.10))
	return l


static func panel_style(margin: int = 46) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("panel_wood.png")
	sb.set_texture_margin_all(margin)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


static func card_style(margin: int = 40) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("panel_wood.png")
	sb.set_texture_margin_all(margin)
	return sb


static func button_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("btn.png")
	sb.set_texture_margin_all(34)
	return sb


static func make_panel(sb: StyleBox = null) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", sb if sb else panel_style())
	return p


static func button(text: String, size: int = 42, min_size: Vector2 = Vector2(400, 116)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", font_display())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.75))
	b.add_theme_color_override("font_pressed_color", Color(0.85, 0.68, 0.32))
	b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.75))
	b.add_theme_stylebox_override("normal", button_style())
	b.add_theme_stylebox_override("hover", button_style())
	b.add_theme_stylebox_override("pressed", button_style())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", button_style())
	b.text_direction = Control.TEXT_DIRECTION_RTL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pivot_offset = min_size / 2.0
	b.mouse_entered.connect(func(): _bump(b, 1.045))
	b.mouse_exited.connect(func(): _bump(b, 1.0))
	return b


static func _bump(c: Control, s: float) -> void:
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func icon(name: String, size: float = 160.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func glow(size: float, color: Color = Color(1, 0.72, 0.36)) -> TextureRect:
	var g := TextureRect.new()
	g.texture = tex("glow.png")
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.custom_minimum_size = Vector2(size, size)
	g.size = Vector2(size, size)
	g.modulate = color
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	return g


static func vspace(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hspace(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
