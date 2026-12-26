extends Control
## Main menu — Ramadan night table with lanterns and the five game cards.

signal start_game(game_id: String, options: Dictionary)

const GAMES := [
	{"id": "snakes", "name": "السلم والتعبان", "icon": "icon_snakes.png", "ready": true,
		"tag": "100 خانة • سلالم وتعبان"},
	{"id": "ludo", "name": "لودو", "icon": "icon_ludo.png", "ready": false, "tag": "٤ لاعبين"},
	{"id": "domino", "name": "دومينو", "icon": "icon_domino.png", "ready": false, "tag": "٢٨ حجر"},
	{"id": "backgammon", "name": "طاولة", "icon": "icon_backgammon.png", "ready": false, "tag": "باكجامون"},
	{"id": "chess", "name": "شطرنج", "icon": "icon_chess.png", "ready": false, "tag": "قواعد كاملة"},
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
	for x in [170.0, 450.0, 1470.0, 1755.0]:
		var g := UIKit.glow(620.0, Color(1.0, 0.66, 0.30, 0.20))
		g.position = Vector2(x - 310, -230)
		add_child(g)

	var xs := [170.0, 450.0, 1470.0, 1755.0]
	var lens := [120.0, 210.0, 90.0, 180.0]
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
		lantern.position = Vector2(0, lens[i] + 105)
		lantern.scale = Vector2(0.62, 0.62)
		pivot.add_child(lantern)
		var halo := Sprite2D.new()
		halo.texture = UIKit.tex("glow.png")
		halo.centered = true
		halo.position = lantern.position
		halo.scale = Vector2(2.2, 2.2)
		halo.modulate = Color(1, 0.68, 0.28, 0.28)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo.material = mat
		pivot.add_child(halo)
		_lanterns.append(pivot)

	# crescent + stars
	var moon := Sprite2D.new()
	moon.texture = UIKit.tex("moon.png")
	moon.position = Vector2(1810, 150)
	moon.scale = Vector2(0.62, 0.62)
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
	glow.position = Vector2(410, 20)
	holder.add_child(glow)

	var t := UIKit.title("رمضانكو", 150)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, 66)
	t.size = Vector2(1920, 180)
	holder.add_child(t)

	var sub := UIKit.label("ألعاب رمضان أونلاين مع صحابك", 42, Color(0.92, 0.86, 0.72))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 232)
	sub.size = Vector2(1920, 60)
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

	var ic := UIKit.icon(g["icon"], 176)
	box.add_child(ic)

	var nm := UIKit.label(g["name"], 46, UIKit.GOLD, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nm)

	var tg := UIKit.label(g["tag"], 26, Color(0.86, 0.80, 0.66))
	tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tg)

	if not g["ready"]:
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
	var f := UIKit.label("اختار لعبة وابدأ — تقدر تلعب مع صحابك على نفس الجهاز أو ضد الكمبيوتر", 30,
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


func _on_card(g: Dictionary) -> void:
	if not g["ready"]:
		toast("«%s» جاية قريب — خلّصنا «%s» الأول" % [g["name"], GAMES[0]["name"]])
		return
	_open_setup(g)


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
	panel.position = Vector2(560, 250)
	panel.size = Vector2(800, 600)
	panel.pivot_offset = Vector2(400, 300)
	panel.scale = Vector2(0.9, 0.9)
	layer.add_child(panel)
	var t := panel.create_tween()
	t.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 60
	box.offset_right = -60
	box.offset_top = 40
	box.offset_bottom = -40
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var h := UIKit.label(g["name"], 64, UIKit.GOLD, true)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(h)

	var players := {"n": 2}
	var mode := {"m": "ai"}

	var plabel := UIKit.label("عدد اللاعبين", 32, Color(0.9, 0.85, 0.72))
	plabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(plabel)

	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override("separation", 16)
	box.add_child(prow)
	var pbtns: Array[Button] = []
	for n in [2, 3, 4]:
		var b := UIKit.button(_arabic_num(n), 40, Vector2(120, 90))
		b.pressed.connect(func():
			players["n"] = n
			for i in pbtns.size():
				pbtns[i].modulate = Color(1, 1, 1) if [2, 3, 4][i] == n else Color(0.6, 0.6, 0.65)
		)
		prow.add_child(b)
		pbtns.append(b)
	pbtns[0].modulate = Color(1, 1, 1)
	pbtns[1].modulate = Color(0.6, 0.6, 0.65)
	pbtns[2].modulate = Color(0.6, 0.6, 0.65)

	var mlab := UIKit.label("طريقة اللعب", 32, Color(0.9, 0.85, 0.72))
	mlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(mlab)

	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 16)
	box.add_child(mrow)
	var mbtns: Array[Button] = []
	var modes := [["ai", "ضد الكمبيوتر"], ["local", "اتنين على نفس الجهاز"], ["online", "أونلاين"]]
	for pair in modes:
		var b := UIKit.button(pair[1], 30, Vector2(280, 90))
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

	box.add_child(UIKit.vspace(10))
	var start := UIKit.button("ابدأ", 48, Vector2(420, 120))
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func():
		layer.queue_free()
		_setup_layer = null
		start_game.emit(g["id"], {"players": players["n"], "mode": mode["m"]})
	)
	box.add_child(start)

	var close := UIKit.button("رجوع", 30, Vector2(200, 76))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		layer.queue_free()
		_setup_layer = null
	)
	box.add_child(close)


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
