extends Control
## السلم والتعبان — 100 خانة، سلالم وتعبان، لعب محلي أو ضد الكمبيوتر.

signal request_menu
signal restart_requested(opts: Dictionary)

const CELL := 90.0
const BOARD := 900.0
const TOKEN_SCALE := 0.30

const LADDERS := {1: 38, 4: 14, 9: 31, 21: 42, 28: 84, 36: 44, 51: 67, 71: 91, 80: 100}
const SNAKES := {16: 6, 33: 7, 47: 26, 49: 11, 62: 19, 87: 24, 93: 73, 95: 75, 98: 78}

const PCOLORS := [Color(0.86, 0.26, 0.26), Color(0.22, 0.62, 0.40), Color(0.24, 0.44, 0.82), Color(0.92, 0.70, 0.20)]
const PTOKENS := ["token_red.png", "token_green.png", "token_blue.png", "token_yellow.png"]

var options := {"players": 2, "mode": "ai"}

var n_players := 2
var mode := "ai"
var positions: Array[int] = []
var tokens: Array[Sprite2D] = []
var pnames: Array[String] = []
var ai_flags: Array[bool] = []
var current := 0
var busy := false
var finished := false
var sixes := 0

var board_root: Node2D
var dice_sprite: Sprite2D
var roll_button: Button
var turn_label: Label
var status_label: Label
var row_labels: Array[Dictionary] = []
var win_layer: Control
var sfx: AudioStreamPlayer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	n_players = int(options.get("players", 2))
	mode = String(options.get("mode", "ai"))
	_build_players()
	_build_topbar()
	_build_board()
	_build_side_panel()
	_build_audio()
	_refresh_tokens(true)
	_update_turn_ui()
	_next_turn_start()


func _build_players() -> void:
	positions.clear()
	ai_flags.clear()
	pnames.clear()
	for i in n_players:
		positions.append(0)
		var ai: bool = (mode == "ai" and (i > 0 or bool(options.get("all_ai", false))))
		ai_flags.append(ai)
		if i == 0:
			pnames.append("أنت" if mode == "ai" else "لاعب ١")
		elif mode == "ai":
			pnames.append("الكمبيوتر" if n_players == 2 else "كمبيوتر %s" % _ar(i))
		else:
			pnames.append("لاعب %s" % _ar(i + 1))


func _build_topbar() -> void:
	var back := UIKit.button("القائمة", 28, Vector2(190, 74))
	back.position = Vector2(1650, 34)
	back.pressed.connect(func(): request_menu.emit())
	add_child(back)

	var t := UIKit.label("السلم والتعبان", 62, Color(1.0, 0.91, 0.66), true)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.add_theme_constant_override("shadow_outline_size", 3)
	t.position = Vector2(80, 6)
	t.size = Vector2(900, 70)
	add_child(t)

	status_label = UIKit.label("", 30, Color(0.9, 0.84, 0.7))
	status_label.position = Vector2(80, 92)
	status_label.size = Vector2(900, 46)
	add_child(status_label)


func _build_board() -> void:
	var shadow := ColorRect.new()
	shadow.color = Color(0, 0, 0, 0.45)
	shadow.position = Vector2(62, 158)
	shadow.size = Vector2(920, 920)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)

	var frame := UIKit.make_panel()
	frame.position = Vector2(50, 140)
	frame.size = Vector2(920, 920)
	add_child(frame)

	var clip := Control.new()
	clip.position = Vector2(60, 150)
	clip.size = Vector2(BOARD, BOARD)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)

	board_root = Node2D.new()
	board_root.position = Vector2.ZERO
	clip.add_child(board_root)

	# tiles
	for n in range(1, 101):
		var c := _cell_center(n)
		var tshadow := ColorRect.new()
		tshadow.color = Color(0, 0, 0, 0.30)
		tshadow.position = c - Vector2(CELL / 2.0 - 3, CELL / 2.0 - 5)
		tshadow.size = Vector2(CELL - 6, CELL - 6)
		tshadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_root.add_child(tshadow)

		var tile := TextureRect.new()
		tile.texture = UIKit.tex("tile.png")
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_SCALE
		tile.position = c - Vector2(CELL / 2.0 - 3, CELL / 2.0 - 3)
		tile.size = Vector2(CELL - 6, CELL - 6)
		var shade: float = 1.0 if ((n / 10) + n) % 2 == 0 else 0.93
		var col := Color(shade, shade * 0.995, shade * 0.96)
		if LADDERS.has(n):
			col = Color(0.80, 0.96, 0.80)
		if SNAKES.has(n):
			col = Color(0.98, 0.82, 0.80)
		tile.modulate = col
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_root.add_child(tile)

		var num := UIKit.label(str(n), 26, Color(0.34, 0.21, 0.11), true)
		num.position = c + Vector2(-CELL / 2.0 + 2, -CELL / 2.0 + 1)
		num.size = Vector2(CELL - 8, 30)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		board_root.add_child(num)

	# ladders under snakes
	for start in LADDERS.keys():
		var s: Vector2 = _cell_center(start)
		var e: Vector2 = _cell_center(LADDERS[start])
		var v := e - s
		var lad := Sprite2D.new()
		lad.texture = UIKit.tex("ladder.png")
		lad.centered = true
		lad.position = (s + e) * 0.5
		lad.rotation = v.angle() + PI / 2.0
		lad.scale = Vector2(0.44, v.length() / 900.0 * 1.02)
		lad.modulate = Color(1, 1, 1, 0.95)
		board_root.add_child(lad)

	var snake_tex := ["snake_green.png", "snake_teal.png", "snake_copper.png"]
	var si := 0
	for head in SNAKES.keys():
		var hp: Vector2 = _cell_center(head)
		var tp: Vector2 = _cell_center(SNAKES[head])
		var d := tp - hp
		var snake := Sprite2D.new()
		snake.texture = UIKit.tex(snake_tex[si % 3])
		si += 1
		snake.centered = true
		var theta := atan2(d.x, -d.y)
		theta = clamp(theta, -0.30, 0.30)
		snake.rotation = theta
		var dist := d.length()
		var sy: float = clampf(dist / (720.0 * 0.92), 0.35, 2.2)
		snake.scale = Vector2(sy * 0.34, sy)
		# texture head sits at local (0, +0.46H) -> place so head lands on hp
		var head_local := Vector2(0, 720.0 * 0.46) * snake.scale
		snake.position = hp - head_local.rotated(theta)
		snake.modulate = Color(1, 1, 1, 0.94)
		board_root.add_child(snake)

	var light := Sprite2D.new()
	light.texture = UIKit.tex("glow.png")
	light.position = Vector2(BOARD * 0.28, BOARD * 0.22)
	light.scale = Vector2(5.2, 4.4)
	light.modulate = Color(1.0, 0.86, 0.55, 0.16)
	var lmat := CanvasItemMaterial.new()
	lmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = lmat
	board_root.add_child(light)

	var dark := Sprite2D.new()
	dark.texture = UIKit.tex("vignette.png")
	dark.centered = false
	dark.scale = Vector2(BOARD / 1920.0, BOARD / 1080.0)
	dark.modulate = Color(1, 1, 1, 0.55)
	board_root.add_child(dark)

	# tokens on top
	for i in n_players:
		var tok := Sprite2D.new()
		tok.texture = UIKit.tex(PTOKENS[i])
		tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
		tok.position = _cell_center(1)
		board_root.add_child(tok)
		tokens.append(tok)


func _build_side_panel() -> void:
	var panel := UIKit.make_panel()
	panel.position = Vector2(1040, 140)
	panel.size = Vector2(820, 920)
	add_child(panel)

	turn_label = UIKit.label("", 56, UIKit.GOLD, true)
	turn_label.position = Vector2(40, 34)
	turn_label.size = Vector2(740, 76)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(turn_label)

	var rows := VBoxContainer.new()
	rows.position = Vector2(50, 130)
	rows.size = Vector2(720, 300)
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)

	for i in n_players:
		var row := Panel.new()
		row.custom_minimum_size = Vector2(720, 72)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.06, 0.16, 0.55)
		sb.set_corner_radius_all(16)
		sb.set_border_width_all(2)
		sb.border_color = Color(0.72, 0.56, 0.26, 0.5)
		row.add_theme_stylebox_override("panel", sb)
		rows.add_child(row)

		var tok := TextureRect.new()
		tok.texture = UIKit.tex(PTOKENS[i])
		tok.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tok.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tok.position = Vector2(640, 6)
		tok.size = Vector2(60, 60)
		row.add_child(tok)

		var nm := UIKit.label(pnames[i], 32, Color(0.95, 0.9, 0.8))
		nm.position = Vector2(300, 14)
		nm.size = Vector2(320, 44)
		row.add_child(nm)

		var pos := UIKit.label("٠", 30, UIKit.GOLD)
		pos.position = Vector2(90, 14)
		pos.size = Vector2(180, 44)
		pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(pos)

		row_labels.append({"panel": row, "pos": pos})

	# dice
	var dice_glow := UIKit.glow(360, Color(1, 0.7, 0.32, 0.45))
	dice_glow.position = Vector2(230, 415)
	panel.add_child(dice_glow)

	dice_sprite = Sprite2D.new()
	dice_sprite.texture = UIKit.tex("dice_6.png")
	dice_sprite.position = Vector2(410, 615)
	dice_sprite.scale = Vector2(0.86, 0.86)
	panel.add_child(dice_sprite)

	roll_button = UIKit.button("ارمي الزهر", 52, Vector2(560, 140))
	roll_button.position = Vector2(130, 750)
	roll_button.pressed.connect(_on_roll_pressed)
	panel.add_child(roll_button)


func _build_audio() -> void:
	sfx = AudioStreamPlayer.new()
	add_child(sfx)


func _play(name: String) -> void:
	var path := "res://assets/audio/%s.wav" % name
	if ResourceLoader.exists(path):
		sfx.stream = load(path)
		sfx.play()


# ---------------------------------------------------------------- geometry
func _cell_center(n: int) -> Vector2:
	var idx := clampi(n - 1, 0, 99)
	var r := idx / 10
	var i := idx % 10
	var col := i if r % 2 == 0 else 9 - i
	return Vector2(col * CELL + CELL / 2.0, (9 - r) * CELL + CELL / 2.0)


func _token_slot(player: int, cell: int) -> Vector2:
	var base := _cell_center(cell)
	var on_cell := 0
	for p in n_players:
		if positions[p] == cell and p < player:
			on_cell += 1
	if on_cell == 0:
		return base
	var ang: float = -PI / 2.0 + on_cell * (PI / 2.0)
	return base + Vector2(cos(ang), sin(ang)) * 20.0


# ---------------------------------------------------------------- turn flow
func _on_roll_pressed() -> void:
	if busy or finished:
		return
	_do_roll()


func _do_roll() -> void:
	busy = true
	roll_button.disabled = true
	var value := randi_range(1, 6)
	await _animate_dice(value)
	_play("dice")
	status_label.text = "%s رمى %s" % [pnames[current], _ar(value)]
	if bool(options.get("verbose", false)):
		print("ROLL p%d v%d from=%d" % [current, value, positions[current]])

	var from := positions[current]
	var target := from + value
	if target > 100:
		status_label.text = "%s محتاج رقم مظبوط عشان يوصل 100" % pnames[current]
		await get_tree().create_timer(0.55).timeout
		await _end_turn(value == 6)
		return

	await _walk(current, from, target)
	positions[current] = target

	if LADDERS.has(target):
		await get_tree().create_timer(0.18).timeout
		_play("ladder")
		status_label.text = "سلم! %s طلع لـ %s" % [pnames[current], _ar(LADDERS[target])]
		await _slide(current, target, LADDERS[target])
		positions[current] = LADDERS[target]
	elif SNAKES.has(target):
		await get_tree().create_timer(0.18).timeout
		_play("snake")
		status_label.text = "تعبان! %s نزل لـ %s" % [pnames[current], _ar(SNAKES[target])]
		await _slide(current, target, SNAKES[target])
		positions[current] = SNAKES[target]

	_refresh_tokens()

	if bool(options.get("verbose", false)):
		print("  pos=", positions, " next=", current)
	if positions[current] >= 100:
		await _win(current)
		return

	await _end_turn(value == 6)


func _end_turn(again: bool) -> void:
	busy = false
	if again:
		sixes += 1
		if sixes >= 3:
			sixes = 0
			status_label.text = "تلات ستات ورا بعض — الدور يعدي"
			await get_tree().create_timer(0.6).timeout
			current = (current + 1) % n_players
		else:
			status_label.text = "ستة! %s يرمي تاني" % pnames[current]
	else:
		sixes = 0
		current = (current + 1) % n_players
	_update_turn_ui()
	_next_turn_start()


func _next_turn_start() -> void:
	if finished:
		return
	if ai_flags[current]:
		roll_button.disabled = true
		await get_tree().create_timer(0.85).timeout
		if not finished and ai_flags[current] and not busy:
			_do_roll()
	else:
		roll_button.disabled = false


func _update_turn_ui() -> void:
	turn_label.text = "دور: %s" % pnames[current]
	turn_label.add_theme_color_override("font_color", PCOLORS[current].lightened(0.35))
	for i in row_labels.size():
		var sb: StyleBoxFlat = row_labels[i]["panel"].get_theme_stylebox("panel")
		sb.border_color = Color(1, 0.86, 0.45, 1.0) if i == current else Color(0.72, 0.56, 0.26, 0.45)
		sb.bg_color = Color(0.16, 0.11, 0.26, 0.75) if i == current else Color(0.09, 0.06, 0.16, 0.55)


# ---------------------------------------------------------------- animation
func _animate_dice(value: int) -> void:
	var start := dice_sprite.position
	for i in 9:
		dice_sprite.texture = UIKit.tex("dice_%d.png" % randi_range(1, 6))
		dice_sprite.rotation = randf_range(-0.35, 0.35)
		dice_sprite.scale = Vector2.ONE * randf_range(0.78, 0.94)
		dice_sprite.position = start + Vector2(randf_range(-14, 14), randf_range(-16, 6))
		await get_tree().create_timer(0.055).timeout
	dice_sprite.texture = UIKit.tex("dice_%d.png" % value)
	var t := dice_sprite.create_tween()
	t.set_parallel(true)
	t.tween_property(dice_sprite, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(dice_sprite, "position", start, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(dice_sprite, "scale", Vector2(0.86, 0.86), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished


func _walk(player: int, from: int, to: int) -> void:
	var tok := tokens[player]
	tok.z_index = 10
	var step: int = 1 if to >= from else -1
	var n := from
	while n != to:
		n += step
		var p := _token_slot(player, n)
		var t := tok.create_tween()
		t.set_parallel(true)
		t.tween_method(func(k: float):
			tok.position = p + Vector2(0, -sin(k * PI) * 34.0)
			tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE) * (1.0 + 0.14 * sin(k * PI))
		, 0.0, 1.0, 0.12)
		await t.finished
		_play("hop")
	tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
	tok.z_index = 0


func _slide(player: int, from: int, to: int) -> void:
	var tok := tokens[player]
	var a := _cell_center(from)
	var b := _cell_center(to)
	var mid := (a + b) * 0.5 + Vector2(60 if to < from else -60, 0)
	var t := tok.create_tween()
	t.set_parallel(true)
	t.tween_method(func(k: float):
		var p1 := a.lerp(mid, k)
		var p2 := mid.lerp(b, k)
		tok.position = p1.lerp(p2, k)
		tok.rotation = sin(k * PI * 2.0) * 0.25
	, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	tok.rotation = 0.0


func _refresh_tokens(instant: bool = false) -> void:
	for i in n_players:
		var p := _token_slot(i, maxi(positions[i], 1))
		if instant:
			tokens[i].position = p
		else:
			var t := tokens[i].create_tween()
			t.tween_property(tokens[i], "position", p, 0.18)
		row_labels[i]["pos"].text = _ar(positions[i]) if positions[i] > 0 else "البداية"


func _win(player: int) -> void:
	finished = true
	_play("win")
	status_label.text = "%s وصل 100!" % pnames[player]
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	win_layer = layer

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.05, 0.0)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scrim)
	var st := scrim.create_tween()
	st.tween_property(scrim, "color:a", 0.7, 0.4)

	var panel := UIKit.make_panel()
	panel.position = Vector2(560, 330)
	panel.size = Vector2(800, 420)
	panel.pivot_offset = Vector2(400, 210)
	panel.scale = Vector2(0.7, 0.7)
	layer.add_child(panel)
	var pt := panel.create_tween()
	pt.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 40
	box.offset_bottom = -40
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var t1 := UIKit.title("مبروك!", 100)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t1)
	var t2 := UIKit.label("%s كسب اللعبة" % pnames[player], 44, Color(0.95, 0.9, 0.78))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t2)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var again := UIKit.button("العب تاني", 38, Vector2(300, 104))
	again.pressed.connect(func(): restart_requested.emit(options))
	row.add_child(again)
	var menu := UIKit.button("القائمة", 38, Vector2(300, 104))
	menu.pressed.connect(func(): request_menu.emit())
	row.add_child(menu)

	# confetti
	var parts := CPUParticles2D.new()
	parts.texture = UIKit.tex("star4.png")
	parts.amount = 90
	parts.lifetime = 2.6
	parts.position = Vector2(960, 360)
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parts.emission_rect_extents = Vector2(900, 40)
	parts.direction = Vector2(0, 1)
	parts.spread = 35.0
	parts.gravity = Vector2(0, 220)
	parts.initial_velocity_min = 120.0
	parts.initial_velocity_max = 420.0
	parts.scale_amount_min = 0.4
	parts.scale_amount_max = 1.1
	parts.color = Color(1, 0.85, 0.45)
	layer.add_child(parts)


# ---------------------------------------------------------------- helpers
func _ar(n: int) -> String:
	return str(n)


# ---------------------------------------------------------------- demo hooks
func demo_pose() -> void:
	positions = [34, 61, 12, 88]
	current = 1
	_refresh_tokens(true)
	_update_turn_ui()
	dice_sprite.texture = UIKit.tex("dice_4.png")
	status_label.text = "الكمبيوتر رمى ٤"


func demo_win() -> void:
	positions = [100, 62, 41]
	current = 0
	_refresh_tokens(true)
	_update_turn_ui()
	_win(0)
