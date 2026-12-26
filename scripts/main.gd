extends Control
## Ramadanko app shell: table background, screen switching, shared decor.

const MenuScreen := preload("res://scripts/ui/menu.gd")
const SnakesGame := preload("res://scripts/games/snakes/snakes_game.gd")

var screen_holder: Control
var current_screen: Control
var _fade: ColorRect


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

	open_menu()
	var t := _fade.create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.5)
	_handle_test_args()


func _set_screen(node: Control) -> void:
	if current_screen:
		current_screen.queue_free()
	current_screen = node
	screen_holder.add_child(node)


func open_menu() -> void:
	var m := MenuScreen.new()
	m.start_game.connect(_on_start_game)
	_set_screen(m)


func _on_start_game(game_id: String, options: Dictionary) -> void:
	if game_id == "snakes":
		var g := SnakesGame.new()
		g.options = options
		g.request_menu.connect(open_menu)
		g.restart_requested.connect(func(o: Dictionary): _on_start_game("snakes", o))
		_set_screen(g)


func _handle_test_args() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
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
		if a.begins_with("--shot="):
			var what := a.split("=")[1]
			await get_tree().create_timer(0.8).timeout
			if what == "snakes":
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
