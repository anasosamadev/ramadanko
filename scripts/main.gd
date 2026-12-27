extends Control
## Ramadanko app shell: table background, screen switching, shared decor.

const MenuScreen := preload("res://scripts/ui/menu.gd")
const SnakesGame := preload("res://scripts/games/snakes/snakes_game.gd")
const LudoGame := preload("res://scripts/games/ludo/ludo_game.gd")
const Ludo3D := preload("res://scripts/games/ludo/ludo3d.gd")
const Chess3D := preload("res://scripts/games/chess/chess3d.gd")
const Menu3D := preload("res://scripts/ui/menu3d.gd")

var screen_holder: Control
var current_screen: Control
var _fade: ColorRect
const USE_3D_MENU := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.texture = UIKit.tex("bg_table.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	screen_holder = Control.new()
	screen_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_holder)

	var vig := TextureRect.new()
	vig.texture = UIKit.tex("vignette.png")
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.01, 0.04, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	if OS.get_cmdline_user_args().is_empty():
		_show_splash()
	open_menu()
	var t := _fade.create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.5)
	_handle_test_args()


func _show_splash() -> void:
	var sp := Control.new()
	sp.set_anchors_preset(Control.PRESET_FULL_RECT)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sp)
	var bg := ColorRect.new()
	bg.color = Color(0.051, 0.227, 0.388)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sp.add_child(bg)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	sp.add_child(holder)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/logo_full.png")
	logo.custom_minimum_size = Vector2(620, 620)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.add_child(logo)
	var tw := sp.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(sp, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): sp.queue_free())


func _set_screen(node: Control) -> void:
	if current_screen:
		current_screen.queue_free()
	current_screen = node
	screen_holder.add_child(node)


func open_menu() -> void:
	var m = Menu3D.new() if USE_3D_MENU else MenuScreen.new()
	m.start_game.connect(_on_start_game)
	_set_screen(m)


func _on_start_game(game_id: String, options: Dictionary) -> void:
	if game_id == "snakes":
		var g := SnakesGame.new()
		g.options = options
		g.request_menu.connect(open_menu)
		g.restart_requested.connect(func(o: Dictionary): _on_start_game("snakes", o))
		_set_screen(g)
	elif game_id == "chess":
		var c := Chess3D.new()
		c.options = options
		c.request_menu.connect(open_menu)
		_set_screen(c)
	elif game_id == "ludo":
		var l := Ludo3D.new()
		l.options = options
		l.request_menu.connect(open_menu)
		l.restart_requested.connect(func(o: Dictionary): _on_start_game("ludo", o))
		_set_screen(l)


func _tap_logical(pt: Vector2) -> void:
	var win := get_window().size
	var sc: float = min(win.x / 1600.0, win.y / 748.0)
	var wp: Vector2 = pt * sc
	print("TAP ", pt, " -> window ", wp, " (win ", win, " scale ", sc, ")")
	var down := InputEventScreenTouch.new()
	down.position = wp
	down.pressed = true
	down.index = 0
	Input.parse_input_event(down)
	await get_tree().create_timer(0.08).timeout
	var up := InputEventScreenTouch.new()
	up.position = wp
	up.pressed = false
	up.index = 0
	Input.parse_input_event(up)
	await get_tree().create_timer(0.1).timeout


func _handle_test_args() -> void:
	var args := OS.get_cmdline_args()
	for a in args:
		if a.begins_with("--play-ludo="):
			var lsecs := float(a.split("=")[1])
			var lg2 := LudoGame.new()
			lg2.options = {"players": 4, "mode": "ai", "all_ai": true, "verbose": true}
			lg2.request_menu.connect(open_menu)
			_set_screen(lg2)
			await get_tree().create_timer(lsecs).timeout
			print("LUDO final=", lg2.positions, " done=", lg2.finished_count, " finished=", lg2.finished)
			get_tree().quit()
			return
		if a.begins_with("--play="):
			var secs := float(a.split("=")[1])
			var g := SnakesGame.new()
			g.options = {"players": 2, "mode": "ai", "all_ai": true, "verbose": true}
			g.request_menu.connect(open_menu)
			_set_screen(g)
			await get_tree().create_timer(secs).timeout
			print("PLAYTEST final positions=", g.positions, " finished=", g.finished)
			get_tree().quit()
			return
		if a.begins_with("--open="):
			var gid := a.split("=")[1]
			_on_start_game(gid, {"mode": "local", "players": 2, "pieces": 4})
			return
		if a.begins_with("--shot="):
			var what := a.split("=")[1]
			await get_tree().create_timer(0.8).timeout
			if what == "setup":
				if current_screen and current_screen.has_method("open_setup_for"):
					current_screen.open_setup_for("ludo")
			elif what == "tapdbg":
				await get_tree().create_timer(0.5).timeout
				print("CARDS ready, screen=", current_screen.name)
				await _tap_logical(current_screen.debug_card_point(1))
				await get_tree().create_timer(0.4).timeout
				print("MODAL open=", current_screen._modal != null)
				await _tap_logical(current_screen.debug_card_point(1))
				await get_tree().create_timer(0.3).timeout
				print("MODAL after close=", current_screen._modal != null)
				await _tap_logical(current_screen.debug_card_point(0))
				await get_tree().create_timer(1.0).timeout
				print("SCREEN now=", current_screen.name)
				get_tree().quit()
				return
			elif what == "menu3d":
				await get_tree().create_timer(1.6).timeout
				get_viewport().get_texture().get_image().save_png("/tmp/menu3d.png")
				print("MENU3D shot ok")
				get_tree().quit()
				return
			elif what == "chess3d":
				var c3 := Chess3D.new()
				c3.options = {"mode": "local", "ai_level": 1}
				c3.request_menu.connect(open_menu)
				_set_screen(c3)
				await get_tree().create_timer(1.4).timeout
				get_viewport().get_texture().get_image().save_png("/tmp/chess.png")
				print("CHESS shot ok")
				get_tree().quit()
				return
			elif what == "dice":
				var ld := Ludo3D.new()
				ld.options = {"players": 4, "mode": "local", "pieces": 4}
				ld.request_menu.connect(open_menu)
				_set_screen(ld)
				await get_tree().create_timer(1.0).timeout
				ld.dice.scale = Vector3(2.6, 2.6, 2.6)
				ld.dice.rotation = Vector3(0.30, 0.65, 0.0)
				ld.dice.position = ld.dice_home + Vector3(-0.6, 0.55, -0.4)
				await get_tree().create_timer(0.5).timeout
				get_viewport().get_texture().get_image().save_png("/tmp/dice.png")
				print("DICE shot ok")
				get_tree().quit()
				return
			elif what == "players":
				await get_tree().create_timer(0.6).timeout
				await _tap_logical(current_screen.debug_card_point(0))
				await get_tree().create_timer(0.8).timeout
				var m = current_screen._modal
				print("PLAYERS modal=", m != null)
				if m != null:
					for c in m.get_children():
						if c is CenterContainer:
							for p2 in c.get_children():
								for k in p2.get_children():
									for z in k.get_children():
										if z is HBoxContainer:
											print("BUTTONS=", z.get_child_count())
				get_viewport().get_texture().get_image().save_png("/tmp/players.png")
				get_tree().quit()
				return
			elif what == "ludo6":
				var l6 := Ludo3D.new()
				l6.options = {"players": 4, "mode": "local", "pieces": 4}
				l6.request_menu.connect(open_menu)
				_set_screen(l6)
				await get_tree().create_timer(1.2).timeout
				print("BEFORE pos0=", l6.positions[0])
				l6.forced_roll = 6
				l6._on_roll_pressed()
				await get_tree().create_timer(2.4).timeout
				print("AFTER6 pos0=", l6.positions[0], " busy=", l6.busy, " awaiting=", l6.awaiting_pick)
				get_viewport().get_texture().get_image().save_png("/tmp/l6_out.png")
				l6.forced_roll = 4
				l6._on_roll_pressed()
				await get_tree().create_timer(2.6).timeout
				print("AFTER4 pos0=", l6.positions[0], " busy=", l6.busy)
				get_viewport().get_texture().get_image().save_png("/tmp/l6_move.png")
				get_tree().quit()
				return
			elif what == "tapall":
				await get_tree().create_timer(0.6).timeout
				# دوسة على كارت «شطرنج» (مش جاهز) -> لازم يظهر مودال واضح
				await _tap_logical(current_screen.debug_card_point(1))
				await get_tree().create_timer(1.0).timeout
				get_viewport().get_texture().get_image().save_png("/tmp/tap_chess.png")
				await _tap_logical(current_screen.debug_card_point(1))
				await get_tree().create_timer(0.5).timeout
				# دوسة على كارت «لودو» -> لازم تفتح اللعبة
				await _tap_logical(current_screen.debug_card_point(0))
				await get_tree().create_timer(2.2).timeout
				get_viewport().get_texture().get_image().save_png("/tmp/tap_ludo.png")
				print("TAPALL done screen=", current_screen.name if current_screen else "none")
				get_tree().quit()
				return
			elif what == "tapflow":
				await get_tree().create_timer(0.6).timeout
				var win: Vector2 = get_window().size
				var logical := Vector2(1920, 1080)
				var sc: float = min(win.x / logical.x, win.y / logical.y)
				var off := Vector2((win.x - logical.x * sc) * 0.5, (win.y - logical.y * sc) * 0.5)
				var pt: Vector2 = current_screen.debug_card_point() if current_screen and current_screen.has_method("debug_card_point") else Vector2(960, 540)
				var wp := off + pt * sc
				print("TAP at window ", wp, " (card ", pt, ")")
				var down := InputEventScreenTouch.new()
				down.position = wp
				down.pressed = true
				Input.parse_input_event(down)
				await get_tree().create_timer(0.08).timeout
				var up := InputEventScreenTouch.new()
				up.position = wp
				up.pressed = false
				Input.parse_input_event(up)
				await get_tree().create_timer(1.6).timeout
				print("AFTER TAP screen=", current_screen.name if current_screen else "none")
			elif what == "ludo3d_start":
				var l3s := Ludo3D.new()
				l3s.options = {"players": 4, "mode": "ai"}
				l3s.request_menu.connect(open_menu)
				_set_screen(l3s)
				await get_tree().create_timer(1.2).timeout
			elif what == "ludo3d":
				var l3 := Ludo3D.new()
				l3.options = {"players": 4, "mode": "ai"}
				l3.request_menu.connect(open_menu)
				_set_screen(l3)
				await get_tree().create_timer(1.0).timeout
				l3.demo_pose()
				await get_tree().create_timer(1.2).timeout
			elif what == "ludo":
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
			elif what == "snakes":
				var g := SnakesGame.new()
				g.options = {"players": 4, "mode": "ai"}
				g.request_menu.connect(open_menu)
				_set_screen(g)
				await get_tree().create_timer(0.6).timeout
				g.demo_pose()
			elif what == "snakes_win":
				var g2 := SnakesGame.new()
				g2.options = {"players": 3, "mode": "local"}
				g2.request_menu.connect(open_menu)
				_set_screen(g2)
				await get_tree().create_timer(0.6).timeout
				g2.demo_win()
			await get_tree().create_timer(1.2).timeout
			var img := get_viewport().get_texture().get_image()
			img.save_png("/tmp/shot.png")
			print("SHOT saved ", img.get_size())
			get_tree().quit()
