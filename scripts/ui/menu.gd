extends Control
## Main menu — Ramadan night table with lanterns and the five game cards.

signal start_game(game_id: String, options: Dictionary)

const GAMES := [
	{"id": "ludo", "name": "لودو", "icon": "icon_ludo.png", "ready": true, "counts": [2, 4],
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
var _time := 0.0
var _setup_layer: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_decor()
	_build_title()
	_build_cards()
	_build_footer()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	for i in _lanterns.size():
		var l: Node2D = _lanterns[i]
		l.rotation = sin(_time * (0.55 + i * 0.09) + i * 1.7) * 0.045


func _build_decor() -> void:
	# warm light pools from the lanterns
	for x in [150.0, 420.0, 1510.0, 1790.0]:
		var g := UIKit.glow(620.0, Color(1.0, 0.66, 0.30, 0.20))
		g.position = Vector2(x - 310, -230)
		add_child(g)

	var xs := [150.0, 420.0, 1510.0, 1790.0]
	var lens := [70.0, 150.0, 60.0, 120.0]
	for i in xs.size():
		var pivot := Node2D.new()
		pivot.position = Vector2(xs[i], 0)
		add_child(pivot)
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

	# crescent + stars
	var moon := Sprite2D.new()
	moon.texture = UIKit.tex("moon.png")
	moon.position = Vector2(1860, 70)
	moon.scale = Vector2(0.42, 0.42)
	add_child(moon)
	for i in 9:
		var s := Sprite2D.new()
		s.texture = UIKit.tex("star4.png")
		s.position = Vector2(120 + (i * 197) % 1700, 90 + (i * 131) % 420)
		s.scale = Vector2.ONE * (0.35 + 0.18 * (i % 3))
		s.modulate = Color(1, 0.9, 0.6, 0.55 + 0.1 * (i % 4))
		add_child(s)
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", 0.25, 1.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.85, 1.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)


func _build_title() -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)

	var glow := UIKit.glow(1100, Color(1.0, 0.7, 0.3, 0.30))
	glow.position = Vector2(420, -40)
	holder.add_child(glow)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/logo_transparent.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(806, -6)
	logo.size = Vector2(308, 210)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(logo)

	var sub := UIKit.label("ألعاب رمضان أونلاين مع صحابك", 40, Color(0.94, 0.88, 0.74))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 206)
	sub.size = Vector2(1920, 56)
	holder.add_child(sub)


func _build_cards() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 380)
	row.size = Vector2(1920, 460)
	add_child(row)
	for g in GAMES:
		row.add_child(_make_card(g))


func _make_card(g: Dictionary) -> Control:
	var card := UIKit.make_panel(UIKit.card_style())
	card.custom_minimum_size = Vector2(316, 440)
	card.size = Vector2(316, 440)
	card.pivot_offset = Vector2(158, 220)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 18
	box.offset_right = -18
	box.offset_top = 26
	box.offset_bottom = -22
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(box)

	if bool(g.get("slot", false)):
		var plus := UIKit.label("+", 120, Color(1, 0.86, 0.5, 0.55), true)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(plus)
	else:
		var ic := UIKit.icon(g["icon"], 176)
		box.add_child(ic)

	var nm := UIKit.label(g["name"], 46, UIKit.GOLD, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nm)

	var tg := UIKit.label(g["tag"], 26, Color(0.86, 0.80, 0.66))
	tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tg)

	if bool(g.get("slot", false)):
		var hint := UIKit.label("فاضي", 30, Color(0.88, 0.82, 0.68))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var dash := Panel.new()
		dash.add_theme_stylebox_override("panel", _dashed_style())
		dash.set_anchors_preset(Control.PRESET_FULL_RECT)
		dash.offset_left = 6
		dash.offset_right = -6
		dash.offset_top = 6
		dash.offset_bottom = -6
		dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(dash)
		card.move_child(dash, 0)
	elif not g["ready"]:
		var soon := UIKit.label("قريبًا", 30, Color(1, 0.86, 0.55))
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(soon)
		card.modulate = Color(0.82, 0.82, 0.86, 0.92)

	card.mouse_entered.connect(func():
		var t := card.create_tween()
		t.tween_property(card, "scale", Vector2(1.045, 1.045), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func():
		var t := card.create_tween()
		t.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
	)
	card.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_on_card(g)
	)
	return card


func _build_footer() -> void:
	var f := UIKit.label("اختار لعبة وابدأ — على نفس الجهاز أو ضد الكمبيوتر", 30,
		Color(0.82, 0.76, 0.63))
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.position = Vector2(0, 892)
	f.size = Vector2(1920, 50)
	add_child(f)

	toast_label = UIKit.label("", 34, Color(1, 0.9, 0.6), true)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.position = Vector2(0, 962)
	toast_label.size = Vector2(1920, 60)
	toast_label.modulate.a = 0.0
	add_child(toast_label)


func toast(text: String) -> void:
	toast_label.text = text
	var t := toast_label.create_tween()
	t.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.4)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func _dashed_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(20)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.95, 0.78, 0.42, 0.55)
	return sb


func _on_card(g: Dictionary) -> void:
	if bool(g.get("slot", false)):
		toast("المكان ده محجوز للعبة الجديدة — قول لي اسمها وفكرتها وأنا أضيفها")
		return
	if not g["ready"]:
		toast("«%s» جاية قريب — خلّصنا «%s» الأول" % [g["name"], GAMES[0]["name"]])
		return
	_open_setup(g)


func open_setup_for(id: String) -> void:
	for g in GAMES:
		if g["id"] == id:
			_open_setup(g)
			return


func _open_setup(g: Dictionary) -> void:
	if _setup_layer:
		_setup_layer.queue_free()
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	_setup_layer = layer

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.05, 0.72)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scrim)

	var panel := UIKit.make_panel()
	var vp := get_viewport_rect().size
	var dlg := Vector2(820, min(640.0, vp.y - 40.0))
	panel.size = dlg
	panel.position = ((vp - dlg) * 0.5).floor()
	panel.pivot_offset = dlg * 0.5
	panel.scale = Vector2(0.9, 0.9)
	layer.add_child(panel)
	var t := panel.create_tween()
	t.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 50
	box.offset_right = -50
	box.offset_top = 26
	box.offset_bottom = -26
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var h := UIKit.label(g["name"], 54, UIKit.GOLD, true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(h)

	var players := {"n": int(g.get("counts", [2])[0])}
	var mode := {"m": "ai"}

	var plabel := UIKit.label("عدد اللاعبين", 28, Color(0.9, 0.85, 0.72))
	plabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(plabel)

	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override("separation", 16)
	box.add_child(prow)
	var pbtns: Array[Button] = []
	var counts: Array = g.get("counts", [2])
	for n in counts:
		var b := UIKit.button(_arabic_num(n), 34, Vector2(110, 76))
		b.pressed.connect(func():
			players["n"] = n
			for i in pbtns.size():
				pbtns[i].modulate = Color(1, 1, 1) if counts[i] == n else Color(0.6, 0.6, 0.65)
		)
		prow.add_child(b)
		pbtns.append(b)
	for i in pbtns.size():
		pbtns[i].modulate = Color(1, 1, 1) if counts[i] == counts[0] else Color(0.6, 0.6, 0.65)
	players["n"] = counts[0]

	var mlab := UIKit.label("طريقة اللعب", 28, Color(0.9, 0.85, 0.72))
	mlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(mlab)

	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 16)
	box.add_child(mrow)
	var mbtns: Array[Button] = []
	var modes := [["ai", "ضد الكمبيوتر"], ["local", "اتنين على نفس الجهاز"], ["online", "أونلاين"]]
	for pair in modes:
		var b := UIKit.button(pair[1], 25, Vector2(222, 70))
		b.pressed.connect(func():
			if pair[0] == "online":
				toast("الأونلاين جاي في المرحلة الأخيرة — هيبقى على نفس سيرفر رويال")
				return
			mode["m"] = pair[0]
			for i in mbtns.size():
				mbtns[i].modulate = Color(1, 1, 1) if modes[i][0] == pair[0] else Color(0.6, 0.6, 0.65)
		)
		mrow.add_child(b)
		mbtns.append(b)
	mbtns[0].modulate = Color(1, 1, 1)
	mbtns[1].modulate = Color(0.6, 0.6, 0.65)
	mbtns[2].modulate = Color(0.6, 0.6, 0.65)

	box.add_child(UIKit.vspace(2))
	var start := UIKit.button("ابدأ", 38, Vector2(340, 88))
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func():
		layer.queue_free()
		_setup_layer = null
		start_game.emit(g["id"], {"players": players["n"], "mode": mode["m"]})
	)
	box.add_child(start)

	var close := UIKit.button("رجوع", 22, Vector2(120, 50))
	close.position = Vector2(14, 12)
	close.size = Vector2(120, 50)
	close.pressed.connect(func():
		layer.queue_free()
		_setup_layer = null
	)
	panel.add_child(close)


func _arabic_num(n: int) -> String:
	var digits := ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
	var s := ""
	var v := n
	if v == 0:
		return "٠"
	while v > 0:
		s = digits[v % 10] + s
		v /= 10
	return s
