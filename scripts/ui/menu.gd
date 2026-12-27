extends Control
## Main menu — Ramadan night table, lanterns and the game cards.
## كل الشاشة مبنية على containers/anchors عشان تشتغل على أي مقاس (1600×748 و1920×1080).

signal start_game(game_id: String, options: Dictionary)

const GAMES := [
	{"id": "ludo", "name": "لودو", "icon": "icon_ludo.png", "ready": true, "counts": [2, 3, 4],
		"tag": "٤ قطع • ضرب • بيت"},
	{"id": "chess", "name": "شطرنج", "icon": "icon_chess.png", "ready": false, "counts": [2],
		"tag": "قواعد كاملة"},
	{"id": "backgammon", "name": "طاولة", "icon": "icon_backgammon.png", "ready": false, "counts": [2],
		"tag": "باكجامون"},
	{"id": "domino", "name": "دومينو", "icon": "icon_domino.png", "ready": false, "counts": [2, 4],
		"tag": "٢٨ حجر"},
	{"id": "new", "name": "لعبة جديدة", "icon": "", "ready": false, "slot": true, "counts": [2],
		"tag": ""},
]

var toast_label: Label
var _lanterns: Array[Node] = []
var _decor: Array[Node] = []
var _time := 0.0
var _setup_layer: Control
var _cards: Array = []
var _modal: Control
var _modal_close: Button
var _last_tap_ms := 0
var _last_mouse_ms := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_decor()
	_build_layout()
	_layout_decor()
	resized.connect(_layout_decor)
	set_process(true)


func _input(event: InputEvent) -> void:
	# اللمس على أندرويد ممكن مايوصلش لـgui_input في بعض الأجهزة، فبنعمل الهيت-تست بنفسنا
	if OS.get_cmdline_user_args().has("--dbginput"):
		print("MENU_INPUT ", event.get_class(), " ", event.as_text())
	var ev_pos: Vector2
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_last_mouse_ms = Time.get_ticks_msec()
		ev_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		# أندرويد بيبعت اللمسة + ماوس محوّل منها، فبنتجاهل التانية عشان مايتقفلش المودال فورًا
		if Time.get_ticks_msec() - _last_mouse_ms < 500:
			return
		ev_pos = event.position
	else:
		return
	if _modal != null:
		_close_modal()
		get_viewport().set_input_as_handled()
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap_ms < 350:
		return
	for c in _cards:
		var card: Control = c["card"]
		if not is_instance_valid(card):
			continue
		var lp: Vector2 = card.get_global_transform_with_canvas().affine_inverse() * ev_pos
		if Rect2(Vector2.ZERO, card.size).has_point(lp):
			_last_tap_ms = now
			_on_card(c["game"])
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	_time += delta
	for i in _lanterns.size():
		var l: Node2D = _lanterns[i]
		l.rotation = sin(_time * (0.55 + i * 0.09) + i * 1.7) * 0.045


func _screen() -> Vector2:
	var s := size
	if s.x < 64.0 or s.y < 64.0:
		s = get_viewport_rect().size
	if s.x < 64.0 or s.y < 64.0:
		s = Vector2(1600, 748)
	return s


# ------------------------------------------------------------------ decor
func _build_decor() -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_decor.append(layer)

	for i in 4:
		var g := UIKit.glow(560.0, Color(1.0, 0.66, 0.30, 0.18))
		g.name = "glow%d" % i
		layer.add_child(g)
		_decor.append(g)

	var lens := [70.0, 150.0, 60.0, 120.0]
	for i in 4:
		var pivot := Node2D.new()
		pivot.name = "pivot%d" % i
		layer.add_child(pivot)
		var chain := ColorRect.new()
		chain.color = Color(0.75, 0.58, 0.26, 0.85)
		chain.size = Vector2(4, lens[i])
		chain.position = Vector2(-2, 0)
		pivot.add_child(chain)
		var lantern := Sprite2D.new()
		lantern.texture = UIKit.tex("lantern.png")
		lantern.centered = true
		lantern.position = Vector2(0, lens[i] + 112)
		lantern.scale = Vector2(0.40, 0.40)
		pivot.add_child(lantern)
		var halo := Sprite2D.new()
		halo.texture = UIKit.tex("glow.png")
		halo.centered = true
		halo.position = lantern.position
		halo.scale = Vector2(1.7, 1.7)
		halo.modulate = Color(1, 0.68, 0.28, 0.28)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo.material = mat
		pivot.add_child(halo)
		_lanterns.append(pivot)

	var moon := Sprite2D.new()
	moon.texture = UIKit.tex("moon.png")
	moon.name = "moon"
	moon.scale = Vector2(0.42, 0.42)
	layer.add_child(moon)
	_decor.append(moon)

	for i in 9:
		var s := Sprite2D.new()
		s.texture = UIKit.tex("star4.png")
		s.name = "star%d" % i
		s.scale = Vector2.ONE * (0.35 + 0.18 * (i % 3))
		s.modulate = Color(1, 0.9, 0.6, 0.55 + 0.1 * (i % 4))
		layer.add_child(s)
		_decor.append(s)
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", 0.25, 1.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.85, 1.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)


func _layout_decor() -> void:
	var s := _screen()
	var xs := [s.x * 0.07, s.x * 0.23, s.x * 0.77, s.x * 0.93]
	for i in 4:
		var g := _decor[1 + i] as Node2D
		if g:
			g.position = Vector2(xs[i] - 280.0, -240.0)
	for i in 4:
		var p := _lanterns[i] as Node2D
		if p:
			p.position = Vector2(xs[i], 0)
	var moon := _decor[5] as Node2D
	if moon:
		moon.position = Vector2(s.x - 70.0, s.y * 0.07)
	for i in 9:
		var st := _decor[6 + i] as Node2D
		if st:
			st.position = Vector2(s.x * 0.06 + fmod(i * 197.0, s.x * 0.88), s.y * 0.08 + fmod(i * 131.0, s.y * 0.34))


# ------------------------------------------------------------------ layout
func _build_layout() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30
	root.offset_right = -30
	root.offset_top = 6
	root.offset_bottom = -10
	root.add_theme_constant_override("separation", 6)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var logo_row := HBoxContainer.new()
	logo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_row.custom_minimum_size = Vector2(0, 150)
	logo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_row)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/logo_transparent.png")
	logo.custom_minimum_size = Vector2(226, 150)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_row.add_child(logo)

	var sub := UIKit.label("ألعاب رمضان أونلاين مع صحابك", 30, Color(0.94, 0.88, 0.74))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(0, 400)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)
	for g in GAMES:
		row.add_child(_make_card(g))

	var foot := UIKit.label("اختار لعبة وابدأ — على نفس الجهاز أو ضد الكمبيوتر", 24, Color(0.84, 0.78, 0.64))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(foot)

	toast_label = UIKit.label("", 26, Color(1, 0.9, 0.6), true)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_label.offset_top = -54
	toast_label.offset_bottom = -8
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.modulate.a = 0.0
	add_child(toast_label)


func _make_card(g: Dictionary) -> Control:
	var card := UIKit.make_panel(UIKit.card_style())
	card.custom_minimum_size = Vector2(196, 330)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_right = -12
	box.offset_top = 16
	box.offset_bottom = -14
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)

	if bool(g.get("slot", false)):
		var plus := UIKit.label("+", 96, Color(1, 0.86, 0.5, 0.55), true)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(plus)
	else:
		var ic := TextureRect.new()
		ic.texture = UIKit.tex(g["icon"])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.custom_minimum_size = Vector2(0, 150)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)

	var nm := UIKit.label(g["name"], 34, UIKit.GOLD, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(nm)

	if str(g["tag"]) != "":
		var tg := UIKit.label(g["tag"], 19, Color(0.86, 0.80, 0.66))
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tg)

	if bool(g.get("slot", false)):
		var dash := Panel.new()
		dash.add_theme_stylebox_override("panel", _dashed_style())
		dash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dash.offset_left = 6
		dash.offset_right = -6
		dash.offset_top = 6
		dash.offset_bottom = -6
		dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(dash)
		card.move_child(dash, 0)
	elif not g["ready"]:
		var soon := UIKit.label("قريبًا", 22, Color(1, 0.86, 0.55))
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(soon)
		card.modulate = Color(0.82, 0.82, 0.86, 0.92)

	_cards.append({"card": card, "game": g})
	return card


func _dashed_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.85, 0.70, 0.36, 0.55)
	sb.set_corner_radius_all(18)
	return sb


func _on_card(g: Dictionary) -> void:
	print("CARD_TAP ", g.get("id", "?"), " cards=", _cards.size())
	if bool(g.get("slot", false)):
		_open_modal("لعبة جديدة", "المكان ده محجوز للعبة الجديدة — قول لي اسمها وفكرتها وأنا أضيفها.")
		return
	if not g["ready"]:
		_open_modal(g["name"], "«%s» لسه بتتبني — دلوقتي «%s» جاهزة والعبها." % [g["name"], GAMES[0]["name"]])
		return
	_open_players(g)


func _open_players(g: Dictionary) -> void:
	var counts: Array = g.get("counts", [2, 4])
	var btns: Array = []
	for c in counts:
		var n := int(c)
		btns.append({"text": "%d لاعبين" % n, "cb": func():
			_close_modal()
			start_game.emit(g["id"], {"players": n, "pieces": 4, "mode": "local"})})
	_dialog("كام لاعب؟", "اختار عدد اللاعبين على نفس الجهاز", btns)


func _open_modal(title: String, msg: String) -> void:
	_dialog(title, msg, [])


func _dialog(title: String, msg: String, buttons: Array) -> void:
	_close_modal()
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(780, 390)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.07, 0.17, 0.99)
	sb.set_corner_radius_all(26)
	sb.set_border_width_all(3)
	sb.border_color = UIKit.GOLD
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(panel)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 34
	vb.offset_right = -34
	vb.offset_top = 26
	vb.offset_bottom = -26
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	var t := UIKit.label(title, 48, UIKit.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	var m := UIKit.label(msg, 30, Color(0.95, 0.90, 0.80))
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(m)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 18)
	brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if buttons.is_empty():
		buttons = [{"text": "تمام", "cb": _close_modal}]
	for bd in buttons:
		var b := _gold_btn(str(bd["text"]))
		var cb: Callable = bd["cb"]
		b.pressed.connect(cb)
		brow.add_child(b)
	vb.add_child(brow)
	_modal_close = brow.get_child(0) as Button
	_modal_close.custom_minimum_size = Vector2(320, 88)
	_modal_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(layer)
	_modal = layer


func _gold_btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(210, 88)
	b.add_theme_font_size_override("font_size", 32)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIKit.GOLD
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(0.95, 0.78, 0.42)
	b.add_theme_stylebox_override("hover", sb2)
	b.add_theme_stylebox_override("pressed", sb2)
	b.add_theme_color_override("font_color", Color(0.09, 0.07, 0.16))
	b.add_theme_color_override("font_hover_color", Color(0.09, 0.07, 0.16))
	b.add_theme_color_override("font_pressed_color", Color(0.09, 0.07, 0.16))
	return b


func _close_modal() -> void:
	if _modal != null and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null


func debug_card_point(idx: int = 0) -> Vector2:
	if idx < _cards.size():
		var card: Control = _cards[idx]["card"]
		if is_instance_valid(card):
			return card.get_global_transform_with_canvas() * (card.size * 0.5)
	return Vector2(800, 400)


func toast(msg: String) -> void:
	if toast_label == null:
		return
	toast_label.text = msg
	var t := toast_label.create_tween()
	t.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	t.tween_interval(2.2)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func open_setup_for(_id: String) -> void:
	pass
