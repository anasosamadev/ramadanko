import re

p = '/workspace/ramadanko/scripts/ui/menu.gd'
s = open(p).read()

old_games = s[s.index('const GAMES := ['):s.index(']\n\nvar toast_label') + 1]
new_games = '''const GAMES := [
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
]'''
s = s.replace(old_games, new_games)

s = s.replace('''	var ic := UIKit.icon(g["icon"], 176)
	box.add_child(ic)

	var nm := UIKit.label(g["name"], 46, UIKit.GOLD, true)''', '''	if bool(g.get("slot", false)):
		var plus := UIKit.label("+", 150, Color(1, 0.86, 0.5, 0.55), true)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(plus)
	else:
		var ic := UIKit.icon(g["icon"], 176)
		box.add_child(ic)

	var nm := UIKit.label(g["name"], 46, UIKit.GOLD, true)''')

s = s.replace('''	if not g["ready"]:
		var soon := UIKit.label("قريبًا", 30, Color(1, 0.86, 0.55))
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(soon)
		card.modulate = Color(0.82, 0.82, 0.86, 0.92)''', '''	if bool(g.get("slot", false)):
		var hint := UIKit.label("مكان فاضي\\nلأي لعبة جديدة", 28, Color(0.88, 0.82, 0.68))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hint)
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
		card.modulate = Color(0.82, 0.82, 0.86, 0.92)''')

s = s.replace('''func _on_card(g: Dictionary) -> void:
	if not g["ready"]:''', '''func _dashed_style() -> StyleBoxFlat:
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
	if not g["ready"]:''')

s = s.replace('''	for n in [2, 3, 4]:
		var b := UIKit.button(_arabic_num(n), 40, Vector2(120, 90))''', '''	var counts: Array = g.get("counts", [2])
	for n in counts:
		var b := UIKit.button(_arabic_num(n), 40, Vector2(120, 90))''')

s = s.replace('''			for i in pbtns.size():
				pbtns[i].modulate = Color(1, 1, 1) if [2, 3, 4][i] == n else Color(0.6, 0.6, 0.65)''', '''			for i in pbtns.size():
				pbtns[i].modulate = Color(1, 1, 1) if counts[i] == n else Color(0.6, 0.6, 0.65)''')

s = s.replace('''	pbtns[0].modulate = Color(1, 1, 1)
	pbtns[1].modulate = Color(0.6, 0.6, 0.65)
	pbtns[2].modulate = Color(0.6, 0.6, 0.65)''', '''	for i in pbtns.size():
		pbtns[i].modulate = Color(1, 1, 1) if counts[i] == counts[0] else Color(0.6, 0.6, 0.65)
	players["n"] = counts[0]''')

s = s.replace('''	var players := {"n": 2}''', '''	var players := {"n": int(g.get("counts", [2])[0])}''')

s = s.replace('اختار لعبة وابدأ — تقدر تلعب مع صحابك على نفس الجهاز أو ضد الكمبيوتر',
              'اختار لعبة وابدأ — على نفس الجهاز أو ضد الكمبيوتر')
open(p, 'w').write(s)
print('menu patched')

p2 = '/workspace/ramadanko/scripts/main.gd'
s = open(p2).read()
s = s.replace('const SnakesGame := preload("res://scripts/games/snakes/snakes_game.gd")',
              'const SnakesGame := preload("res://scripts/games/snakes/snakes_game.gd")\nconst LudoGame := preload("res://scripts/games/ludo/ludo_game.gd")')
s = s.replace('''		g.restart_requested.connect(func(o: Dictionary): _on_start_game("snakes", o))
		_set_screen(g)''', '''		g.restart_requested.connect(func(o: Dictionary): _on_start_game("snakes", o))
		_set_screen(g)
	elif game_id == "ludo":
		var l := LudoGame.new()
		l.options = options
		l.request_menu.connect(open_menu)
		l.restart_requested.connect(func(o: Dictionary): _on_start_game("ludo", o))
		_set_screen(l)''')
s = s.replace('''			if what == "snakes":''', '''			if what == "ludo":
				var lg := LudoGame.new()
				lg.options = {"players": 4, "mode": "ai"}
				lg.request_menu.connect(open_menu)
				_set_screen(lg)
				await get_tree().create_timer(0.6).timeout
				lg.demo_pose()
			elif what == "ludo_win":
				var lw := LudoGame.new()
				lw.options = {"players": 4, "mode": "local"}
				lw.request_menu.connect(open_menu)
				_set_screen(lw)
				await get_tree().create_timer(0.6).timeout
				lw.demo_win()
			elif what == "snakes":''')
open(p2, 'w').write(s)
print('main patched')
